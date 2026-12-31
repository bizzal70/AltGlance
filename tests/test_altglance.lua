-- The game's side: whichever character is logged in.
-- Each character's faction (Alliance unless set).
UnitFactionGroup = function() return ME.faction or "Alliance" end
ME = {
    guid = "Player-1", name = "Mirabel", class = "Mage", classFile = "MAGE", level = 12, money = 23456,
    zone = "Elwynn Forest", xp = 500, xpMax = 2000, rested = 400, resting = true,
    professions = { [1] = { "Mining", 45, 75 }, [2] = { "Herbalism", 60, 75 } },
    bags = { [0] = { 16, 5 }, { 8, 2 }, { 0, 0 }, { 0, 0 }, { 0, 0 } },   -- bag -> { slots, free }
    items = { [0] = { { 2589, 20 }, { 2770, 4 } }, [1] = { [3] = { 2589, 6 } } },
}
PLAYER_GUID = ME.guid
UnitGUID = function() return ME.guid end
UnitName = function() return ME.name end
GetRealmName = function() return "Stonehold" end
UnitClass = function() return ME.class, ME.classFile end
UnitLevel = function() return ME.level end
GetMoney = function() return ME.money end
GetRealZoneText = function() return ME.zone end
UnitXP = function() return ME.xp end
UnitXPMax = function() return ME.xpMax end
GetXPExhaustion = function() return ME.rested end
IsResting = function() return ME.resting end
GetProfessions = function() return ME.professions[1] and 1 or nil, ME.professions[2] and 2 or nil end
GetProfessionInfo = function(index) local p = ME.professions[index]; return p[1], "icon", p[2], p[3] end
-- Item names for the fake links.
local ITEM_NAMES = { [2589] = "Linen Cloth", [2770] = "Copper Ore", [2771] = "Tin Ore", [765] = "Silverleaf" }
C_Container = {
    GetContainerNumSlots = function(bag) return ME.bags[bag] and ME.bags[bag][1] or 0 end,
    GetContainerNumFreeSlots = function(bag) return ME.bags[bag] and ME.bags[bag][2] or 0 end,
    -- ME.items[bag][slot] = { itemID, count }
    GetContainerItemInfo = function(bag, slot)
        local item = ME.items and ME.items[bag] and ME.items[bag][slot]
        if not item then return nil end
        return { itemID = item[1], stackCount = item[2],
            hyperlink = "|cffffffff|Hitem:" .. item[1] .. "::|h[" .. ITEM_NAMES[item[1]] .. "]|h|r" }
    end,
}
-- The item tooltip hook, and the lines it adds.
local tooltipHook
TooltipDataProcessor = { AddTooltipPostCall = function(kind, hook) if kind == "item" then tooltipHook = hook end end }
Enum.TooltipDataType = { Item = "item" }
RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
local tooltipLines = {}
rawset(GameTooltip, "AddLine", function(_, text) tooltipLines[#tooltipLines + 1] = text end)
rawset(GameTooltip, "AddDoubleLine", function(_, left, right) tooltipLines[#tooltipLines + 1] = left .. " = " .. right end)
local function Hover(itemID)
    tooltipLines = {}
    tooltipHook(GameTooltip, { id = itemID })
    return table.concat(tooltipLines, "\n")
end
-- What the addon prints in chat.
local printed = {}
print = function(m) printed[#printed + 1] = m end
C_ClassColor = { GetClassColor = function(classFile) if classFile == "MAGE" then return { r = 0.25, g = 0.78, b = 0.92 } end end }
-- The fake clock the addon reads; tests move it forward.
local clock = 1800000000
time = function() return clock end

-- Esc > Options > AddOns.
local settingsCategories = {}
Settings = {
    RegisterCanvasLayoutCategory = function(panel, name) return { panel = panel, name = name } end,
    RegisterAddOnCategory = function(category) settingsCategories[#settingsCategories + 1] = category end,
}
SettingsPanel = CreateFrame("Frame"); SettingsPanel:Hide()

local ns = LoadAddon(ADDON_DIR, "AltGlance")
local function check(cond, what) if not cond then error("CHECK FAILED: " .. what, 2) end; io.write("pass  ", what, "\n") end
local function near(a, b) return math.abs(a - b) < 0.0001 end

Fire("PLAYER_LOGIN")
check(AltGlanceDB == nil, "before its settings load, nothing is recorded")
Fire("ADDON_LOADED", "AltGlance"); Fire("PLAYER_LOGIN")
local me = ns.db.chars["Player-1"]
check(me and me.name == "Mirabel" and me.level == 12 and me.money == 23456 and me.zone == "Elwynn Forest" and me.classFile == "MAGE" and me.faction == "Alliance" and me.realm == "Stonehold", "logging in records the character")
check(#me.professions == 2 and me.professions[1].name == "Mining" and me.professions[1].level == 45 and me.professions[1].max == 75, "with their professions")
check(me.bagFree == 7 and me.bagTotal == 24, "and their free bag space")
check(me.rested == 400 and me.resting == true and me.seen == clock, "and their rested experience and when they were seen")
-- A new install (no saved data before) gets one welcome line, once.
local function PrintedCount(text)
    local n = 0
    for _, line in ipairs(printed) do if tostring(line):find(text, 1, true) then n = n + 1 end end
    return n
end
check(PrintedCount("Thanks for installing AltGlance") == 1 and ns.db.welcomed == true, "a new install gets a welcome line")
-- "How to use": first, once, for a new player (HowTo.lua).
do
    local page
    local function Heads() local all = {} for _, s in ipairs(page.steps) do local t = s.head:GetText() if t and t ~= "" then all[#all + 1] = t end end return table.concat(all, " / ") end
    local function Close() page:Hide(); page.__scripts.OnHide(page) end      -- the game says so when a window closes
    check(ns.db.howToDue == true, "how to use: due for a new install")
    SlashCmdList.ALTGLANCE("")
    page = ns.howToPage
    check(page and page:IsShown() and not AltGlanceWindow:IsShown() and not ns.db.howToDue, "how to use: first, before the list")
    check(Heads() == "Log in once on each character / Who has it? / Want to craft something? / Waiting for a transmute or a dungeon?"
        and page.steps[1].text:GetText():find("Only this one is known so far", 1, true), "how to use: with one character, how the others get in, and nothing about mail: " .. Heads())
    Close()
    check(AltGlanceWindow:IsShown(), "how to use: Got it goes on to the list")
    ns.db.chars["Player-0-TEST"], ns.db.itemTooltip = { name = "Other" }, false
    AltGlanceWindow.how.__scripts.OnClick(AltGlanceWindow.how)
    check(page:IsShown() and not AltGlanceWindow:IsShown() and Heads():find("Send materials", 1, true) and not Heads():find("Who has it", 1, true),
        "how to use: with a second one, the mail too; not the tooltips when they're off")
    ns.db.chars["Player-0-TEST"], ns.db.itemTooltip = nil, true
    -- The minimap button while the page is up: the same as Got it.
    ns.ToggleWindow()
    page.__scripts.OnHide(page)
    check(AltGlanceWindow:IsShown() and not page:IsShown(), "how to use: asked for the list meanwhile, the list comes")
    SlashCmdList.ALTGLANCE("")
end
-- Only one character known: the list says how the others get there.
SlashCmdList.ALTGLANCE("")
local hint
for _, f in ipairs(Frames()) do
    if rawget(f, "__text") == "Log in on your other characters once and they'll appear here." then hint = f end
end
check(hint and hint.__shown, "with only one character known, the list says to log in on the others")
SlashCmdList.ALTGLANCE("")

ME.money = 30000; Fire("PLAYER_MONEY")
ME.level = 13; Fire("PLAYER_LEVEL_UP")
ME.zone = "Westfall"; Fire("ZONE_CHANGED_NEW_AREA")
check(me.money == 30000 and me.level == 13 and me.zone == "Westfall", "money, level and zone are kept up to date as they change")

-- a value the game withholds must not wipe out what is known
local SECRET = {}
issecretvalue = function(v) return v == SECRET end
ME.money = SECRET; Fire("PLAYER_MONEY")
check(me.money == 30000, "a value the game withholds for a moment does not replace the known one")
ME.money = 30000
ME.rested = nil; Fire("UPDATE_EXHAUSTION")
check(me.rested == 0, "no rested experience is recorded as none")
ME.rested = 400; Fire("UPDATE_EXHAUSTION")

-- Logging out: Forever has already cleared money, experience, bags and
-- professions to 0 by then. That must not overwrite the real figures.
local real = { money = ME.money, xp = ME.xp, bags = ME.bags, professions = ME.professions }
ME.money, ME.xp, ME.xpMax = 0, 0, 0
ME.bags = { [0] = { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 } }
ME.professions = {}
Fire("PLAYER_LOGOUT")
check(me.money == 30000 and me.xp == 500 and me.bagTotal == 24 and #me.professions == 2,
    "logging out does not overwrite the character with the zeros the game reports then")
-- Just after logging in, before the bags have loaded, bag space is not wiped either.
Fire("BAG_UPDATE_DELAYED")
check(me.bagTotal == 24, "bags that have not loaded yet (no space at all) are not recorded as empty")
ME.money, ME.xp, ME.xpMax, ME.bags, ME.professions = real.money, real.xp, 2000, real.bags, real.professions
-- A second read a moment after logging in picks up figures that arrive late.
local before = #AFTERS
Fire("PLAYER_LOGIN")
check(#AFTERS > before, "logging in reads the character again a moment later")
ME.money = 31000
for i = before + 1, #AFTERS do AFTERS[i]() end
check(me.money == 31000, "and that later read is recorded")
ME.money = 30000; Fire("PLAYER_MONEY")

-- a second and third character
ME = {
    guid = "Player-2", name = "Tolan", class = "Hunter", classFile = "HUNTER", level = 10, money = 500, faction = "Horde",
    zone = "Dun Morogh", xp = 0, xpMax = 1000, rested = 0, resting = false, professions = {},
    bags = { [0] = { 16, 16 }, { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 } },
    items = { [0] = { { 2589, 5 } } },
}
clock = clock + 3600
Fire("PLAYER_LOGIN")
ME = {
    guid = "Player-3", name = "Aaron", class = "Warrior", classFile = "WARRIOR", level = 30, money = 1000000,
    zone = "Stormwind", xp = 100, xpMax = 10000, rested = 0, resting = true, professions = { [1] = { "Skinning", 150, 225 } },
    bags = { [0] = { 16, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 } },
}
clock = clock + 3600
Fire("PLAYER_LOGIN")

local list, total = ns.Characters()
check(#list == 3 and total == 30000 + 500 + 1000000, "every character is listed, with the total of their money")

-- "On my alts": what each character holds, in tooltips and /alts find
check(ns.db.chars["Player-1"].bagItems[2589] == 26 and ns.db.chars["Player-1"].bagItems[2770] == 4,
    "each character's bags are counted, stacks in different bags added up")
check(ns.db.chars["Player-2"].bagItems[2589] == 5 and ns.db.chars["Player-3"].bagItems ~= nil and next(ns.db.chars["Player-3"].bagItems) == nil,
    "a character with empty bags has nothing counted")
check(ns.db.itemLinks[2589]:find("Linen Cloth", 1, true), "item links are kept for their names")
-- Aaron, being played, opens the bank: the bank and its bags are read while it is open.
ME.bags[-1] = { 28, 26 }; ME.bags[6] = { 10, 9 }
ME.items = { [-1] = { { 2589, 12 }, { 765, 3 } }, [6] = { [4] = { 2771, 7 } } }
Fire("BAG_UPDATE_DELAYED")
check(ns.db.chars["Player-3"].bankItems == nil, "the bank is not read while it is closed")
Fire("BANKFRAME_OPENED")
local aaron = ns.db.chars["Player-3"]
check(aaron.bankItems and aaron.bankItems[2589] == 12 and aaron.bankItems[765] == 3 and aaron.bankItems[2771] == 7 and aaron.bankSeen == clock,
    "opening the bank reads it, bank bags included")
check(next(aaron.bagItems) == nil, "bank items are not counted as carried")
ME.items[-1][1] = { 2589, 2 }
local timersBefore = #AFTERS
Fire("PLAYERBANKSLOTS_CHANGED"); Fire("PLAYERBANKSLOTS_CHANGED"); Fire("PLAYERBANKSLOTS_CHANGED")
check(#AFTERS == timersBefore + 1 and aaron.bankItems[2589] == 12, "several bank slot changes at once are read once, after the last")
local fn = table.remove(AFTERS); fn()
check(aaron.bankItems[2589] == 2, "taking items out of the open bank is kept up to date")
Fire("BANKFRAME_CLOSED")
ME.items[-1][1] = nil; Fire("BAG_UPDATE_DELAYED")
check(aaron.bankItems[2589] == 2, "once closed, the bank is remembered as it was")
-- Hovering over Linen Cloth
local text = Hover(2589)
check(text:find("On your characters here:", 1, true) and text:find("Mirabel = 26", 1, true) and not text:find("Tolan", 1, true)
    and text:find("Aaron = 2 (bank)", 1, true) and text:find("Total = 28", 1, true),
    "the item tooltip lists each character on this realm and faction, and their total: " .. text)
check(text:find("+5 on your other realms or the other faction", 1, true), "what the other faction holds is one line, not in the total")
check(text:find("Mirabel") < text:find("Aaron"), "most first")
check(text:find("PlusManz%-Alliance"), "with each character's faction crest")
ME.items[0] = { { 765, 1 } }; Fire("BAG_UPDATE_DELAYED")
check(Hover(765):find("Aaron = 4 (bags 1, bank 3)", 1, true), "bags and bank are told apart")
check(not Hover(765):find("Total", 1, true), "one character: no total line")
check(Hover(12345) == "", "an item nobody holds adds nothing")
check(Hover(SECRET) == "" and Hover(nil) == "", "an item the game withholds adds nothing, without an error")
SlashCmdList.ALTGLANCE("tooltip")
check(Hover(2589) == "" and not ns.db.itemTooltip, "/alts tooltip turns the lines off")
SlashCmdList.ALTGLANCE("tooltip")
check(Hover(2589) ~= "", "and on again")
-- /alts find
local found = ns.FindItems("ore")
check(#found == 2 and found[1].name == "Copper Ore" and found[2].name == "Tin Ore", "/alts find matches part of a name, ignoring case")
printed = {}
SlashCmdList.ALTGLANCE("find LINEN")
check(#printed == 1 and printed[1]:find("Linen Cloth", 1, true) and printed[1]:find("Mirabel 26, Aaron 2 (bank), +5 on other realms or the other faction", 1, true),
    "/alts find prints who holds it here, and what the other faction has: " .. tostring(printed[1]))
printed = {}
SlashCmdList.ALTGLANCE("find dragonscale")
check(#printed == 1 and printed[1]:find("None of your characters", 1, true), "and says so when nobody has it")
SlashCmdList.ALTGLANCE("find")
ME.items = nil; ME.bags[-1] = nil; ME.bags[6] = nil
check(list[1].name == "Aaron" and list[2].name == "Mirabel" and list[3].name == "Tolan", "sorted by level, highest first, to begin with")
check(list[1].isCurrent and not list[2].isCurrent, "and the one being played is marked")

-- rested experience grows while a character is away
local fraction, estimated = ns.Rested(ns.db.chars["Player-1"], false)
check(estimated and near(fraction, 0.2 + 7200 * 0.05 / (8 * 3600)), "a resting character's rested bonus is estimated to have grown while away")
clock = clock + 400 * 3600
fraction = ns.Rested(ns.db.chars["Player-1"], false)
check(near(fraction, 1.5), "but never past one and a half levels")
local outdoors = ns.Rested(ns.db.chars["Player-2"], false)
local inInn = ns.Rested({ xpMax = 1000, rested = 0, resting = true, seen = ns.db.chars["Player-2"].seen }, false)
check(outdoors > 0 and near(math.min(1.5, outdoors * 4), inInn), "and a quarter as fast out in the world")
fraction, estimated = ns.Rested(ns.db.chars["Player-3"], true)
check(not estimated and fraction == 0, "the character being played shows the exact figure")
clock = clock - 400 * 3600

check(ns.Money(1234567) == "123g 45s 67c" and ns.Ago(clock - 7200) == "2 h ago" and ns.Ago(clock - 3 * 86400) == "3 days ago", "money and elapsed time are written plainly")

-- the window
SlashCmdList.ALTGLANCE("")
check(AltGlanceWindow:IsShown(), "/alts opens the list")
check(not hint.__shown, "with more characters known, that line is gone")
local shown = {}
for _, f in ipairs(Frames()) do
    if rawget(f, "cells") and f.__shown then shown[#shown + 1] = f end
end
check(#shown == 3 and shown[1].cells.name.__text == "Aaron" and shown[2].cells.level.__text == "13", "one row per character, in order")
check(shown[2].cells.professions.__text == "Mine 45, Herb 60" and shown[2].cells.bags.__text == "7 / 24", "showing professions (short names) and bag space")
check(shown[1].cells.seen.__text == "now" and shown[2].cells.seen.__text == "2 h ago", "and when each was last played")
check(shown[1].cells.money.__text == "100g" and shown[3].cells.money.__text == "5s", "and their money")
check(shown[2].cells.rested.__text:sub(1, 1) == "~", "an estimated rested figure is marked as approximate")
for _, row in ipairs(shown) do row.__scripts.OnEnter(row) end

-- Horde or Alliance at a glance: the faction's crest before the name, the
-- row faintly tinted red or blue, and each faction's gold in the footer.
check(shown[1].faction.__texture:find("PlusManz%-Alliance") and shown[3].faction.__texture:find("PlusManz%-Horde"),
    "each row shows its faction's crest")
check(shown[3].tint.__rgba[1] > shown[3].tint.__rgba[3] and shown[1].tint.__rgba[3] > shown[1].tint.__rgba[1],
    "and is tinted red for the Horde, blue for the Alliance")
local footer
for _, f in ipairs(Frames()) do
    local text = rawget(f, "__text")
    if text and text:find("Total:", 1, true) then footer = text end
end
check(footer and footer:find("Horde on this realm: 1 character, 5s", 1, true) and footer:find("Alliance on this realm: 2 characters, 103g", 1, true),
    "the footer shows each faction's characters and gold on this realm, which cannot cross realms or factions: " .. tostring(footer))

-- Send materials at the mailbox, and the bank alt. Aaron (Alliance) is
-- being played; Mirabel is Alliance on the same realm, Tolan is Horde.
local CATEGORY = { [774] = { 7, 11 }, [818] = { 7, 11 }, [999] = { 7, 11 }, [6271] = { 9, 2 }, [6272] = { 9, 2 }, [1000] = { 2, 7 }, [1001] = { 4, 2 }, [1002] = { 4, 1 }, [2770] = { 7, 7 }, [2771] = { 7, 7 }, [765] = { 7, 9 }, [2318] = { 7, 6 }, [2589] = { 7, 5 }, [117] = { 0, 5 } }
C_Item = C_Item or {}
C_Item.GetItemInfoInstant = function(id) local c = CATEGORY[id]; if c then return id, "", "", "", 0, c[1], c[2] end end
ITEM_NAMES[2318], ITEM_NAMES[117] = "Light Leather", "Tough Jerky"
ITEM_NAMES[1000], ITEM_NAMES[1001], ITEM_NAMES[1002] = "Green Sword", "Blue Vest", "Gray Boots"
ITEM_NAMES[999] = "Some Reagent"
ITEM_NAMES[774], ITEM_NAMES[818], ITEM_NAMES[6271], ITEM_NAMES[6272] = "Malachite", "Tigerseye", "Pattern: Red Linen Vest", "Pattern: Bound"
C_Container.GetContainerItemInfo = function(bag, slot)
    local item = ME.items and ME.items[bag] and ME.items[bag][slot]
    if not item then return nil end
    return { itemID = item[1], stackCount = item[2], isBound = item.bound, quality = item.quality,
        hyperlink = "|cffffffff|Hitem:" .. item[1] .. "::|h[" .. ITEM_NAMES[item[1]] .. "]|h|r" }
end
local cursor, attached, sentMails, timers = nil, {}, {}, {}
C_Container.PickupContainerItem = function(bag, slot) cursor = { bag = bag, slot = slot } end
ClickSendMailItemButton = function(index) if cursor then attached[index] = cursor; cursor = nil end end
CursorHasItem = function() return cursor ~= nil end
ClearCursor = function() cursor = nil end
GetSendMailItem = function(index) if attached[index] then return "item" end end
GetSendMailPrice = function() local n = 0; for _ in pairs(attached) do n = n + 1 end; return 30 * n end
SendMail = function(to, subject)
    local stacks = 0
    for _, a in pairs(attached) do ME.items[a.bag][a.slot] = nil; stacks = stacks + 1 end
    sentMails[#sentMails + 1] = { to = to, subject = subject, stacks = stacks }
    attached = {}
end
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
local function RunTimers() local t = timers; timers = {}; for _, fn in ipairs(t) do fn() end end
local nameBox = { text = "" }
function nameBox:GetText() return self.text end
function nameBox:SetText(t) self.text = t end
SendMailNameEditBox = nameBox
ME.bags[1] = { 16, 0 }
ME.items = { [0] = { { 2770, 20 }, { 765, 5 }, { 2318, 8 }, { 2589, 10 }, { 117, 4 }, { 2770, 20, bound = true } }, [1] = {} }
for slot = 1, 10 do ME.items[1][slot] = { 2771, 5 } end
Fire("BAG_UPDATE_DELAYED")
-- Forever's full names: first and last. Learned when a character is played.
GetUnitName = function(unit, withRealm) return ME.name .. " " .. (ME.surname or "Stone") end
Fire("PLAYER_ENTERING_WORLD")
check(ns.db.chars["Player-3"].fullName == "Aaron Stone", "the full name (first and last) is recorded")
GetUnitName = nil
UnitName = function() return ME.name, "Ashford" end
Fire("PLAYER_ENTERING_WORLD")
ns.db.chars["Player-3"].fullName = nil; Fire("PLAYER_ENTERING_WORLD")
check(ns.db.chars["Player-3"].fullName == "Aaron Ashford", "without GetUnitName, it is the first name and UnitName's second value")
ns.db.chars["Player-3"].fullName = "Aaron Stone"
UnitName = function() return ME.name end
Fire("MAIL_SHOW")
local panel = ns.mailPanel
check(#ns.MailRecipients() == 0, "a character whose full name is not known yet is not offered (mail only goes to full names)")
ns.RefreshMailPanel()
check(panel.questNote:GetText():find("Log in to Mirabel", 1, true) ~= nil, "and the panel says why nobody is offered: " .. tostring(panel.questNote:GetText()))
ns.db.chars["Player-1"].fullName = "Mirabel Brightwater"
ns.db.chars["Player-2"].fullName = "Tolan Oakheart"
ns.RefreshMailPanel()
check(panel and panel:IsShown(), "opening the mailbox shows the Send materials panel")
local list = ns.MailRecipients()
check(#list == 1 and list[1].record.fullName == "Mirabel Brightwater", "only characters this one can mail are offered: same realm and faction")
check(#ns.MaterialsToSend() == 14, "ore, herbs, leather and cloth are picked up; food and soulbound items are not")
do
    local id = ns.MaterialsToSend()[1].id
    JunkMate_IsKept = function(what) return what == id end
    local clean = true
    for _, item in ipairs(ns.MaterialsToSend()) do if item.id == id then clean = false end end
    check(clean and #ns.MaterialsToSend() < 14, "what you keep in JunkMate is never sent")
    JunkMate_IsKept = function() error("different") end
    check(#ns.MaterialsToSend() == 14, "JunkMate misbehaving changes nothing")
    JunkMate_IsKept = nil
end
-- Forever's GetRealmName can come back empty: the realm is then taken from
-- another character on the same realm server (the number in the GUID).
do
    local chars = ns.db.chars
    chars["Player-77-0A"] = { name = "Rowan", fullName = "Rowan Stonefield", realm = "", faction = "Alliance" }
    chars["Player-77-0B"] = { name = "Elowen", fullName = "Elowen Stonefield", realm = "CAMWOW Realm 10", faction = "Alliance" }
    chars["Player-78-0C"] = { name = "Farley", fullName = "Farley Stonefield", realm = "CAMWOW Realm 9", faction = "Alliance" }
    check(ns.RealmOf("Player-77-0A", chars["Player-77-0A"]) == "CAMWOW Realm 10", "an empty realm name is filled in from a character on the same realm server")
    chars["Player-77-0A"].realm = "CAMWOWRealm10"
    check(ns.RealmOf("Player-77-0A", chars["Player-77-0A"]) == "CAMWOW Realm 10"
        and ns.CanMail(chars["Player-77-0A"], "Player-77-0A", "Player-77-0B", chars["Player-77-0B"]),
        "a realm name spelt differently (no spaces) still counts as the same realm, by the server number")
    chars["Player-77-0A"].realm = ""
    check(ns.CanMail(chars["Player-77-0A"], "Player-77-0A", "Player-77-0B", chars["Player-77-0B"])
        and not ns.CanMail(chars["Player-77-0A"], "Player-77-0A", "Player-78-0C", chars["Player-78-0C"]),
        "so a character with no realm name can still mail its alts on that realm, and not those elsewhere")
    local realGuid, realRealm = UnitGUID, GetRealmName
    UnitGUID = function() return "Player-77-0A" end
    GetRealmName = function() return "" end
    ns.db.bankAlt["CAMWOW Realm 10|Alliance"] = "Player-77-0B"
    check(ns.BankAlt() == "Player-77-0B", "and finds the bank alt set for that realm")
    Fire("PLAYER_ENTERING_WORLD")
    check(chars["Player-77-0A"].realm == nil, "an empty realm name from the game is not saved")
    UnitGUID, GetRealmName = realGuid, realRealm
    chars["Player-77-0A"], chars["Player-77-0B"], chars["Player-78-0C"] = nil, nil, nil
    ns.db.bankAlt["CAMWOW Realm 10|Alliance"] = nil
end
-- Materials a quest asks for stay in the bags.
C_QuestLog = {
    GetNumQuestLogEntries = function() return 2, 1 end,
    GetInfo = function(index)
        if index == 1 then return { isHeader = true, title = "Elwynn Forest" } end
        return { questID = 77, title = "Linen for the Tailor" }
    end,
    GetQuestObjectives = function()
        return { { text = "4/6 Linen Cloth", type = "item", numRequired = 6 }, { text = "2/8 Wolves slain", type = "monster", numRequired = 8 } }
    end,
}
local materials, kept = ns.MaterialsToSend()
local hasLinen = false
for _, m in ipairs(materials) do if m.id == 2589 then hasLinen = true end end
check(#materials == 13 and not hasLinen and kept["Linen Cloth"] == 10, "cloth a quest in the log asks for is kept, not mailed")
ns.RefreshMailPanel()
check(panel.questNote.__text == "Kept for quests: Linen Cloth x10", "and the panel says what was kept: " .. tostring(panel.questNote.__text))
do
    -- What this character's own professions use (JunkMate says) isn't mailed away.
    local ownID = materials[1].id
    JunkMate_OwnUse = function(id) if id == ownID then return "Blacksmithing" end end
    local again, _, _, _, forCrafts = ns.MaterialsToSend()
    local stillSent = false
    for _, m in ipairs(again) do if m.id == ownID then stillSent = true end end
    local keptName = next(forCrafts)
    check(not stillSent and keptName and forCrafts[keptName].profession == "Blacksmithing",
        "materials this character's own profession uses stay in the bags")
    ns.RefreshMailPanel()
    check(panel.questNote.__text:find("Kept for your Blacksmithing: ", 1, true) and panel.questNote.__text:find("Kept for quests: Linen Cloth x10", 1, true),
        "and the panel says so, under the quest line: " .. tostring(panel.questNote.__text))
    -- A note that wraps to several lines pushes Send (and the panel's edge) down.
    local shortTop = panel.sendTop
    panel.questNote.GetStringHeight = function() return 64 end
    ns.RefreshMailPanel()
    check(panel.sendTop == panel.noteTop - 64 - 10 and panel.sendTop < shortTop,
        "a long note moves the Send button below it: " .. tostring(panel.sendTop))
    panel.questNote.GetStringHeight = nil
    JunkMate_OwnUse = nil
    ns.RefreshMailPanel()
end
do
    -- Chat says what was kept and why, and any quest goal it could not read.
    local realObjectives = C_QuestLog.GetQuestObjectives
    C_QuestLog.GetQuestObjectives = function()
        local list = realObjectives()
        list[#list + 1] = { text = "Bring the strange thing", type = "item" }
        return list
    end
    local _, keptNow, needs, unread = ns.MaterialsToSend()
    check(needs["Linen Cloth"] == 6 and #unread == 1 and unread[1] == "Bring the strange thing",
        "a quest goal whose text cannot be read is noted, not guessed at")
    local before = #printed
    ns.ReportQuestKept(keptNow, needs, unread)
    check(printed[before + 1]:find("Kept 10 Linen Cloth in your bags: a quest in your log asks for 6.", 1, true) ~= nil,
        "chat says what was kept back for a quest, and why: " .. tostring(printed[before + 1]))
    check(printed[before + 2]:find("Could not read the quest goal \"Bring the strange thing\"", 1, true) ~= nil
        and printed[before + 2]:find("github.com/bizzal70/AltGlance/issues", 1, true) ~= nil,
        "and says when a quest goal could not be read: " .. tostring(printed[before + 2]))
    -- Pressing Send says it too.
    local realFrame = SendMailFrame
    SendMailFrame = { IsShown = function() return false end }
    before = #printed
    ns.SendNextMail()
    check(printed[before + 1] and printed[before + 1]:find("Kept 10 Linen Cloth", 1, true) ~= nil, "pressing Send says what is kept back for quests")
    SendMailFrame = realFrame
    C_QuestLog.GetQuestObjectives = realObjectives
end
-- 0.17.3: a French quest goal ("Tissu de lin : 4/6") is read without the
-- space before the colon, also when it is a no-break space.
do
    local realObjectives = C_QuestLog.GetQuestObjectives
    C_QuestLog.GetQuestObjectives = function()
        return { { text = "Tissu de lin : 4/6", type = "item", numRequired = 6 },
            { text = "Fer" .. string.char(194, 160) .. ": 1/3", type = "item", numRequired = 3 },
            { text = "  Linen Cloth: 4/5", type = "item", numRequired = 5 },
            { text = "2/4 Soie ", type = "item", numRequired = 4 } }
    end
    local _, _, needs, unread = ns.MaterialsToSend()
    check(needs["Tissu de lin"] == 6 and needs["Tissu de lin "] == nil, "a French quest goal's item name has no trailing space")
    check(needs["Fer"] == 3, "nor a trailing no-break space")
    check(needs["Linen Cloth"] == 5 and needs["Soie"] == 4 and #unread == 0, "English goals read as before")
    C_QuestLog.GetQuestObjectives = realObjectives
end
-- Two stacks of tin, five each, and a quest wanting 8: both stay; wanting 5, one stays and the rest go.
C_QuestLog = nil
local tinWanted = 8
GetNumQuestLogEntries = function() return 1 end
GetNumQuestLeaderBoards = function() return 2 end
GetQuestLogLeaderBoard = function(objective)
    if objective == 1 then return "Tin Ore: 0/" .. tinWanted, "item", false end
    return "Defias Thug slain: 3/10", "monster", false
end
materials, kept = ns.MaterialsToSend()
check(#materials == 12 and kept["Tin Ore"] == 10, "with the original game's quest log, enough stacks are kept to cover the quest")
tinWanted = 5
materials, kept = ns.MaterialsToSend()
check(#materials == 13 and kept["Tin Ore"] == 5, "and only as many stacks as it takes")
GetQuestLogLeaderBoard = function() error("something this client does differently") end
check(#ns.MaterialsToSend() == 14, "a surprise from the quest log keeps nothing back, without an error")
GetNumQuestLogEntries, GetNumQuestLeaderBoards, GetQuestLogLeaderBoard = nil, nil, nil
ns.RefreshMailPanel()
check(panel.questNote.__text == "", "with no quests wanting anything, the note is empty")
panel.toggles.cloth.__scripts.OnClick(panel.toggles.cloth)
check(#ns.MaterialsToSend() == 13 and not ns.db.mailKinds.cloth, "a kind can be turned off")
check(nameBox.text == "", "with no bank alt, the To box is left empty")
-- Making Mirabel the bank alt fills in the To box.
panel.bank.__scripts.OnClick(panel.bank)
check(ns.BankAlt() == "Player-1" and nameBox.text == "Mirabel Brightwater", "Make Mirabel my bank alt fills her name in on Send Mail")
-- Sending: 12 stacks a mail, the rest after the first has gone.
GetMoney = function() return 100000 end
-- On the Inbox page: AltGlance does not click Blizzard's tab for you (blocked in Forever).
SendMailFrame = { IsShown = function() return false end }
panel.send.__scripts.OnClick(panel.send)
check(#sentMails == 0 and printed[#printed]:find("Open the Send Mail tab first", 1, true), "on the Inbox page it asks you to open Send Mail instead of switching tabs itself")
SendMailFrame = { IsShown = function() return true end }
panel.send.__scripts.OnClick(panel.send)
check(#sentMails == 1 and sentMails[1].to == "Mirabel Brightwater" and sentMails[1].stacks == 12 and sentMails[1].subject == "Materials", "Send mails the first 12 stacks to Mirabel")
Fire("MAIL_SEND_SUCCESS"); RunTimers()
check(#sentMails == 2 and sentMails[2].stacks == 1, "then the rest once the first has gone")

Fire("MAIL_SEND_SUCCESS"); RunTimers()
check(#sentMails == 2 and printed[#printed]:find("Sent 13 stacks in 2 mails to Mirabel", 1, true), "and says what was sent: " .. tostring(printed[#printed]))
check(ME.items[0][4] ~= nil and ME.items[0][6] ~= nil, "the cloth (turned off) and the soulbound ore stay")
-- After an ordinary mail the To box is filled in again.
nameBox.text = ""
Fire("MAIL_SEND_SUCCESS"); RunTimers()
check(nameBox.text == "Mirabel Brightwater", "after a mail is sent, the bank alt's name is filled in again")
-- In gamepad mode the To box is never typed into (the game blocks gamepad steps after).
nameBox.text = ""
C_GamePad = { IsEnabled = function() return true end }
Fire("MAIL_SHOW")
check(nameBox.text == "", "in gamepad mode the bank alt name is not typed into Blizzard's To box")
C_GamePad = nil
nameBox.text = "Someone"
Fire("MAIL_SHOW")
check(nameBox.text == "Someone", "a name you typed is never replaced")
-- Not enough money for postage: nothing goes.
panel.toggles.cloth.__scripts.OnClick(panel.toggles.cloth)
GetMoney = function() return 10 end
panel.send.__scripts.OnClick(panel.send)
check(#sentMails == 2 and printed[#printed]:find("Not enough money for the postage", 1, true), "without money for postage nothing is sent")
attached = {}
-- Something already on the mail: it waits.
GetMoney = function() return 100000 end
attached[1] = { bag = 0, slot = 4 }
panel.send.__scripts.OnClick(panel.send)
check(#sentMails == 3 and sentMails[3].to == "Mirabel Brightwater" and sentMails[3].stacks == 1 and sentMails[3].subject == "Items",
    "items you put on the mail yourself: Send mails that mail to the bank alt")
Fire("MAIL_SEND_SUCCESS"); RunTimers()
-- ...but never one with money or C.O.D. on it.
attached[1] = { bag = 0, slot = 1 }
GetSendMailMoney = function() return 500 end
panel.send.__scripts.OnClick(panel.send)
check(#sentMails == 3 and printed[#printed]:find("money or C.O.D.", 1, true), "a mail with money on it is left for the mailbox's own Send")
GetSendMailMoney = nil
attached = {}
-- /alts bank
SlashCmdList.ALTGLANCE("bank")
check(printed[#printed]:find("Mirabel Brightwater is your bank alt", 1, true), "/alts bank says who the bank alt is")
SlashCmdList.ALTGLANCE("bank tol")
check(printed[#printed]:find("another realm or faction", 1, true) and ns.BankAlt() == "Player-1", "a character of the other faction cannot be the bank alt")
SlashCmdList.ALTGLANCE("bank off")
check(ns.BankAlt() == nil, "/alts bank off clears it")
SlashCmdList.ALTGLANCE("bank mira")
check(ns.BankAlt() == "Player-1", "/alts bank <name> sets it")
-- Other trade goods: off until turned on; whatever no other kind claims.
ITEM_NAMES[4363], ITEM_NAMES[2678] = "Copper Modulator", "Mild Spices"
CATEGORY[4363], CATEGORY[2678] = { 7, 1 }, { 7, 8 }
ME.items[0] = { { 4363, 1 }, { 2678, 4 }, { 774, 2 }, { 2770, 5 }, { 6291, 3 } }
ITEM_NAMES[6291] = "Raw Brilliant Smallfish"; CATEGORY[6291] = { 7, 8 }
for _, key in ipairs({ "ore", "herb", "leather", "cloth" }) do ns.db.mailKinds[key] = false end
check(#ns.MaterialsToSend() == 0, "other trade goods are never sent unless turned on")
panel.toggles.other.__scripts.OnClick(panel.toggles.other)
local others = ns.MaterialsToSend()
check(#others == 2 and others[1].id == 4363 and others[2].id == 2678, "Other trade goods: parts and spices; not gems, ore or fish, even with those kinds off")
panel.toggles.other.__scripts.OnClick(panel.toggles.other)
for _, key in ipairs({ "ore", "herb", "leather", "cloth" }) do ns.db.mailKinds[key] = true end
-- Fishing catch: off until turned on; raw fish and named catches, not meat.
ITEM_NAMES[6291], ITEM_NAMES[6358], ITEM_NAMES[2677], ITEM_NAMES[7973] = "Raw Brilliant Smallfish", "Oily Blackmouth", "Boar Ribs", "Big-mouth Clam"
CATEGORY[6291], CATEGORY[6358], CATEGORY[2677], CATEGORY[7973] = { 7, 8 }, { 7, 8 }, { 7, 8 }, { 15, 0 }
ME.items[0] = { { 6291, 12 }, { 6358, 3 }, { 2677, 5 }, { 7973, 2 } }
check(#ns.MaterialsToSend() == 0 and not ns.db.mailKinds.fish, "fishing catch is never sent unless turned on")
panel.toggles.fish.__scripts.OnClick(panel.toggles.fish)
local caught = ns.MaterialsToSend()
check(#caught == 3 and caught[1].id == 6291 and caught[2].id == 6358 and caught[3].id == 7973, "Fishing catch: raw fish, Oily Blackmouth and clams; not the boar ribs")
panel.toggles.fish.__scripts.OnClick(panel.toggles.fish)
-- Gems and recipes: off until turned on; soulbound recipes never.
panel.toggles.disenchant.__scripts.OnClick(panel.toggles.disenchant)
ME.items[0] = { { 774, 7 }, { 818, 1 }, { 6271, 1 }, { 6272, 1, bound = true }, { 999, 3 } }
check(#ns.MaterialsToSend() == 0 and not ns.db.mailKinds.gems and not ns.db.mailKinds.recipes, "gems and recipes are never sent unless turned on")
panel.toggles.gems.__scripts.OnClick(panel.toggles.gems)
check(#ns.MaterialsToSend() == 2, "Gems: Malachite and Tigerseye, filed by Forever under trade goods Other, are known by ID; other Other goods are not")
panel.toggles.recipes.__scripts.OnClick(panel.toggles.recipes)
local found = ns.MaterialsToSend()
check(#found == 3 and found[3].id == 6271, "Recipes & patterns: ones not yet soulbound")
panel.toggles.gems.__scripts.OnClick(panel.toggles.gems)
panel.toggles.recipes.__scripts.OnClick(panel.toggles.recipes)
panel.toggles.disenchant.__scripts.OnClick(panel.toggles.disenchant)
-- Gear to disenchant: off until turned on; then green to purple gear not yet soulbound.
ME.items[0] = { { 1000, 1, quality = 2 }, { 1001, 1, quality = 3, bound = true }, { 1002, 1, quality = 0 } }
ME.items[1] = {}
check(#ns.MaterialsToSend() == 0 and not ns.db.mailKinds.disenchant, "gear is never sent unless Gear to disenchant is turned on")
panel.toggles.disenchant.__scripts.OnClick(panel.toggles.disenchant)
local gearList = ns.MaterialsToSend()
check(#gearList == 1 and gearList[1].id == 1000, "turned on: green, blue and purple gear not yet soulbound; not bound gear, not gray")
SecondOpinion_PlanMatch = function(link) return link:find("item:1000:", 1, true) and { "Meets your plan" } or nil end
check(#ns.MaterialsToSend() == 0, "gear your SecondOpinion plan wants worn is never sent")
SecondOpinion_PlanMatch = nil
panel.send.__scripts.OnClick(panel.send)
check(#sentMails == 4 and sentMails[4].to == "Mirabel Brightwater" and sentMails[4].stacks == 1, "and it is mailed to the bank alt")
Fire("MAIL_SEND_SUCCESS"); RunTimers()
-- The last check before a mail goes: if the chosen character turns out
-- to be on the other faction, nothing is sent.
ME.items[0] = { { 2770, 20 } }
ns.db.chars["Player-1"].faction = "Horde"
local before = #sentMails
local target = { key = "Player-1", record = ns.db.chars["Player-1"] }
local realTarget = ns.MailTarget
ns.MailTarget = function() return target, { target }, 1 end
ns.SendNextMail()
ns.MailTarget = realTarget
check(#sentMails == before and printed[#printed]:find("Not sent", 1, true), "right before sending, a character of the other faction is refused: " .. tostring(printed[#printed]))
ns.db.chars["Player-1"].faction = "Alliance"
attached = {}
-- The mail window is put in place a moment after the mailbox opens: the panel follows its edge.
local mailRight = 1900
MailFrame = { IsShown = function() return true end, GetRight = function() return mailRight end, GetTop = function() return 700 end, GetEffectiveScale = function() return 1 end }
local placedAt
rawset(panel, "SetPoint", function(_, a, b, c, x, y) placedAt = x end)
panel.__scripts.OnUpdate(panel)
check(placedAt == 1906, "the panel sits at the mail window's right edge")
mailRight = 400; panel.__scripts.OnUpdate(panel)
check(placedAt == 406, "and follows it when Blizzard moves the window into place")
-- On a short screen (a handheld's), a tall panel moves up rather than run off the bottom.
local placedY
rawset(panel, "SetPoint", function(_, a, b, c, x, y) placedAt, placedY = x, y end)
MailFrame.GetTop = function() return 300 end
rawset(panel, "GetHeight", function() return 520 end)
panel.__scripts.OnUpdate(panel)
check(placedY == 524, "a panel taller than the room below the mailbox's top moves up to fit: " .. tostring(placedY))
MailFrame.GetTop = function() return 700 end
panel.__scripts.OnUpdate(panel)
check(placedY == 700, "and sits level with the mailbox when there's room: " .. tostring(placedY))
rawset(panel, "GetHeight", nil)
-- A note that grows the panel re-fits it to the screen.
local fitted = 0
local realFit = ns.FitWindow
ns.FitWindow = function() fitted = fitted + 1 end
panel.fittedHeight = nil
ns.FitMailNote()
check(fitted == 1, "when the note changes the panel's height, it is fitted to the screen again")
ns.FitMailNote()
check(fitted == 1, "but not again while the height stays the same")
ns.FitWindow = realFit
-- "What to send" folds into one line: the rows hide and the panel gets shorter.
do
    local savedKinds = {}
    for key, on in pairs(ns.db.mailKinds) do savedKinds[key] = on end
    for _, kind in ipairs(ns.MAIL_KINDS) do ns.db.mailKinds[kind.key] = true end
    ns.db.mailKindsFolded = nil
    panel:Show()
    ns.RefreshMailPanel()
    local openHeight = panel.fittedHeight
    check(panel.kinds.label.__text == "All " .. #ns.MAIL_KINDS .. " kinds" and panel.kinds.state.__text == "Done"
        and panel.toggleList[1]:IsShown(), "unfolded at first: the rows show, and the line says all kinds are on: " .. tostring(panel.kinds.label.__text))
    panel.kinds.__scripts.OnClick(panel.kinds)
    check(ns.db.mailKindsFolded and not panel.toggleList[1]:IsShown() and panel.kinds.state.__text == "Change",
        "tapping it folds the rows away, and it offers Change")
    check(panel.fittedHeight == openHeight - 32 * #ns.MAIL_KINDS,
        "folded, the panel is shorter by all the rows: " .. tostring(openHeight) .. " to " .. tostring(panel.fittedHeight))
    ns.db.mailKinds.gems, ns.db.mailKinds.fish = false, false
    ns.RefreshMailPanel()
    check(panel.kinds.label.__text:find(("%d of %d (not "):format(#ns.MAIL_KINDS - 2, #ns.MAIL_KINDS), 1, true)
        and panel.kinds.label.__text:find("Gems", 1, true), "with two off, the line names them: " .. tostring(panel.kinds.label.__text))
    panel.kinds.label.GetStringWidth = function() return 400 end
    ns.RefreshMailPanel()
    check(panel.kinds.label.__text == ("%d of %d kinds"):format(#ns.MAIL_KINDS - 2, #ns.MAIL_KINDS), "names too long for the line give just the count: " .. tostring(panel.kinds.label.__text))
    panel.kinds.label.GetStringWidth = nil
    ns.db.mailKinds.cloth, ns.db.mailKinds.herb = false, false
    ns.RefreshMailPanel()
    check(panel.kinds.label.__text == ("%d of %d kinds"):format(#ns.MAIL_KINDS - 4, #ns.MAIL_KINDS), "with more off, just the count: " .. tostring(panel.kinds.label.__text))
    panel.kinds.__scripts.OnClick(panel.kinds)
    check(not ns.db.mailKindsFolded and panel.toggleList[1]:IsShown() and panel.fittedHeight == openHeight, "and tapping again unfolds them")
    -- All on / All off.
    check(panel.allKinds.label.__text == "All on", "with some off, the button offers All on")
    panel.allKinds.__scripts.OnClick(panel.allKinds)
    local allOn = true
    for _, kind in ipairs(ns.MAIL_KINDS) do if not ns.db.mailKinds[kind.key] then allOn = false end end
    check(allOn and panel.allKinds.label.__text == "All off" and panel.kinds.label.__text == "All " .. #ns.MAIL_KINDS .. " kinds",
        "All on turns every kind on, and then offers All off")
    panel.allKinds.__scripts.OnClick(panel.allKinds)
    local anyOn = false
    for _, kind in ipairs(ns.MAIL_KINDS) do if ns.db.mailKinds[kind.key] then anyOn = true end end
    check(not anyOn and panel.kinds.label.__text == "Nothing: all kinds off", "All off turns every kind off")
    for key in pairs(ns.db.mailKinds) do ns.db.mailKinds[key] = savedKinds[key] end
end
MailFrame = nil
-- The panel hides itself whenever the mailbox is gone, even without MAIL_CLOSED.
MailFrame = { IsShown = function() return false end }
panel.__scripts.OnUpdate(panel)
check(not panel:IsShown(), "with the mailbox gone, the panel hides itself")
MailFrame = nil
Fire("MAIL_SHOW")
check(panel:IsShown(), "and comes back with the next mailbox")
Fire("MAIL_CLOSED")
check(not panel:IsShown(), "closing the mailbox hides the panel")
ME.items = nil; ME.bags[1] = { 8, 2 }
GetMoney = function() return ME.money end

-- The Bank alt column in the list: tick to choose, untick to clear.
SlashCmdList.ALTGLANCE("bank off")
local wasShown = AltGlanceWindow:IsShown()
if not wasShown then ns.ToggleWindow() end
local mirabelRow
for _, f in ipairs(Frames()) do
    if rawget(f, "bank") and rawget(f, "record") and f.record.key == "Player-1" and f.__shown then mirabelRow = f end
end
check(mirabelRow and not mirabelRow.bank.tick.__shown, "each row has a Bank alt tick box, unticked")
mirabelRow.bank.__scripts.OnClick(mirabelRow.bank)
check(ns.BankAlt() == "Player-1" and mirabelRow.bank.tick.__shown, "ticking it makes that character the bank alt")
mirabelRow.bank.__scripts.OnEnter(mirabelRow.bank)
mirabelRow.bank.__scripts.OnClick(mirabelRow.bank)
check(ns.BankAlt() == nil and not mirabelRow.bank.tick.__shown, "unticking it clears the bank alt")
mirabelRow.bank.__scripts.OnClick(mirabelRow.bank)
if not wasShown then ns.ToggleWindow() end

-- sorting by clicking a heading
local headings = {}
for _, f in ipairs(Frames()) do
    if rawget(f, "column") and f.__scripts.OnClick then headings[f.column.key] = f end
end
headings.name.__scripts.OnClick(headings.name)
list = ns.Characters()
check(ns.db.sortBy == "name" and list[1].name == "Aaron" and list[3].name == "Tolan", "clicking Character sorts A to Z")
headings.name.__scripts.OnClick(headings.name)
list = ns.Characters()
check(list[1].name == "Tolan", "clicking it again reverses the order")
headings.money.__scripts.OnClick(headings.money)
list = ns.Characters()
check(list[1].name == "Aaron" and list[3].name == "Tolan", "clicking Gold sorts richest first")
headings.faction.__scripts.OnClick(headings.faction)
list = ns.Characters()
check(ns.db.sortBy == "faction" and list[1].name == "Aaron" and list[2].name == "Mirabel" and list[3].name == "Tolan",
    "clicking Faction groups the Alliance first, highest level first within it")
headings.faction.__scripts.OnClick(headings.faction)
list = ns.Characters()
check(list[1].name == "Tolan" and list[2].name == "Aaron" and list[3].name == "Mirabel",
    "clicking it again puts the Horde first, still highest level first within each faction")
for key, heading in pairs(headings) do heading.__scripts.OnClick(heading) end
check(true, "every sortable heading sorts without error")

-- removing a character takes two presses
headings.level.__scripts.OnClick(headings.level)
if not ns.db.sortDescending then headings.level.__scripts.OnClick(headings.level) end
local row = nil
for _, f in ipairs(Frames()) do
    if rawget(f, "cells") and f.__shown and f.record.name == "Tolan" then row = f end
end
check(row.remove.__shown and not shown[1].remove.__shown, "every character but the one being played can be removed")
row.remove.__scripts.OnClick(row.remove)
check(ns.db.chars["Player-2"] ~= nil, "one press on the x does not remove anyone")
row.remove.__scripts.OnClick(row.remove)
check(ns.db.chars["Player-2"] == nil and #ns.Characters() == 2, "a second press does")
row.remove.__scripts.OnEnter(row.remove)

SlashCmdList.ALTGLANCE("forget aar")
check(ns.db.chars["Player-3"] ~= nil, "/alts forget will not remove the character being played")
SlashCmdList.ALTGLANCE("forget nobody")
ns.db.recipes = ns.db.recipes or {}
ns.db.recipes["Player-1"] = { Tailoring = { list = {} } }
ns.db.bankAlt = ns.db.bankAlt or {}
ns.db.bankAlt["test"] = "Player-1"
-- The bank-alt tick box keeps the /alts bank rules: not the character being played.
printed = {}
ns.ToggleBankAlt("Player-3")
check(not ns.IsBankAlt("Player-3") and printed[#printed]:find("character you are playing", 1, true),
    "the bank-alt tick box won't make the character being played the bank alt, and says why")
SlashCmdList.ALTGLANCE("forget mira")
check(ns.db.chars["Player-1"] == nil and #ns.Characters() == 1, "/alts forget removes a character by the start of their name")
check(ns.db.recipes["Player-1"] == nil and ns.db.bankAlt["test"] == nil and ns.db.forgotten["Player-1"] == clock,
    "and their recipes and bank-alt choice, noting it for JunkMate")

-- the minimap button
check(AltGlanceMinimapButton.__shown, "the minimap button shows by default")
AltGlanceMinimapButton.__scripts.OnClick(AltGlanceMinimapButton)
check(not AltGlanceWindow:IsShown(), "and toggles the list")
AltGlanceMinimapButton.__scripts.OnEnter(AltGlanceMinimapButton)
AltGlanceMinimapButton.__scripts.OnDragStart(AltGlanceMinimapButton)
AltGlanceMinimapButton.__scripts.OnUpdate(AltGlanceMinimapButton, 0.1)
AltGlanceMinimapButton.__scripts.OnDragStop(AltGlanceMinimapButton)
SlashCmdList.ALTGLANCE("button")
check(not AltGlanceMinimapButton.__shown and not ns.db.minimapButton, "/alts button hides it")
SlashCmdList.ALTGLANCE("button")
AltGlance_OnAddonCompartmentClick()
check(AltGlanceWindow:IsShown(), "the minimap addon list entry opens the list")
SlashCmdList.ALTGLANCE("help")

-- the game misbehaving must not leave an error on screen
UnitXPMax = function() error("something this client does differently") end
local ok = pcall(Fire, "PLAYER_XP_UPDATE")
check(ok, "a surprise from the game while recording does not raise an error")

UnitXPMax = function() return ME.xpMax end

-- The profession planner. Aaron (Alliance, being played) is the crafter;
-- Perrin is Alliance on the same realm, Hordie is Horde.
ITEM_NAMES[2320], ITEM_NAMES[2996] = "Coarse Thread", "Bolt of Linen Cloth"
CATEGORY[2320] = { 7, 11 }
ME.items = { [0] = { { 2589, 3 } } }
Fire("BAG_UPDATE_DELAYED")
ns.db.chars["Player-3"].fullName = "Aaron Stone"
ns.db.chars["Player-3"].bankItems = {}
ns.db.chars["Player-5"] = { name = "Perrin", fullName = "Perrin Wolf", realm = "Stonehold", faction = "Alliance", classFile = "MAGE",
    bagItems = { [2589] = 30, [2320] = 2 }, bankItems = {} }
ns.db.chars["Player-6"] = { name = "Hordie", fullName = "Hordie Grim", realm = "Stonehold", faction = "Horde",
    bagItems = { [2320] = 9 } }
local RECIPES = {
    [101] = { name = "Bolt of Linen Cloth", learned = true, out = 2996, reagents = { { 2589, 2 } } },
    [102] = { name = "Linen Bag", learned = true, reagents = { { 2589, 4 }, { 2320, 1 } } },
    [103] = { name = "Not Learned Yet", learned = false, reagents = { { 2589, 1 } } },
}
local linked = false
Enum.CraftingReagentType = { Modifying = 0, Basic = 1 }
C_TradeSkillUI = {
    GetBaseProfessionInfo = function() return { professionName = "Tailoring" } end,
    GetAllRecipeIDs = function() return { 101, 102, 103 } end,
    GetRecipeInfo = function(id) return { name = RECIPES[id].name, learned = RECIPES[id].learned } end,
    GetRecipeSchematic = function(id)
        local recipe, slots = RECIPES[id], {}
        for _, r in ipairs(recipe.reagents) do
            slots[#slots + 1] = { reagents = { { itemID = r[1] } }, quantityRequired = r[2], required = true, reagentType = 1 }
        end
        -- An optional extra (a modifying reagent) is not a material it needs.
        slots[#slots + 1] = { reagents = { { itemID = 9999 } }, quantityRequired = 1, required = false, reagentType = 0 }
        return { name = recipe.name, outputItemID = recipe.out, reagentSlotSchematics = slots }
    end,
    IsTradeSkillLinked = function() return linked end,
}
Fire("TRADE_SKILL_SHOW"); RunTimers()
local book = ns.db.recipes["Player-3"] and ns.db.recipes["Player-3"].Tailoring
check(book and #book.list == 2 and book.list[1].name == "Bolt of Linen Cloth" and book.list[2].name == "Linen Bag",
    "opening a profession window records the recipes learned, A to Z")
check(#book.list[2].reagents == 2 and book.list[1].out == 2996, "with the materials each needs, not optional extras")
check(printed[#printed]:find("Recorded 2 Tailoring recipes", 1, true) ~= nil, "and says so the first time: " .. tostring(printed[#printed]))
linked = true
ns.db.recipes["Player-3"] = nil
Fire("TRADE_SKILL_SHOW"); RunTimers()
check(ns.db.recipes["Player-3"] == nil, "someone else's linked profession is not recorded")
linked = false
Fire("TRADE_SKILL_SHOW"); RunTimers()
book = ns.db.recipes["Player-3"].Tailoring

local own, all = ns.Makeable("Player-3", book.list[1])
check(own == 1 and all == 16, "Bolt of Linen: 1 with Aaron's own linen, 16 with Perrin's too")
own, all = ns.Makeable("Player-3", book.list[2])
check(own == 0 and all == 2, "Linen Bag: none alone, 2 with Perrin's thread (the Horde character's cannot be mailed)")
local mine, alts, others = ns.ReagentStock("Player-3", 2320)
check(mine == 0 and alts == 2 and #others == 2 and others[1].record.name == "Hordie" and not others[1].mailable and others[2].mailable,
    "who holds a material: every character, the other faction marked as not mailable")

-- the window
SlashCmdList.ALTGLANCE("prof")
check(AltGlancePlanner:IsShown(), "/alts prof opens the planner")
local function Shown(text)
    for _, f in ipairs(Frames()) do
        local t = rawget(f, "__text")
        if t and t:find(text, 1, true) then return f end
    end
end
-- Large text (a handheld's): the material's two lines never meet (0.28.1).
do
    local row, short, tall, at = AltGlancePlanner.detail.rows[1], AltGlancePlanner.detail.short
    rawset(row.name, "GetStringHeight", function() return 18 end)
    rawset(row.who, "GetStringHeight", function() return 17 end)
    rawset(row, "SetHeight", function(_, h) tall = h end)
    rawset(short, "SetPoint", function(_, _, _, y) at = y end)
    ns.RefreshPlanner()
    check(tall and tall >= 18 + 17 + 6, "a material's row makes room for large text: " .. tostring(tall))
    check(at and at <= -(88 + 12 + 4 + tall), "and what is missing comes below it: " .. tostring(at))
    for _, key in ipairs({ "GetStringHeight" }) do rawset(row.name, key, nil); rawset(row.who, key, nil) end
    rawset(row, "SetHeight", nil); rawset(short, "SetPoint", nil)
    ns.RefreshPlanner()
end
check(Shown("Aaron Stone  -  Tailoring (2)") ~= nil, "it starts on the character being played and their profession")
check(Shown("x1") and Shown("x2 *"), "each recipe shows how many can be made, * when it needs materials from alts")
check(Shown("1 from alts") ~= nil or Shown("Ready") ~= nil, "the chosen recipe lists its materials and where they come from")
AltGlancePlanner.filter.__scripts.OnClick(AltGlancePlanner.filter)
check(ns.db.plannerFilter == "now", "the filter steps to recipes that can be made now")
AltGlancePlanner.filter.__scripts.OnClick(AltGlancePlanner.filter)
AltGlancePlanner.filter.__scripts.OnClick(AltGlancePlanner.filter)
check(ns.db.plannerFilter == "all", "and back round to all")
AltGlancePlanner.filter.__scripts.OnClick(AltGlancePlanner.filter)
ns.TogglePlanner(); ns.TogglePlanner()
check(ns.db.plannerFilter == "all", "the planner always opens on all recipes")
-- It always opens on the character being played, even after looking at
-- another character's profession.
ns.db.recipes["Player-5"] = { Alchemy = { seen = time(), list = { { name = "Minor Healing Potion", reagents = { { id = 765, n = 1 } } } } } }
ns.TogglePlanner(); ns.TogglePlanner()
for _ = 1, 4 do
    if not AltGlancePlanner.crafter:GetText():find("Aaron", 1, true) then break end
    AltGlancePlanner.next.__scripts.OnClick(AltGlancePlanner.next)
end
check(not AltGlancePlanner.crafter:GetText():find("Aaron", 1, true), "looking at another character's profession")
ns.TogglePlanner(); ns.TogglePlanner()
check(AltGlancePlanner.crafter:GetText():find("Aaron Stone", 1, true) ~= nil and ns.db.plannerViews["Player-3"] ~= nil,
    "the planner reopens on the character being played: " .. tostring(AltGlancePlanner.crafter:GetText()))
ns.db.recipes["Player-5"] = nil
AltGlanceWindow.plannerButton.__scripts.OnClick(AltGlanceWindow.plannerButton)
check(not AltGlancePlanner:IsShown(), "the Professions button in the list toggles the planner")
AltGlanceWindow.plannerButton.__scripts.OnClick(AltGlanceWindow.plannerButton)

-- the plan, and sending its materials from another character
ns.PlanAdd("Player-3", "Tailoring", book.list[2], 2)
local needs, to = ns.PlanNeeds()
check(to == "Player-3" and needs[2589] == 8 and needs[2320] == 2, "a plan of 2 Linen Bags needs 8 linen and 2 thread")
ns.PlanAdd("Player-3", "Tailoring", book.list[2], 1)
check(#ns.db.plan.items == 1 and ns.db.plan.items[1].count == 3, "adding the same recipe again adds to its count")
ns.db.plan.items[1].count = 2
AltGlancePlanner:Hide()

ME = { guid = "Player-5", name = "Perrin", class = "Mage", classFile = "MAGE", level = 20, money = 50000, zone = "Stormwind",
    xp = 1, xpMax = 10, rested = 0, resting = true, professions = {},
    bags = { [0] = { 16, 10 }, { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 } },
    items = { [0] = { { 2589, 20 }, { 2589, 10 }, { 2320, 2 }, { 2770, 5 } } } }
Fire("BAG_UPDATE_DELAYED")
ns.db.mailKinds.cloth, ns.db.mailKinds.ore = false, false
ns.db.mailTo["Player-5"] = nil
Fire("MAIL_SHOW")
check(ns.MailTarget().key == "Player-3" and printed[#printed]:find("planned for Aaron Stone", 1, true) ~= nil,
    "at the mailbox, a character holding planned materials is set to send to the crafter")
check(ns.db.mailKinds.planned and #ns.MaterialsToSend() == 3, "Planned for crafting picks the linen and thread, nothing else")
ns.db.chars["Player-3"].bagItems[2589] = 8
check(#ns.MaterialsToSend() == 1, "materials the crafter already has enough of are not sent")
ns.db.mailTo["Player-5"] = "Player-1"
check(not ns.PlanWants(2320) or ns.MailTarget().key == "Player-3", "planned materials only go to the crafter")
Fire("MAIL_CLOSED")
SlashCmdList.ALTGLANCE("prof")
AltGlancePlanner.clear.__scripts.OnClick(AltGlancePlanner.clear)
check(ns.db.plan == nil and #ns.MaterialsToSend() == 0, "Clear plan empties it")

-- Crafting from the planner.
local crafted, opened = {}, {}
C_TradeSkillUI.GetBaseProfessionInfo = function() return { professionName = "Tailoring", professionID = 197 } end
C_TradeSkillUI.GetRecipeInfo = function(id) return { name = RECIPES[id].name, learned = RECIPES[id].learned, numAvailable = 4 } end
C_TradeSkillUI.CraftRecipe = function(id, count) crafted[#crafted + 1] = { id = id, count = count } end
C_TradeSkillUI.OpenTradeSkill = function(line) opened[#opened + 1] = line end
local aaronBook = ns.db.recipes["Player-3"].Tailoring
local crafterEntry = { key = "Player-3", record = ns.db.chars["Player-3"], profession = "Tailoring", list = aaronBook.list }
local count, reason = ns.CraftState(crafterEntry, aaronBook.list[1], 10)
check(count == nil and reason:find("Log in to Aaron Stone", 1, true), "another character's recipe cannot be crafted from here: " .. tostring(reason))
ME.guid = "Player-3"
Fire("TRADE_SKILL_CLOSE")
Fire("TRADE_SKILL_SHOW"); RunTimers()
aaronBook = ns.db.recipes["Player-3"].Tailoring
check(aaronBook.list[1].id == 101 and aaronBook.skillLine == 197, "each recipe's ID and the profession are remembered for crafting")
count = ns.CraftState(crafterEntry, aaronBook.list[1], 10)
check(count == 4, "with the profession window open, it crafts as many as wanted and the bags allow")
ns.TogglePlanner(); ns.TogglePlanner()
check(AltGlancePlanner:IsShown() and AltGlancePlanner.craft.label:GetText() == "Craft 1", "the Craft button shows how many it will make: " .. tostring(AltGlancePlanner.craft.label:GetText()))
AltGlancePlanner.craft.__scripts.OnClick(AltGlancePlanner.craft)
check(#crafted == 1 and crafted[1].id == 101 and crafted[1].count == 1, "pressing Craft crafts the chosen recipe")
Fire("TRADE_SKILL_CLOSE")
count, reason = ns.CraftState(crafterEntry, aaronBook.list[1], 10)
check(count == nil and AltGlancePlanner.craft.label:GetText() == "Open Tailoring", "with the window closed, the button offers to open it")
AltGlancePlanner.craft.__scripts.OnClick(AltGlancePlanner.craft)
check(#crafted == 1 and opened[1] == 197, "and pressing it opens the profession window, crafting nothing")
IN_COMBAT = true
Fire("TRADE_SKILL_SHOW"); RunTimers()
count, reason = ns.CraftState(crafterEntry, aaronBook.list[1], 10)
check(count == nil and reason:find("combat", 1, true), "nothing is crafted in combat")
IN_COMBAT = false
Fire("TRADE_SKILL_CLOSE")

-- Record my professions: AltGlance opens each window not recorded yet.
do
    local me = ns.CurrentKey()
    local openedLines, closed, open = {}, 0, nil
    local LINES = { [129] = "First Aid", [186] = "Mining", [393] = "Skinning" }
    local profs = { { "Mining", 186 }, { "Skinning", 393 }, { "First Aid", 129 } }
    GetProfessions = function() return 1, 2, nil, nil, 3 end
    GetProfessionInfo = function(index) local p = profs[index]; return p[1], "icon", 50, 75, 0, 0, p[2] end
    C_TradeSkillUI.OpenTradeSkill = function(line) openedLines[#openedLines + 1] = line; open = LINES[line]; Fire("TRADE_SKILL_SHOW") end
    C_TradeSkillUI.CloseTradeSkill = function() closed = closed + 1; open = nil; Fire("TRADE_SKILL_CLOSE") end
    C_TradeSkillUI.GetBaseProfessionInfo = function() return open and { professionName = open, professionID = 129 } or nil end
    C_TradeSkillUI.GetAllRecipeIDs = function() if open == "First Aid" then return { 101 } end return {} end
    local missing = ns.UnrecordedProfessions()
    check(#missing == 2 and missing[1].name == "Mining" and missing[2].name == "First Aid",
        "Record offers the professions with recipes not recorded yet (not Skinning)")
    if not AltGlancePlanner:IsShown() then ns.TogglePlanner() end
    ns.RefreshPlanner()
    local record = AltGlancePlanner.record
    check(record:IsShown() and record.label:GetText() == "Record my Mining (1 more)", "the planner shows the Record button: " .. tostring(record.label:GetText()))
    record.__scripts.OnClick(record)
    check(record.label:GetText() == "Recording...", "and says so while it works")
    for _ = 1, 40 do RunTimers() end
    check(#openedLines == 1 and openedLines[1] == 186 and closed == 1, "one press opens one window (the game allows no more without a click), and closes it")
    check(record:IsShown() and record.label:GetText() == "Record my First Aid", "then the button offers the next: " .. tostring(record.label:GetText()))
    record.__scripts.OnClick(record)
    for _ = 1, 40 do RunTimers() end
    check(#openedLines == 2 and openedLines[2] == 129 and closed == 2, "and the next press records that one")
    check(ns.db.recipes[me]["First Aid"] and #ns.db.recipes[me]["First Aid"].list == 1, "First Aid's recipes are recorded")
    check(ns.db.recordTried[me].Mining, "Mining, with nothing to record, is not offered again")
    check(record.label:GetText() == "Update my First Aid", "once everything is recorded, the button turns into Update: " .. tostring(record.label:GetText()))
    -- The game not opening the window for an addon.
    ns.db.recipes[me]["First Aid"] = nil
    C_TradeSkillUI.OpenTradeSkill = function() end
    ns.RefreshPlanner()
    record.__scripts.OnClick(record)
    for _ = 1, 40 do RunTimers() end
    check(printed[#printed]:find("did not open your First Aid window", 1, true) ~= nil, "if the game does not open it, it says so: " .. tostring(printed[#printed]))
    check(record:IsShown() and record.label:GetText() == "Record my First Aid", "and the button stays for another try")
    -- Once everything is recorded, the button stays, to update the profession shown.
    C_TradeSkillUI.OpenTradeSkill = function(line) openedLines[#openedLines + 1] = line; open = LINES[line]; Fire("TRADE_SKILL_SHOW") end
    record.__scripts.OnClick(record)
    for _ = 1, 40 do RunTimers() end
    ns.RefreshPlanner()
    check(record:IsShown() and record.label:GetText() == "Update my First Aid", "with everything recorded, it offers to update the profession shown: " .. tostring(record.label:GetText()))
    local before = #openedLines
    record.__scripts.OnClick(record)
    for _ = 1, 40 do RunTimers() end
    check(#openedLines == before + 1 and openedLines[#openedLines] == 129 and printed[#printed]:find("Updated your First Aid recipes: 1.", 1, true) ~= nil,
        "pressing it reads that profession again: " .. tostring(printed[#printed]))
    check(ns.RecipeAge(time()) == "just now" and ns.RecipeAge(time() - 3 * 86400) == "3 days ago", "the tooltip says when it was last read")
    -- Another character's profession: greyed, and it says who to log in to.
    ns.db.recipes["Player-5"] = { Alchemy = { seen = time(), list = { { name = "Minor Healing Potion", reagents = { { id = 765, n = 1 } } } } } }
    ns.RefreshPlanner()
    for _ = 1, 5 do
        if record.label:GetText() == "Update recipes" then break end
        AltGlancePlanner.next.__scripts.OnClick(AltGlancePlanner.next)
    end
    check(record.label:GetText() == "Update recipes", "on another character's profession it cannot update")
    local home = AltGlancePlanner.home
    check(home:IsShown() and home.label:GetText() == "Aaron", "a button named after the character being played is shown: " .. tostring(home.label:GetText()))
    home.__scripts.OnClick(home)
    check(AltGlancePlanner.crafter:GetText():find("Aaron Stone", 1, true) ~= nil and record.label:GetText():find("Update my", 1, true) ~= nil,
        "pressing it goes back to their professions: " .. tostring(AltGlancePlanner.crafter:GetText()))
    AltGlancePlanner.next.__scripts.OnClick(AltGlancePlanner.next)
    for _ = 1, 5 do
        if record.label:GetText() == "Update recipes" then break end
        AltGlancePlanner.next.__scripts.OnClick(AltGlancePlanner.next)
    end
    record.__scripts.OnClick(record)
    check(printed[#printed]:find("Log in to Perrin Wolf", 1, true) ~= nil, "and says who to log in to: " .. tostring(printed[#printed]))
    ns.db.recipes["Player-5"] = nil
end

-- Controller buttons: B closes; the list borrows the D-pad; the planner,
-- ahead of it, the D-pad, X and Y. All handed back when a fight starts.
do
    local bound = {}
    SetOverrideBinding = function(_, _, key, command) bound[key] = command end
    ClearOverrideBindings = function() bound = {} end
    local planner, list = AltGlancePlanner, AltGlanceWindow
    planner:Hide(); list:Hide(); ns.PadApply()
    check(next(bound) == nil, "with no window open, no controller button is borrowed")
    list:Show(); ns.PadApply()
    check(bound.PAD2 == "CLICK AltGlanceWindowPadPAD2:LeftButton" and bound.PADDUP ~= nil and bound.PAD3 == nil,
        "the list borrows B to close and the D-pad to scroll")
    planner:Show(); ns.PadApply()
    check(bound.PAD2 == "CLICK AltGlancePlannerPadPAD2:LeftButton" and bound.PADDDOWN == "CLICK AltGlancePlannerPadPADDDOWN:LeftButton"
        and bound.PADLSHOULDER == "CLICK AltGlancePlannerPadPADLSHOULDER:LeftButton"
        and bound.PADRSHOULDER == "CLICK AltGlancePlannerPadPADRSHOULDER:LeftButton" and bound.PADDLEFT ~= nil,
        "with the planner open too, it has B, the D-pad and the shoulder buttons")
    check(bound.PAD1 == nil and bound.PAD3 == nil and bound.PAD4 == nil, "A, X and Y are never borrowed")
    -- The loot window: nothing is borrowed while it is open.
    Fire("LOOT_OPENED")
    check(next(bound) == nil, "when the loot window opens every borrowed button is handed back")
    list:Hide(); list:Show(); ns.PadApply()
    check(next(bound) == nil, "and nothing is borrowed while it stays open, even when a window opens")
    Fire("LOOT_CLOSED")
    check(bound.PAD2 == "CLICK AltGlancePlannerPadPAD2:LeftButton" and bound.PADRSHOULDER ~= nil,
        "once it closes the buttons are borrowed again for the windows still open")
    local fight, loot = ns.PadState()
    check(not fight and not loot, "the loot window and fight states are tracked")
    check(not pcall(ns.PadKey, list, "PAD1", function() end), "AltGlance refuses to borrow A, X or Y")
    local added
    planner.add.Click = function() added = true end
    AltGlancePlannerPadPADLSHOULDER.__scripts.OnClick(AltGlancePlannerPadPADLSHOULDER)
    check(added, "the left shoulder adds to the plan")
    planner.add.Click = nil
    check(AltGlancePlanner.padHint:GetText():find("LB: add to plan", 1, true) ~= nil
        and AltGlancePlanner.padHint:GetText():find("RB: craft", 1, true) ~= nil
        and not AltGlancePlanner.padHint:GetText():find("X:", 1, true), "the planner's controller line names the shoulder buttons")
    -- The same line in the names of the controller in use.
    local savedPad = C_GamePad
    C_GamePad = { GetActiveDeviceID = function() return 1 end, GetDeviceMappedState = function() return { labelStyle = "Shapes" } end }
    ns.RefreshPlanner()
    local ps = AltGlancePlanner.padHint:GetText()
    check(ps:find("L1: add to plan", 1, true) and ps:find("R1: craft", 1, true) and ps:find("Circle: close", 1, true), "with PlayStation's names on a PlayStation controller: " .. tostring(ps))
    C_GamePad = savedPad
    ns.RefreshPlanner()
    check(pcall(ns.PlannerStep, 1) and pcall(ns.PlannerStep, -1), "the D-pad steps through the recipes")
    AltGlancePlannerPadPAD2.__scripts.OnClick(AltGlancePlannerPadPAD2)
    check(not planner:IsShown(), "B closes the planner")
    ns.PadApply()
    check(bound.PAD2 == "CLICK AltGlanceWindowPadPAD2:LeftButton" and bound.PAD3 == nil, "then the list has them again, and the next B closes it")
    Fire("PLAYER_REGEN_DISABLED")
    check(next(bound) == nil, "when a fight starts every borrowed button is handed back")
    Fire("PLAYER_REGEN_ENABLED")
    check(bound.PAD2 ~= nil, "and borrowed again once it is over")
    Fire("PLAYER_REGEN_DISABLED"); IN_COMBAT = true
    local clears = 0
    local clear = ClearOverrideBindings
    ClearOverrideBindings = function() clears = clears + 1; clear() end
    Fire("LOOT_OPENED")
    check(clears == 0, "looting in a fight doesn't touch the bindings (the game refuses it then)")
    ClearOverrideBindings = clear
    Fire("LOOT_CLOSED"); IN_COMBAT = false; Fire("PLAYER_REGEN_ENABLED")
    check(bound.PAD2 ~= nil, "after the fight and the loot the buttons are borrowed again")
    list:Hide(); ns.PadApply()
end

-- Scroll bars: shown only when the list is longer than the window; the
-- arrows step one row, never past either end.
do
    local scrolled
    local bar = ns.CreateScrollBar(UIParent, 300, function(value) scrolled = value end)
    bar:Update(0, 5, 14)
    check(not bar:IsShown(), "a list that fits needs no scroll bar")
    bar:Update(0, 30, 14)
    check(bar:IsShown(), "a longer list gets one")
    check(AltGlanceWindow.scrollBar ~= nil and AltGlancePlanner.scrollBar ~= nil, "both the list and the planner have one")
    check(ns.FitWindow(AltGlancePlanner) > 0 and ns.TextScale() >= 1, "windows are scaled to the text size and the screen")
    check(ns.MailNobodyReason() ~= nil, "there is always a reason to show")
end

-- Dragging the scroll bar's handle scrolls the list.
do
    local scrolled
    local bar = ns.CreateScrollBar(UIParent, 300, function(value) scrolled = value end)
    bar:Update(0, 30, 14)
    local cursorY = 200
    GetCursorPosition = function() return 10, cursorY end
    IsMouseButtonDown = function() return true end
    bar.thumb.__scripts.OnMouseDown(bar.thumb)
    cursorY = 200 - (bar.trackHeight - bar.thumbHeight) / 2
    bar.thumb.__scripts.OnUpdate(bar.thumb)
    check(scrolled == 8, "dragging the handle halfway down scrolls halfway: " .. tostring(scrolled))
end

-- Options window, bank count age, minimap right-click.
do
    SlashCmdList.ALTGLANCE("options")
    check(AltGlanceOptions and AltGlanceOptions:IsShown(), "/alts options opens the Options window")
    local before = ns.db.itemTooltip
    ns.PressOption(2)
    check(ns.db.itemTooltip == not before, "a row turns its setting off and on")
    ns.PressOption(2)
    local resetRow, compactRow
    for index, row in ipairs(ns.OPTION_ROWS) do
        if row.action then resetRow = index end
        if row.text:find("Fewer columns", 1, true) then compactRow = index end
    end
    ns.db.windowPosition = { "TOP", "TOP", 0, 0 }
    ns.db.plannerPosition = { "TOP", "TOP", 0, 0 }
    ns.db.mailPanelPosition = { "TOP", "TOP", 0, 0 }
    ns.PressOption(resetRow)
    check(ns.db.windowPosition == nil and ns.db.plannerPosition == nil and ns.db.mailPanelPosition == nil,
        "Put the windows back in the middle forgets where every window was dragged")
    -- With a controller: D-pad picks a row, the right shoulder presses it, B closes; never A.
    local bound = {}
    SetOverrideBinding = function(_, _, key, command) bound[key] = command end
    ClearOverrideBindings = function() bound = {} end
    ns.PadApply()
    check(bound.PADRSHOULDER == "CLICK AltGlanceOptionsPadPADRSHOULDER:LeftButton" and bound.PAD1 == nil and bound.PAD3 == nil and bound.PAD4 == nil,
        "in Options the right shoulder presses a row, and A, X and Y are left alone")
    check(ns.OPTION_ROWS and compactRow ~= nil, "Options has a Fewer columns row")
    -- Fewer columns, from the Options window.
    if not AltGlanceWindow:IsShown() then ns.ToggleWindow() end
    local function HeadingShown(label)
        for _, f in ipairs(Frames()) do
            if rawget(f, "column") and f.column.label == label then return f.__shown end
        end
    end
    check(HeadingShown("Last seen in") and HeadingShown("Bags free"), "the list starts with every column")
    ns.PressOption(compactRow)
    check(ns.db.compactList == true and not HeadingShown("Last seen in") and not HeadingShown("Bags free")
        and not HeadingShown("Realm") and not HeadingShown("Bank alt"), "Fewer columns hides Realm, Bank alt, Last seen in and Bags free")
    check(HeadingShown("Character") and HeadingShown("Gold") and HeadingShown("Professions") and HeadingShown("Last played"),
        "and keeps the character, gold, professions and when last played")
    local hiddenCell = false
    for _, f in ipairs(Frames()) do
        if rawget(f, "cells") and f.__shown and f.record then hiddenCell = not f.cells.zone.__shown and not f.bank.__shown end
    end
    check(hiddenCell, "the rows hide those columns too")
    SlashCmdList.ALTGLANCE("compact")
    check(ns.db.compactList == false and HeadingShown("Last seen in"), "/alts compact turns it off again")
    AltGlanceWindow:Hide()
    ClearOverrideBindings()
    AltGlanceOptions:Hide()
    AltGlanceWindow.optionsButton.__scripts.OnClick(AltGlanceWindow.optionsButton)
    check(AltGlanceOptions:IsShown(), "the Options button in the list opens it too")
    AltGlanceOptions:Hide()

    local record = { name = "Banker", bankSeen = time() - 5 * 86400 }
    check(ns.HolderText({ record = record, bags = 2, bank = 12, total = 14 }) == "14 (bags 2, bank 12, 5 days ago)",
        "a bank count more than a day old says how old: " .. ns.HolderText({ record = record, bags = 2, bank = 12, total = 14 }))
    record.bankSeen = time() - 3600
    check(ns.HolderText({ record = record, bags = 0, bank = 12, total = 12 }) == "12 (bank)", "a fresh one does not")
    record.bankSeen = time() - 5 * 86400
    ns.db.bankAge = false
    check(ns.HolderText({ record = record, bags = 0, bank = 12, total = 12 }) == "12 (bank)", "and the age can be turned off")
    ns.db.bankAge = nil

    if AltGlancePlanner:IsShown() then AltGlancePlanner:Hide() end
    AltGlanceMinimapButton.__scripts.OnClick(AltGlanceMinimapButton, "RightButton")
    check(AltGlancePlanner:IsShown(), "right-clicking the minimap button opens the planner")
    AltGlancePlanner:Hide()
end

-- Efficiency: an event reads only what it changes; old item links are dropped.
do
    local me = ns.db.chars[ns.CurrentKey()]
    local zoneBefore = me.zone
    ME.money, ME.zone = ME.money + 777, "Somewhere New"
    Fire("PLAYER_MONEY")
    check(me.money == ME.money and me.zone == zoneBefore, "a change of money reads the money, not everything")
    Fire("ZONE_CHANGED_NEW_AREA")
    check(me.zone == "Somewhere New", "and moving zone reads the zone")
    ns.db.itemLinks[424242] = "|Hitem:424242|h[Long Gone]|h"
    local heldID = next(me.bagItems or {})
    if heldID then ns.db.itemLinks[heldID] = ns.db.itemLinks[heldID] or "|Hitem:" .. heldID .. "|h[Held]|h" end
    check(ns.TrimItemLinks() >= 1 and ns.db.itemLinks[424242] == nil and (not heldID or ns.db.itemLinks[heldID] ~= nil),
        "links for items nobody holds are dropped, held ones kept")
end

-- A character with nothing recorded gets a big Record button in the middle.
do
    local realGuid = ME.guid
    ME.guid = "Player-5"
    ns.db.recordTried = {}
    if AltGlancePlanner:IsShown() then AltGlancePlanner:Hide() end
    ns.TogglePlanner()
    local prompt = AltGlancePlanner.recordPrompt
    check(prompt:IsShown() and prompt.text:GetText():find("Perrin Wolf has no recipes recorded yet", 1, true) ~= nil,
        "a character with nothing recorded is offered the big Record button: " .. tostring(prompt.text:GetText()))
    check(prompt.button.label:GetText() == "Record my Mining (1 more)", "naming the next profession: " .. tostring(prompt.button.label:GetText()))
    prompt.skip.__scripts.OnClick(prompt.skip)
    check(not prompt:IsShown(), "it can be put aside to look at other characters")
    ns.TogglePlanner(); ns.TogglePlanner()
    check(prompt:IsShown(), "and it is back the next time the planner opens")
    prompt.button.__scripts.OnClick(prompt.button)
    for _ = 1, 40 do RunTimers() end
    prompt.button.__scripts.OnClick(prompt.button)
    for _ = 1, 40 do RunTimers() end
    check(ns.db.recipes["Player-5"] and ns.db.recipes["Player-5"]["First Aid"] ~= nil and not prompt:IsShown()
        and AltGlancePlanner.crafter:GetText():find("Perrin Wolf", 1, true) ~= nil,
        "pressing it records their professions, then shows them: " .. tostring(AltGlancePlanner.crafter:GetText()))
    ns.db.recipes["Player-5"] = nil
    ME.guid = realGuid
    AltGlancePlanner:Hide()
end

-- The kind of realm, from its name, in its own column.
do
    check(ns.RealmType("CAMWOW US1 Realm 9 RP PvP") == "RP PvP", "an RP PvP realm")
    check(ns.RealmType("CAMWOW US1 Realm 10 RP") == "RP", "an RP realm")
    check(ns.RealmType("Some Realm PvP") == "PvP" and ns.RealmType("Realm 3 (PvE)") == "Normal" and ns.RealmType("Realm 4 Normal") == "Normal",
        "PvP and normal realms")
    check(ns.RealmType("Stonehold") == nil and ns.RealmType("Sharpe Realm") == nil and ns.RealmType("") == nil,
        "a name that does not say gives no type (and 'Sharpe' or 'Realm' is not RP)")
    local key = ns.CurrentKey()
    local saved = {}
    for k, record in pairs(ns.db.chars) do saved[k] = record.realm; record.realm = "CAMWOW US1 Realm 9 RP PvP" end
    local realGetRealmName = GetRealmName
    GetRealmName = function() return "CAMWOW US1 Realm 9 RP PvP" end
    if not AltGlanceWindow or not AltGlanceWindow:IsShown() then ns.ToggleWindow() end
    ns.RefreshWindow()
    local found
    for _, f in ipairs(Frames()) do
        if rawget(f, "cells") and f.__shown and f.record and f.record.key == key then found = f.cells.realmType.__text end
    end
    check(found == "RP PvP", "the list shows the realm type: " .. tostring(found))
    for k, record in pairs(ns.db.chars) do record.realm = saved[k] end
    GetRealmName = realGetRealmName
    if AltGlanceWindow:IsShown() then AltGlanceWindow:Hide() end
end

-- 0.14.0: windows remember where they were put.
do
    for _, window in ipairs({ AltGlanceWindow, AltGlancePlanner, AltGlanceOptions }) do
        if window:IsShown() then window:Hide() end
    end
    ns.ResetWindowPositions()
    -- Each window's drag handle: drag every handle there is and see which
    -- position gets saved.
    local fields = { "windowPosition", "plannerPosition", "optionsPosition" }
    local found = {}
    for _, handle in ipairs(Frames()) do
        if handle ~= ns.mailPanel and handle.__scripts.OnDragStart and handle.__scripts.OnDragStop then
            local before = {}
            for _, field in ipairs(fields) do before[field] = ns.db[field] end
            for _, window in ipairs({ AltGlanceWindow, AltGlancePlanner, AltGlanceOptions }) do
                window.GetPoint = function() return "TOPLEFT", UIParent, "BOTTOMLEFT", 100, 500 end
                window.GetScale = function() return 0.5 end
            end
            pcall(handle.__scripts.OnDragStart, handle)
            pcall(handle.__scripts.OnDragStop, handle)
            for _, field in ipairs(fields) do
                if ns.db[field] ~= before[field] then found[field] = true end
            end
        end
    end
    for _, window in ipairs({ AltGlanceWindow, AltGlancePlanner, AltGlanceOptions }) do window.GetPoint, window.GetScale = nil, nil end
    check(found.windowPosition and found.plannerPosition and found.optionsPosition,
        "dragging the list, the planner or Options saves where it was let go")
    check(ns.db.plannerPosition[1] == "TOPLEFT" and ns.db.plannerPosition[3] == 50 and ns.db.plannerPosition[4] == 250,
        "in the screen's units (a window drawn at half size at 100, 500 is at 50, 250)")
    ns.TogglePlanner()
    check(AltGlancePlanner.__point[1] == "TOPLEFT" and AltGlancePlanner.__point[2] == UIParent and AltGlancePlanner.__point[4] == 50
        and AltGlancePlanner.__point[5] == 250, "the planner opens where it was put")
    AltGlancePlanner:Hide()
    ns.ToggleWindow()
    check(AltGlanceWindow.__point[4] == 50, "and so does the list")
    AltGlanceWindow:Hide()
    ns.ToggleOptions()
    check(AltGlanceOptions.__point[4] == 50, "and Options")
    AltGlanceOptions:Hide()
    -- The Send materials panel: dragged, it opens there; otherwise beside the mailbox.
    local mail = ns.mailPanel
    rawset(mail, "SetPoint", nil)   -- an earlier test replaced it
    mail.GetPoint = function() return "CENTER", UIParent, "CENTER", 30, -40 end
    mail.__scripts.OnDragStart(mail)
    mail.__scripts.OnDragStop(mail)
    mail.GetPoint = nil
    check(ns.db.mailPanelPosition and ns.db.mailPanelPosition[3] == 30 and ns.db.mailPanelPosition[4] == -40,
        "dragging the Send materials panel saves where it is")
    mail:Hide()
    Fire("MAIL_SHOW")
    check(mail.__point[1] == "CENTER" and mail.__point[4] == 30 and mail.__point[5] == -40, "and it opens there next time")
    ns.ResetWindowPositions()
    check(ns.db.mailPanelPosition == nil and ns.db.plannerPosition == nil, "Put the windows back sends it back beside the mailbox")
    Fire("MAIL_CLOSED")
end

-- Esc > Options > AddOns lists AltGlance, with buttons for its windows.
do
    local category = settingsCategories[#settingsCategories]
    check(category and category.name == "AltGlance" and ns.settingsPanel ~= nil, "AltGlance is listed in Esc > Options > AddOns")
    if AltGlanceOptions:IsShown() then AltGlanceOptions:Hide() end
    SettingsPanel:Show()
    ns.settingsPanel.options.__scripts.PostClick(ns.settingsPanel.options)
    check(AltGlanceOptions:IsShown(), "its button opens AltGlance's Options window")
    AltGlanceOptions:Hide()
    if AltGlanceWindow:IsShown() then AltGlanceWindow:Hide() end
    GetTime = function() return 1000 end
    ns.settingsPanel.list.__scripts.PostClick(ns.settingsPanel.list)
    check(AltGlanceWindow:IsShown(), "and another opens the character list")
    AltGlanceWindow:Hide()
end

-- Key bindings: Bindings.xml names functions and labels that exist.
do
    local h = assert(io.open(ADDON_DIR .. "/Bindings.xml", "r")); local xml = h:read("*a"); h:close()
    local count = 0
    for name, body in xml:gmatch('<Binding name="([%w_]+)"[^>]*>%s*(.-)%s*</Binding>') do
        count = count + 1
        check(type(_G["BINDING_NAME_" .. name]) == "string", "binding " .. name .. " has a name in the key bindings list")
        local fn = body:match("^([%w_]+)%(%)$")
        check(fn ~= nil and type(_G[fn]) == "function", "binding " .. name .. " calls a function that exists: " .. tostring(body))
    end
    check(count == 2 and type(BINDING_HEADER_ALTGLANCE) == "string", "two key bindings, under an AltGlance heading")
    if AltGlanceWindow:IsShown() then AltGlanceWindow:Hide() end
    AltGlance_ToggleWindow()
    check(AltGlanceWindow:IsShown(), "the list's key opens the list")
    AltGlance_ToggleWindow()
    if AltGlancePlanner:IsShown() then AltGlancePlanner:Hide() end
    AltGlance_TogglePlanner()
    check(AltGlancePlanner:IsShown(), "the planner's key opens the planner")
    AltGlance_TogglePlanner()
    -- The release packager keeps Bindings.xml (only development files are left out).
    local p = assert(io.open(ADDON_DIR .. "/.pkgmeta", "r")); local pkg = p:read("*a"); p:close()
    check(not pkg:find("Bindings", 1, true), "Bindings.xml goes into the release")
end

-- /alts debug, and the help pointing to where bugs are reported.
do
    local before = #printed
    ADDON_VERSION = "9.9.9"
    SlashCmdList.ALTGLANCE("debug")
    local text = table.concat({ unpack(printed, before + 1) }, " | ")
    check(text:find("version 9.9.9", 1, true) ~= nil and text:find("characters known", 1, true) ~= nil
        and text:find("realm", 1, true) ~= nil and text:find("fewer columns", 1, true) ~= nil, "/alts debug prints the version and key facts: " .. text)
    before = #printed
    SlashCmdList.ALTGLANCE("help")
    check(printed[#printed]:find("github.com/bizzal70/AltGlance/issues", 1, true) ~= nil, "the help ends pointing to where bugs are reported")
    check(table.concat({ unpack(printed, before + 1) }, " | "):find("/alts debug", 1, true) ~= nil, "and lists /alts debug")
end

-- The welcome line is only for new installs: someone who already had
-- AltGlance never sees it.
do
    local realDB = AltGlanceDB
    AltGlanceDB = { chars = {}, minimapButton = true }
    ns.LoadSaved()
    local before = #printed
    ns.Welcome()
    check(#printed == before and AltGlanceDB.welcomed == true, "an existing install gets no welcome line")
    AltGlanceDB = nil
    ns.LoadSaved()
    check(AltGlanceDB.welcomed == false, "a new install is marked for its welcome")
    ns.Welcome(); ns.Welcome()
    check(#printed == before + 1, "which is shown once")
    AltGlanceDB = realDB
    ns.db = realDB
end

-- 0.15.0: profession cooldowns across characters.
do
    local function Run() local list = timers; timers = {}; for _, fn in ipairs(list) do fn() end end
    local key = ns.CurrentKey()
    check(key and ns.db.chars[key], "(the playing character is recorded)")
    -- Crafting Mooncloth: its spell's cooldown is read a moment later.
    local COOLDOWNS = { [18560] = { startTime = NOW, duration = 4 * 86400 } }
    C_Spell = C_Spell or {}
    C_Spell.GetSpellCooldown = function(id) return COOLDOWNS[id] or { startTime = 0, duration = 0 } end
    Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 18560)
    Run()
    local mine = ns.CharacterCooldowns(key)
    check(#mine == 1 and mine[1].name == "Mooncloth" and not mine[1].ready and mine[1].text == "4 days",
        "crafting Mooncloth notes when it's ready again: " .. tostring(mine[1] and mine[1].text))
    Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 133)
    Run()
    check(#ns.CharacterCooldowns(key) == 1, "an ordinary spell isn't taken for a profession cooldown")

    -- The profession window teaches AltGlance recipes with a cooldown it didn't know.
    C_TradeSkillUI = {
        GetAllRecipeIDs = function() return { 1001, 1002 } end,
        GetRecipeCooldown = function(id) if id == 1002 then return 2 * 3600 end return nil end,
        GetRecipeInfo = function(id) return { name = id == 1002 and "Transmute: Mithril to Truesilver" or "Copper Bar" } end,
    }
    check(ns.ReadRecipeCooldowns() == 1 and ns.CooldownName(1002) == "Transmute: Mithril to Truesilver",
        "opening the profession window notes recipes still cooling down")

    -- The list's tooltip, and the ready marker.
    clock = clock + 3 * 3600
    local before = #printed
    ns.cooldownAnnounced = false
    check(ns.AnnounceReady() == 1 and printed[#printed]:find("Transmute: Mithril to Truesilver is ready on " .. ns.DisplayName(ns.db.chars[key]) .. ".", 1, true),
        "once it's ready, chat says so: " .. tostring(printed[#printed]))
    check(ns.AnnounceReady() == 0 and #printed == before + 1, "only once a session")
    local lines = ns.CharacterCooldowns(key)
    check(lines[1].ready and lines[1].text == "ready" and lines[2].name == "Mooncloth", "ready ones come first in a character's list")
    SlashCmdList.ALTGLANCE("cd list")
    check(printed[#printed]:find("Mooncloth in 3 days 21 hours", 1, true), "/alts cd list prints them all: " .. tostring(printed[#printed]))

    -- Mooncloth crafted on another character shows on theirs.
    clock = clock + 4 * 86400
    check(#ns.AllCooldowns() == 2 and ns.CooldownText(ns.AllCooldowns()[2].ready) == "ready", "time passing makes them ready")
    ns.db.cooldownAlert = false
    ns.cooldownAnnounced = false
    check(ns.AnnounceReady() == 0, "the login line can be turned off in the options")
    ns.db.cooldownAlert = nil
    C_TradeSkillUI = nil
end

-- 0.16.0: the "fully rested" notice.
do
    local current = ns.CurrentKey()
    ns.db.chars["Player-R1"] = { name = "Restful", level = 23, xp = 0, xpMax = 10000, rested = 0, resting = true, seen = clock }
    ns.db.chars["Player-R2"] = { name = "Outdoors", level = 30, xp = 0, xpMax = 10000, rested = 0, resting = false, seen = clock }
    ns.db.chars["Player-R3"] = { name = "Capped", level = 60, xp = 0, xpMax = 0, seen = clock - 400 * 86400 }
    local resting = ns.db.chars["Player-R1"]
    check(not ns.IsFullyRested(resting, false), "a character just logged out isn't fully rested")
    local seconds = ns.SecondsToFullyRested(resting, false)
    -- 1.5 levels at 5% of a level per 8 hours resting = 240 hours.
    check(seconds and math.abs(seconds - 240 * 3600) < 60, "resting at an inn, full in 10 days: " .. tostring(seconds and seconds / 3600))
    check(math.abs(ns.SecondsToFullyRested(ns.db.chars["Player-R2"], false) - 4 * 240 * 3600) < 60, "four times as long outdoors")
    check(ns.AnnounceFullyRested() == 0, "nothing to say yet")
    clock = clock + 241 * 3600
    local before = #printed
    check(ns.AnnounceFullyRested() == 1 and printed[#printed] == "|cffd9a066AltGlance|r: Fully rested: Restful (level 23).",
        "once full, chat says so: " .. tostring(printed[#printed]))
    check(ns.AnnounceFullyRested() == 0, "only once")
    check(not ns.IsFullyRested(ns.db.chars["Player-R3"], false), "a character at the highest level is never 'fully rested'")
    -- Played again: told again next time.
    resting.seen, resting.rested = clock, 0
    clock = clock + 241 * 3600
    check(ns.AnnounceFullyRested() >= 1 and printed[#printed]:find("Restful", 1, true), "after being played again, it's said again")
    ns.db.restedAlert = false
    resting.seen = clock
    clock = clock + 241 * 3600
    check(ns.AnnounceFullyRested() == 0, "the notice can be turned off in the options")
    ns.db.restedAlert = nil
    ns.db.chars["Player-R1"], ns.db.chars["Player-R2"], ns.db.chars["Player-R3"] = nil, nil, nil
end

-- 0.17.0: items in the mail count until collected.
do
    local recipients = ns.MailRecipients()
    check(#recipients >= 1, "(there's another character to mail)")
    local to = recipients[1].record
    to.mailItems = nil
    check(ns.CharacterByMailName(to.fullName) == recipients[1].key and ns.CharacterByMailName(to.fullName:upper() .. "-SomeRealm"),
        "a recipient is matched by full name, with or without a realm")
    check(not ns.NoteMailSent("Someone Else", { [2589] = 5 }), "mail to someone who isn't yours isn't counted")
    check(ns.NoteMailSent(to.fullName, { [2589] = 20, [2770] = 4 }) and to.mailItems[2589] == 20, "a mail that went counts as in their mail")
    ns.NoteMailSent(to.fullName, { [2589] = 5 })
    check(to.mailItems[2589] == 25, "and a second adds up")
    local holder
    for _, h in ipairs(ns.ItemHolders(2589)) do if h.record == to then holder = h end end
    check(holder and holder.mail == 25 and holder.total >= 25, "item tooltips count it")
    to.bagItems = to.bagItems or {}
    to.bagItems[2770] = 3
    for _, h in ipairs(ns.ItemHolders(2770)) do if h.record == to then holder = h end end
    check(ns.HolderText(holder) == "7 (bags 3, in the mail 4)", "and say where: " .. ns.HolderText(holder))
    check(ns.ReagentStock(recipients[1].key, 2770) == 7, "the profession planner counts it as the crafter's")
    to.bagItems[2770] = nil

    -- The mailbox, on the character it was sent to: what's waiting replaces the count.
    local me = ns.db.chars[ns.CurrentKey()]
    me.mailItems = { [2589] = 99 }
    local INBOX = { { { 2589, 10 }, { 2589, 6 } }, { { 4306, 2 } } }
    GetInboxNumItems = function() return #INBOX end
    GetInboxItem = function(mail, slot)
        local item = INBOX[mail] and INBOX[mail][slot]
        if item then return "item", item[1], 1, item[2] end
    end
    -- 0.24.1: a burst of updates is read once, after the last of them.
    local reads, realRead = 0, ns.ReadInbox
    ns.ReadInbox = function(...) reads = reads + 1; return realRead(...) end
    Fire("MAIL_INBOX_UPDATE"); Fire("MAIL_INBOX_UPDATE"); Fire("MAIL_INBOX_UPDATE")
    check(reads == 0 and me.mailItems[2589] == 99, "an inbox update doesn't read the mailbox at once")
    RunTimers()
    check(reads == 1, "a burst of three updates reads the mailbox once, not " .. reads .. " times")
    check(me.mailItems[2589] == 16 and me.mailItems[4306] == 2 and me.mailSeen == clock, "opening the mailbox reads what's waiting")
    INBOX = {}
    Fire("MAIL_INBOX_UPDATE")
    Fire("MAIL_CLOSED")
    RunTimers()
    check(reads == 1 and me.mailItems[2589] == 16, "closing the mailbox drops a waiting read instead of reading an inbox the game may have emptied")
    Fire("MAIL_INBOX_UPDATE"); RunTimers()
    check(reads == 2 and next(me.mailItems) == nil, "with the mailbox open, taking it all out leaves nothing in the mail")
    ns.ReadInbox = realRead
    to.mailItems = nil
    GetInboxNumItems, GetInboxItem = nil, nil
end

-- Controller hints only once a controller is used (or was last used here).
do
    ns.padUsed, ns.db.lastPad = false, nil
    check(not ns.PadUsed(), "with the mouse, no controller hints")
    Fire("GAME_PAD_ACTIVE_CHANGED", true)
    check(ns.PadUsed() and ns.db.lastPad == true, "a controller used: hints show, and it's remembered for next time")
    Fire("GAME_PAD_ACTIVE_CHANGED", false)
    check(ns.PadUsed() and ns.db.lastPad == false, "a mouse click afterwards keeps them this session; next session starts on the mouse")
    ns.padUsed = false
    check(not ns.PadUsed(), "which a new session does")
    
end

-- AltGlance_Holders, for AuctionMate's crafting panel: only characters on
-- the played character's side (same realm and faction).
do
    local savedGUID, savedChars = UnitGUID, ns.db.chars
    UnitGUID = function() return "Player-91-0001" end
    ns.db.chars = {
        ["Player-91-0001"] = { name = "Me", fullName = "Me Here", faction = "Alliance", classFile = "MAGE", bagItems = { [2672] = 3 } },
        ["Player-91-0002"] = { name = "Alt", fullName = "Alt Same", faction = "Alliance", classFile = "WARRIOR", bankItems = { [2672] = 7 }, mailItems = { [2672] = 1 } },
        ["Player-91-0003"] = { name = "Horde", fullName = "Other Side", faction = "Horde", bagItems = { [2672] = 20 } },
        ["Player-92-0004"] = { name = "Far", fullName = "Other Realm", faction = "Alliance", bagItems = { [2672] = 30 } },
    }
    local list = AltGlance_Holders(2672)
    local names = {}
    for _, h in ipairs(list) do names[#names + 1] = h.name .. "=" .. h.total .. (h.me and "*" or "") end
    check(#list == 2 and list[1].name == "Alt Same" and list[1].total == 8 and list[1].bank == 7 and list[1].mail == 1
        and list[2].me and list[2].classFile == "MAGE", "AltGlance_Holders gives this side's holders only, most first: " .. table.concat(names, ", "))
    check(#AltGlance_Holders(99999) == 0, "and none for an item nobody holds")
    UnitGUID, ns.db.chars = savedGUID, savedChars
end

-- The craft plan card: planned on the crafter, then a reminder on the alt
-- holding the materials of what to send, and what nobody has yet.
do
    local savedGUID, savedChars, savedPlan = UnitGUID, ns.db.chars, ns.db.plan
    local function As(key) UnitGUID = function() return key end end
    ns.db.chars = {
        ["Player-91-0001"] = { name = "Crafter", fullName = "Mirelle Stonefield", faction = "Alliance", bagItems = { [2672] = 1 } },
        ["Player-91-0002"] = { name = "Alt", fullName = "Corwin Brookfield", faction = "Alliance", bagItems = { [2672] = 3, [2678] = 1 } },
        ["Player-91-0003"] = { name = "Bank", fullName = "Bank Alt", faction = "Alliance", bankItems = { [2678] = 1 } },
        ["Player-91-0004"] = { name = "Horde", fullName = "Other Side", faction = "Horde", bagItems = { [2678] = 50 } },
    }
    ns.db.plan = nil
    -- Planned from the crafter (AuctionMate's panel): 4 x Spiced Wolf Meat, 1 meat + 1 spice each.
    As("Player-91-0001")
    local recipe = { name = "Spiced Wolf Meat", reagents = { { id = 2672, n = 1 }, { id = 2678, n = 1 } } }
    check(AltGlance_PlanAdd("Cooking", recipe, 2) == 2 and AltGlance_PlanAdd("Cooking", recipe, 2) == 4, "AltGlance_PlanAdd adds to the plan for the character played")
    local needs = ns.PlanNeeds()
    check(needs[2672] == 4 and needs[2678] == 4, "the plan's needs come from the reagents it was planned with")
    -- On the alt: send what's short from here; the rest from the bank alt; missing the remainder.
    As("Player-91-0002")
    local view = ns.PlanView()
    check(not view.me and view.send[2672] == 3 and view.send[2678] == 1, "on the alt: send 3 meat and 1 spice from here")
    check(view.onTheWay["Bank Alt"][2678] == 1 and view.missing[2678] == 2 and not view.missing[2672], "1 spice from the bank alt; 2 spices nobody has (the other faction's don't count)")
    check(ns.ShowPlanCard() and ns.PlanCard():IsShown() and ns.PlanCard().title:GetText() == "Craft plan for Mirelle Stonefield"
        and ns.PlanCard().send:GetText():find("Send from you:", 1, true), "the card shows on the alt: " .. tostring(ns.PlanCard().send:GetText()))
    local shopped
    AuctionMate_AddShopping = function(items, list) shopped = { items = items, list = list } end
    ns.ShowPlanCard()
    ns.PlanCard().shop.__scripts.OnClick(ns.PlanCard().shop)
    check(shopped and shopped.list == "Craft plan" and shopped.items[1].id == 2678 and shopped.items[1].n == 2, "what's missing goes on a shopping list")
    AuctionMate_AddShopping = nil
    -- On a character with nothing to send: no card.
    As("Player-91-0003")
    ns.db.chars["Player-91-0003"].bankItems = {}
    ns.PlanCard():Hide()
    check(not ns.ShowPlanCard() and not ns.PlanCard():IsShown(), "no card on a character with nothing to send")
    -- On the crafter: waiting, then everything there.
    As("Player-91-0001")
    check(ns.ShowPlanCard() and ns.PlanCard().title:GetText() == "Your craft plan" and ns.PlanCard().others:GetText():find("Corwin Brookfield", 1, true),
        "on the crafter: what's on its way and from whom")
    ns.db.chars["Player-91-0001"].bagItems = { [2672] = 4, [2678] = 4 }
    ns.ShowPlanCard()
    check(ns.PlanCard().send:GetText() == "You have everything: craft away." and ns.PlanCard().clear:IsShown(), "and once it's all there, says so with Clear plan")
    ns.PlanCard().clear.__scripts.OnClick(ns.PlanCard().clear)
    check(ns.db.plan == nil and not ns.PlanCard():IsShown(), "Clear plan clears it")
    UnitGUID, ns.db.chars, ns.db.plan = savedGUID, savedChars, savedPlan
end

-- The game's controller cursor in AltGlance's windows (0.24.0): it goes
-- into the list, Options, the planner and the plan card; the tooltip comes
-- up as it reaches a row; walking off the last row shown scrolls the list;
-- the D-pad is no longer borrowed then (the cursor needs it).
do
    local savedGUID, savedChars, savedBank, savedMailTo = UnitGUID, ns.db.chars, ns.db.bankAlt, ns.db.mailTo
    local savedTimer = C_Timer
    C_Timer = { After = function(_, fn) AFTERS[#AFTERS + 1] = fn end }
    AFTERS = {}
    local function RunAfters() local list = AFTERS; AFTERS = {}; for _, fn in ipairs(list) do fn() end end
    local handed = {}
    InputUtil = { IsGamepadUIEnabled = function() return true end }
    GamepadMode = { FrameControlsManager = {
        FrameShown = function(_, frame) handed[frame] = true end,
        FrameHidden = function(_, frame) handed[frame] = nil end,
    } }
    check(ns.PadCursorOn(), "the game's controller menus on: the cursor can go into AltGlance's windows")

    -- 20 characters on one realm and faction, so the list is longer than the window.
    ns.db.chars = {}
    for i = 1, 20 do
        ns.db.chars[("Player-77-%04d"):format(i)] = { name = "Char" .. i, fullName = ("Char%d Stone"):format(i),
            faction = "Alliance", realm = "Stonehold", level = 100 - i, money = i }
    end
    ns.db.bankAlt, ns.db.mailTo = {}, {}
    UnitGUID = function() return "Player-77-0001" end
    ns.db.sortBy, ns.db.sortDescending = "level", true

    AltGlanceWindow:Hide()
    ns.ToggleWindow()
    AltGlanceWindow.__scripts.OnShow(AltGlanceWindow)   -- the stub's Show doesn't run it
    RunAfters()
    check(handed[AltGlanceWindow], "opening the list hands it to the game's cursor")
    local bound = {}
    SetOverrideBinding = function(_, _, key, command) bound[key] = command end
    ClearOverrideBindings = function() bound = {} end
    ns.PadApply()
    check(bound.PAD2 ~= nil and bound.PADDUP == nil and bound.PADDDOWN == nil,
        "B still closes the list, and the D-pad is left to the cursor")

    local list = AltGlanceWindow.rowList
    local rows = list.rows
    check(#rows == 20 and rows[20]:IsShown() and rows[20].record ~= nil and rows[20].padList == list and rows[20].padIndex == 20,
        "every character has a row, each knowing its list and place (for the cursor)")
    check(list.total == 20 and list.offset == 0, "the list starts at the top")
    local select = AltGlanceWindow.SmartNavigationOnSelect
    check(type(select) == "function", "the list follows the game's cursor")
    select(AltGlanceWindow, rows[14])
    check(list.offset == 1, "the cursor reaching the last row shown scrolls one on: " .. list.offset)
    select(AltGlanceWindow, rows[20])
    check(list.offset == 6, "and never past the end: " .. list.offset)
    select(AltGlanceWindow, rows[7])
    check(list.offset == 5, "going back up, the row above comes into sight: " .. list.offset)
    GameTooltip.__owner = nil
    RunAfters()
    check(GameTooltip.__owner and GameTooltip.__owner[1] == rows[7], "the row the cursor is on shows its tooltip")
    local sortHeading
    for _, f in ipairs(Frames()) do
        if rawget(f, "column") and f.column.sort == "name" then sortHeading = f end
    end
    select(AltGlanceWindow, sortHeading)
    RunAfters()
    check(GameTooltip.__owner and GameTooltip.__owner[1] == sortHeading, "and so does a heading")

    -- Controller words in the footer; mouse words for the mouse.
    ns.padUsed = true
    ns.RefreshWindow()
    check(AltGlanceWindow.hint:GetText() == "" and sortHeading.padDoes == "Sort", "with the cursor on, the bar says A sorts and the footer keeps quiet")
    ns.padUsed, ns.db.lastPad = false, nil
    ns.RefreshWindow()
    check(AltGlanceWindow.hint:GetText() == "Click a heading to sort.", "a mouse player is told to click")

    -- The remove x turns red and says so while it waits for the second press.
    local clockNow = 5000
    local savedGetTime = GetTime
    GetTime = function() return clockNow end
    local victim = rows[5]
    local victimKey = victim.record.key
    victim.remove.__scripts.OnClick(victim.remove)
    check(victim.remove.armed:IsShown(), "after one press the x turns red")
    GameTooltip.__owner = nil
    local tipLines = {}
    local addLine = GameTooltip.AddLine
    rawset(GameTooltip, "AddLine", function(_, text) tipLines[#tipLines + 1] = text end)
    victim.remove.__scripts.OnEnter(victim.remove)
    check(tipLines[1] == "Press again to remove", "and its tooltip says press again: " .. tostring(tipLines[1]))
    clockNow = clockNow + 7
    ns.RefreshWindow()
    check(not victim.remove.armed:IsShown(), "after six seconds it is back to normal")
    tipLines = {}
    victim.remove.__scripts.OnEnter(victim.remove)
    check(tipLines[1] == "Remove from the list", "and so is its tooltip")
    rawset(GameTooltip, "AddLine", addLine)
    victim.remove.__scripts.OnClick(victim.remove)
    local beforeRemove = #printed
    victim.remove.__scripts.OnClick(victim.remove)
    check(ns.db.chars[victimKey] == nil and list.total == 19, "two presses in a row still remove the character")
    local said = tostring(printed[beforeRemove + 1])
    check(said:find("Removed .+ from the list%.") and said:find("log in to them once", 1, true),
        "chat says who was removed and how to bring them back: " .. said)

    -- Options: the Bank alt row steps through this realm and faction's characters.
    AltGlanceOptions:Hide()
    ns.ToggleOptions()
    AltGlanceOptions.__scripts.OnShow(AltGlanceOptions)
    RunAfters()
    check(handed[AltGlanceOptions], "Options is handed to the game's cursor too")
    ns.PadApply()
    check(bound.PADRSHOULDER ~= nil and bound.PADDUP == nil, "in Options the right shoulder still presses, the D-pad is the cursor's")
    local bankRow
    for index, row in ipairs(ns.OPTION_ROWS) do
        if row.step then bankRow = index end
    end
    check(bankRow ~= nil and ns.OPTION_ROWS[bankRow].label() == "Bank alt: none", "Options has a Bank alt row, none to begin with")
    local choices = ns.MailRecipients()
    ns.PressOption(bankRow)
    check(ns.BankAlt() == choices[1].key and ns.IsBankAlt(choices[1].key), "pressing it makes the first character the bank alt")
    check(ns.OPTION_ROWS[bankRow].label() == "Bank alt: " .. ns.DisplayName(choices[1].record), "and the row says who")
    local ticked
    for _, row in ipairs(rows) do
        if row.record and row.record.key == choices[1].key then ticked = row.bank.tick:IsShown() end
    end
    check(ticked, "the list's Bank alt box is ticked to match")
    ns.PressOption(bankRow)
    check(ns.BankAlt() == choices[2].key, "the next press, the next character")
    for _ = 3, #choices + 1 do ns.PressOption(bankRow) end
    check(ns.BankAlt() == nil and ns.OPTION_ROWS[bankRow].label() == "Bank alt: none", "after the last, none")
    ns.ToggleBankAlt(choices[3].key)
    check(ns.OPTION_ROWS[bankRow].label():find(ns.DisplayName(choices[3].record), 1, true) ~= nil,
        "ticking a box in the list changes the row too")
    -- On a character with nobody to mail, the row says how to get one.
    ns.db.chars = { ["Player-77-0001"] = { name = "Lonely", fullName = "Lonely One", faction = "Alliance", realm = "Stonehold" } }
    ns.PressOption(bankRow)
    check(printed[#printed]:find("log in to one once", 1, true) ~= nil, "with nobody to choose, it says how to get one: " .. tostring(printed[#printed]))
    AltGlanceOptions:Hide()

    -- The plan card takes the cursor only when the player opens it.
    check(ns.PlanCard() and not rawget(ns.PlanCard(), "padCursor"), "the plan card shown at login leaves the cursor alone")

    -- The planner: the cursor reaching a recipe picks it; the D-pad is the cursor's.
    UnitGUID, ns.db.chars = savedGUID, savedChars
    if AltGlancePlanner:IsShown() then AltGlancePlanner:Hide() end
    ns.TogglePlanner()
    ns.PadApply()
    check(bound.PADLSHOULDER ~= nil and bound.PADDUP == nil and bound.PADDLEFT == nil,
        "in the planner the shoulder buttons still add and craft, the D-pad is the cursor's")
    check(AltGlancePlanner.padHint:GetText():find("picked as you reach it", 1, true) ~= nil, "and its controller line says so")
    local recipeRows = AltGlancePlanner.recipeList.rows
    local target
    for _, row in ipairs(recipeRows) do
        if row.entry and not row.pick:IsShown() then target = row end
    end
    check(target ~= nil, "the planner has recipe rows to walk")
    AltGlancePlanner.SmartNavigationOnSelect(AltGlancePlanner, target)
    check(target.pick:IsShown(), "the cursor reaching a recipe picks it")
    AltGlancePlanner:Hide()

    AltGlanceWindow:Hide()
    ns.PadApply()
    InputUtil, GamepadMode, C_Timer, GetTime = nil, nil, savedTimer, savedGetTime
    UnitGUID, ns.db.chars, ns.db.bankAlt, ns.db.mailTo = savedGUID, savedChars, savedBank, savedMailTo
end

-- 0.25.0: the Reputation page.
do
    local savedGUID, savedChars, savedTimer = UnitGUID, ns.db.chars, C_Timer
    local timers = {}
    C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    local function Run() local list = timers; timers = {}; for _, fn in ipairs(list) do fn() end end
    FACTION_STANDING_LABEL5, FACTION_STANDING_LABEL6, FACTION_STANDING_LABEL7, FACTION_STANDING_LABEL8 =
        "Friendly", "Honored", "Revered", "Exalted"
    FACTION_BAR_COLORS = { [5] = { r = 0, g = 0.6, b = 0.1 }, [6] = { r = 0, g = 0.6, b = 0.1 },
        [7] = { r = 0, g = 0.6, b = 0.1 }, [8] = { r = 0, g = 0.6, b = 0.1 } }
    ns.db.chars = {
        ["Player-50-0001"] = { name = "Repone", fullName = "Repone Stone", classFile = "MAGE", faction = "Alliance" },
        ["Player-50-0002"] = { name = "Reptwo", fullName = "Reptwo Stone", classFile = "PRIEST", faction = "Alliance" },
        ["Player-50-0003"] = { name = "Repnone", fullName = "Repnone Stone", classFile = "ROGUE", faction = "Alliance" },
    }
    ns.db.reps, ns.db.repOrder = nil, nil
    UnitGUID = function() return "Player-50-0001" end

    -- Retail's C_Reputation, with headers that fold like the game's: a
    -- folded header's rows aren't listed at all.
    local MODEL = {
        { name = "Classic", isHeader = true, collapsed = true },
        { name = "Stormwind", factionID = 72, reaction = 6, low = 9000, high = 21000, value = 12200, under = 1 },
        { name = "Ironforge", factionID = 47, reaction = 5, low = 3000, high = 9000, value = 4000, under = 1 },
        { name = "Other", isHeader = true, collapsed = false },
        { name = "Wintersaber Trainers", factionID = 589, reaction = 4, low = 0, high = 3000, value = 100, under = 4 },
    }
    local function Visible()
        local list = {}
        for i, entry in ipairs(MODEL) do
            if entry.isHeader or not MODEL[entry.under].collapsed then list[#list + 1] = entry end
        end
        return list
    end
    local expands, collapses = 0, 0
    C_Reputation = {
        GetNumFactions = function() return #Visible() end,
        GetFactionDataByIndex = function(index)
            local e = Visible()[index]
            if not e then return nil end
            return { name = e.name, factionID = e.factionID or 0, isHeader = e.isHeader or false, isHeaderWithRep = false,
                isCollapsed = e.collapsed or false, reaction = e.reaction or 0, currentReactionThreshold = e.low or 0,
                nextReactionThreshold = e.high or 0, currentStanding = e.value or 0 }
        end,
        ExpandAllFactionHeaders = function() expands = expands + 1; for _, e in ipairs(MODEL) do if e.isHeader then e.collapsed = false end end end,
        CollapseFactionHeader = function(index) collapses = collapses + 1; Visible()[index].collapsed = true end,
    }
    check(ns.RepAPI() == "modern", "the Retail reputation API is used when the client has it")
    local read = ns.ReadReputation()
    local mine = ns.db.reps["Player-50-0001"].factions
    check(read == 3 and mine[72] and mine[47] and mine[589], "every faction is read, also under a folded header: " .. tostring(read))
    check(mine[72].label == "Honored" and mine[72].cur == 3200 and mine[72].max == 12000 and mine[72].header == "Classic",
        "with the game's standing name, progress through it and its header")
    check(MODEL[1].collapsed == true and MODEL[4].collapsed == false and expands == 1 and collapses == 1,
        "the header the player had folded is folded back up; the open one stays open")
    -- Nothing folded: nothing opened or folded.
    MODEL[1].collapsed = false
    ns.ReadReputation()
    check(expands == 1 and collapses == 1, "with every header open, the list is just read")
    -- The game's own reputation window is open: its headers are left alone,
    -- and what can't be seen keeps what was known.
    MODEL[1].collapsed = true
    ReputationFrame = CreateFrame("Frame")
    MODEL[5].value = 200
    ns.ReadReputation()
    check(expands == 1 and mine[72] and mine[589].cur == 200, "while the game's reputation window is open, only the open rows are read")
    ReputationFrame = nil
    IN_COMBAT = true
    check(ns.ReadReputation() == nil, "nothing is read in a fight")
    IN_COMBAT = false
    -- AltGlance's own unfolding fires UPDATE_FACTION: not read again for that.
    ns.ReadReputation()
    Fire("UPDATE_FACTION")
    check(#timers == 0, "the game's answer to AltGlance's own unfolding isn't taken for a change")
    -- UPDATE_FACTION is read a few seconds later, once for a burst.
    local savedGetTime = GetTime
    GetTime = function() return 99999 end
    Fire("UPDATE_FACTION"); Fire("UPDATE_FACTION")
    GetTime = savedGetTime
    check(#timers == 1, "a burst of reputation changes is read once, a moment later")
    Run()

    -- The older API (GetNumFactions / GetFactionInfo), on another character.
    C_Reputation = nil
    UnitGUID = function() return "Player-50-0002" end
    local LEGACY = {
        { "Classic", true, false },
        { "Stormwind", false, false, 8, 42000, 42999, 42999, 72 },
        { "Ironforge", false, false, 4, 0, 3000, 1500, 47 },
    }
    GetNumFactions = function() return #LEGACY end
    GetFactionInfo = function(i)
        local e = LEGACY[i]
        -- name, description, standingID, barMin, barMax, barValue, atWar, canToggle, isHeader, isCollapsed, hasRep, isWatched, isChild, factionID
        return e[1], "", e[4] or 0, e[5] or 0, e[6] or 0, e[7] or 0, false, false, e[2], e[3], false, false, false, e[8]
    end
    check(ns.RepAPI() == "legacy", "without it, the older reputation API")
    check(ns.ReadReputation() == 2 and ns.db.reps["Player-50-0002"].factions[72].label == "Exalted",
        "the older API is read too")

    -- Best per faction.
    local list = ns.ReputationList("all")
    local byName = {}
    for _, f in ipairs(list) do byName[f.name] = f end
    check(byName.Stormwind.best.key == "Player-50-0002" and #byName.Stormwind.chars == 2,
        "Stormwind: the Exalted character is best, both listed")
    check(byName.Ironforge.best.key == "Player-50-0001", "Ironforge: Friendly beats Neutral")
    check(byName["Wintersaber Trainers"] and #byName["Wintersaber Trainers"].chars == 1,
        "a faction only one character has met lists only them; nobody else is made up")
    check(list[1].header == "Classic" and list[#list].name == "Wintersaber Trainers", "in the game's order, by header")
    UnitGUID = function() return "Player-50-0001" end
    local onlyMe = ns.ReputationList("me")
    check(#onlyMe == 3 and onlyMe[1].best.key == "Player-50-0001", "This character: only theirs")

    -- The page, by slash command (opening it reads the character being
    -- played again; no reputation API here, so what's saved stays).
    local legacyCount, legacyInfo = GetNumFactions, GetFactionInfo
    GetNumFactions, GetFactionInfo = nil, nil
    if AltGlancePages and AltGlancePages:IsShown() then AltGlancePages:Hide() end
    ns.db.repView = nil
    SlashCmdList.ALTGLANCE("rep")
    check(AltGlancePages and AltGlancePages:IsShown() and ns.db.page == "reputation", "/alts rep opens the Reputation page")
    local rows = AltGlancePages.rowList.rows
    check(rows[1].line.kind == "header" and rows[1].padSkip and rows[1].text:GetText() == "Classic",
        "headers are labels the cursor passes over")
    local storm
    for _, row in ipairs(rows) do if row:IsShown() and row.line and row.line.faction and row.line.faction.name == "Stormwind" then storm = row end end
    check(storm and storm.barText:GetText() == "Exalted" and storm.who:GetText() == "Reptwo", "a faction row shows the best standing and who has it: " .. tostring(storm and storm.barText:GetText()) .. " " .. tostring(storm and storm.who:GetText()))
    local tip = {}
    local addLine, addDouble = GameTooltip.AddLine, GameTooltip.AddDoubleLine
    rawset(GameTooltip, "AddLine", function(_, text) tip[#tip + 1] = text end)
    rawset(GameTooltip, "AddDoubleLine", function(_, left, right) tip[#tip + 1] = left .. " = " .. right end)
    storm.__scripts.OnEnter(storm)
    check(tip[3] == "Reptwo Stone = Exalted", "the tooltip lists every character, best first (Exalted has nothing left to count): " .. tostring(tip[3]))
    check((tip[4] or ""):find("^Repone Stone %(you%) = Honored 3200 / 12000"), "then the next: " .. tostring(tip[4]))
    -- The D-pad cursor landing on the row shows the same tooltip (Core's PadCursor).
    tip = {}
    AltGlancePages.SmartNavigationOnSelect(AltGlancePages, storm)
    Run()
    check(tip[1] == "Stormwind", "the controller cursor landing on a faction shows it too")
    rawset(GameTooltip, "AddLine", addLine); rawset(GameTooltip, "AddDoubleLine", addDouble)
    AltGlancePages.viewButton.__scripts.OnClick(AltGlancePages.viewButton)
    check(ns.db.repView == "me" and AltGlancePages.viewButton.label:GetText() == "This character", "the button switches to This character")
    for _, row in ipairs(rows) do if row:IsShown() and row.line and row.line.faction and row.line.faction.name == "Stormwind" then storm = row end end
    check(storm.barText:GetText() == "Honored" and storm.who:GetText() == "3200 / 12000", "showing this character's own standing")
    ns.ToggleRepView()
    SlashCmdList.ALTGLANCE("rep")
    check(not AltGlancePages:IsShown(), "/alts rep again closes it")
    ns.db.reps = {}
    SlashCmdList.ALTGLANCE("rep")
    check(AltGlancePages.emptyLabel:IsShown() and AltGlancePages.emptyLabel:GetText():find("No reputations recorded yet", 1, true),
        "with nothing recorded, the page says how it fills")
    AltGlancePages:Hide()
    -- Forgetting a character forgets their standings.
    GetNumFactions, GetFactionInfo = legacyCount, legacyInfo
    ns.ReadReputation()
    check(ns.db.reps["Player-50-0001"] ~= nil, "(read again)")
    ns.Forget("Player-50-0001")
    check(ns.db.reps["Player-50-0001"] == nil, "removing a character removes their reputations")
    GetNumFactions, GetFactionInfo = nil, nil
    UnitGUID, ns.db.chars, C_Timer = savedGUID, savedChars, savedTimer
end

-- 0.25.0: the Cooldowns page: profession cooldowns and lockouts.
do
    local savedGUID, savedChars, savedTimer, savedSpell = UnitGUID, ns.db.chars, C_Timer, C_Spell
    local timers = {}
    C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    local function Run() local list = timers; timers = {}; for _, fn in ipairs(list) do fn() end end
    ns.db.chars = {
        ["Player-60-0001"] = { name = "Dorian", fullName = "Dorian Stone", classFile = "MAGE", faction = "Alliance" },
        ["Player-60-0002"] = { name = "Alyssa", fullName = "Alyssa Stone", classFile = "PRIEST", faction = "Alliance" },
        ["Player-60-0003"] = { name = "Nobody", fullName = "Nobody Stone", classFile = "ROGUE", faction = "Alliance" },
    }
    ns.db.cooldowns, ns.db.cooldownSpells, ns.db.lockouts = {}, {}, {}
    UnitGUID = function() return "Player-60-0001" end

    -- Plain words for waiting.
    check(ns.WhenText(clock + 86400 + 4 * 3600) == "in 1 day 4 hours", "a countdown in plain words: " .. ns.WhenText(clock + 86400 + 4 * 3600))
    check(ns.WhenText(clock + 2 * 86400) == "in 2 days" and ns.WhenText(clock + 3600) == "in 1 hour"
        and ns.WhenText(clock + 25 * 60) == "in 25 minutes" and ns.WhenText(clock + 5 * 3600 + 600) == "in 5 hours 10 minutes",
        "days, hours and minutes, without zeros")
    check(ns.WhenText(clock) == "Ready" and ns.WhenText(clock - 50) == "Ready", "and Ready once it is")

    -- An alchemist who knows three transmutes that share one cooldown.
    local LEARNED = { [17187] = true, [17559] = true, [11479] = true, [18560] = false }
    IsPlayerSpell = function(id) return LEARNED[id] or false end
    local SPELLCD = {}
    C_Spell = { GetSpellCooldown = function(id) return SPELLCD[id] or { startTime = 0, duration = 0 } end,
        GetSpellName = savedSpell.GetSpellName }
    local shared = { startTime = GetTime(), duration = 20 * 3600 }
    SPELLCD[17187], SPELLCD[17559], SPELLCD[11479] = shared, shared, shared
    local ITEMCOUNT, ITEMCD = { [15846] = 1 }, { start = GetTime(), duration = 71 * 3600 }
    C_Item = C_Item or {}
    local savedCount = C_Item.GetItemCount
    C_Item.GetItemCount = function(id) return ITEMCOUNT[id] or 0 end
    local savedItemCD = C_Container.GetItemCooldown
    C_Container.GetItemCooldown = function(id) if id == 15846 then return ITEMCD.start, ITEMCD.duration, 1 end return 0, 0, 1 end
    check(ns.ReadKnownCooldowns() == 4, "the transmutes they know and the Salt Shaker in their bags are read")
    local lines = ns.CharacterCooldowns("Player-60-0001")
    check(#lines == 2 and lines[1].name == "Transmute" and #lines[1].names == 3 and lines[1].text == "20 hours",
        "transmutes sharing a cooldown are one line, \"Transmute\": " .. tostring(lines[1] and lines[1].name))
    check(lines[2].name == "Salt Shaker" and lines[2].text == "2 days 23 hours", "the Salt Shaker's cooldown, from the item")
    check(ns.db.cooldowns["Player-60-0001"][17187].ready == clock + 20 * 3600, "saved as the clock time it's ready, for the other characters")
    -- Transmutes with different cooldowns stay apart, named.
    SPELLCD[11479] = { startTime = GetTime(), duration = 3600 }
    ns.ReadKnownCooldowns()
    lines = ns.CharacterCooldowns("Player-60-0001")
    check(#lines == 3 and lines[1].name == "Transmute: Iron to Gold" and lines[2].name == "Transmute (2 recipes)",
        "transmutes coming ready at different times are listed apart: " .. tostring(lines[1].name) .. ", " .. tostring(lines[2] and lines[2].name))
    -- All ready: one "Transmute" line, Ready, first.
    SPELLCD[17187], SPELLCD[17559], SPELLCD[11479] = nil, nil, nil
    ns.ReadKnownCooldowns()
    lines = ns.CharacterCooldowns("Player-60-0001")
    check(lines[1].name == "Transmute" and lines[1].ready and lines[2].name == "Salt Shaker" and not lines[2].ready,
        "ready comes first, as one Transmute line")
    -- Mooncloth isn't learned: not listed. The Salt Shaker sold: gone.
    check(ns.db.cooldowns["Player-60-0001"][18560] == nil, "a cooldown spell the character hasn't learned isn't listed")
    ITEMCOUNT[15846] = 0
    ns.ReadKnownCooldowns()
    check(#ns.CharacterCooldowns("Player-60-0001") == 1, "once the Salt Shaker is gone, so is its line")

    -- Lockouts.
    local SAVED = {
        { "The Deadmines", 1, 2 * 86400, 1, true, false, 0, false, 5, "Normal" },
        { "Molten Core", 2, 5 * 86400, 9, true, false, 0, true, 40, "Normal", 10, 3 },
        { "Scarlet Monastery", 3, 0, 1, false, false, 0, false, 5, "Normal" },
    }
    GetNumSavedInstances = function() return #SAVED end
    GetSavedInstanceInfo = function(i) return unpack(SAVED[i]) end
    Fire("UPDATE_INSTANCE_INFO")
    local locks = ns.CharacterLockouts("Player-60-0001")
    check(#locks == 2 and locks[1].name == "The Deadmines", "the dungeons and raids they're locked to are read, expired ones left out")
    local name, status = ns.LockoutText(locks[1])
    check(name == "The Deadmines" and status == "locked, resets in 2 days", "\"The Deadmines: locked, resets in 2 days\"")
    name, status = ns.LockoutText(locks[2])
    check(status == "3 of 10 bosses done, resets in 5 days", "a raid says how far in: " .. status)

    -- Another character's Mooncloth, crafted on them earlier.
    ns.db.cooldowns["Player-60-0002"] = { [18560] = { name = "Mooncloth", ready = clock + 3 * 86400 } }
    local chars = ns.CooldownCharacters()
    check(#chars == 2 and chars[1].key == "Player-60-0001" and chars[2].key == "Player-60-0002",
        "characters with something ready come first; one with nothing to track isn't listed")

    -- The page, by slash command.
    if AltGlancePages:IsShown() then AltGlancePages:Hide() end
    SlashCmdList.ALTGLANCE("cd")
    check(AltGlancePages:IsShown() and ns.db.page == "cooldowns", "/alts cd opens the Cooldowns page")
    local rows = AltGlancePages.rowList.rows
    check(rows[1].line.kind == "header" and rows[1].text:GetText() == "Dorian Stone  (you)" and rows[1].padSkip,
        "each character's name heads their lines")
    check(rows[2].text:GetText() == "Transmute" and rows[2].right:GetText() == "Ready", "what's ready first, in green: Ready")
    local texts = {}
    for _, row in ipairs(rows) do if row:IsShown() then texts[#texts + 1] = (row.text:GetText() or "") .. " | " .. (row.right:GetText() or "") end end
    local all = table.concat(texts, "\n")
    check(all:find("The Deadmines | locked, resets in 2 days", 1, true) and all:find("Mooncloth | in 3 days", 1, true),
        "lockouts and other characters' countdowns are listed: " .. all)
    -- Switching pages with the shoulder buttons and the tabs.
    AltGlancePages.tabs.reputation.__scripts.OnClick(AltGlancePages.tabs.reputation)
    check(ns.db.page == "reputation", "the Reputation tab switches page")
    _G["AltGlancePagesPadPADRSHOULDER"].__scripts.OnClick()
    check(ns.db.page == "cooldowns", "the right shoulder goes to Cooldowns")
    SlashCmdList.ALTGLANCE("cd")
    check(not AltGlancePages:IsShown(), "/alts cd again closes it")
    -- The list's buttons open the pages.
    if not AltGlanceWindow:IsShown() then ns.ToggleWindow() end
    AltGlanceWindow.reputationButton.__scripts.OnClick(AltGlanceWindow.reputationButton)
    check(AltGlancePages:IsShown() and ns.db.page == "reputation", "the list's Reputation button opens the page")
    AltGlanceWindow.cooldownsButton.__scripts.OnClick(AltGlanceWindow.cooldownsButton)
    check(AltGlancePages:IsShown() and ns.db.page == "cooldowns", "and its Cooldowns button switches to that page")
    AltGlancePages:Hide(); AltGlanceWindow:Hide()

    -- The login line: once a session, off with the Options row or /alts cd chat.
    ns.cooldownAnnounced = false
    local before = #printed
    check(ns.AnnounceReady() == 1 and printed[#printed]:find("AltGlance|r: Transmute is ready on Dorian Stone.", 1, true),
        "at login, chat says what's ready: " .. tostring(printed[#printed]))
    check(ns.AnnounceReady() == 0 and #printed == before + 1, "once a session")
    ns.db.cooldowns["Player-60-0002"][18560].ready = clock - 10
    check(ns.ReadyLine():find("^Ready now: ") and ns.ReadyLine():find("Transmute on Dorian Stone", 1, true)
        and ns.ReadyLine():find("Mooncloth on Alyssa Stone", 1, true),
        "several ready: one line naming them all: " .. tostring(ns.ReadyLine()))
    do
        local list = AltGlance_ReadyCooldowns()
        local names = {}
        for _, item in ipairs(list) do names[#names + 1] = item.name .. " on " .. item.who end
        names = table.concat(names, ", ")
        check(#list == 2 and names:find("Transmute on Dorian Stone", 1, true) and names:find("Mooncloth on Alyssa Stone", 1, true),
            "the Toolkit's next page gets the same ones: " .. names)
    end
    SlashCmdList.ALTGLANCE("cd chat")
    check(ns.db.cooldownAlert == false, "/alts cd chat turns the login line off")
    ns.cooldownAnnounced = false
    before = #printed
    check(ns.AnnounceReady() == 0 and #printed == before, "and then nothing is said")
    local alertRow
    for index, row in ipairs(ns.OPTION_ROWS) do if row.cooldownAlert then alertRow = index end end
    ns.PressOption(alertRow)
    check(ns.db.cooldownAlert ~= false and ns.OPTION_ROWS[alertRow].get(), "the Options row turns it back on")
    if AltGlanceOptions and AltGlanceOptions:IsShown() then AltGlanceOptions:Hide() end
    -- The login itself: raid info asked for, cooldowns read, the line said.
    local asked = false
    RequestRaidInfo = function() asked = true end
    ns.cooldownAnnounced = false
    timers = {}
    Fire("PLAYER_LOGIN")
    Run()
    check(asked and ns.cooldownAnnounced, "logging in asks for lockouts and says what's ready")
    -- Cooldown updates are read a moment later, never in a fight.
    timers = {}
    IN_COMBAT = true
    Fire("SPELL_UPDATE_COOLDOWN")
    check(#timers == 0, "cooldown changes in a fight aren't read")
    IN_COMBAT = false
    Fire("SPELL_UPDATE_COOLDOWN"); Fire("SPELL_UPDATE_COOLDOWN")
    check(#timers == 1, "out of one, a burst is read once")
    Run()

    -- An empty page says what would be there.
    ns.db.cooldowns, ns.db.lockouts, ns.db.cooldownSpells = {}, {}, {}
    IsPlayerSpell = function() return false end
    SlashCmdList.ALTGLANCE("cd")
    check(AltGlancePages.emptyLabel:IsShown() and AltGlancePages.emptyLabel:GetText():find("Nothing to show yet", 1, true)
        and AltGlancePages.emptyLabel:GetText():find("Transmutes, Mooncloth, the Salt Shaker", 1, true),
        "an empty Cooldowns page says what would appear there")
    AltGlancePages:Hide()

    C_Item.GetItemCount, C_Container.GetItemCooldown = savedCount, savedItemCD
    IsPlayerSpell, GetNumSavedInstances, GetSavedInstanceInfo, RequestRaidInfo = nil, nil, nil, nil
    UnitGUID, ns.db.chars, C_Timer, C_Spell = savedGUID, savedChars, savedTimer, savedSpell
end

-- 0.25.2: no "On your characters here" on grey junk or on white and green
-- gear; materials keep it.
do
    local saved = C_Item.GetItemInfo
    local facts = { [1] = { 0, 15 }, [2] = { 1, 7 }, [3] = { 2, 4 }, [4] = { 3, 2 }, [5] = { 1, 2 } }
    C_Item.GetItemInfo = function(id)
        local f = facts[id]
        if f then return "Item", "link", f[1], 1, 1, "", "", 1, "", 1, 1, f[2], 0 end
    end
    check(not ns.WorthHolderLines(1), "gray junk: no lines")
    check(ns.WorthHolderLines(2), "a white material keeps them")
    check(not ns.WorthHolderLines(3) and not ns.WorthHolderLines(5), "green and white gear: no lines")
    check(ns.WorthHolderLines(4), "blue gear keeps them")
    check(ns.WorthHolderLines(6), "not loaded yet: shown")
    C_Item.GetItemInfo = saved
end

-- The totals and the hint never run over each other.
do
    local shown, text = nil, "A on a heading sorts by it.  B closes."
    local label = { GetStringWidth = function() return 500 end }
    local hint = { Show = function() shown = true end, Hide = function() shown = false end,
        SetText = function(_, t) text = t end, GetStringWidth = function() return #text * 6 end }
    local savedPad = ns.PadUsed
    ns.PadUsed = function() return true end
    ns.FitFooter(label, hint, 900); check(shown and text:find("sorts by it", 1, true), "room for both: both")
    ns.FitFooter(label, hint, 600); check(shown and text == "B closes.", "tight: the short hint")
    ns.FitFooter(label, hint, 510); check(shown == false, "no room: the totals alone")
    ns.PadUsed = savedPad
end

-- The plan card keeps up: sent, still in the mail, and MailMate's own words.
do
    local savedGUID, savedChars, savedPlan, savedLoaded = UnitGUID, ns.db.chars, ns.db.plan, C_AddOns
    local key = "Player-91-0002"
    UnitGUID = function() return key end
    ns.db.chars = {
        ["Player-91-0001"] = { name = "Crafter", fullName = "Mirelle Stonefield", faction = "Alliance", bagItems = {} },
        ["Player-91-0002"] = { name = "Alt", fullName = "Corwin Brookfield", faction = "Alliance", bagItems = { [2672] = 3 } },
    }
    ns.db.plan = { to = "Player-91-0001", items = { { name = "Stew", profession = "Cooking", count = 1, reagents = { { id = 2672, n = 2 } } } } }
    C_AddOns = { IsAddOnLoaded = function(name) return name == "MailMate" end }
    check(ns.ShowPlanCard() and ns.PlanCard().hint:GetText():find("Quick send in MailMate", 1, true), "with MailMate: its Quick send is named")
    ns.db.chars["Player-91-0002"].bagItems = { [2672] = 1 }
    ns.db.chars["Player-91-0001"].mailItems = { [2672] = 2 }
    ns.UpdatePlanCard()
    check(not ns.PlanCard():IsShown(), "all sent: the card goes")
    key = "Player-91-0001"
    ns.ShowPlanCard()
    check(ns.PlanCard().send:GetText():find("Take from your mail:", 1, true) and not ns.PlanCard().send:GetText():find("craft away", 1, true),
        "on the crafter: it's still in the mail: " .. tostring(ns.PlanCard().send:GetText()))
    ns.db.chars["Player-91-0001"].mailItems, ns.db.chars["Player-91-0001"].bagItems = {}, { [2672] = 2 }
    ns.UpdatePlanCard()
    check(ns.PlanCard().send:GetText() == "You have everything: craft away.", "collected: craft away")
    ns.PlanCard():Hide()
    UnitGUID, ns.db.chars, ns.db.plan, C_AddOns = savedGUID, savedChars, savedPlan, savedLoaded
end

-- 0.26.0: what a material is for.
do
    local savedChars, savedRecipes, savedGUID, savedInfo, savedShift = ns.db.chars, ns.db.recipes, UnitGUID, C_Item, IsShiftKeyDown
    UnitGUID = function() return "Player-91-0001" end
    local function Char(name, full, faction) return { name = name, fullName = full, faction = faction or "Alliance", classFile = "MAGE", bagItems = {} } end
    ns.db.chars = { ["Player-91-0001"] = Char("Mira", "Mira Wolf"), ["Player-91-0002"] = Char("Tolan", "Tolan Wolf"),
        ["Player-91-0003"] = Char("Hord", "Hord Wolf", "Horde") }
    local function R(name, out, ...) local list = {}; for _, id in ipairs({ ... }) do list[#list + 1] = { id = id, n = 1 } end return { name = name, out = out, reagents = list } end
    local smith = { seen = 1, list = { R("Axe", 1, 9001), R("Belt", 2, 9001, 9002), R("Cap", 3, 9001), R("Dirk", 4, 9001), R("Epee", 5, 9001) } }
    ns.db.recipes = { ["Player-91-0001"] = { Blacksmithing = smith, Mining = { seen = 1, list = { R("Smelt", 6, 9001) } } },
        ["Player-91-0002"] = { Blacksmithing = smith }, ["Player-91-0003"] = { Cooking = { seen = 1, list = { R("Stew", 7, 9001, 9003) } } },
        ["Player-91-0009"] = { Cooking = { seen = 1, list = { R("Ghost Pie", 8, 9001) } } } }
    local levels = { 10, 20, 30, 40, 50 }
    C_Item = setmetatable({ GetItemInfo = function(id) return "item " .. id, nil, 1, levels[id] end }, { __index = savedInfo })
    IsShiftKeyDown = function() return false end
    ns.ResetUses()
    local text = Hover(9001)
    check(text:find("Your recipes that use this:", 1, true) and text:find("  Epee, Dirk, Cap, Belt\n", 1, true), "a material lists its recipes, best items first, four of them: " .. text)
    check(text:find("Blacksmithing = |cff%x+You|r, |cff%x+Tolan|r"), "once for everyone who knows the same ones, you first")
    check(text:find("Mining = |cff%x+You|r") and text:find("Smelt", 1, true), "each profession on its own")
    check(text:find("+1 more: hold Shift", 1, true), "and how many are left out")
    check(not text:find("Stew", 1, true) and not text:find("Ghost", 1, true), "not the other faction's, nor a removed character's")
    IsShiftKeyDown = function() return true end
    check(Hover(9001):find("Epee, Dirk, Cap, Belt, Axe", 1, true) and not Hover(9001):find("more", 1, true), "Shift shows them all")
    check(Hover(9003) == "" and Hover(9999) == "", "nothing on an item no recipe here uses")
    printed = {}
    SlashCmdList.ALTGLANCE("uses")
    check(table.concat(printed, "\n"):find("Epee, Dirk, Cap, Belt, Axe", 1, true), "/alts uses: the last material pointed at, in full")
    ns.db.recipeTooltip = false
    check(Hover(9001) == "", "turned off in Options")
    ns.db.recipeTooltip = nil
    ns.Forget("Player-91-0002")
    check(not Hover(9001):find("Tolan", 1, true), "a removed character's go at once")
    ns.db.chars, ns.db.recipes, UnitGUID, C_Item, IsShiftKeyDown = savedChars, savedRecipes, savedGUID, savedInfo, savedShift
    ns.db.forgotten["Player-91-0002"] = nil
    ns.ResetUses()
end

-- Deleted characters go by themselves: the game's own names for the account.
do
    local savedChars, savedGUID, savedName, savedUnit, savedForgotten = ns.db.chars, UnitGUID, GetUnitName, UnitName, ns.db.forgotten
    local function C(name, seen) return { name = name:match("^%S+"), fullName = name, faction = "Alliance", level = 5, money = 10, seen = seen or 100 } end
    ME.faction = "Alliance"
    local savedClock = GetTime
    GetTime = function() return NOW end
    UnitGUID = function() return "Player-77-0001" end
    ns.db.chars = { ["Player-77-0001"] = C("Me Wolf", clock), ["Player-77-0002"] = C("Kept Wolf"), ["Player-77-0003"] = C("Gone Wolf"),
        ["Player-77-0004"] = C("Also Wolf"), ["Player-88-0005"] = C("Far Wolf") }
    ns.db.forgotten, ns.db.hidden = nil, nil
    ns.db.recipes["Player-77-0003"] = { Cooking = { seen = 1, list = {} } }
    ns.db.bankAlt = { test = "Player-77-0003" }
    local function Has(id) return ns.db.chars[id] ~= nil end
    ns.CheckAccount(); NOW = NOW + 10; ns.CheckAccount()
    check(Has("Player-77-0003"), "a client that can't say who is on the account: nobody goes")
    Enum.AutoCompleteEntryFlag = { AccountCharacter = 128 }
    local account = {}
    C_AutoComplete = {
        IsRecognizedName = function(name, include) return include == 128 and account[name] == true end,
        GetAutoCompleteResults = function() return {} end,
    }
    ns.CheckAccount(); NOW = NOW + 10; ns.CheckAccount()
    check(Has("Player-77-0002") and Has("Player-77-0003"), "the game knows none of them: not believed, nobody goes")
    account["Kept Wolf"] = true
    ns.CheckAccount(); NOW = NOW + 10; ns.CheckAccount()
    check(Has("Player-77-0003"), "it knows fewer than it doesn't: not believed either")
    account["Also Wolf"] = true
    printed = {}
    ns.CheckAccount(); NOW = NOW + 10; ns.CheckAccount()
    check(not Has("Player-77-0003") and Has("Player-77-0002") and Has("Player-77-0004"), "a deleted character goes by itself, the others stay")
    check(Has("Player-88-0005"), "one on another realm is left alone")
    check(#printed == 1 and tostring(printed[1]):find("Gone Wolf", 1, true), "chat says who, once")
    check(ns.db.forgotten["Player-77-0003"] and ns.db.recipes["Player-77-0003"] == nil and ns.db.bankAlt.test == nil, "from everywhere, and other addons are told")
    account["Gone Wolf"] = true
    ns.CheckAccount()
    check(Has("Player-77-0003") and ns.db.recipes["Player-77-0003"] and ns.db.bankAlt.test == "Player-77-0003" and not ns.db.forgotten["Player-77-0003"],
        "known to the game again: back with everything")
    account["Gone Wolf"] = nil
    ns.CheckAccount()
    check(Has("Player-77-0003"), "one no is not enough")
    NOW = NOW + 10; ns.CheckAccount()
    check(not Has("Player-77-0003"), "two are")
    -- Played after all: back, and never hidden by itself again.
    UnitGUID = function() return "Player-77-0003" end
    GetUnitName = function() return "Gone Wolf" end
    ns.Snapshot()
    check(Has("Player-77-0003") and ns.db.hidden["Player-77-0003"] == nil and ns.db.recipes["Player-77-0003"], "played again: back with everything")
    UnitGUID = function() return "Player-77-0001" end
    ns.CheckAccount(); NOW = NOW + 10; ns.CheckAccount()
    check(Has("Player-77-0003"), "and not hidden by itself again")
    -- Deleted and made again with the same name.
    ns.db.chars["Player-77-0006"] = C("Kept Wolf", 5000)
    ns.CheckAccount()
    check(not Has("Player-77-0002") and Has("Player-77-0006"), "made again under the same name: the old one goes")
    ns.CheckAccount()
    check(not Has("Player-77-0002"), "and stays gone")
    ns.PrintDebug()
    GetTime = savedClock
    C_AutoComplete, Enum.AutoCompleteEntryFlag = nil, nil
    ns.db.chars, UnitGUID, GetUnitName, UnitName, ns.db.forgotten, ns.db.hidden = savedChars, savedGUID, savedName, savedUnit, savedForgotten, nil
end

-- 0.27.4: recipes noted under the right profession.
do
    local saved = { ns.db.recipes, C_TradeSkillUI, GetProfessions, GetProfessionInfo, C_Timer.After, ns.db.recipesChecked }
    local me = ns.CurrentKey()
    local BOOKS = { Leatherworking = { 501, 502, 503 }, Cooking = { 601, 602, 603, 604 } }
    local name, shows, owners, timers = nil, nil, true, {}
    C_Timer.After = function(_, fn) timers[#timers + 1] = fn end
    local function Run(times) for _ = 1, times do local list = timers; timers = {}; for _, fn in ipairs(list) do fn() end end end
    GetProfessions = function() return 1, nil, nil, nil, 2 end
    GetProfessionInfo = function(i) if i == 1 then return "Leatherworking", 1, 50, 75, 1, 0, 165 end return "Cooking", 1, 20, 75, 1, 0, 185 end
    C_TradeSkillUI = {
        GetBaseProfessionInfo = function() return { professionName = name } end,
        GetAllRecipeIDs = function() return BOOKS[shows] end,
        GetRecipeInfo = function(id) return { name = "Recipe " .. id, learned = true } end,
        GetRecipeSchematic = function(id) return { outputItemID = id, reagentSlotSchematics = { { reagents = { { itemID = 7 } }, quantityRequired = 1, required = true, reagentType = 1 } } } end,
        GetProfessionInfoByRecipeID = function(id)
            if not owners then return nil end
            return id < 600 and { professionName = "Leatherworking" } or { professionName = "Cooking" }
        end,
    }
    for _, says in ipairs({ true, false }) do
        owners, timers, ns.db.recipes = says, {}, {}
        name, shows = "Leatherworking", "Leatherworking"
        ns.ReadRecipes()
        check(ns.db.recipes[me].Leatherworking and #ns.db.recipes[me].Leatherworking.list == 3, "Leatherworking is recorded")
        name = "Cooking"   -- its name, still with the last list
        ns.ReadRecipes(); Run(2)
        check(ns.db.recipes[me].Cooking == nil, "the last profession's recipes aren't saved under the new name")
        shows = "Cooking"; Run(3)
        check(ns.db.recipes[me].Cooking and #ns.db.recipes[me].Cooking.list == 4, "once the right list is there, it's saved")
    end
    local function Book(...) local list = {}; for i, n in ipairs({ ... }) do list[i] = { name = n } end; return { list = list } end
    ns.db.recipes = {
        a = { Leatherworking = Book("Vest", "Boots", "Belt"), Cooking = Book("Vest", "Boots", "Belt") },
        b = { Cooking = Book("Stew", "Roast"), Leatherworking = Book("Vest") },
        c = { Alchemy = Book("X", "Y", "Z"), Tailoring = Book("X", "Y", "Z") },
    }
    ns.db.recipesChecked = nil
    ns.CleanRecipes()
    check(ns.db.recipes.a.Leatherworking and not ns.db.recipes.a.Cooking and ns.db.recipes.b.Cooking, "a list mixed up before is taken out, and the right one stays")
    check(not ns.db.recipes.c.Alchemy and not ns.db.recipes.c.Tailoring, "when it can't tell which is right, both are recorded again")
    ns.db.recipes, C_TradeSkillUI, GetProfessions, GetProfessionInfo, C_Timer.After, ns.db.recipesChecked = unpack(saved, 1, 6)
end

-- Where the controller's cursor starts, at every opening of each window.
do
    local function Open(name, toggle, what, good)
        if _G[name] and _G[name]:IsShown() then toggle() end
        for turn = 1, 3 do
            toggle()
            local w = _G[name]
            local first = w.padFirst()
            check(w:IsShown() and first and first:IsShown() and good(first, w), "cursor: " .. what .. ", opening " .. turn)
            toggle()
        end
    end
    Open("AltGlanceWindow", ns.ToggleWindow, "the list starts on the character being played", function(b) return b.record and b.record.isCurrent end)
    Open("AltGlanceOptions", ns.ToggleOptions, "the options start on the first one", function(b) return b.optionIndex == 1 end)
    Open("AltGlancePlanner", ns.TogglePlanner, "the planner starts on a recipe or Record", function(b, w) return b.recipeRow or b == w.record or b == w.recordPrompt.button end)
    Open("AltGlancePages", function() ns.TogglePages("cooldowns") end, "the pages start on a line or their tab", function(b) return (b.line and b.line.kind ~= "header") or b.on ~= nil end)
end

-- Class quests, told by SwiftQuest (Pages.lua).
do
    local function Texts()
        local all = {}
        for _, row in ipairs(AltGlancePages.rowList.rows) do
            if row:IsShown() then all[#all + 1] = (row.text:GetText() or "") .. " | " .. (row.right:GetText() or "") end
        end
        return table.concat(all, "\n")
    end
    if AltGlancePages:IsShown() then AltGlancePages:Hide() end
    -- Without SwiftQuest: no page, no button, no error.
    check(not ns.HasClassQuests() and AltGlanceWindow.questsButton == nil and not AltGlancePages.tabs.quests:IsShown(), "class quests: without SwiftQuest nothing shows")
    local before = #printed
    SlashCmdList.ALTGLANCE("quests")
    check(not AltGlancePages:IsShown() and printed[#printed]:find("needs the SwiftQuest addon", 1, true), "class quests: and the command says what it needs")
    ns.db.page = "quests"
    ns.TogglePages()
    check(AltGlancePages.tabs.reputation.on:IsShown(), "class quests: a page kept from before falls back to one that is there")
    _G["AltGlancePagesPadPADRSHOULDER"].__scripts.OnClick(); _G["AltGlancePagesPadPADRSHOULDER"].__scripts.OnClick()
    check(ns.db.page == "cooldowns", "class quests: the shoulders don't go to it either")
    AltGlancePages:Hide()

    local ANSWER = { level = 20, next = 30, quests = {
        { name = "The Shieldsmith", level = 20, where = "Yorus Barleybrew in Redridge Mountains", teaches = { "Berserker Stance", "Intercept" } },
        { name = "Path of Iron", level = 20, log = true, teaches = {} }, { name = "Lost One", level = 10, teaches = {} } } }
    local opened = 0
    SwiftQuest_ClassQuestList = function() return ANSWER end
    SwiftQuest_ClassQuests = function() opened = opened + 1 end
    AltGlancePages.tabs.quests:Show()        -- made when the window is, after every addon has loaded
    local me = ns.CurrentKey()
    local others = {}
    for key in pairs(ns.db.chars) do if key ~= me then others[#others + 1] = key end end
    table.sort(others)
    ns.db.classQuests = { [others[1]] = { level = 12, quests = {}, next = 14 }, ["Player-60-gone"] = { level = 9, quests = {} } }
    SlashCmdList.ALTGLANCE("quests")
    check(AltGlancePages:IsShown() and ns.db.page == "quests" and ns.db.classQuests[me] == ANSWER, "class quests: the page opens, with this character read afresh")
    local rows, said = AltGlancePages.rowList.rows, Texts()
    check(rows[1].line.kind == "header" and rows[1].text:GetText():find("(you)", 1, true) and rows[1].padSkip, "class quests: who can learn a spell comes first: " .. rows[1].text:GetText())
    check(said:find("The Shieldsmith | Teaches Berserker Stance +1", 1, true) and said:find("Path of Iron | In the quest log", 1, true)
        and said:find("More at level 30 | ", 1, true) and said:find("Nothing now. More at level 14 | ", 1, true), "class quests: what, what for, and when more: " .. said)
    check(#ns.ClassQuestCharacters() == 2, "class quests: someone not on the list isn't shown")
    check(AltGlancePages.padFirst() == rows[2], "class quests: the cursor starts on the first quest")
    rows[2].__scripts.OnEnter(rows[2])
    check(AltGlancePages.hint:GetText() == "Starts with Yorus Barleybrew in Redridge Mountains. Teaches Berserker Stance and Intercept.", "class quests: who gives it, under the list: " .. AltGlancePages.hint:GetText())
    rows[2].__scripts.OnLeave(rows[2])
    check(AltGlancePages.hint:GetText():find("see who gives it", 1, true), "class quests: and off it again the usual line")
    check(rows[2].padDoes == "Show me the way" and rows[5].padDoes == "", "class quests: A is offered only where it does something")
    check(ns.QuestWords({ name = "x", teaches = {} }) == "Where it starts isn't known yet.", "class quests: an unknown start is said")
    local fighting = InCombatLockdown
    InCombatLockdown = function() return true end
    rows[2].__scripts.OnClick(rows[2])
    check(opened == 0 and AltGlancePages:IsShown(), "class quests: not in a fight")
    InCombatLockdown = fighting
    rows[5].__scripts.OnClick(rows[5])
    check(opened == 0, "class quests: other rows do nothing")
    rows[2].__scripts.OnClick(rows[2])
    check(opened == 1 and not AltGlancePages:IsShown(), "class quests: A opens SwiftQuest, which shows the way")

    -- Pages with the shoulders, there and back.
    ns.TogglePages("reputation")
    local R, L = _G["AltGlancePagesPadPADRSHOULDER"].__scripts.OnClick, _G["AltGlancePagesPadPADLSHOULDER"].__scripts.OnClick
    R(); R(); R()
    check(ns.db.page == "quests", "class quests: the right shoulder goes on to it")
    L(); check(ns.db.page == "cooldowns", "class quests: and the left one back")
    AltGlancePages:Hide()

    -- Three openings; the answer going wrong; a character that goes.
    for turn = 1, 3 do
        ns.TogglePages("quests")
        check(AltGlancePages.padFirst() == rows[2], "class quests: the cursor, opening " .. turn)
        ns.TogglePages("quests")
    end
    SwiftQuest_ClassQuestList = function() error("broken") end
    AltGlance_ReadClassQuests()
    SwiftQuest_ClassQuestList = function() return nil end
    AltGlance_ReadClassQuests()
    check(ns.db.classQuests[me] == ANSWER, "class quests: no answer keeps what was known")
    ns.Forget(others[1])
    check(ns.db.classQuests[others[1]] == nil, "class quests: a removed character's go too")
    SwiftQuest_ClassQuestList, SwiftQuest_ClassQuests = nil, nil
end
