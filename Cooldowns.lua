local addonName, ns = ...

-- Profession cooldowns across your characters: transmutes, Mooncloth and
-- the like, which can be made only once every day or few. AltGlance notes
-- when each character's will be ready again, says at login which have come
-- ready ("Ready to craft: Transmute: Arcanite on Alyssa"), shows them in a
-- character's tooltip in the list, and lists them all with /alts cd.
--
-- How a cooldown is caught:
--  * crafting one: the craft's spell is checked a moment later for its
--    cooldown (C_Spell.GetSpellCooldown);
--  * opening the profession window: every recipe still cooling down says
--    for how long (C_TradeSkillUI.GetRecipeCooldown), which also teaches
--    AltGlance which recipes have one.
-- Saved account-wide: AltGlanceDB.cooldowns[characterKey][spellID] =
-- { name =, ready = (time it is ready), told = (said at login) } and
-- AltGlanceDB.cooldownSpells[spellID] = name.

-- Recipes known to have a cooldown in the original game, by spell ID, so
-- the first craft is caught before the profession window has been opened.
local KNOWN = {
    [17187] = "Transmute: Arcanite", [11479] = "Transmute: Iron to Gold", [11480] = "Transmute: Mithril to Truesilver",
    [17559] = "Transmute: Air to Fire", [17560] = "Transmute: Fire to Earth", [17561] = "Transmute: Earth to Water",
    [17562] = "Transmute: Water to Air", [17563] = "Transmute: Undeath to Water", [17564] = "Transmute: Water to Undeath",
    [17565] = "Transmute: Life to Earth", [17566] = "Transmute: Earth to Life", [18560] = "Mooncloth",
}
local MIN_COOLDOWN = 10 * 60     -- shorter ones (the global cooldown, a few minutes) aren't profession cooldowns

local function Usable(value) return ns.Usable(value) end

local function Store()
    ns.db.cooldowns = type(ns.db.cooldowns) == "table" and ns.db.cooldowns or {}
    ns.db.cooldownSpells = type(ns.db.cooldownSpells) == "table" and ns.db.cooldownSpells or {}
    return ns.db.cooldowns, ns.db.cooldownSpells
end

function ns.CooldownName(spellID)
    local _, spells = Store()
    return spells[spellID] or KNOWN[spellID]
end

-- Seconds left on a spell's cooldown, or nil when it can't be read.
local function SpellCooldownLeft(spellID)
    local start, duration
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, info = pcall(C_Spell.GetSpellCooldown, spellID)
        if ok and type(info) == "table" then start, duration = info.startTime, info.duration end
    elseif GetSpellCooldown then
        local ok, s, d = pcall(GetSpellCooldown, spellID)
        if ok then start, duration = s, d end
    end
    if not (Usable(start) and Usable(duration)) or type(start) ~= "number" or type(duration) ~= "number" then return nil end
    if duration <= 0 or start <= 0 then return 0 end
    return math.max(0, start + duration - GetTime())
end

local function RecipeCooldownLeft(recipeID)
    if not (C_TradeSkillUI and C_TradeSkillUI.GetRecipeCooldown) then return nil end
    local ok, left = pcall(C_TradeSkillUI.GetRecipeCooldown, recipeID)
    if ok and Usable(left) and type(left) == "number" then return left end
    return ok and 0 or nil
end

-- Notes that the playing character's `spellID` cooldown has `left` seconds.
function ns.NoteCooldown(spellID, name, left)
    local key = ns.CurrentKey()
    if not key or type(left) ~= "number" then return end
    local cooldowns, spells = Store()
    name = name or ns.CooldownName(spellID) or ("spell " .. spellID)
    spells[spellID] = name
    cooldowns[key] = cooldowns[key] or {}
    if left < MIN_COOLDOWN then
        -- Ready (or a short wait): nothing to remember unless it was waiting.
        local entry = cooldowns[key][spellID]
        if entry and entry.ready > time() + left + 60 then entry.ready = time() + left end
        return
    end
    cooldowns[key][spellID] = { name = name, ready = time() + math.floor(left + 0.5), told = false }
end

-- After crafting: the craft's cooldown, read once the game has started it.
function ns.CheckCraftCooldown(spellID)
    local left = SpellCooldownLeft(spellID)
    if not left or left < MIN_COOLDOWN then
        local recipeLeft = RecipeCooldownLeft(spellID)
        if recipeLeft and recipeLeft > (left or 0) then left = recipeLeft end
    end
    if left and left >= MIN_COOLDOWN then ns.NoteCooldown(spellID, nil, left) end
end

