local addonName, ns = ...

-- Profession cooldowns and dungeon/raid lockouts across your characters:
-- transmutes, Mooncloth, the Salt Shaker, which can be used only once every
-- day or few, and which dungeons and raids each character is locked to.
-- AltGlance notes when each will be ready again (as the realm's clock time,
-- so every character can see it later), says once at login which are ready
-- ("Transmute is ready on Alyssa."), and shows them all on the Cooldowns
-- page (/alts cd), in a character's tooltip in the list, and as
-- "(cooldown ready)" after their professions.
--
-- How a cooldown is read, on the character who has it:
--  * at login, and a moment after any cooldown changes (SPELL_UPDATE_COOLDOWN,
--    BAG_UPDATE_COOLDOWN; at most every 10 seconds, never in a fight): each
--    known cooldown spell the character has learned (IsPlayerSpell), its time
--    left (C_Spell.GetSpellCooldown, or the old GetSpellCooldown); the Salt
--    Shaker's when it is in their bags or bank (C_Container.GetItemCooldown);
--  * crafting one: the craft's spell a moment later;
--  * the profession window: every learned recipe still cooling down
--    (C_TradeSkillUI.GetRecipeCooldown), which also teaches AltGlance
--    recipes with a cooldown it didn't know.
-- Lockouts: RequestRaidInfo at login, then GetNumSavedInstances /
-- GetSavedInstanceInfo on UPDATE_INSTANCE_INFO.
--
-- Saved account-wide: AltGlanceDB.cooldowns[characterKey][id] = { name,
-- ready (time() it is ready), group ("transmute"), kind ("item") };
-- AltGlanceDB.cooldownSpells[spellID] = name (learned from the profession
-- window); AltGlanceDB.lockouts[characterKey] = { seen, list = { { name,
-- resets (time()), raid, difficulty, done, total } } }.

-- Cooldown crafts, by spell ID. From WoW Forever's own pages on Wowhead
-- (checked 2026-12-10; the cooldowns there are Forever's, and differ from
-- other versions of the game):
--   https://www.wowhead.com/forever/spell=17187  Transmute: Arcanite (1.958 days)
--   https://www.wowhead.com/forever/spell=11479  Transmute: Iron to Gold (1 hour)
--   https://www.wowhead.com/forever/spell=11480  Transmute: Mithril to Truesilver (1 hour)
--   https://www.wowhead.com/forever/spell=17559  Transmute: Air to Fire (23 hours)
--   https://www.wowhead.com/forever/spell=17560  Transmute: Fire to Earth (23 hours)
--   https://www.wowhead.com/forever/spell=17561  Transmute: Earth to Water (23 hours)
--   https://www.wowhead.com/forever/spell=17562  Transmute: Water to Air (23 hours)
--   https://www.wowhead.com/forever/spell=17563  Transmute: Undeath to Water (23 hours)
--   https://www.wowhead.com/forever/spell=17564  Transmute: Water to Undeath (23 hours)
--   https://www.wowhead.com/forever/spell=17565  Transmute: Life to Earth (23 hours)
--   https://www.wowhead.com/forever/spell=17566  Transmute: Earth to Life (23 hours)
--   https://www.wowhead.com/forever/spell=18560  Mooncloth (3.958 days)
--   https://www.wowhead.com/forever/item=15846   Salt Shaker (item), whose use is
--   https://www.wowhead.com/forever/spell=19566  Salt Shaker (2.958 days)
-- Left out: Transmute: Elemental Fire (spell=25146) has only a 10 minute
-- cooldown on Forever, and Cured Rugged Hide (spell=19047) none at all.
-- Wowhead doesn't say which transmutes share a cooldown on Forever (their
-- lengths differ), so each is read on its own and the page shows the ones
-- that come ready together as one "Transmute" line.
local KNOWN = {
    [17187] = { name = "Transmute: Arcanite", group = "transmute" },
    [11479] = { name = "Transmute: Iron to Gold", group = "transmute" },
    [11480] = { name = "Transmute: Mithril to Truesilver", group = "transmute" },
    [17559] = { name = "Transmute: Air to Fire", group = "transmute" },
    [17560] = { name = "Transmute: Fire to Earth", group = "transmute" },
    [17561] = { name = "Transmute: Earth to Water", group = "transmute" },
    [17562] = { name = "Transmute: Water to Air", group = "transmute" },
    [17563] = { name = "Transmute: Undeath to Water", group = "transmute" },
    [17564] = { name = "Transmute: Water to Undeath", group = "transmute" },
    [17565] = { name = "Transmute: Life to Earth", group = "transmute" },
    [17566] = { name = "Transmute: Earth to Life", group = "transmute" },
    [18560] = { name = "Mooncloth" },
}
-- Items whose use has a cooldown: item ID -> name and the spell it casts.
local ITEMS = {
    [15846] = { name = "Salt Shaker", spell = 19566 },
}
ns.COOLDOWN_SPELLS, ns.COOLDOWN_ITEMS = KNOWN, ITEMS
local MIN_COOLDOWN = 10 * 60     -- shorter ones (the global cooldown, a few minutes) aren't profession cooldowns
local TOGETHER = 5 * 60          -- transmutes ready within this of each other are one line
local GROUP_NAMES = { transmute = "Transmute" }

