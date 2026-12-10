local addonName, ns = ...

-- Reputation across your characters: each character's standing with every
-- faction they have met, read from the game's reputation list as they play,
-- so the Reputation page can show who stands best with whom.
--
-- Which API: Forever is a Retail-era client (interface 16001), so
-- C_Reputation.GetNumFactions / GetFactionDataByIndex (a table per row) is
-- tried first; the older GetNumFactions / GetFactionInfo (many returns) is
-- the fallback. Both are read defensively (pcall, secret values skipped).
--
-- Collapsed headers: the game's list only gives the rows of headers that
-- are open, so a player who folded "Classic" away would lose every faction
-- under it. AltGlance opens every header for the moment of the read, then
-- folds the ones the player had folded back up, from the bottom of the list
-- up (folding a header only moves the rows below it). Not while the game's
-- own reputation window is open (the player is using it) and not in a
-- fight: then only the open rows are read, and factions it can't see keep
-- what was known.
--
-- Saved account-wide: AltGlanceDB.reps[characterKey] = { seen =, factions =
-- { [factionID] = { name, header, standing (1-8), label, cur, max, value,
-- seen } } } and AltGlanceDB.repOrder = { headers = { [name] = n },
-- factions = { [factionID] = n } }, the game's order, for the page.

local THROTTLE = 3      -- seconds after an UPDATE_FACTION before reading
local QUIET = 5         -- our own opening and folding fires UPDATE_FACTION: ignore it this long
local SPACING = 15      -- and never two reads closer than this, so that can't turn into a loop

local function Usable(value) return ns.Usable(value) end

local function Store()
    ns.db.reps = type(ns.db.reps) == "table" and ns.db.reps or {}
    ns.db.repOrder = type(ns.db.repOrder) == "table" and ns.db.repOrder or {}
    ns.db.repOrder.headers = type(ns.db.repOrder.headers) == "table" and ns.db.repOrder.headers or {}
    ns.db.repOrder.factions = type(ns.db.repOrder.factions) == "table" and ns.db.repOrder.factions or {}
    return ns.db.reps, ns.db.repOrder
end

-- The game's own word for a standing ("Friendly", "Honored"...), in the
-- player's language. FACTION_STANDING_LABEL1..8.
function ns.StandingLabel(standing)
    local label = type(standing) == "number" and _G["FACTION_STANDING_LABEL" .. standing]
    if type(label) == "string" and label ~= "" then return label end
    local english = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
    return english[standing] or "?"
end

-- The game's colour for a standing (FACTION_BAR_COLORS), as r, g, b.
function ns.StandingColor(standing)
    local colour = FACTION_BAR_COLORS and FACTION_BAR_COLORS[standing]
    if type(colour) == "table" and type(colour.r) == "number" then return colour.r, colour.g, colour.b end
    local fallback = { { 0.8, 0.3, 0.22 }, { 0.8, 0.3, 0.22 }, { 0.75, 0.27, 0 }, { 0.9, 0.7, 0 },
        { 0, 0.6, 0.1 }, { 0, 0.6, 0.1 }, { 0, 0.6, 0.1 }, { 0, 0.6, 0.1 } }
    local c = fallback[standing] or { 0.6, 0.6, 0.6 }
    return c[1], c[2], c[3]
end

-- The two ways of reading the list. Each gives: how many rows, one row as
-- { name, factionID, isHeader, hasRep, isCollapsed, standing, low, high,
-- value }, open every header, fold one header.
local function ModernAPI()
    local api = C_Reputation
    if not (api and api.GetNumFactions and api.GetFactionDataByIndex) then return nil end
    return {
        count = function() return api.GetNumFactions() end,
        row = function(index)
            local data = api.GetFactionDataByIndex(index)
            if type(data) ~= "table" then return nil end
            return { name = data.name, factionID = data.factionID, isHeader = data.isHeader,
                hasRep = data.isHeaderWithRep, isCollapsed = data.isCollapsed, standing = data.reaction,
                low = data.currentReactionThreshold, high = data.nextReactionThreshold, value = data.currentStanding }
        end,
        expandAll = api.ExpandAllFactionHeaders,
        collapse = api.CollapseFactionHeader,
    }
