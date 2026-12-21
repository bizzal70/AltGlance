local addonName, ns = ...

-- "On my alts": what each character carries in their bags and keeps in
-- their bank, shown in item tooltips and searchable with /alts find.
--
-- Bags are read whenever they change. The bank can only be read while it
-- is open, so a character's bank is known from the last time they opened
-- it. Counts are saved in each character's record:
--   record.bagItems  = { [itemID] = count }
--   record.bankItems = { [itemID] = count }, record.bankSeen = time()
-- and, account-wide, the item's link (for its name and a clickable link):
--   AltGlanceDB.itemLinks = { [itemID] = link }

local Usable = ns.Usable

-- The backpack and the four bag slots, plus a reagent bag if the client
-- has one.
local function CarriedBags()
    local bags = { 0, 1, 2, 3, 4 }
    local index = Enum and Enum.BagIndex
    if index and type(index.ReagentBag) == "number" then
        bags[#bags + 1] = index.ReagentBag
    end
    return bags
end

-- The bank's containers. Taken from the client's own list where it has
-- one (Retail has changed them more than once: bank bags, then bank tabs),
-- otherwise the original game's numbers.
local function BankBags()
    local ids, seen = {}, {}
    local function Add(id)
        if type(id) == "number" and not seen[id] then
            seen[id] = true
            ids[#ids + 1] = id
        end
    end
    local index = Enum and Enum.BagIndex
    if type(index) == "table" then
        for name, id in pairs(index) do
            if type(name) == "string" and (name == "Bank" or name:lower() == "reagentbank"
                or name:match("^BankBag") or name:match("^CharacterBankTab")) then
                Add(id)
            end
        end
    end
    if #ids == 0 then
        Add(BANK_CONTAINER or -1)
        for bag = 5, 11 do Add(bag) end
    end
    table.sort(ids)
    return ids
end
ns.BankBags = BankBags

-- Counts every item in the given containers. Returns nil when the game
-- withholds something or shows no space at all (bags not loaded yet, or
-- already cleared while logging out), so a half-read never replaces what
-- was known.
local function Count(bags)
    local counts, slotsSeen = {}, 0
    for _, bag in ipairs(bags) do
        local ok, slots = pcall(C_Container.GetContainerNumSlots, bag)
        if ok and Usable(slots) and slots > 0 then
            slotsSeen = slotsSeen + slots
            for slot = 1, slots do
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if info then
                    local id, stack = info.itemID, info.stackCount
                    if not Usable(id) or not Usable(stack) then return end
                    counts[id] = (counts[id] or 0) + stack
                    local link = info.hyperlink
                    if Usable(link) and type(link) == "string" then
                        ns.db.itemLinks[id] = link
                    end
                end
            end
        elseif ok and slots ~= nil and not Usable(slots) then
            return
        end
    end
    if slotsSeen == 0 then return end
    return counts
end

local bankOpen = false

-- Item links are remembered for every item seen in the bags, so names can
-- be shown for characters not being played. Kept only for items a
-- character still holds, or that a recorded recipe makes or uses; the rest
-- are dropped once per session, so the saved data does not keep growing.
function ns.TrimItemLinks()
    local keep = {}
    for _, record in pairs(ns.db.chars) do
        for id in pairs(record.bagItems or {}) do keep[id] = true end
        for id in pairs(record.bankItems or {}) do keep[id] = true end
        for id in pairs(record.mailItems or {}) do keep[id] = true end
    end
    for _, book in pairs(ns.db.recipes or {}) do
        for _, profession in pairs(book) do
            for _, recipe in ipairs(profession.list or {}) do
                if recipe.out then keep[recipe.out] = true end
                for _, reagent in ipairs(recipe.reagents or {}) do keep[reagent.id] = true end
            end
        end
    end
    local dropped = 0
    for id in pairs(ns.db.itemLinks) do
        if not keep[id] then
            ns.db.itemLinks[id] = nil
            dropped = dropped + 1
        end
    end
    return dropped
end

-- Reads the bags of the character being played, and the bank too while it
-- is open.
function ns.ReadItems()
    local key = ns.CurrentKey()
    local record = key and ns.db.chars[key]
    if not record then return end
    local bags = Count(CarriedBags())
    if bags then record.bagItems = bags end
    if bankOpen then
        local bank = Count(BankBags())
        if bank then
            record.bankItems = bank
            record.bankSeen = time()
        end
    end
end

---------------------------------------------------------------------------
-- Who holds what
---------------------------------------------------------------------------

-- Every character holding the item, most first: { record, bags, bank,
-- mail (sent to them and not collected yet), total }.
function ns.ItemHolders(itemID)
    local holders = {}
    for key, record in pairs(ns.db.chars) do
        local bags = record.bagItems and record.bagItems[itemID] or 0
        local bank = record.bankItems and record.bankItems[itemID] or 0
        local mail = record.mailItems and record.mailItems[itemID] or 0
        if bags + bank + mail > 0 then
            holders[#holders + 1] = { key = key, record = record, bags = bags, bank = bank, mail = mail, total = bags + bank + mail }
        end
    end
    table.sort(holders, function(a, b)
        if a.total ~= b.total then return a.total > b.total end
        return ns.DisplayName(a.record) < ns.DisplayName(b.record)
    end)
    return holders
end

-- For other addons (AuctionMate's crafting panel): who holds an item among
-- the characters on the played character's side (same realm and faction:
-- nothing crosses them in Forever). { { key, name, classFile, bags, bank,
-- mail, total, me } }, most first; nil when AltGlance can't say.
function AltGlance_Holders(itemID)
    local ok, list = pcall(function()
        local me = ns.CurrentKey()
        local out = {}
        for _, holder in ipairs(ns.ItemHolders(itemID)) do
            if ns.OnMySide(holder.key, holder.record) then
                out[#out + 1] = {
                    key = holder.key, name = ns.DisplayName(holder.record), classFile = holder.record.classFile,
                    bags = holder.bags, bank = holder.bank, mail = holder.mail, total = holder.total, me = holder.key == me,
                }
            end
        end
        return out
    end)
    if ok then return list end
end

-- "12 (bags 8, bank 4)", "4 (bank)", "8"
-- How old a character's bank count is, once it is more than a day old: the
-- bank is only read while it is open, so it is as of their last visit.
local function BankAge(holder)
    local seen = holder.record and holder.record.bankSeen
    if ns.db.bankAge == false or type(seen) ~= "number" or time() - seen < 86400 then return "" end
    return ", " .. ns.Ago(seen)
end

function ns.HolderText(holder)
    local mail = holder.mail or 0
    if mail > 0 then
        -- Where each part is, with the mail always named.
        local parts = {}
        if holder.bags > 0 then parts[#parts + 1] = "bags " .. holder.bags end
        if holder.bank > 0 then parts[#parts + 1] = "bank " .. holder.bank .. BankAge(holder) end
        parts[#parts + 1] = (#parts > 0 and ("in the mail " .. mail) or "in the mail")
        return ("%d (%s)"):format(holder.total, table.concat(parts, ", "))
    end
    if holder.bank > 0 and holder.bags > 0 then
        return ("%d (bags %d, bank %d%s)"):format(holder.total, holder.bags, holder.bank, BankAge(holder))
    elseif holder.bank > 0 then
        return ("%d (bank%s)"):format(holder.total, BankAge(holder))
    end
    return tostring(holder.total)
end

local function ClassColour(classFile)
    local colour = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
    if colour then return colour.r, colour.g, colour.b end
    return 1, 1, 1
end

local function NameWithCrest(record)
    local faction = ns.FACTIONS and ns.FACTIONS[record.faction or ""]
    local name = ns.DisplayName(record)
    if faction then
        return ("|T%s:0|t %s"):format(faction.icon, name)
    end
    return name
end

-- The holders on this realm and faction, and how many more of it your
-- characters elsewhere hold (they can't be mailed it from here).
function ns.HoldersHere(holders)
    local here, elsewhere = {}, 0
    for _, holder in ipairs(holders) do
        if ns.OnMySide(holder.key or holder.record.key, holder.record) then
            here[#here + 1] = holder
        else
            elsewhere = elsewhere + holder.total
        end
    end
    return here, elsewhere
end

-- Whether who holds it is worth a line: not for grey junk, nor for white
-- and green gear, which drops all the time. Materials always are, and so is
-- anything the game hasn't loaded yet.
function ns.WorthHolderLines(itemID)
    if not (C_Item and C_Item.GetItemInfo) then return true end
    local ok, name, _, quality, _, _, _, _, _, _, _, _, classID = pcall(C_Item.GetItemInfo, itemID)
    if not ok or not Usable(name) or not name or not Usable(quality) or type(quality) ~= "number" then return true end
    if quality == 0 then return false end
    return not ((classID == 2 or classID == 4) and quality < 3)
end

-- The lines added under an item's tooltip.
function ns.AddItemLines(tooltip, itemID)
    if not ns.db or not ns.db.itemTooltip then return end
    if not Usable(itemID) or type(itemID) ~= "number" then return end
    if not ns.WorthHolderLines(itemID) then return end
    local holders, elsewhere = ns.HoldersHere(ns.ItemHolders(itemID))
    if #holders == 0 and elsewhere == 0 then return end
    if #holders == 0 then
        tooltip:AddLine(("Your characters on other realms or the other faction have %d."):format(elsewhere), 0.6, 0.6, 0.6)
        tooltip:Show()
        return
    end
    tooltip:AddLine("On your characters here:", 0.85, 0.63, 0.40)
    local total = 0
    for _, holder in ipairs(holders) do
        local r, g, b = ClassColour(holder.record.classFile)
        tooltip:AddDoubleLine(NameWithCrest(holder.record), ns.HolderText(holder), r, g, b, 1, 1, 1)
        total = total + holder.total
    end
    if #holders > 1 then
        tooltip:AddDoubleLine("Total", tostring(total), 0.85, 0.63, 0.40, 1, 1, 1)
    end
    if elsewhere > 0 then
        tooltip:AddLine(("+%d on your other realms or the other faction"):format(elsewhere), 0.6, 0.6, 0.6)
    end
    tooltip:Show()
end

---------------------------------------------------------------------------
-- What a material is for: the recipes your characters know that use it
---------------------------------------------------------------------------

local USES_SHOWN, USES_GROUPS, USES_NAMES = 4, 4, 3
local usesIndex               -- [itemID] = { { key, profession, name, out } }
local usesFor, usesAt = {}, {} -- the groups last worked out, for a few seconds
local lastMaterial            -- the last material pointed at, for /alts uses

-- Recipes changed, or a character went: look through them again.
function ns.ResetUses()
    usesIndex, usesFor, usesAt = nil, {}, {}
end

local function UsesIndex()
    if usesIndex then return usesIndex end
    usesIndex = {}
    for key, book in pairs(ns.db.recipes or {}) do
        for profession, entry in pairs(ns.db.chars[key] and type(book) == "table" and book or {}) do
            for _, recipe in ipairs(type(entry) == "table" and entry.list or {}) do
                local counted = {}
                for _, reagent in ipairs(recipe.reagents or {}) do
                    if reagent.id and recipe.name and not counted[reagent.id] then
                        counted[reagent.id] = true
                        usesIndex[reagent.id] = usesIndex[reagent.id] or {}
                        table.insert(usesIndex[reagent.id], { key = key, profession = profession, name = recipe.name, out = recipe.out })
                    end
                end
            end
        end
    end
    return usesIndex
end

-- The item level of what a recipe makes: the better things come first.
local function MadeLevel(id)
    if not (id and C_Item and C_Item.GetItemInfo) then return 0 end
    local ok, _, _, _, level = pcall(C_Item.GetItemInfo, id)
    return ok and Usable(level) and type(level) == "number" and level or 0
end

-- The recipes using an item, on this realm and faction, together where the
-- same characters know them: { { profession, keys = { key }, recipes =
-- { name, best first } } }, most recipes first.
function ns.ItemUses(itemID)
    local now = GetTime and GetTime() or 0
    if usesFor[itemID] and now - usesAt[itemID] < 10 then return usesFor[itemID] end
    local byRecipe, order = {}, {}
    for _, use in ipairs(UsesIndex()[itemID] or {}) do
        if ns.db.chars[use.key] and ns.OnMySide(use.key, ns.db.chars[use.key]) then
            local id = use.profession .. "|" .. use.name
            local recipe = byRecipe[id]
            if not recipe then
                recipe = { profession = use.profession, name = use.name, level = MadeLevel(use.out), keys = {} }
                byRecipe[id] = recipe
                order[#order + 1] = recipe
            end
            recipe.keys[#recipe.keys + 1] = use.key
        end
    end
    local me = ns.CurrentKey()
    local groups, list = {}, {}
    for _, recipe in ipairs(order) do
        table.sort(recipe.keys, function(a, b)
            if (a == me) ~= (b == me) then return a == me end
            return ns.DisplayName(ns.db.chars[a]) < ns.DisplayName(ns.db.chars[b])
        end)
        local id = recipe.profession .. "|" .. table.concat(recipe.keys, "|")
        if not groups[id] then
            groups[id] = { profession = recipe.profession, keys = recipe.keys, recipes = {} }
            list[#list + 1] = groups[id]
        end
        table.insert(groups[id].recipes, recipe)
    end
    for _, group in ipairs(list) do
        table.sort(group.recipes, function(a, b)
            if a.level ~= b.level then return a.level > b.level end
            return a.name < b.name
        end)
        for index, recipe in ipairs(group.recipes) do group.recipes[index] = recipe.name end
    end
    table.sort(list, function(a, b)
        if #a.recipes ~= #b.recipes then return #a.recipes > #b.recipes end
        if a.profession ~= b.profession then return a.profession < b.profession end
        return table.concat(a.keys) < table.concat(b.keys)
    end)
    usesFor[itemID], usesAt[itemID] = list, now
    return list
end

-- "You, Bizshann, Bizzaal", in their class colours; "7 characters" when
-- there are many. First names, unless two of them share one.
local function WhoKnows(keys, all)
    if not all and #keys > USES_NAMES then
        return keys[1] == ns.CurrentKey() and ("You and %d others"):format(#keys - 1) or ("%d characters"):format(#keys)
    end
    local first, names = {}, {}
    for _, key in ipairs(keys) do
        local name = ns.db.chars[key].name or ""
        first[name] = (first[name] or 0) + 1
    end
    for index, key in ipairs(keys) do
        local record = ns.db.chars[key]
        local r, g, b = ClassColour(record.classFile)
        local name = key == ns.CurrentKey() and "You"
            or record.name and first[record.name] == 1 and record.name or ns.DisplayName(record)
        names[index] = ("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, b * 255, name)
    end
    return table.concat(names, ", ")
end

function ns.AddUseLines(tooltip, itemID)
    if not ns.db or ns.db.recipeTooltip == false then return end
    if not Usable(itemID) or type(itemID) ~= "number" then return end
    local groups = ns.ItemUses(itemID)
    if #groups == 0 then return end
    lastMaterial = itemID
    local all = IsShiftKeyDown and IsShiftKeyDown() and true or false
    local hidden = 0
    tooltip:AddLine("Your recipes that use this:", 0.85, 0.63, 0.40)
    for index, group in ipairs(groups) do
        if all or index <= USES_GROUPS then
            tooltip:AddDoubleLine(group.profession, WhoKnows(group.keys), 1, 1, 1, 1, 1, 1)
            local shown = all and #group.recipes or math.min(USES_SHOWN, #group.recipes)
            hidden = hidden + #group.recipes - shown
            tooltip:AddLine("  " .. table.concat(group.recipes, ", ", 1, shown), 0.75, 0.75, 0.75, true)
        else
            hidden = hidden + #group.recipes
        end
    end
    if hidden > 0 then
        tooltip:AddLine(("+%d more: hold Shift, or type /alts uses"):format(hidden), 0.6, 0.6, 0.6)
    end
    tooltip:Show()
end

-- /alts uses: all of them in chat, for the material named, or the last one
-- pointed at.
function ns.PrintUses(text)
    text = (text or ""):lower()
    local id = text == "" and lastMaterial or nil
    if text ~= "" then
        -- The whole name first, else the first name (by A to Z) with it in.
        local best
        for item in pairs(UsesIndex()) do
            local name = #ns.ItemUses(item) > 0 and ns.ItemName(item)
            if name and name:lower() == text then id, best = item, nil; break end
            if name and name:lower():find(text, 1, true) and (not best or name < best) then id, best = item, name end
        end
    end
    if not id then
        ns.Print(text == "" and "Point at a crafting material first, or type part of its name: /alts uses linen"
            or ("No recipe your characters here know uses anything called \"%s\". A character's recipes are known once they have opened that profession with AltGlance on."):format(text))
        return
    end
    ns.Print(("Recipes that use %s:"):format(ns.db.itemLinks[id] or ns.ItemName(id) or "it"))
    for _, group in ipairs(ns.ItemUses(id)) do
        print(("  %s (%s): %s"):format(group.profession, WhoKnows(group.keys, true), table.concat(group.recipes, ", ")))
    end
end

-- Only the main tooltip and the one a clicked link opens; not the
-- comparison tooltips beside them.
local function Wanted(tooltip)
    return tooltip == GameTooltip or (ItemRefTooltip and tooltip == ItemRefTooltip)
end

local function HookTooltips()
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
        and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            if Wanted(tooltip) and data then
                ns.Try("AddItemLines", ns.AddItemLines, tooltip, data.id)
                ns.Try("AddUseLines", ns.AddUseLines, tooltip, data.id)
            end
        end)
        return
    end
    -- Older tooltip style, in case this client has it.
    for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
        if tooltip and tooltip.HookScript then
            pcall(tooltip.HookScript, tooltip, "OnTooltipSetItem", function(self)
                local _, link = self:GetItem()
                local id = Usable(link) and type(link) == "string" and tonumber(link:match("item:(%d+)"))
                if id then
                    ns.Try("AddItemLines", ns.AddItemLines, self, id)
                    ns.Try("AddUseLines", ns.AddUseLines, self, id)
                end
            end)
        end
    end
end

---------------------------------------------------------------------------
-- /alts find
---------------------------------------------------------------------------

local MAX_FOUND = 8

local function ItemName(link)
    return link and link:match("%[(.-)%]")
end

-- Items whose name contains the text, ignoring case, with who holds them.
function ns.FindItems(text)
    text = text:lower()
    local found = {}
    for id, link in pairs(ns.db.itemLinks) do
        local name = ItemName(link)
        if name and name:lower():find(text, 1, true) then
            local holders = ns.ItemHolders(id)
            if #holders > 0 then
                found[#found + 1] = { id = id, name = name, link = link, holders = holders }
            end
        end
    end
    table.sort(found, function(a, b) return a.name < b.name end)
    return found
end

function ns.PrintFind(text)
    if text == "" then
        ns.Print("Type part of an item's name, for example: /alts find linen")
        return
    end
    local found = ns.FindItems(text)
    if #found == 0 then
        ns.Print(("None of your characters has anything called \"%s\". A character's bank is known once they have opened it with AltGlance on."):format(text))
        return
    end
    for index, item in ipairs(found) do
        if index > MAX_FOUND then
            ns.Print(("...and %d more. Type more of the name to narrow it down."):format(#found - MAX_FOUND))
            break
        end
        local here, elsewhere = ns.HoldersHere(item.holders)
        local parts = {}
        for _, holder in ipairs(here) do
            parts[#parts + 1] = ns.DisplayName(holder.record) .. " " .. ns.HolderText(holder)
        end
        if elsewhere > 0 then
            parts[#parts + 1] = (#here > 0 and "+%d on other realms or the other faction" or "only on other realms or the other faction (%d)"):format(elsewhere)
        end
        ns.Print(item.link .. ": " .. table.concat(parts, ", "))
    end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
-- Newer clients say "the banker's window opened" this way instead.
local function IsBanker(kind)
    local types = Enum and Enum.PlayerInteractionType
    return types and types.Banker ~= nil and kind == types.Banker
end

-- The bank sends one event per slot that changes (dozens when depositing
-- or sorting): read once, after the last of them.
local bankReadPending = false
local function ReadSoon()
    if bankReadPending then return end
    bankReadPending = true
    C_Timer.After(0, function()
        bankReadPending = false
        ns.Try("ReadItems", ns.ReadItems)
    end)
end

frame:SetScript("OnEvent", function(self, event, kind)
    if not ns.db then return end
    if event == "PLAYERBANKSLOTS_CHANGED" or event == "PLAYERREAGENTBANKSLOTS_CHANGED" then
        ReadSoon()
        return
    end
    if event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        if not IsBanker(kind) then return end
        event = event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and "BANKFRAME_OPENED" or "BANKFRAME_CLOSED"
    end
    if event == "PLAYER_LOGIN" then
        -- Registering an event this client does not have throws.
        for _, name in ipairs({ "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED",
            "PLAYERBANKSLOTS_CHANGED", "PLAYERREAGENTBANKSLOTS_CHANGED",
            "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" }) do
            pcall(self.RegisterEvent, self, name)
        end
        ns.Try("HookTooltips", HookTooltips)
        -- Once the bags have been read, tidy the remembered links.
        if C_Timer and C_Timer.After then
            C_Timer.After(20, function() ns.Try("TrimItemLinks", ns.TrimItemLinks) end)
        end
    elseif event == "BANKFRAME_OPENED" then
        bankOpen = true
    elseif event == "BANKFRAME_CLOSED" then
        -- Read once more before it closes for good.
        ns.Try("ReadItems", ns.ReadItems)
        bankOpen = false
        return
    end
    -- Reading the bags must never put an error on screen.
    ns.Try("ReadItems", ns.ReadItems)
end)