-- The profession window: every learned recipe still cooling down.
function ns.ReadRecipeCooldowns()
    local api = C_TradeSkillUI
    if not (api and api.GetAllRecipeIDs and api.GetRecipeCooldown) then return 0 end
    local ok, ids = pcall(api.GetAllRecipeIDs)
    if not ok or type(ids) ~= "table" then return 0 end
    local found = 0
    for _, recipeID in ipairs(ids) do
        local left = RecipeCooldownLeft(recipeID)
        if left and left >= MIN_COOLDOWN then
            local okInfo, info = pcall(api.GetRecipeInfo, recipeID)
            local name = okInfo and type(info) == "table" and Usable(info.name) and info.name or nil
            ns.NoteCooldown(recipeID, name, left)
            found = found + 1
        end
    end
    return found
end

-- Every cooldown on every character: { key, record, spellID, name, ready }, soonest first.
function ns.AllCooldowns()
    local cooldowns = Store()
    local list = {}
    for key, spells in pairs(cooldowns) do
        local record = ns.db.chars[key]
        if record then
            for spellID, entry in pairs(spells) do
                list[#list + 1] = { key = key, record = record, spellID = spellID, name = entry.name, ready = entry.ready, entry = entry }
            end
        end
    end
    table.sort(list, function(a, b) return a.ready < b.ready end)
    return list
end

-- "ready", or how long until it is: "2 days 4 h", "5 h 10 min", "25 min".
function ns.CooldownText(ready)
    local left = ready - time()
    if left <= 0 then return "ready" end
    local days, hours, minutes = math.floor(left / 86400), math.floor(left / 3600) % 24, math.floor(left / 60) % 60
    if days > 0 then return ("%d %s %d h"):format(days, days == 1 and "day" or "days", hours) end
    if hours > 0 then return ("%d h %d min"):format(hours, minutes) end
    return ("%d min"):format(math.max(1, minutes))
end

-- A character's cooldowns, for their tooltip: { name, text, ready? }.
function ns.CharacterCooldowns(key)
    local cooldowns = Store()
    local list = {}
    for _, entry in pairs(cooldowns[key] or {}) do
        list[#list + 1] = { name = entry.name, text = ns.CooldownText(entry.ready), ready = entry.ready <= time(), at = entry.ready }
    end
    table.sort(list, function(a, b) return a.at < b.at end)
    return list
end

-- Says once which cooldowns have come ready since they were last told.
function ns.AnnounceReady()
    if ns.db.cooldownAlert == false then return 0 end
    local ready = {}
    for _, item in ipairs(ns.AllCooldowns()) do
        if item.ready <= time() and not item.entry.told then
            item.entry.told = true
            ready[#ready + 1] = ("%s on %s"):format(item.name, ns.DisplayName(item.record))
        end
    end
    if #ready > 0 then ns.Print("Ready to craft: " .. table.concat(ready, ", ") .. ".") end
    return #ready
end

function ns.PrintCooldowns()
    local list = ns.AllCooldowns()
    if #list == 0 then
        ns.Print("No profession cooldowns noted yet. Craft one (a transmute, Mooncloth...) or open a profession window, on each character.")
        return
    end
    for _, item in ipairs(list) do
        ns.Print(("%s, %s: %s"):format(ns.DisplayName(item.record), item.name, ns.CooldownText(item.ready)))
    end
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "UNIT_SPELLCAST_SUCCEEDED", "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE" }) do
    pcall(events.RegisterEvent, events, event)
end
local pendingRead = false
events:SetScript("OnEvent", function(_, event, unit, _, spellID)
    if not ns.db then return end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if unit ~= "player" or not Usable(spellID) or not ns.CooldownName(spellID) then return end
        C_Timer.After(1, function() ns.Try("CheckCraftCooldown", ns.CheckCraftCooldown, spellID) end)
    elseif event == "PLAYER_LOGIN" then
        -- The playing character's known cooldowns, read afresh; then what's ready.
        C_Timer.After(3, function()
            local _, spells = Store()
            for id in pairs(spells) do
                local left = SpellCooldownLeft(id)
                if left then ns.Try("NoteCooldown", ns.NoteCooldown, id, nil, left) end
            end
            ns.Try("AnnounceReady", ns.AnnounceReady)
        end)
        -- And again now and then, for a cooldown on another character coming ready while you play.
        if C_Timer.NewTicker then C_Timer.NewTicker(300, function() ns.Try("AnnounceReady", ns.AnnounceReady) end) end
    elseif not pendingRead then
        pendingRead = true
        C_Timer.After(1, function() pendingRead = false; ns.Try("ReadRecipeCooldowns", ns.ReadRecipeCooldowns) end)
    end
end)
