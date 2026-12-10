local addonName, ns = ...

-- Items in the mail: what one of your characters has sent another still
-- counts, as "in the mail", until the other collects it. Item tooltips
-- and /alts find show it beside bags and bank.
--
--  * Sending (with the game's Send button or AltGlance's Send materials):
--    the attachments are noted when SendMail is called and added to the
--    recipient's mail once the game says the mail went (MAIL_SEND_SUCCESS).
--    Only your own characters, matched by their full name.
--  * The mailbox: opening it reads everything waiting there (from anyone),
--    which replaces that character's count; taking items out updates it.
-- Saved per character: record.mailItems = { [itemID] = count },
-- record.mailSeen = time the mailbox was last read.

local SEND_SLOTS = 12
local RECEIVE_SLOTS = 16

local pending              -- { to = name, items = { [itemID] = count } } for the mail being sent
local lastAttached = {}    -- the attachments as last seen on the Send Mail page

local function Usable(value) return ns.Usable(value) end

local function ReadAttachments()
    local items = {}
    if not GetSendMailItem then return items end
    for slot = 1, (ATTACHMENTS_MAX_SEND or SEND_SLOTS) do
        local ok, _, itemID, _, count = pcall(GetSendMailItem, slot)
        if ok and Usable(itemID) and type(itemID) == "number" and Usable(count) and type(count) == "number" and count > 0 then
            items[itemID] = (items[itemID] or 0) + count
            if GetSendMailItemLink and ns.db.itemLinks and not ns.db.itemLinks[itemID] then
                local okLink, link = pcall(GetSendMailItemLink, slot)
                if okLink and Usable(link) and type(link) == "string" then ns.db.itemLinks[itemID] = link end
            end
        end
    end
    return items
end

-- Which of your characters a recipient name is: their full name, with or
-- without a realm after a dash.
function ns.CharacterByMailName(name)
    if type(name) ~= "string" then return nil end
    local wanted = name:match("^%s*(.-)%s*$"):gsub("%-[^%-]*$", ""):lower()
    for _, entry in ipairs(ns.MailRecipients and ns.MailRecipients() or {}) do
        local full = entry.record.fullName
        if full and full:lower() == wanted then return entry.key, entry.record end
    end
end

-- A mail that went: its attachments now count as in the recipient's mail.
function ns.NoteMailSent(to, items)
    local key, record = ns.CharacterByMailName(to)
    if not record or not next(items or {}) then return false end
    record.mailItems = record.mailItems or {}
    for itemID, count in pairs(items) do
        record.mailItems[itemID] = (record.mailItems[itemID] or 0) + count
    end
    return true
end

-- The mailbox, read while it's open: everything waiting, per item.
function ns.ReadInbox()
    local key = ns.CurrentKey()
    local record = key and ns.db.chars[key]
    if not (record and GetInboxNumItems and GetInboxItem) then return nil end
    local ok, mails = pcall(GetInboxNumItems)
    if not ok or not Usable(mails) or type(mails) ~= "number" then return nil end
    local items = {}
    for mail = 1, mails do
        for slot = 1, (ATTACHMENTS_MAX_RECEIVE or RECEIVE_SLOTS) do
            local okItem, _, itemID, _, count = pcall(GetInboxItem, mail, slot)
            if okItem and Usable(itemID) and type(itemID) == "number" and Usable(count) and type(count) == "number" and count > 0 then
                items[itemID] = (items[itemID] or 0) + count
            end
        end
    end
    record.mailItems = items
    record.mailSeen = time()
    return items
end

if hooksecurefunc and SendMail then
    hooksecurefunc("SendMail", function(recipient)
        local items = ReadAttachments()
        if not next(items) then items = lastAttached end
        pending = { to = recipient, items = items }
    end)
end

-- The game sends MAIL_INBOX_UPDATE in bursts (several per mail taken, and a
-- run of them as the mailbox fills in), and each read walks every slot of
-- every mail. So the read waits until the updates stop: one read, a moment
-- after the last of them. Each update bumps `inboxWait`; a timer only reads
-- if no newer update came after it. Closing the mailbox drops a read that is
-- still waiting: the game may have let go of the inbox by then, and reading
-- an empty one would wipe the count. At worst the last item taken in the
-- final moment still shows as in the mail until the next visit.
local INBOX_DELAY = 0.3
local inboxWait = 0        -- bumped by each update; a timer that sees a newer number stands down
local inboxPending = false -- a read is waiting

local function ReadInboxNow()
    inboxPending = false
    ns.Try("ReadInbox", ns.ReadInbox)
end

function ns.QueueInboxRead()
    if not (C_Timer and C_Timer.After) then return ReadInboxNow() end
    inboxWait = inboxWait + 1
    inboxPending = true
    local mine = inboxWait
    C_Timer.After(INBOX_DELAY, function()
        if mine == inboxWait and inboxPending then ReadInboxNow() end
    end)
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "MAIL_SEND_INFO_UPDATE", "MAIL_SEND_SUCCESS", "MAIL_FAILED", "MAIL_INBOX_UPDATE", "MAIL_SHOW", "MAIL_CLOSED" }) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event)
    if not ns.db then return end
    if event == "MAIL_SEND_INFO_UPDATE" then
        local ok, items = ns.Try("ReadAttachments", ReadAttachments)
        if ok then lastAttached = items end
    elseif event == "MAIL_SEND_SUCCESS" then
        if pending then ns.Try("NoteMailSent", ns.NoteMailSent, pending.to, pending.items) end
        pending, lastAttached = nil, {}
    elseif event == "MAIL_FAILED" then
        pending = nil
    elseif event == "MAIL_CLOSED" then
        inboxPending = false
    else
        ns.QueueInboxRead()
    end
end)