local function Usable(value) return ns.Usable(value) end

local function Store()
    ns.db.cooldowns = type(ns.db.cooldowns) == "table" and ns.db.cooldowns or {}
    ns.db.cooldownSpells = type(ns.db.cooldownSpells) == "table" and ns.db.cooldownSpells or {}
    ns.db.lockouts = type(ns.db.lockouts) == "table" and ns.db.lockouts or {}
    return ns.db.cooldowns, ns.db.cooldownSpells, ns.db.lockouts
end

local function ItemKey(itemID) return "item:" .. itemID end

function ns.CooldownName(spellID)
    local _, spells = Store()
    return spells[spellID] or (KNOWN[spellID] and KNOWN[spellID].name)
end

-- Seconds left on a spell's cooldown, or nil when it can't be read (or is
-- withheld, as in a fight).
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

local function ItemCooldownLeft(itemID)
    local get = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
    if not get then return nil end
    local ok, start, duration = pcall(get, itemID)
    if not ok or not (Usable(start) and Usable(duration)) or type(start) ~= "number" or type(duration) ~= "number" then return nil end
    if duration <= 0 or start <= 0 then return 0 end
    return math.max(0, start + duration - GetTime())
end

local function RecipeCooldownLeft(recipeID)
    if not (C_TradeSkillUI and C_TradeSkillUI.GetRecipeCooldown) then return nil end
    local ok, left = pcall(C_TradeSkillUI.GetRecipeCooldown, recipeID)
    if ok and Usable(left) and type(left) == "number" then return left end
    return ok and 0 or nil
end

-- Whether the playing character has learned a spell: true, false, or nil
-- when the game can't say.
local function Learned(spellID)
    for _, check in ipairs({ IsPlayerSpell, IsSpellKnown }) do
        if type(check) == "function" then
            local ok, yes = pcall(check, spellID)
            if ok and Usable(yes) then return yes and true or false end
        end
    end
    return nil
end

