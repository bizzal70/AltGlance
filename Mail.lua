local addonName, ns = ...

-- "Send materials": at the mailbox, a small panel beside it that mails
-- your ore, herbs, leather and cloth to another of your characters, picked
-- from the ones AltGlance knows on the same realm and faction (mail cannot
-- cross factions). Each mail carries up to 12 stacks, the game's limit;
-- after one has gone the next is sent, until everything chosen is on its
-- way. Soulbound items cannot be mailed and are skipped.
--
-- Settings, account-wide: AltGlanceDB.mailKinds = { ore = true, ... } and
-- AltGlanceDB.mailTo[characterKey] = the key of the character they last
-- sent to.

local Usable = ns.Usable
local ACCENT_R, ACCENT_G, ACCENT_B = 0.85, 0.63, 0.40
local PER_MAIL = ATTACHMENTS_MAX_SEND or 12
local SUBJECT = "Materials"

-- Trade Goods (item class 7) subclasses, from the client's own list where
-- it has one.
local TRADE_GOODS = (Enum and Enum.ItemClass and Enum.ItemClass.Tradegoods) or 7
local SUB = (Enum and Enum.ItemTradeGoodsSubclass) or {}
local CLASS = (Enum and Enum.ItemClass) or {}
local WEAPON = CLASS.Weapon or 2
local ARMOR = CLASS.Armor or 4
local GEM = CLASS.Gem or 3
local RECIPE = CLASS.Recipe or 9
local JEWELCRAFTING = SUB.Jewelcrafting or 4

-- The original game's gems and pearls, by item ID.
local GEM_IDS = {}
for _, id in ipairs({ 774, 818, 1210, 1206, 1705, 1529, 3864, 7909, 7910, 12799, 12361, 12364, 12800,
        11754, 5498, 5500, 7971, 13926, 12363 }) do
    GEM_IDS[id] = true
end