end

local function LegacyAPI()
    if not (GetNumFactions and GetFactionInfo) then return nil end
    return {
        count = function() return GetNumFactions() end,
        row = function(index)
            local name, _, standing, low, high, value, _, _, isHeader, isCollapsed, hasRep, _, _, factionID = GetFactionInfo(index)
            if name == nil then return nil end
            return { name = name, factionID = factionID, isHeader = isHeader, hasRep = hasRep, isCollapsed = isCollapsed,
                standing = standing, low = low, high = high, value = value }
        end,
        expandAll = ExpandAllFactionHeaders,
        collapse = CollapseFactionHeader,
    }
end

-- Which API this client has: "modern", "legacy" or nil.
function ns.RepAPI()
    if ModernAPI() then return "modern", ModernAPI() end
    if LegacyAPI() then return "legacy", LegacyAPI() end
end

local function Rows(api)
    local okCount, count = pcall(api.count)
    if not okCount or not Usable(count) or type(count) ~= "number" then return nil end
    local rows = {}
    for index = 1, count do
        local ok, row = pcall(api.row, index)
        if ok and type(row) == "table" then
            row.index = index
            rows[#rows + 1] = row
        end
    end
    return rows
end

local function GameWindowOpen()
    local frame = ReputationFrame
    if frame and frame.IsVisible then
        local ok, shown = pcall(frame.IsVisible, frame)
        return ok and shown and true or false
    end
    return false
end

local quietUntil = 0

-- Reads the playing character's reputations. Returns how many factions
-- were read (nil when nothing could be).
function ns.ReadReputation()
    local key = ns.CurrentKey()
    if not key then return nil end
    if InCombatLockdown and InCombatLockdown() then return nil end
    local _, api = ns.RepAPI()
    if not api then return nil end
    local rows = Rows(api)
    if not rows then return nil end

    -- Open the folded headers for the read, if the player isn't looking.
    local folded = {}
    for _, row in ipairs(rows) do
        if row.isHeader and row.isCollapsed and Usable(row.name) then folded[row.name] = true end
    end
    local opened = false
    if next(folded) and api.expandAll and api.collapse and not GameWindowOpen() then
        quietUntil = GetTime() + QUIET
        opened = pcall(api.expandAll)
        if opened then rows = Rows(api) or rows end
    end

    local reps, order = Store()
    local mine = type(reps[key]) == "table" and reps[key] or { factions = {} }
    mine.factions = type(mine.factions) == "table" and mine.factions or {}
    local now, header, read = time(), nil, 0
    for position, row in ipairs(rows) do
        local name, id = row.name, row.factionID
        if Usable(name) and type(name) == "string" and name ~= "" then
            -- A header that is a faction itself goes under the header above it.
            local parent = header
            if row.isHeader then
                header = name
                if order.headers[name] == nil or order.headers[name] > position then order.headers[name] = position end
            end
            -- A faction (or a header that is a faction too, like a city's).
            local counts = not row.isHeader or row.hasRep
            if counts and Usable(id) and type(id) == "number" and id > 0
                    and Usable(row.standing) and type(row.standing) == "number" and row.standing >= 1 then
                local low = Usable(row.low) and tonumber(row.low) or 0
                local high = Usable(row.high) and tonumber(row.high) or 0
                local value = Usable(row.value) and tonumber(row.value) or low
                local standing = math.min(8, math.max(1, math.floor(row.standing)))
                mine.factions[id] = {
                    name = name, header = row.isHeader and parent or header, standing = standing,
                    label = ns.StandingLabel(standing),
                    cur = math.max(0, value - low), max = math.max(0, high - low), value = value, seen = now,
                }
                order.factions[id] = position
                read = read + 1
            end
        end
    end

    -- Fold back what the player had folded: bottom up, so the rows above
    -- keep their place.
    if opened then
        for index = #rows, 1, -1 do
            local row = rows[index]
            if row.isHeader and Usable(row.name) and folded[row.name] then pcall(api.collapse, row.index) end
        end
        quietUntil = GetTime() + QUIET
    end

    if read > 0 then
        mine.seen = now
        reps[key] = mine
    end
    return read
end

-- Every faction anyone has met, with each character's standing:
-- { id, name, header, chars = { { key, record, rep } best first } }.
-- mode "me": only the character being played.
function ns.ReputationList(mode)
    local reps, order = Store()
    local me = ns.CurrentKey()
    local byID = {}
    for key, entry in pairs(reps) do
        local record = ns.db.chars[key]
        if record and type(entry) == "table" and type(entry.factions) == "table" and (mode ~= "me" or key == me) then
            for id, rep in pairs(entry.factions) do
                if type(rep) == "table" and rep.name then
                    local faction = byID[id]
                    if not faction then
                        faction = { id = id, name = rep.name, header = rep.header, chars = {} }
                        byID[id] = faction
                    end
                    faction.chars[#faction.chars + 1] = { key = key, record = record, rep = rep }
                end
            end
        end
    end
    local list = {}
    for _, faction in pairs(byID) do
        table.sort(faction.chars, function(a, b)
            if (a.rep.standing or 0) ~= (b.rep.standing or 0) then return (a.rep.standing or 0) > (b.rep.standing or 0) end
            if (a.rep.value or 0) ~= (b.rep.value or 0) then return (a.rep.value or 0) > (b.rep.value or 0) end
            return ns.DisplayName(a.record) < ns.DisplayName(b.record)
        end)
        faction.best = faction.chars[1]
        list[#list + 1] = faction
    end
    -- In the game's order: by header, then by place in the list.
    local function HeaderOrder(faction) return order.headers[faction.header or ""] or 9999 end
    table.sort(list, function(a, b)
        local ha, hb = HeaderOrder(a), HeaderOrder(b)
        if ha ~= hb then return ha < hb end
        if (a.header or "") ~= (b.header or "") then return (a.header or "") < (b.header or "") end
        local oa, ob = order.factions[a.id] or 9999, order.factions[b.id] or 9999
        if oa ~= ob then return oa < ob end
        return a.name < b.name
    end)
    return list
end

-- "Honored 3200 / 12000"
function ns.RepText(rep)
    if not rep then return "" end
    local label = ns.StandingLabel(rep.standing)
    -- Exalted is the top: nothing more to count.
    if rep.standing ~= 8 and (rep.max or 0) > 0 then return ("%s %d / %d"):format(label, rep.cur or 0, rep.max) end
    return label
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "UPDATE_FACTION", "PLAYER_REGEN_ENABLED" }) do
    pcall(events.RegisterEvent, events, event)
end
-- pending: when a read was asked for (one waiting is enough; after a
-- minute it's taken as lost).
local pending, missed, lastRead = nil, false, nil
local function ReadSoon(delay)
    if pending and GetTime() - pending < 60 then return end
    pending = GetTime()
    if lastRead then delay = math.max(delay, SPACING - (GetTime() - lastRead)) end
    C_Timer.After(delay, function()
        pending = nil
        lastRead = GetTime()
        if InCombatLockdown and InCombatLockdown() then missed = true; return end
        local ok, read = ns.Try("ReadReputation", ns.ReadReputation)
        if ok and read and ns.RefreshPages then ns.RefreshPages() end
    end)
end
ns.ReadReputationSoon = ReadSoon
events:SetScript("OnEvent", function(_, event)
    if not ns.db or not (C_Timer and C_Timer.After) then return end
    if event == "PLAYER_LOGIN" then
        ReadSoon(4)
    elseif event == "PLAYER_REGEN_ENABLED" then
        if missed then missed = false; ReadSoon(1) end
    elseif GetTime() >= quietUntil then
        if InCombatLockdown and InCombatLockdown() then missed = true; return end
        ReadSoon(THROTTLE)
    end
end)