-- How many of an item the playing character has, bank included (nil when
-- the game can't say).
local function ItemCount(itemID)
    if C_Item and C_Item.GetItemCount then
        local ok, count = pcall(C_Item.GetItemCount, itemID, true)
        if ok and Usable(count) and type(count) == "number" then return count end
    end
    local key = ns.CurrentKey()
    local record = key and ns.db.chars[key]
    if record and type(record.bagItems) == "table" then
        return (record.bagItems[itemID] or 0) + (type(record.bankItems) == "table" and record.bankItems[itemID] or 0)
    end
    return nil
end

-- Notes that the playing character's cooldown `id` has `left` seconds.
-- known: they have it (learned the spell, carry the item), so it is shown
-- as Ready too when there's nothing left.
function ns.NoteCooldown(id, name, left, known, info)
    local key = ns.CurrentKey()
    if not key or type(left) ~= "number" then return end
    local cooldowns, spells = Store()
    if type(id) == "number" then
        name = name or ns.CooldownName(id) or ("spell " .. id)
        spells[id] = name
    end
    cooldowns[key] = cooldowns[key] or {}
    local entry = cooldowns[key][id]
    local ready = time() + math.floor(math.max(0, left) + 0.5)
    if left < MIN_COOLDOWN then
        -- Ready (or a short wait): kept when they have it, or it was waiting.
        if entry then
            if entry.ready > ready + 60 then entry.ready = ready end
            if info and info.group then entry.group = info.group end
        elseif known then
            cooldowns[key][id] = { name = name, ready = ready, group = info and info.group, kind = info and info.kind }
        end
        return
    end
    cooldowns[key][id] = { name = name, ready = ready, group = (info and info.group) or (entry and entry.group),
        kind = (info and info.kind) or (entry and entry.kind) }
end

-- The playing character's cooldowns, read afresh: every known cooldown
-- spell they've learned (or crafted before), and the Salt Shaker if they
-- have one. Returns how many were read.
function ns.ReadKnownCooldowns()
    local key = ns.CurrentKey()
    if not key then return 0 end
    if InCombatLockdown and InCombatLockdown() then return 0 end
    local cooldowns, spells = Store()
    local mine = cooldowns[key] or {}
    local read = 0
    local ids = {}
    for id in pairs(KNOWN) do ids[id] = true end
    for id in pairs(spells) do ids[id] = true end
    for id in pairs(ids) do
        local known = Learned(id)
        if known or mine[id] then
            local left = SpellCooldownLeft(id)
            if left then
                ns.NoteCooldown(id, KNOWN[id] and KNOWN[id].name or spells[id], left, known, KNOWN[id])
                read = read + 1
            end
        end
    end
    for itemID, item in pairs(ITEMS) do
        local count = ItemCount(itemID)
        if count and count > 0 then
            local left = ItemCooldownLeft(itemID)
            if left then
                ns.NoteCooldown(ItemKey(itemID), item.name, left, true, { kind = "item" })
                read = read + 1
            end
        elseif count == 0 and cooldowns[key] and cooldowns[key][ItemKey(itemID)] then
            -- Sold or thrown away: nothing more to wait for.
            cooldowns[key][ItemKey(itemID)] = nil
        end
    end
    return read
end

-- After crafting: the craft's cooldown, read once the game has started it.
function ns.CheckCraftCooldown(spellID)
    local left = SpellCooldownLeft(spellID)
    if not left or left < MIN_COOLDOWN then
        local recipeLeft = RecipeCooldownLeft(spellID)
        if recipeLeft and recipeLeft > (left or 0) then left = recipeLeft end
    end
    if left and left >= MIN_COOLDOWN then ns.NoteCooldown(spellID, nil, left, true, KNOWN[spellID]) end
end

-- The profession window: every learned recipe still cooling down, and the
-- known cooldown recipes this character has (ready ones included).
function ns.ReadRecipeCooldowns()
    local api = C_TradeSkillUI
    if not (api and api.GetAllRecipeIDs and api.GetRecipeCooldown) then return 0 end
    local ok, ids = pcall(api.GetAllRecipeIDs)
    if not ok or type(ids) ~= "table" then return 0 end
    local found = 0
    for _, recipeID in ipairs(ids) do
        local left = RecipeCooldownLeft(recipeID)
        if (left and left >= MIN_COOLDOWN) or KNOWN[recipeID] then
            local okInfo, info = false, nil
            if api.GetRecipeInfo then okInfo, info = pcall(api.GetRecipeInfo, recipeID) end
            info = okInfo and type(info) == "table" and info or nil
            local name = KNOWN[recipeID] and KNOWN[recipeID].name or (info and Usable(info.name) and info.name) or nil
            if left and left >= MIN_COOLDOWN then
                ns.NoteCooldown(recipeID, name, left, true, KNOWN[recipeID])
                found = found + 1
            elseif info and info.learned == true then
                ns.NoteCooldown(recipeID, name, left or 0, true, KNOWN[recipeID])
            end
        end
    end
    return found
end

-- The playing character's dungeon and raid lockouts. Returns how many.
function ns.ReadLockouts()
    local key = ns.CurrentKey()
    if not key or not (GetNumSavedInstances and GetSavedInstanceInfo) then return nil end
    local ok, count = pcall(GetNumSavedInstances)
    if not ok or not Usable(count) or type(count) ~= "number" then return nil end
    local list = {}
    for index = 1, count do
        local okInfo, name, _, reset, _, locked, _, _, isRaid, _, difficultyName, total, done = pcall(GetSavedInstanceInfo, index)
        if okInfo and Usable(name) and type(name) == "string" and Usable(reset) and type(reset) == "number" and reset > 0
                and Usable(locked) and locked then
            list[#list + 1] = {
                name = name, resets = time() + math.floor(reset + 0.5), raid = Usable(isRaid) and isRaid and true or nil,
                difficulty = Usable(difficultyName) and type(difficultyName) == "string" and difficultyName ~= "" and difficultyName or nil,
                total = Usable(total) and type(total) == "number" and total > 0 and total or nil,
                done = Usable(done) and type(done) == "number" and done or nil,
            }
        end
    end
    local _, _, lockouts = Store()
    lockouts[key] = { seen = time(), list = list }
    return #list
end

-- Plain words for a wait: "1 day 4 hours", "5 hours 10 minutes", "25 minutes".
local function Plural(n, word) return ("%d %s%s"):format(n, word, n == 1 and "" or "s") end
function ns.DurationText(seconds)
    seconds = math.max(0, seconds)
    local days, hours, minutes = math.floor(seconds / 86400), math.floor(seconds / 3600) % 24, math.floor(seconds / 60) % 60
    if days > 0 then return hours > 0 and (Plural(days, "day") .. " " .. Plural(hours, "hour")) or Plural(days, "day") end
    if hours > 0 then return minutes > 0 and (Plural(hours, "hour") .. " " .. Plural(minutes, "minute")) or Plural(hours, "hour") end
    return Plural(math.max(1, minutes), "minute")
end

-- "ready", or how long until it is: "2 days 4 hours".
function ns.CooldownText(ready)
    local left = ready - time()
    if left <= 0 then return "ready" end
    return ns.DurationText(left)
end

-- "Ready", or "in 1 day 4 hours".
function ns.WhenText(ready)
    local left = ready - time()
    if left <= 0 then return "Ready" end
    return "in " .. ns.DurationText(left)
end

-- A character's cooldowns: { name, ready (bool), at, text, names }, ready
-- ones first, then soonest. Transmutes that are ready together (or come
-- ready within five minutes of each other) are one line: "Transmute" when
-- that's every transmute the character has.
function ns.CharacterCooldowns(key)
    local cooldowns = Store()
    local now = time()
    local list, groups = {}, {}
    for id, entry in pairs(cooldowns[key] or {}) do
        if type(entry) == "table" and type(entry.ready) == "number" then
            local item = { name = entry.name or "?", at = entry.ready, ready = entry.ready <= now, names = { entry.name } }
            -- Saved before 0.25.0 without its group: from the list above.
            local group = entry.group or (KNOWN[id] and KNOWN[id].group)
            if group then
                groups[group] = groups[group] or {}
                table.insert(groups[group], item)
            else
                list[#list + 1] = item
            end
        end
    end
    for group, items in pairs(groups) do
        table.sort(items, function(a, b) if a.at ~= b.at then return a.at < b.at end return a.name < b.name end)
        local clusters = {}
        for _, item in ipairs(items) do
            local last = clusters[#clusters]
            local together = last and ((last.ready and item.ready) or (not last.ready and not item.ready and item.at - last.first <= TOGETHER))
            if together then
                last.names[#last.names + 1] = item.name
                last.at = math.max(last.at, item.at)
            else
                clusters[#clusters + 1] = { at = item.at, first = item.at, ready = item.ready, names = { item.name } }
            end
        end
        for _, cluster in ipairs(clusters) do
            local name
            if #cluster.names == #items then name = GROUP_NAMES[group] or group
            elseif #cluster.names == 1 then name = cluster.names[1]
            else name = ("%s (%d recipes)"):format(GROUP_NAMES[group] or group, #cluster.names) end
            list[#list + 1] = { name = name, at = cluster.at, ready = cluster.ready, names = cluster.names }
        end
    end
    for _, item in ipairs(list) do item.text = ns.CooldownText(item.at) end
    table.sort(list, function(a, b)
        if a.ready ~= b.ready then return a.ready end
        if a.ready then return a.name < b.name end
        if a.at ~= b.at then return a.at < b.at end
        return a.name < b.name
    end)
    return list
end

-- A character's lockouts still running: { name, resets, raid, difficulty, done, total }, soonest first.
function ns.CharacterLockouts(key)
    local _, _, lockouts = Store()
    local entry = lockouts[key]
    local list = {}
    local now = time()
    for _, lockout in ipairs(type(entry) == "table" and type(entry.list) == "table" and entry.list or {}) do
        if type(lockout.resets) == "number" and lockout.resets > now then list[#list + 1] = lockout end
    end
    table.sort(list, function(a, b) if a.resets ~= b.resets then return a.resets < b.resets end return a.name < b.name end)
    return list
end

-- "Deadmines: locked, resets in 2 days" (the name and the rest apart, for the page).
function ns.LockoutText(lockout)
    local name = lockout.name
    if lockout.difficulty and lockout.difficulty ~= "Normal" then name = ("%s (%s)"):format(name, lockout.difficulty) end
    local status = "locked, resets in " .. ns.DurationText(lockout.resets - time())
    if lockout.total and lockout.done then
        status = ("%d of %d bosses done, resets in %s"):format(lockout.done, lockout.total, ns.DurationText(lockout.resets - time()))
    end
    return name, status
end

-- Every character with something to show: { key, record, cooldowns,
-- lockouts, readyCount, soonest }; those with something ready first, then
-- the soonest to come ready.
function ns.CooldownCharacters()
    local cooldowns, _, lockouts = Store()
    local keys = {}
    for key in pairs(cooldowns) do keys[key] = true end
    for key in pairs(lockouts) do keys[key] = true end
    local current = ns.CurrentKey()
    local list = {}
    for key in pairs(keys) do
        local record = ns.db.chars[key]
        if record then
            local mine, locks = ns.CharacterCooldowns(key), ns.CharacterLockouts(key)
            if #mine + #locks > 0 then
                local readyCount, soonest = 0, nil
                for _, item in ipairs(mine) do
                    if item.ready then readyCount = readyCount + 1
                    elseif not soonest or item.at < soonest then soonest = item.at end
                end
                list[#list + 1] = { key = key, record = record, isCurrent = key == current, cooldowns = mine,
                    lockouts = locks, readyCount = readyCount, soonest = soonest or math.huge }
            end
        end
    end
    table.sort(list, function(a, b)
        if (a.readyCount > 0) ~= (b.readyCount > 0) then return a.readyCount > 0 end
        if a.soonest ~= b.soonest then return a.soonest < b.soonest end
        if a.isCurrent ~= b.isCurrent then return a.isCurrent end
        return ns.DisplayName(a.record) < ns.DisplayName(b.record)
    end)
    return list
end

-- Kept for older callers: every cooldown on every character, soonest first.
function ns.AllCooldowns()
    local list = {}
    for _, character in ipairs(ns.CooldownCharacters()) do
        for _, item in ipairs(character.cooldowns) do
            list[#list + 1] = { key = character.key, record = character.record, name = item.name, ready = item.at }
        end
    end
    table.sort(list, function(a, b) return a.ready < b.ready end)
    return list
end

-- The login line: what's ready, on whom, in one line. nil when nothing is.
function ns.ReadyLine()
    local ready = {}
    for _, character in ipairs(ns.CooldownCharacters()) do
        for _, item in ipairs(character.cooldowns) do
            if item.ready then ready[#ready + 1] = { name = item.name, who = ns.DisplayName(character.record) } end
        end
    end
    if #ready == 0 then return nil, 0 end
    if #ready == 1 then return ("%s is ready on %s."):format(ready[1].name, ready[1].who), 1 end
    local parts = {}
    for index = 1, math.min(4, #ready) do parts[#parts + 1] = ("%s on %s"):format(ready[index].name, ready[index].who) end
    local text = "Ready now: " .. table.concat(parts, ", ")
    if #ready > 4 then text = text .. (", and %d more"):format(#ready - 4) end
    return text .. ". /alts cd shows them all.", #ready
end

-- Says once a session, at login, what's ready (off with the Options row or
-- /alts cd chat). Returns how many were ready and said.
ns.cooldownAnnounced = false
function ns.AnnounceReady()
    if ns.db.cooldownAlert == false or ns.cooldownAnnounced then return 0 end
    local text, count = ns.ReadyLine()
    ns.cooldownAnnounced = true
    if text then ns.Print(text) end
    return count
end

function ns.SetCooldownAlert(on)
    ns.db.cooldownAlert = on and true or false
    ns.Print(on and "At login, chat will say which profession cooldowns are ready." or "Chat no longer says at login which profession cooldowns are ready.")
    if ns.RefreshOptions then ns.RefreshOptions() end
end

-- /alts cd list: the same, in chat.
function ns.PrintCooldowns()
    local list = ns.CooldownCharacters()
    if #list == 0 then
        ns.Print("No profession cooldowns or dungeon lockouts noted yet. Log in on each character once (an alchemist, a tailor...).")
        return
    end
    for _, character in ipairs(list) do
        local parts = {}
        for _, item in ipairs(character.cooldowns) do parts[#parts + 1] = item.name .. " " .. ns.WhenText(item.at):lower() end
        for _, lockout in ipairs(character.lockouts) do
            local name, status = ns.LockoutText(lockout)
            parts[#parts + 1] = name .. ": " .. status
        end
        ns.Print(("%s: %s"):format(ns.DisplayName(character.record), table.concat(parts, "; ")))
    end
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "UNIT_SPELLCAST_SUCCEEDED", "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE",
        "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN", "UPDATE_INSTANCE_INFO" }) do
    pcall(events.RegisterEvent, events, event)
end
local pendingRecipes, pendingKnown, lastKnown = false, false, -100
local function Changed()
    if ns.RefreshPages then ns.RefreshPages() end
    if ns.RefreshWindow then ns.RefreshWindow() end
end
events:SetScript("OnEvent", function(_, event, unit, _, spellID)
    if not ns.db or not (C_Timer and C_Timer.After) then return end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if unit ~= "player" or not Usable(spellID) or not ns.CooldownName(spellID) then return end
        C_Timer.After(1, function() ns.Try("CheckCraftCooldown", ns.CheckCraftCooldown, spellID); Changed() end)
    elseif event == "PLAYER_LOGIN" then
        -- The playing character's cooldowns and lockouts, read afresh; then what's ready.
        if RequestRaidInfo then pcall(RequestRaidInfo) end
        C_Timer.After(3, function()
            ns.Try("ReadKnownCooldowns", ns.ReadKnownCooldowns)
            lastKnown = GetTime()
            ns.Try("AnnounceReady", ns.AnnounceReady)
            Changed()
        end)
    elseif event == "UPDATE_INSTANCE_INFO" then
        ns.Try("ReadLockouts", ns.ReadLockouts)
        Changed()
    elseif event == "SPELL_UPDATE_COOLDOWN" or event == "BAG_UPDATE_COOLDOWN" then
        -- These come with every cast: at most one read every 10 seconds,
        -- and none in a fight (times may be withheld then anyway).
        if pendingKnown or (InCombatLockdown and InCombatLockdown()) then return end
        pendingKnown = true
        C_Timer.After(math.max(2, 10 - (GetTime() - lastKnown)), function()
            pendingKnown = false
            if InCombatLockdown and InCombatLockdown() then return end
            lastKnown = GetTime()
            ns.Try("ReadKnownCooldowns", ns.ReadKnownCooldowns)
            Changed()
        end)
    elseif not pendingRecipes then
        pendingRecipes = true
        C_Timer.After(1, function()
            pendingRecipes = false
            ns.Try("ReadRecipeCooldowns", ns.ReadRecipeCooldowns)
            ns.Try("ReadKnownCooldowns", ns.ReadKnownCooldowns)
            Changed()
        end)
    end
end)

-- For the Toolkit's "What should I do next?" page: every profession cooldown
-- that is ready, { name, who, mine }, this character's own first.
function AltGlance_ReadyCooldowns()
    local own, others = {}, {}
    local ok = pcall(function()
        for _, character in ipairs(ns.CooldownCharacters()) do
            for _, item in ipairs(character.cooldowns) do
                if item.ready then
                    local list = character.isCurrent and own or others
                    list[#list + 1] = { name = item.name, who = ns.DisplayName(character.record), mine = character.isCurrent and true or false }
                end
            end
        end
    end)
    if not ok then return {} end
    for _, item in ipairs(others) do own[#own + 1] = item end
    return own
end