-- What fishing brings up besides fish named "Raw ...": the original game's
-- catches by name (names, not item IDs, so Forever's own copies match too).
local FISH_NAMES = {}
for _, name in ipairs({ "Oily Blackmouth", "Firefin Snapper", "Stonescale Eel", "Deviate Fish",
        "Darkclaw Lobster", "Winter Squid", "Lightning Eel", "Large Raw Mightfish", "Spinefin Halibut",
        "Feltail", "Bloodfin Catfish", "Small Barnacled Clam", "Thick-shelled Clam", "Big-mouth Clam",
        "Soft-shelled Clam", "Clam Meat", "Tangy Clam Meat", "Zesty Clam Meat", "Golden Pearl",
        "Black Pearl", "Iridescent Pearl", "Small Lustrous Pearl" }) do
    FISH_NAMES[name] = true
end

-- Trade goods subclasses that have a kind of their own.
local OWN_SUBCLASS = {
    [SUB.MetalAndStone or 7] = true, [SUB.Herb or 9] = true, [SUB.Leather or 6] = true, [SUB.Cloth or 5] = true,
}

local function TradeGoods(subclass)
    return function(classID, subclassID) return classID == TRADE_GOODS and subclassID == subclass end
end

-- What can be sent, each turned on or off on the panel. Each kind says
-- whether an item (by class, subclass and quality) is one of it. The first
-- four start on; the rest are off until turned on.
ns.MAIL_KINDS = {
    -- What the profession planner's plan needs, while sending to the crafter
    -- (Planner.lua). Only ever matches when there is a plan.
    { key = "planned", label = "Planned for crafting", match = function(_, _, _, itemID)
        return ns.PlanWants ~= nil and ns.PlanWants(itemID) or false
    end },
    { key = "ore", label = "Ore & stone", match = TradeGoods(SUB.MetalAndStone or 7) },
    { key = "herb", label = "Herbs", match = TradeGoods(SUB.Herb or 9) },
    { key = "leather", label = "Leather", match = TradeGoods(SUB.Leather or 6) },
    { key = "cloth", label = "Cloth", match = TradeGoods(SUB.Cloth or 5) },
    -- Malachite, Tigerseye, Shadowgem and the like. Forever files these
    -- under trade goods, "Other" (class 7, subclass 11; seen in game
    -- 2026-11-17) along with all sorts, so they are known by ID; the Gem
    -- class and jewelcrafting trade goods count too.
    { key = "gems", label = "Gems", match = function(classID, subclassID, _, itemID)
        return GEM_IDS[itemID] or classID == GEM or (classID == TRADE_GOODS and subclassID == JEWELCRAFTING)
    end },
    -- Recipes, patterns, plans and schematics not yet soulbound.
    { key = "recipes", label = "Recipes & patterns", match = function(classID) return classID == RECIPE end },
    -- Every other trade good (parts, elemental, meat, enchanting materials
    -- and so on): anything of class 7 that no other kind claims, even a kind
    -- that is turned off, so each kind stays its own.
    { key = "other", label = "Other trade goods", match = function(classID, subclassID, _, itemID, name)
        if classID ~= TRADE_GOODS or OWN_SUBCLASS[subclassID] or GEM_IDS[itemID] then return false end
        if subclassID == JEWELCRAFTING then return false end
        return not (type(name) == "string" and (FISH_NAMES[name] or name:sub(1, 4) == "Raw "))
    end },
    -- Anything caught fishing: raw fish ("Raw ..."), and the other catches
    -- and clams by name. Not by category: raw fish share theirs with meat.
    { key = "fish", label = "Fishing catch", match = function(classID, _, _, _, name)
        if type(name) ~= "string" then return false end
        return FISH_NAMES[name] or (name:sub(1, 4) == "Raw " and (classID == TRADE_GOODS or classID == 0))
    end },
    -- Green, blue and purple weapons and armour that are not soulbound yet
    -- (bind on equip): for a bank alt who disenchants.
    { key = "disenchant", label = "Gear to disenchant", match = function(classID, _, quality)
        return (classID == WEAPON or classID == ARMOR) and Usable(quality) and quality >= 2 and quality <= 4
    end },
}

-- Whether this character may mail that one: a known full name (first names
-- are not unique in Forever, so mail only ever goes to a full name), the
-- same realm and the same faction, and not themselves.
local function CanMail(mine, myKey, key, record)
    return key ~= myKey and type(record.fullName) == "string" and record.fullName ~= ""
        and record.fullName ~= mine.fullName
        and record.faction ~= nil and record.faction == mine.faction
        and ns.SameRealm(myKey, mine, key, record)
end
ns.CanMail = CanMail

local function Settings()
    if not ns.db.mailKinds then
        ns.db.mailKinds = { ore = true, herb = true, leather = true, cloth = true }
    end
    if ns.db.mailKinds.planned == nil then ns.db.mailKinds.planned = true end
    ns.db.mailTo = ns.db.mailTo or {}
    ns.db.bankAlt = ns.db.bankAlt or {}
end

---------------------------------------------------------------------------
-- Who to send to, and what
---------------------------------------------------------------------------

-- Whether this character may mail that one: a known full name (first names
-- are not unique in Forever, so mail only ever goes to a full name), the
-- same realm and the same faction, and not themselves.

-- Your other characters this one can mail. A character recorded before
-- 0.6.1 appears once you have logged in to them again (to learn their
-- full name).
function ns.MailRecipients()
    local list = {}
    local me = ns.CurrentKey()
    local mine = me and ns.db.chars[me]
    if not mine then return list end
    for key, record in pairs(ns.db.chars) do
        if CanMail(mine, me, key, record) then
            list[#list + 1] = { key = key, record = record }
        end
    end
    table.sort(list, function(a, b) return a.record.fullName < b.record.fullName end)
    return list
end

---------------------------------------------------------------------------
-- The bank alt: one character per realm and faction whose name is filled
-- in on the Send Mail page by itself (handy with a gamepad, where typing a
-- name is slow). AltGlanceDB.bankAlt["Realm|Faction"] = character key.
---------------------------------------------------------------------------

local function Group(key, record)
    return (ns.RealmOf(key, record) or "?") .. "|" .. (record.faction or "?")
end

-- This character's bank alt: its key and record, or nil. Never the
-- character being played.
function ns.BankAlt()
    Settings()
    local me = ns.CurrentKey()
    local mine = me and ns.db.chars[me]
    if not mine then return end
    local key = ns.db.bankAlt[Group(me, mine)]
    local record = key and ns.db.chars[key]
    if not record or not CanMail(mine, me, key, record) then return end
    return key, record
end

-- Whether a character is the bank alt for their realm and faction.
function ns.IsBankAlt(key)
    Settings()
    local record = key and ns.db.chars[key]
    return record ~= nil and ns.db.bankAlt[Group(key, record)] == key
end

-- Makes a character the bank alt for their realm and faction, or, given
-- the current bank alt, clears it.
function ns.ToggleBankAlt(key)
    Settings()
    local record = key and ns.db.chars[key]
    if not record then return end
    local group = Group(key, record)
    if ns.db.bankAlt[group] == key then
        ns.db.bankAlt[group] = nil
        ns.Print(ns.DisplayName(record) .. " is no longer your bank alt.")
    else
        local me = ns.CurrentKey()
        if key == me then
            ns.Print("That is the character you are playing; choose the one you send things to.")
            return
        end
        local mine = me and ns.db.chars[me]
        if mine and (not ns.SameRealm(me, mine, key, record) or mine.faction ~= record.faction) then
            ns.Print(ns.DisplayName(record) .. " is on another realm or faction, so they can't be mailed from here. Choose them while playing a character on their side.")
            return
        end
        ns.db.bankAlt[group] = key
        if ns.CurrentKey() ~= key then ns.db.mailTo[ns.CurrentKey() or ""] = key end
        if record.fullName then
            ns.Print(record.fullName .. " is now your bank alt: their name is filled in when you open Send Mail"
                .. (ns.GamepadMode() and " (not in gamepad mode, where the game does not allow it: use Send on the Send materials panel)." or "."))
        else
            ns.Print(ns.DisplayName(record) .. " is now your bank alt. Log in to them once so AltGlance learns their full name; until then it is not filled in.")
        end
        ns.FillBankAltName()
    end
    if ns.RefreshWindow then ns.RefreshWindow() end
    if ns.RefreshOptions then ns.RefreshOptions() end
end

-- The Bank alt row in Options: each press makes the next of this realm and
-- faction's characters the bank alt (by name), and after the last, none.
-- Quiet: the row shows who it is. Returns the new bank alt's key, or nil.
function ns.StepBankAlt()
    Settings()
    local me = ns.CurrentKey()
    local mine = me and ns.db.chars[me]
    if not mine then return end
    local choices = ns.MailRecipients()
    if #choices == 0 then
        ns.Print("No other character on this realm and faction yet: log in to one once, then choose them as your bank alt.")
        return
    end
    local current = ns.BankAlt()
    local nextKey = choices[1].key
    if current then
        for index, choice in ipairs(choices) do
            if choice.key == current then nextKey = choices[index + 1] and choices[index + 1].key or nil end
        end
    end
    ns.db.bankAlt[Group(me, mine)] = nextKey
    if nextKey then
        ns.db.mailTo[me] = nextKey
        ns.FillBankAltName()
    end
    if ns.RefreshWindow then ns.RefreshWindow() end
    if ns.RefreshOptions then ns.RefreshOptions() end
    return nextKey
end

-- Puts the bank alt's name in the Send Mail "To" box, if it is empty.
-- Whether the game is in gamepad mode.
function ns.GamepadMode()
    if C_GamePad and C_GamePad.IsEnabled then
        local ok, on = pcall(C_GamePad.IsEnabled)
        if ok and on then return true end
    end
    if GetCVarBool then
        local ok, on = pcall(GetCVarBool, "GamePadEnable")
        if ok and on then return true end
    end
    return false
end

-- Not in gamepad mode: typing into Blizzard's To box from an addon leaves
-- the mail window marked as touched by an addon, and its gamepad steps are
-- then blocked ("Interface action failed because of an AddOn", seen
-- 2026-11-18). There, the panel's Send mails to the bank alt instead.
function ns.FillBankAltName()
    if ns.GamepadMode() then return end
    local _, record = ns.BankAlt()
    local box = SendMailNameEditBox
    if not record or not box or not box.GetText then return end
    local ok, text = pcall(box.GetText, box)
    if ok and (text == nil or text == "") then
        pcall(box.SetText, box, record.fullName)
    end
end

-- Why no character is offered to send to, in a line.
function ns.MailNobodyReason()
    local me = ns.CurrentKey()
    local mine = me and ns.db.chars[me]
    if not mine then return "This character is not recorded yet." end
    local others, otherFaction, otherRealm, noName = 0, 0, 0, {}
    for key, record in pairs(ns.db.chars) do
        if key ~= me then
            others = others + 1
            if record.faction ~= mine.faction then
                otherFaction = otherFaction + 1
            elseif not ns.SameRealm(me, mine, key, record) then
                otherRealm = otherRealm + 1
            elseif type(record.fullName) ~= "string" or record.fullName == "" then
                noName[#noName + 1] = ns.DisplayName(record)
            end
        end
    end
    if others == 0 then
        return "Log in to your other characters once with AltGlance on, and they appear here."
    end
    if #noName > 0 then
        return ("Log in to %s once more, so AltGlance learns the full name mail needs."):format(table.concat(noName, ", "))
    end
    local parts = {}
    if otherFaction > 0 then parts[#parts + 1] = ("%d on the other faction"):format(otherFaction) end
    if otherRealm > 0 then parts[#parts + 1] = ("%d on another realm"):format(otherRealm) end
    return ("Your other characters are %s: mail cannot reach them from here."):format(table.concat(parts, " and "))
end

-- The character chosen to send to: the one last used from this character,
-- else the bank alt, else the first on the list.
function ns.MailTarget()
    Settings()
    local list = ns.MailRecipients()
    if #list == 0 then return nil, list end
    local wanted = ns.db.mailTo[ns.CurrentKey() or ""] or ns.BankAlt()
    for index, entry in ipairs(list) do
        if entry.key == wanted then return entry, list, index end
    end
    return list[1], list, 1
end

-- Steps the chosen character forwards (1) or back (-1) through the list.
function ns.StepMailTarget(step)
    local _, list, index = ns.MailTarget()
    if #list == 0 then return end
    index = (((index or 1) - 1 + step) % #list) + 1
    ns.db.mailTo[ns.CurrentKey() or ""] = list[index].key
end

local function CarriedBags()
    local bags = { 0, 1, 2, 3, 4 }
    local index = Enum and Enum.BagIndex
    if index and type(index.ReagentBag) == "number" then bags[#bags + 1] = index.ReagentBag end
    return bags
end

-- Spaces around a name, including the no-break space French text puts
-- before a colon ("Tissu de lin : 4/6"). Plain spaces are listed rather
-- than %s, which on some systems also matches the no-break space's last
-- byte alone and would leave half of it behind.
local NBSP = string.char(194, 160)
local function Trim(text)
    local before
    repeat
        before = text
        text = text:match("^[ \t\r\n]*(.-)[ \t\r\n]*$")
        if text:sub(1, 2) == NBSP then text = text:sub(3) end
        if text:sub(-2) == NBSP then text = text:sub(1, -3) end
    until text == before
    return text
end

-- "4/6 Linen Cloth" (Retail) or "Linen Cloth: 4/6" (the original game):
-- the item's name and how many the quest wants.
local function ObjectiveItem(text, required)
    if type(text) ~= "string" then return end
    local name, _, need = text:match("^(.-):%s*(%d+)%s*/%s*(%d+)%s*$")
    if not name then _, need, name = text:match("^%s*(%d+)%s*/%s*(%d+)%s+(.-)%s*$") end
    if name then name = Trim(name) end
    if not name or name == "" then return end
    return name, tonumber(required) or tonumber(need)
end

-- What the quests in your log ask you to collect: item name -> how many.
-- Read from each quest's objectives, so cloth, ore, herbs and the like a
-- quest wants stay in your bags until it is handed in. The second result
-- lists item goals whose text could not be read (the format on Forever is
-- unverified), so a miss can be reported.
function ns.QuestNeeds()
    local needs, unread = {}, {}
    local function Add(text, kind, required)
        if kind ~= "item" then return end
        local name, count = ObjectiveItem(text, required)
        if name and count and count > 0 then
            needs[name] = (needs[name] or 0) + count
        elseif type(text) == "string" and text ~= "" then
            unread[#unread + 1] = text
        end
    end
    local log = C_QuestLog
    if log and log.GetNumQuestLogEntries and log.GetInfo and log.GetQuestObjectives then
        local ok, entries = pcall(log.GetNumQuestLogEntries)
        for index = 1, (ok and tonumber(entries)) or 0 do
            local okInfo, info = pcall(log.GetInfo, index)
            if okInfo and type(info) == "table" and not info.isHeader and info.questID then
                local okObjectives, objectives = pcall(log.GetQuestObjectives, info.questID)
                for _, objective in ipairs(okObjectives and type(objectives) == "table" and objectives or {}) do
                    Add(objective.text, objective.type, objective.numRequired)
                end
            end
        end
    elseif GetNumQuestLogEntries and GetNumQuestLeaderBoards and GetQuestLogLeaderBoard then
        local ok, entries = pcall(GetNumQuestLogEntries)
        for index = 1, (ok and tonumber(entries)) or 0 do
            local okCount, count = pcall(GetNumQuestLeaderBoards, index)
            for objective = 1, (okCount and tonumber(count)) or 0 do
                local okText, text, kind = pcall(GetQuestLogLeaderBoard, objective, index)
                if okText then Add(text, kind) end
            end
        end
    end
    return needs, unread
end

-- Which of this character's own professions uses an item, or nil: JunkMate's
-- answer when it's installed (it knows levelling and every recipe it has
-- read), else the recipes AltGlance has recorded for this character.
function ns.OwnUse(id)
    if type(JunkMate_OwnUse) == "function" then
        local ok, profession = pcall(JunkMate_OwnUse, id)
        if ok then return type(profession) == "string" and profession or nil end
    end
    local book = ns.db.recipes and ns.db.recipes[ns.CurrentKey() or ""]
    for profession, entry in pairs(type(book) == "table" and book or {}) do
        for _, recipe in ipairs(type(entry) == "table" and type(entry.list) == "table" and entry.list or {}) do
            for _, reagent in ipairs(type(recipe.reagents) == "table" and recipe.reagents or {}) do
                if reagent.id == id then return profession end
            end
        end
    end
    return nil
end

-- Gear your SecondOpinion plan wants you to wear.
local function PlanGear(classID, link)
    if (classID ~= WEAPON and classID ~= ARMOR) or not Usable(link) or type(link) ~= "string" then return false end
    if type(SecondOpinion_PlanMatch) ~= "function" then return false end
    local ok, lines = pcall(SecondOpinion_PlanMatch, link)
    return ok and lines ~= nil
end

-- On JunkMate's keep list (0.56.0+, the padlock): never sent.
local function KeptByYou(id)
    if type(JunkMate_IsKept) ~= "function" then return false end
    local ok, kept = pcall(JunkMate_IsKept, id)
    return ok and kept == true
end

-- The stacks in your bags of the kinds turned on: { bag, slot, itemID, count }.
-- Gear your SecondOpinion plan wants worn is never among them.
-- Stacks a quest in your log still needs are kept back, enough of them to
-- cover what it asks for; the second result says what was kept, by name,
-- the third what the quests ask for, the fourth the goals not understood,
-- the fifth what was kept for this character's own professions: name ->
-- { count, profession }.
function ns.MaterialsToSend()
    Settings()
    local wanted = {}
    for _, kind in ipairs(ns.MAIL_KINDS) do
        if ns.db.mailKinds[kind.key] then wanted[#wanted + 1] = kind.match end
    end
    local list, kept, forCrafts = {}, {}, {}
    if not (C_Item and C_Item.GetItemInfoInstant) then return list, kept, {}, {}, forCrafts end
    local okNeeds, needs, unread = ns.Try("QuestNeeds", ns.QuestNeeds)
    if not okNeeds or type(needs) ~= "table" then needs = {} end
    if not okNeeds or type(unread) ~= "table" then unread = {} end
    for _, bag in ipairs(CarriedBags()) do
        local okSlots, slots = pcall(C_Container.GetContainerNumSlots, bag)
        for slot = 1, (okSlots and Usable(slots)) and slots or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id = info and info.itemID
            if Usable(id) and not info.isBound and not info.isLocked then
                local ok, _, _, _, _, _, classID, subclassID = pcall(C_Item.GetItemInfoInstant, id)
                local link = info.hyperlink
                local name = Usable(link) and type(link) == "string" and link:match("%[(.-)%]") or nil
                if ok and not PlanGear(classID, link) and not KeptByYou(id) then
                    for _, match in ipairs(wanted) do
                        if match(classID, subclassID, info.quality, id, name) then
                            local count = info.stackCount or 1
                            local okUse, ownUse = ns.Try("OwnUse", ns.OwnUse, id)
                            if name and needs[name] and (kept[name] or 0) < needs[name] then
                                kept[name] = (kept[name] or 0) + count
                            elseif okUse and ownUse then
                                local key = name or ("item " .. id)
                                forCrafts[key] = forCrafts[key] or { count = 0, profession = ownUse }
                                forCrafts[key].count = forCrafts[key].count + count
                            else
                                list[#list + 1] = { bag = bag, slot = slot, id = id, count = count }
                            end
                            break
                        end
                    end
                end
            end
        end
    end
    return list, kept, needs, unread, forCrafts
end

-- Says in chat what was kept back for quests and why, and any quest goal
-- whose text could not be read, so a stack mailed by mistake can be
-- explained (and reported).
function ns.ReportQuestKept(kept, needs, unread)
    local names = {}
    for name in pairs(kept or {}) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
        ns.Print(("Kept %d %s in your bags: a quest in your log asks for %d."):format(kept[name], name, (needs or {})[name] or 0))
    end
    for _, text in ipairs(unread or {}) do
        ns.Print(("Could not read the quest goal \"%s\", so nothing is kept back for it. If you see this, please report it: %s"):format(text, ns.ISSUES))
    end
end

---------------------------------------------------------------------------
-- Sending
---------------------------------------------------------------------------

local sending   -- while a run of mails is going: { to =, mails =, stacks = }

local function AttachedCount()
    if not GetSendMailItem then return 0 end
    local count = 0
    for index = 1, PER_MAIL do
        local ok, name = pcall(GetSendMailItem, index)
        if ok and name then count = count + 1 end
    end
    return count
end

local function Finish(message)
    sending = nil
    if message then ns.Print(message) end
    ns.RefreshMailPanel()
end

-- Sends the next mail: up to 12 stacks to the chosen character. Called by
-- the Send button, and again each time a mail has gone, until nothing is
-- left to send.
-- Right before a mail goes: still one of your characters on the same faction
-- and realm, under a full name.
local function StillMailable(target)
    local me = ns.CurrentKey()
    local mine = me and ns.db.chars[me]
    return mine and CanMail(mine, me, target.key, target.record)
end

local function BoxText(box)
    if not (box and box.GetText) then return "" end
    local ok, text = pcall(box.GetText, box)
    return (ok and Usable(text) and type(text) == "string") and text or ""
end

local function MoneyOn(get)
    if not get then return 0 end
    local ok, amount = pcall(get)
    return (ok and Usable(amount) and tonumber(amount)) or 0
end

function ns.SendNextMail()
    local target = ns.MailTarget()
    if not target then
        return Finish("No other character of yours on this realm and faction to send to yet. A character is offered once you have logged in to them with AltGlance 0.6.1 or later, which learns their full name.")
    end
    -- Items you put on the mail yourself: that mail goes to the bank alt as
    -- it is (with your subject and text, if any), then the materials follow.
    -- Not a mail with money or C.O.D. on it: that is for the mailbox's own
    -- Send, so this button never moves gold.
    local own = AttachedCount()
    if own > 0 then
        if MoneyOn(GetSendMailMoney) > 0 or MoneyOn(GetSendMailCOD) > 0 then
            return Finish("This mail has money or C.O.D. on it: send it with the mailbox's own Send button.")
        end
        local okPrice, price = pcall(GetSendMailPrice)
        if okPrice and Usable(price) and price > GetMoney() then
            return Finish(("Not enough money for the postage (%s)."):format(ns.Money(price)))
        end
        if not StillMailable(target) then
            return Finish("Not sent: " .. ns.DisplayName(target.record) .. " is not a character of yours on this realm and faction.")
        end
        local subject = BoxText(SendMailSubjectEditBox)
        sending = sending or { to = target.record.fullName, mails = 0, stacks = 0 }
        sending.pending = own
        SendMail(target.record.fullName, subject ~= "" and subject or "Items", BoxText(SendMailBodyEditBox))
        return
    end
    local items, kept, needs, unread = ns.MaterialsToSend()
    -- Once per run: what stays behind for quests, and why.
    local reported = sending and sending.questReported
    if not reported then ns.Try("ReportQuestKept", ns.ReportQuestKept, kept, needs, unread) end
    if #items == 0 then
        if sending then
            return Finish(("Sent %d stack%s in %d mail%s to %s."):format(sending.stacks, sending.stacks == 1 and "" or "s",
                sending.mails, sending.mails == 1 and "" or "s", target.record.fullName))
        end
        return Finish("Nothing to send: no materials of the kinds turned on in your bags.")
    end
    -- Items are attached on the Send Mail page. AltGlance does not switch to
    -- it for you: clicking Blizzard's tab from an addon set off "blocked
    -- from an action only available to the Blizzard UI" in Forever (the
    -- mail still went; 2026-11-17).
    if SendMailFrame and SendMailFrame.IsShown and not SendMailFrame:IsShown() then
        return Finish("Open the Send Mail tab first, then press Send again.")
    end
    local attached = 0
    for _, item in ipairs(items) do
        if attached >= PER_MAIL then break end
        ClearCursor()
        C_Container.PickupContainerItem(item.bag, item.slot)
        ClickSendMailItemButton(attached + 1)
        if CursorHasItem() then
            ClearCursor()
        else
            attached = attached + 1
        end
    end
    if attached == 0 then
        return Finish("The game would not attach the materials to a mail.")
    end
    local okPrice, price = pcall(GetSendMailPrice)
    if okPrice and Usable(price) and price > GetMoney() then
        return Finish(("Not enough money for the postage (%s)."):format(ns.Money(price)))
    end
    if not StillMailable(target) then
        if ClearSendMail then pcall(ClearSendMail) end
        return Finish("Not sent: " .. ns.DisplayName(target.record) .. " is not a character of yours on this realm and faction.")
    end
    sending = sending or { to = target.record.fullName, mails = 0, stacks = 0 }
    sending.pending = attached
    sending.questReported = true
    SendMail(target.record.fullName, SUBJECT, "")
end

---------------------------------------------------------------------------
-- The panel
---------------------------------------------------------------------------

local panel

-- Layout, top to bottom (pixels). Every button is at least 26 high, to tap.
local WIDTH, PAD = 264, 12
local INNER = WIDTH - PAD * 2

local function Fill(frame, r, g, b, a, layer)
    local texture = frame:CreateTexture(nil, layer or "BACKGROUND")
    texture:SetAllPoints()
    texture:SetColorTexture(r, g, b, a)
    return texture
end

-- A one-pixel frame round the panel, in the accent colour.
local function Outline(frame, alpha)
    for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
            { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local edge = frame:CreateTexture(nil, "BORDER")
        edge:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, alpha)
        edge:SetPoint(side[1])
        edge:SetPoint(side[2])
        if side[1] == "TOPLEFT" and side[2] == "BOTTOMLEFT" or side[1] == "TOPRIGHT" then
            edge:SetWidth(1)
        else
            edge:SetHeight(1)
        end
    end
end

-- Everything under "What to send", top to bottom, worked out each refresh:
--  * the eleven on/off rows, only while unfolded (ns.db.mailKindsFolded):
--    they're settings chosen once, and folded the panel is half as tall,
--    which matters on a handheld's short screen;
--  * the summary, then the note (what was kept for quests and crafts),
--    which can wrap to several lines: the Send button and the panel's
--    bottom edge move down to make room, instead of the note running
--    under them.
function ns.FitMailNote()
    if not (panel and panel.questNote and panel.send and panel.kindsTop) then return end
    local y = panel.kindsTop
    local open = not ns.db.mailKindsFolded
    for _, toggle in ipairs(panel.toggleList or {}) do
        if open then
            toggle:ClearAllPoints()
            toggle:SetPoint("TOPLEFT", PAD, y)
            toggle:Show()
            y = y - 32
        else
            toggle:Hide()
        end
    end
    y = y - 6
    panel.summary:ClearAllPoints()
    panel.summary:SetPoint("TOPLEFT", PAD, y)
    panel.summary:SetPoint("TOPRIGHT", -PAD, y)
    y = y - 16
    panel.noteTop = y
    panel.questNote:ClearAllPoints()
    panel.questNote:SetPoint("TOPLEFT", PAD, y)
    panel.questNote:SetPoint("TOPRIGHT", -PAD, y)
    local text = panel.questNote:GetText() or ""
    local height = 0
    if text ~= "" then
        local ok, measured = pcall(panel.questNote.GetStringHeight, panel.questNote)
        height = math.max(12, math.ceil(ok and tonumber(measured) or 12))
    end
    local y = panel.noteTop - height - 10
    panel.send:ClearAllPoints()
    panel.send:SetPoint("TOPLEFT", PAD, y)
    panel.sendTop = y
    local total = -(y - 34 - PAD)
    if total ~= panel.fittedHeight then
        panel.fittedHeight = total
        panel:SetSize(WIDTH, total)
        -- Still on the screen at its new height (a handheld's is short):
        -- shrunk if it no longer fits, and moved up if it runs off the bottom.
        if panel:IsShown() then
            ns.FitWindow(panel)
            if ns.PlaceMailPanel then ns.PlaceMailPanel(true) end
        end
    end
    return height
end

local function Label(parent, font, justify)
    local label = parent:CreateFontString(nil, "OVERLAY", font or ns.Font("GameFontHighlight"))
    label:SetJustifyH(justify or "LEFT")
    label:SetWordWrap(false)
    return label
end

-- A small heading over each part of the panel.
local function Heading(text, y)
    local heading = Label(panel, ns.Font("GameFontNormalSmall"))
    heading:SetPoint("TOPLEFT", PAD, y)
    heading:SetText(text)
    heading:SetTextColor(ACCENT_R, ACCENT_G, ACCENT_B, 0.85)
    return heading
end

-- A plain button, big enough to tap: a dark box that lights up under the
-- mouse or the gamepad cursor.
local function Button(parent, width, height, text, onClick)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, height)
    button.bg = Fill(button, 0.14, 0.11, 0.08, 1)
    local hover = button:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.08)
    button.label = Label(button, ns.Font("GameFontHighlight"), "CENTER")
    button.label:SetPoint("LEFT", 8, 0)
    button.label:SetPoint("RIGHT", -8, 0)
    button.label:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

local function ClassColour(classFile)
    local colour = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
    if colour then return colour.r, colour.g, colour.b end
    return 1, 1, 1
end

local function Plural(count, word)
    return ("%d %s%s"):format(count, word, count == 1 and "" or "s")
end

function ns.RefreshMailPanel()
    if not panel or not panel:IsShown() then return end
    local target, list = ns.MailTarget()
    if target then
        panel.target:SetText(target.record.fullName)
        panel.target:SetTextColor(ClassColour(target.record.classFile))
    else
        panel.target:SetText("Nobody to send to")
        panel.target:SetTextColor(0.6, 0.6, 0.6)
    end
    panel.prev:SetShown(#list > 1)
    panel.next:SetShown(#list > 1)

    -- Bank alt: short, as the name is already shown just above.
    panel.bank:SetShown(target ~= nil)
    if target and target.key == ns.BankAlt() then
        panel.bank.label:SetText("Your bank alt")
        panel.bank.label:SetTextColor(0.4, 0.9, 0.4)
        panel.bank.bg:SetColorTexture(0.10, 0.20, 0.10, 1)
    elseif target then
        panel.bank.label:SetText("Make this my bank alt")
        panel.bank.label:SetTextColor(0.9, 0.9, 0.9)
        panel.bank.bg:SetColorTexture(0.14, 0.11, 0.08, 1)
    end

    for _, kind in ipairs(ns.MAIL_KINDS) do
        local toggle = panel.toggles[kind.key]
        local on = ns.db.mailKinds[kind.key] and true or false
        toggle.box:SetColorTexture(on and 0.35 or 0.22, on and 0.8 or 0.22, on and 0.35 or 0.22, 1)
        toggle.label:SetTextColor(on and 1 or 0.55, on and 1 or 0.55, on and 1 or 0.55)
        toggle.state:SetText(on and "On" or "Off")
        toggle.state:SetTextColor(on and 0.4 or 0.5, on and 0.9 or 0.5, on and 0.4 or 0.5)
    end

    -- The fold line: what's on, in a few words, and Change or Done.
    local onCount, off = 0, {}
    for _, kind in ipairs(ns.MAIL_KINDS) do
        if ns.db.mailKinds[kind.key] then onCount = onCount + 1 else off[#off + 1] = kind.label end
    end
    local kinds
    if #off == 0 then
        kinds = "All " .. #ns.MAIL_KINDS .. " kinds"
    elseif onCount == 0 then
        kinds = "Nothing: all kinds off"
    elseif #off <= 2 then
        kinds = ("%d of %d (not %s)"):format(onCount, #ns.MAIL_KINDS, table.concat(off, ", "))
    else
        kinds = ("%d of %d kinds"):format(onCount, #ns.MAIL_KINDS)
    end
    panel.kinds.label:SetText(kinds)
    -- Two long names that don't fit on the line: just the count instead.
    local okWidth, width = pcall(panel.kinds.label.GetStringWidth, panel.kinds.label)
    if #off > 0 and onCount > 0 and okWidth and type(width) == "number" and width > INNER - 74 then
        panel.kinds.label:SetText(("%d of %d kinds"):format(onCount, #ns.MAIL_KINDS))
    end
    panel.kinds.state:SetText(ns.db.mailKindsFolded and "Change" or "Done")
    panel.allKinds.label:SetText(#off == 0 and "All off" or "All on")

    local materials, kept, _, _, forCrafts = ns.MaterialsToSend()
    local stacks = #materials
    local own = AttachedCount()
    local names = {}
    for name, count in pairs(kept) do names[#names + 1] = ("%s x%d"):format(name, count) end
    table.sort(names)
    local notes = {}
    if #names > 0 then notes[#notes + 1] = "Kept for quests: " .. table.concat(names, ", ") end
    local byProfession = {}
    for name, entry in pairs(forCrafts or {}) do
        byProfession[entry.profession] = byProfession[entry.profession] or {}
        table.insert(byProfession[entry.profession], ("%s x%d"):format(name, entry.count))
    end
    local professions = {}
    for profession in pairs(byProfession) do professions[#professions + 1] = profession end
    table.sort(professions)
    for _, profession in ipairs(professions) do
        table.sort(byProfession[profession])
        notes[#notes + 1] = ("Kept for your %s: %s"):format(profession, table.concat(byProfession[profession], ", "))
    end
    if target then
        panel.questNote:SetText(table.concat(notes, "\n"))
    else
        -- Nobody offered: say why, where the quest note goes.
        local ok, reason = ns.Try("MailNobodyReason", ns.MailNobodyReason)
        panel.questNote:SetText(ok and reason or "")
    end
    ns.FitMailNote()
    local mails = math.ceil(stacks / PER_MAIL)
    if sending then
        panel.summary:SetText("Sending...")
    elseif not target then
        panel.summary:SetText("Nobody to send to yet")
    elseif own > 0 and stacks > 0 then
        panel.summary:SetText("Your mail (" .. Plural(own, "item") .. "), then " .. Plural(stacks, "stack"))
    elseif own > 0 then
        panel.summary:SetText("Your mail with " .. Plural(own, "item") .. " on it")
    elseif stacks == 0 then
        panel.summary:SetText("Nothing to send in your bags.")
    else
        panel.summary:SetText(Plural(stacks, "stack") .. " in " .. Plural(mails, "mail"))
    end
    local ready = target ~= nil and (stacks > 0 or own > 0) and not sending
    panel.send:SetEnabled(ready)
    panel.send.label:SetText(sending and "Sending..." or "Send")
    panel.send.label:SetTextColor(ready and 1 or 0.5, ready and 0.95 or 0.5, ready and 0.85 or 0.5)
    panel.send.bg:SetColorTexture(ready and 0.45 or 0.14, ready and 0.30 or 0.11, ready and 0.12 or 0.08, 1)
end

-- Beside the mailbox: placed at its right edge on the screen, but not tied
-- to Blizzard's mail window (anchoring to it, or being part of it, made the
-- game block the mailbox's gamepad steps).
-- Blizzard puts the mail window in place a moment after the mailbox opens
-- (the first time, it is still elsewhere when MAIL_SHOW arrives), so the
-- panel follows its edge while shown instead of reading it once.
-- Once dragged somewhere, it opens there instead (ns.db.mailPanelPosition),
-- until Options puts the windows back.
local placedRight, placedTop
local function PlacePanel(force)
    if panel.dragging then return end
    if force then placedRight, placedTop = nil, nil end
    if ns.db.mailPanelPosition then
        if placedRight ~= "saved" then
            placedRight, placedTop = "saved", "saved"
            if not ns.RestorePosition(panel, "mailPanelPosition") then ns.db.mailPanelPosition = nil end
        end
        return
    end
    local right, top = MailFrame and MailFrame.GetRight and MailFrame:GetRight(), MailFrame and MailFrame.GetTop and MailFrame:GetTop()
    if type(right) ~= "number" or type(top) ~= "number" then
        if placedRight ~= false then
            panel:ClearAllPoints()
            panel:SetPoint("CENTER")
            placedRight, placedTop = false, false
        end
        return
    end
    if right == placedRight and top == placedTop then return end
    placedRight, placedTop = right, top
    -- In UIParent's units, then in the panel's own (it may be scaled to fit).
    local scale = (MailFrame:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1) / (panel:GetScale() or 1)
    -- Level with the mailbox's top, unless that would put its bottom off
    -- the screen: then just high enough to show all of it.
    local y = top * scale
    local okHeight, height = pcall(panel.GetHeight, panel)
    if okHeight and type(height) == "number" then y = math.max(y, height + 4 / (panel:GetScale() or 1)) end
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", right * scale + 6 / (panel:GetScale() or 1), y)
    panel.placedY = y
end
ns.PlaceMailPanel = PlacePanel

-- Forgets where the panel was dragged: it goes back beside the mailbox.
function ns.FollowMailbox()
    ns.db.mailPanelPosition = nil
    placedRight, placedTop = nil, nil
    if panel and panel:IsShown() then PlacePanel() end
end

local function CreatePanel()
    -- Its own window beside the mailbox, not a part of it: in gamepad mode
    -- Blizzard's mail navigation walks everything inside the mail window,
    -- and reaching an addon's buttons there got its next step blocked
    -- ("Interface action failed because of an AddOn", 2026-11-18).
    panel = CreateFrame("Frame", addonName .. "MailPanel", UIParent)
    panel:SetFrameStrata("HIGH")
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    -- Drag it by any empty part to move it; it opens there next time.
    panel:SetMovable(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function(self)
        self.dragging = true
        self:StartMoving()
    end)
    panel:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        self.dragging = false
        ns.SavePosition(self, "mailPanelPosition")
        placedRight, placedTop = "saved", "saved"
    end)
    panel:SetScript("OnHide", function(self)
        if self.dragging then
            self:StopMovingOrSizing()
            self.dragging = false
        end
    end)
    Fill(panel, 0.06, 0.06, 0.07, 0.96)
    Outline(panel, 0.5)
    -- Gone whenever the mailbox is, even if the closing event is missed.
    panel:SetScript("OnUpdate", function(self)
        if MailFrame and MailFrame.IsShown and not MailFrame:IsShown() then
            self:Hide()
            return
        end
        PlacePanel()
    end)

    local title = Label(panel, ns.Font("GameFontNormalLarge"))
    title:SetPoint("TOPLEFT", PAD, -PAD)
    title:SetText("Send materials")
    title:SetTextColor(1, 0.85, 0.6)

    -- Close (x), big enough to tap.
    local close = Button(panel, 28, 28, "x", function() panel:Hide() end)
    close:SetPoint("TOPRIGHT", -6, -6)

    -- Send to:  [<]  Name Surname  [>]
    local y = -42
    Heading("SEND TO", y)
    y = y - 18
    panel.prev = Button(panel, 30, 30, "<", function() ns.StepMailTarget(-1); ns.RefreshMailPanel() end)
    panel.prev:SetPoint("TOPLEFT", PAD, y)
    panel.next = Button(panel, 30, 30, ">", function() ns.StepMailTarget(1); ns.RefreshMailPanel() end)
    panel.next:SetPoint("TOPRIGHT", -PAD, y)
    panel.target = Label(panel, ns.Font("GameFontHighlight"), "CENTER")
    panel.target:SetPoint("TOPLEFT", PAD + 34, y - 8)
    panel.target:SetPoint("TOPRIGHT", -PAD - 34, y - 8)
    y = y - 36

    -- Bank alt: marks (or unmarks) the character shown above.
    panel.bank = Button(panel, INNER, 26, "", function()
        local target = ns.MailTarget()
        if target then ns.ToggleBankAlt(target.key) end
        ns.RefreshMailPanel()
    end)
    panel.bank.label:SetFontObject(ns.Font("GameFontHighlightSmall"))
    panel.bank:SetPoint("TOPLEFT", PAD, y)
    y = y - 40

    -- What to send: one on/off row per kind, a coloured box showing which.
    Heading("WHAT TO SEND", y)
    -- All on / All off, on the heading's line: every kind at once.
    panel.allKinds = Button(panel, 72, 22, "", function()
        local allOn = true
        for _, kind in ipairs(ns.MAIL_KINDS) do
            if not ns.db.mailKinds[kind.key] then allOn = false end
        end
        for _, kind in ipairs(ns.MAIL_KINDS) do ns.db.mailKinds[kind.key] = not allOn end
        ns.RefreshMailPanel()
    end)
    panel.allKinds.label:SetFontObject(ns.Font("GameFontHighlightSmall"))
    panel.allKinds:SetPoint("TOPRIGHT", -PAD, y + 5)
    y = y - 18
    -- One line saying what's on; tap it to show the rows (Change) or fold
    -- them away again (Done).
    panel.kinds = Button(panel, INNER, 28, "", function()
        ns.db.mailKindsFolded = not ns.db.mailKindsFolded
        ns.RefreshMailPanel()
    end)
    panel.kinds:SetPoint("TOPLEFT", PAD, y)
    panel.kinds.label:ClearAllPoints()
    panel.kinds.label:SetPoint("LEFT", 10, 0)
    panel.kinds.label:SetPoint("RIGHT", -64, 0)
    panel.kinds.label:SetJustifyH("LEFT")
    panel.kinds.state = Label(panel.kinds, ns.Font("GameFontNormalSmall"), "RIGHT")
    panel.kinds.state:SetPoint("RIGHT", -10, 0)
    y = y - 32
    panel.kindsTop = y
    panel.toggles, panel.toggleList = {}, {}
    for _, kind in ipairs(ns.MAIL_KINDS) do
        local toggle = Button(panel, INNER, 28, "", function()
            ns.db.mailKinds[kind.key] = not ns.db.mailKinds[kind.key]
            ns.RefreshMailPanel()
        end)
        toggle.box = toggle:CreateTexture(nil, "ARTWORK")
        toggle.box:SetSize(12, 12)
        toggle.box:SetPoint("LEFT", 10, 0)
        toggle.label:ClearAllPoints()
        toggle.label:SetPoint("LEFT", 30, 0)
        toggle.label:SetPoint("RIGHT", -44, 0)
        toggle.label:SetJustifyH("LEFT")
        toggle.label:SetText(kind.label)
        toggle.state = Label(toggle, ns.Font("GameFontHighlightSmall"), "RIGHT")
        toggle.state:SetPoint("RIGHT", -10, 0)
        panel.toggles[kind.key] = toggle
        panel.toggleList[#panel.toggleList + 1] = toggle
    end

    -- What will go, then Send (placed by ns.FitMailNote).
    panel.summary = Label(panel, ns.Font("GameFontHighlightSmall"), "CENTER")
    -- Materials a quest in your log asks for stay in your bags; this says which.
    panel.questNote = Label(panel, ns.Font("GameFontDisableSmall"), "CENTER")
    panel.questNote:SetWordWrap(true)
    panel.send = Button(panel, INNER, 34, "Send", function()
        if not sending then ns.SendNextMail() end
        ns.RefreshMailPanel()
    end)
    panel.send.label:SetFontObject(ns.Font("GameFontNormalLarge"))
    if ns.DPad then ns.DPad.Go(panel.send) end
    ns.FitMailNote()
    ns.mailPanel = panel
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self, event)
    if not ns.db then return end
    if event == "PLAYER_LOGIN" then
        for _, name in ipairs({ "MAIL_SHOW", "MAIL_CLOSED", "MAIL_SEND_SUCCESS", "MAIL_FAILED", "BAG_UPDATE_DELAYED",
                "MAIL_SEND_INFO_UPDATE" }) do
            pcall(self.RegisterEvent, self, name)
        end
        return
    end
    if event == "MAIL_SHOW" then
        Settings()
        if not panel then CreatePanel() end
        panel:Show()
        ns.FitWindow(panel)
        placedRight = nil
        PlacePanel()
        -- No hook on Blizzard's Send Mail page: an addon's code running
        -- inside Blizzard's mail code marks it as touched, and in gamepad
        -- mode its next steps were blocked (2026-11-18). The name is filled
        -- in here, from the game's event, and after each mail.
        ns.Try("FillBankAltName", ns.FillBankAltName)
    elseif event == "MAIL_CLOSED" then
        if sending then Finish("The mailbox was closed, so sending stopped.") end
        if panel then panel:Hide() end
        return
    elseif event == "MAIL_SEND_SUCCESS" and not sending then
        -- The game empties the "To" box after a mail: the bank alt again.
        if C_Timer and C_Timer.After then
            C_Timer.After(0.2, function() ns.Try("FillBankAltName", ns.FillBankAltName) end)
        else
            ns.Try("FillBankAltName", ns.FillBankAltName)
        end
    elseif event == "MAIL_SEND_SUCCESS" and sending then
        sending.mails = sending.mails + 1
        sending.stacks = sending.stacks + (sending.pending or 0)
        sending.pending = nil
        -- The next one, once the bags have caught up.
        if C_Timer and C_Timer.After then
            C_Timer.After(0.5, function() if sending then ns.SendNextMail() end end)
        else
            ns.SendNextMail()
        end
    elseif event == "MAIL_FAILED" and sending then
        ns.Print("A mail did not go, so sending stopped.")
        if ClearSendMail then pcall(ClearSendMail) end
        Finish()
        return
    end
    ns.Try("RefreshMailPanel", ns.RefreshMailPanel)
end)
