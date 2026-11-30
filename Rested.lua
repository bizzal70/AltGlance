local addonName, ns = ...

-- The "fully rested" notice: a character away long enough fills up their
-- rested experience (one and a half levels' worth) and gains no more until
-- they are played. AltGlance works out when each of your other characters
-- gets there and says so in chat, once each ("Fully rested: Bob (level
-- 23)"): at login, and every few minutes while you play. The list's Rested
-- column shows "full", and a character's tooltip says when they will be.
-- Characters at the highest level have no rested experience to fill.

local CAP = 1.5           -- levels of rested experience a character can hold
local NEAR = 0.005        -- close enough to count as full

-- Whether a character is full now (estimated while away).
function ns.IsFullyRested(record, isCurrent)
    if not record.xpMax or record.xpMax <= 0 then return false end
    local fraction = ns.Rested(record, isCurrent)
    return fraction >= CAP - NEAR
end

-- Seconds until a character away is full, or nil when already full, when
-- being played, or with no rested experience to fill.
function ns.SecondsToFullyRested(record, isCurrent)
    if isCurrent or not record.seen or not record.xpMax or record.xpMax <= 0 then return nil end
    local now = ns.Rested(record, false)
    if now >= CAP - NEAR then return nil end
    local perSecond = ns.RestedRate(record)
    if perSecond <= 0 then return nil end
    return (CAP - now) / perSecond
end

-- Says once which of your other characters have become fully rested since
-- they were last played. A character played again (a new `seen`) can be
-- told about again.
function ns.AnnounceFullyRested()
    if ns.db.restedAlert == false then return 0 end
    local current = ns.CurrentKey()
    local names = {}
    for key, record in pairs(ns.db.chars) do
        if key ~= current and record.seen and record.fullTold ~= record.seen and ns.IsFullyRested(record, false) then
            record.fullTold = record.seen
            names[#names + 1] = record.level and ("%s (level %d)"):format(ns.DisplayName(record), record.level) or ns.DisplayName(record)
        end
    end
    table.sort(names)
    if #names > 0 then ns.Print("Fully rested: " .. table.concat(names, ", ") .. ".") end
    return #names
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
    if not ns.db then return end
    if C_Timer and C_Timer.After then
        C_Timer.After(4, function() ns.Try("AnnounceFullyRested", ns.AnnounceFullyRested) end)
    end
    if C_Timer and C_Timer.NewTicker then
        C_Timer.NewTicker(300, function() ns.Try("AnnounceFullyRested", ns.AnnounceFullyRested) end)
    end
end)
