local addonName, ns = ...

-- The craft plan, as a card on screen: so that switching characters to
-- gather a recipe's materials, you don't forget what goes to the crafter.
--
-- On a character holding something the crafter still needs (same realm and
-- faction): what to send from here, what others hold, and what nobody has
-- yet (with a button to put that on AuctionMate's shopping list). At any
-- mailbox, MailMate's Quick send or our Send materials sends it.
-- On the crafter: what's still on its way and from whom, or "You have
-- everything" with Clear plan.
-- Shows a few seconds after logging in when there's something to do, and
-- with /alts plan.

local WIDTH, PAD = 330, 12
local TEXT_R, TEXT_G, TEXT_B = 0.88, 0.86, 0.80
local ACCENT_R, ACCENT_G, ACCENT_B = 0.85, 0.63, 0.40

local card

local function Names(map, limit)
    local parts = {}
    for id, n in pairs(map) do parts[#parts + 1] = { name = ns.ItemName(id) or ("item " .. id), n = n } end
    table.sort(parts, function(a, b) return a.name < b.name end)
    local out = {}
    for i, part in ipairs(parts) do
        if limit and i > limit then out[#out + 1] = ("and %d more"):format(#parts - limit) break end
        out[#out + 1] = ("%s %d"):format(part.name, part.n)
    end
    return table.concat(out, ", ")
end

-- What the plan means for the character being played, or nil when there's
-- no plan. { crafter, making = "Spiced Wolf Meat x5, ...", me = bool,
--   send = { [id] = n } from here, onTheWay = { name -> { [id] = n } },
--   missing = { [id] = n } nobody has, done = bool }
function ns.PlanView()
    local needs, to = ns.PlanNeeds()
    if not needs then return nil end
    local crafter = ns.db.chars[to]
    local me = ns.CurrentKey()
    local mine = me and ns.db.chars[me]
    local view = { crafter = crafter, crafterKey = to, me = me == to, send = {}, onTheWay = {}, missing = {}, inMail = {}, inBank = {}, done = true }
    local making = {}
    for _, item in ipairs(ns.db.plan.items) do making[#making + 1] = ("%s x%d"):format(item.name, item.count) end
    view.making = table.concat(making, ", ")
    for id, total in pairs(needs) do
        local short = total - ns.PlanHolds(crafter, id)
        -- Theirs, but not in their bags yet: still in the mail or the bank.
        if view.me and crafter then
            local away = total - (crafter.bagItems and crafter.bagItems[id] or 0)
            local mail = math.min(math.max(0, away), crafter.mailItems and crafter.mailItems[id] or 0)
            local bank = math.min(math.max(0, away - mail), crafter.bankItems and crafter.bankItems[id] or 0)
            if mail > 0 then view.inMail[id] = mail end
            if bank > 0 then view.inBank[id] = bank end
        end
        if short > 0 then
            view.done = false
            -- From here first, then from the others on this side.
            if not view.me and mine and ns.PlanCanSupply(to, crafter, me, mine) then
                local give = math.min(short, ns.PlanHolds(mine, id))
                if give > 0 then view.send[id], short = give, short - give end
            end
            for key, record in pairs(ns.db.chars) do
                if short <= 0 then break end
                if key ~= to and key ~= me and ns.PlanCanSupply(to, crafter, key, record) then
                    local give = math.min(short, ns.PlanHolds(record, id))
                    if give > 0 then
                        local name = ns.DisplayName(record)
                        view.onTheWay[name] = view.onTheWay[name] or {}
                        view.onTheWay[name][id] = give
                        short = short - give
                    end
                end
            end
            if short > 0 then view.missing[id] = short end
        end
    end
    return view
end

-- Whether the card has something for this character to do.
local function WorthShowing(view)
    if not view then return false end
    if view.me then return true end
    return next(view.send) ~= nil
end

local function Line(font, r, g, b)
    local label = card:CreateFontString(nil, "OVERLAY", ns.Font(font))
    label:SetJustifyH("LEFT")
    label:SetWordWrap(true)
    label:SetWidth(WIDTH - PAD * 2)
    if r then label:SetTextColor(r, g, b) end
    return label
end

local function Measure(label)
    label:SetHeight(1000)
    local ok, height = pcall(label.GetStringHeight, label)
    height = ok and tonumber(height) or 12
    height = math.max(12, math.ceil(height))
    label:SetHeight(height)
    return height
end

local function Button(text, width, onClick)
    local button = CreateFrame("Button", nil, card)
    button:SetSize(width, 24)
    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.20, 0.15, 0.09, 1)
    local hover = button:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.10)
    button.label = button:CreateFontString(nil, "OVERLAY", ns.Font("GameFontHighlightSmall"))
    button.label:SetPoint("CENTER")
    button.label:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

local function Create()
    card = CreateFrame("Frame", addonName .. "PlanCard", UIParent)
    card:SetWidth(WIDTH)
    card:SetPoint("LEFT", UIParent, "LEFT", 24, 80)
    card:SetFrameStrata("MEDIUM")
    card:SetClampedToScreen(true)
    card:HookScript("OnHide", function() card.forced = nil end)
    card:EnableMouse(true)
    card:SetMovable(true)
    card:RegisterForDrag("LeftButton")
    card:SetScript("OnDragStart", function(self) self:StartMoving() end)
    card:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    local bg = card:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.06, 0.06, 0.07, 0.95)
    for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true },
            { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local edge = card:CreateTexture(nil, "BORDER")
        edge:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 0.6)
        edge:SetPoint(side[1])
        edge:SetPoint(side[2])
        if side[3] then edge:SetHeight(1) else edge:SetWidth(1) end
    end
    card.title = card:CreateFontString(nil, "OVERLAY", ns.Font("GameFontNormal"))
    card.title:SetPoint("TOPLEFT", PAD, -PAD)
    card.title:SetPoint("RIGHT", -36, 0)
    card.title:SetJustifyH("LEFT")
    card.title:SetWordWrap(false)
    card.title:SetTextColor(1, 0.85, 0.6)
    card.close = Button("x", 24, function() card:Hide() end)
    card.close:SetPoint("TOPRIGHT", -6, -6)
    card.making = Line("GameFontHighlightSmall", ACCENT_R, ACCENT_G, ACCENT_B)
    card.send = Line("GameFontHighlight", 0.45, 0.9, 0.45)
    card.others = Line("GameFontHighlightSmall", TEXT_R, TEXT_G, TEXT_B)
    card.missing = Line("GameFontHighlightSmall", 1, 0.7, 0.25)
    card.hint = Line("GameFontHighlightSmall", TEXT_R, TEXT_G, TEXT_B)
    card.shop = Button("Add what's missing to a shopping list", WIDTH - PAD * 2, function()
        local view = ns.PlanView()
        if not (view and next(view.missing) and type(AuctionMate_AddShopping) == "function") then return end
        local items = {}
        for id, n in pairs(view.missing) do items[#items + 1] = { id = id, name = ns.ItemName(id) or ("item " .. id), n = n } end
        AuctionMate_AddShopping(items, "Craft plan")
    end)
    card.clear = Button("Clear plan", 110, function()
        ns.PlanClear()
        card:Hide()
        ns.Print("The craft plan is cleared.")
    end)
    card:Hide()
end

-- Fills and places everything; returns whether it's shown.
function ns.ShowPlanCard(force)
    local view = ns.PlanView()
    if not view or (not force and not WorthShowing(view)) then
        if card then card:Hide() end
        if force then ns.Print("No craft plan. Plan a craft from the profession window (AuctionMate's panel) or /alts prof.") end
        return false
    end
    if not card then Create() end
    local crafterName = view.crafter and ns.DisplayName(view.crafter) or "?"
    card.title:SetText(view.me and "Your craft plan" or ("Craft plan for " .. crafterName))
    card.making:SetText("Making: " .. view.making)
    local y = -34
    local function Put(label, text)
        if text and text ~= "" then
            label:SetText(text)
            label:ClearAllPoints()
            label:SetPoint("TOPLEFT", PAD, y)
            label:Show()
            y = y - Measure(label) - 6
        else
            label:Hide()
        end
    end
    Put(card.making, card.making:GetText())
    if view.me then
        local fetch = {}
        if next(view.inMail) then fetch[#fetch + 1] = "Take from your mail: " .. Names(view.inMail) end
        if next(view.inBank) then fetch[#fetch + 1] = "In your bank: " .. Names(view.inBank) end
        Put(card.send, #fetch > 0 and table.concat(fetch, "\n") or view.done and "You have everything: craft away." or nil)
    else
        Put(card.send, next(view.send) and ("Send from you: " .. Names(view.send)) or nil)
    end
    local others = {}
    for name, items in pairs(view.onTheWay) do others[#others + 1] = name .. ": " .. Names(items, 3) end
    table.sort(others)
    Put(card.others, #others > 0 and ((view.me and "Waiting for: " or "Others hold: ") .. table.concat(others, "; ")) or nil)
    Put(card.missing, next(view.missing) and ("Nobody has yet (buy or gather): " .. Names(view.missing)) or nil)
    Put(card.hint, (not view.me and next(view.send)) and ("To send these: " .. ns.PlanSendWords() .. ".") or nil)
    card.shop:ClearAllPoints()
    if next(view.missing) and type(AuctionMate_AddShopping) == "function" then
        card.shop:SetPoint("TOPLEFT", PAD, y)
        card.shop:Show()
        y = y - 30
    else
        card.shop:Hide()
    end
    card.clear:ClearAllPoints()
    if view.me then
        card.clear:SetPoint("TOPLEFT", PAD, y)
        card.clear:Show()
        y = y - 30
    else
        card.clear:Hide()
    end
    card:SetHeight(-y + PAD - 4)
    card:Show()
    ns.FitWindow(card)
    -- Opened by the player (/alts plan): the game's controller cursor goes
    -- in from now on (its buttons, B closes). Not on its own at login, where
    -- it would take the D-pad from someone just starting to play.
    if force then ns.PadCursor(card) end
    card.forced = force or card.forced
    return true
end

function ns.PlanCard() return card end

-- While it's up it follows what you send, collect and carry; once there is
-- nothing left to do here it goes (unless you opened it yourself).
function ns.UpdatePlanCard()
    if not (card and card:IsShown()) then return end
    local view = ns.PlanView()
    if view and card.forced and not WorthShowing(view) then
        card.send:SetText("Nothing left to send from here.")
        card.send:Show()
        card.hint:Hide()
        return
    end
    ns.ShowPlanCard()
end
local waiting
local follow = CreateFrame("Frame")
for _, event in ipairs({ "MAIL_SEND_SUCCESS", "MAIL_INBOX_UPDATE", "BAG_UPDATE_DELAYED" }) do pcall(follow.RegisterEvent, follow, event) end
follow:SetScript("OnEvent", function()
    if waiting or not (card and card:IsShown()) then return end
    waiting = true
    C_Timer.After(0.8, function() waiting = nil; ns.Try("UpdatePlanCard", ns.UpdatePlanCard) end)
end)

-- For other addons (AuctionMate's crafting panel): plan this craft with the
-- character being played as the crafter. recipe = { name, reagents = {
-- { id, n } } }. Returns the new count of that recipe in the plan.
function AltGlance_PlanAdd(profession, recipe, count)
    local ok, result = pcall(function()
        local me = ns.CurrentKey()
        if not (me and ns.db.chars[me] and recipe and recipe.name) then return nil end
        ns.PlanAdd(me, profession or "", recipe, count or 1)
        for _, item in ipairs(ns.db.plan.items) do
            if item.name == recipe.name then
                item.reagents = item.reagents or recipe.reagents
                return item.count
            end
        end
    end)
    if ok then return result end
end

-- A few seconds after logging in: the card, if there's something to do here.
local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
    C_Timer.After(6, function()
        if ns.db and ns.db.planCard ~= false then ns.Try("ShowPlanCard", ns.ShowPlanCard) end
    end)
end)
