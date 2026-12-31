local addonName, ns = ...

-- The list of characters: one row each, columns that sort when their
-- heading is clicked, a total at the bottom. Drawn from plain colours and
-- lines, so it needs no texture files.

local ACCENT_R, ACCENT_G, ACCENT_B = 0.85, 0.63, 0.40
local HEADER_HEIGHT, HEADING_HEIGHT, FOOTER_HEIGHT = 38, 24, 34
local ROW_HEIGHT, VISIBLE_ROWS = 24, 14
local PADDING = 12

-- Columns, left to right. A column with a sort key sorts when clicked.
-- Optional columns are left out with "Fewer columns" (ns.db.compactList),
-- so the list fits a small screen.
local COLUMNS = {
    { key = "faction", label = "Faction", short = "Side", width = 44, sort = "faction", justify = "CENTER" },
    { key = "name", label = "Character", short = "Name", width = 150, sort = "name" },
    { key = "realmType", label = "Realm", width = 58, sort = "realmType", justify = "CENTER", optional = true },
    { key = "bank", label = "Bank alt", short = "Bank", width = 52, justify = "CENTER", optional = true },
    { key = "level", label = "Level", short = "Lvl", width = 44, sort = "level", justify = "RIGHT" },
    { key = "money", label = "Gold", width = 112, sort = "money", justify = "RIGHT" },
    { key = "zone", label = "Last seen in", short = "Zone", width = 150, sort = "zone", optional = true },
    { key = "rested", label = "Rested", short = "Rest", width = 62, sort = "rested", justify = "RIGHT" },
    { key = "professions", label = "Professions", short = "Profs", width = 200 },
    { key = "bags", label = "Bags free", short = "Bags", width = 64, sort = "bags", justify = "RIGHT", optional = true },
    { key = "seen", label = "Last played", short = "Played", width = 84, sort = "seen", justify = "RIGHT" },
}
local COLUMN_GAP = 10
local REMOVE_WIDTH = 22
local SCROLL_WIDTH = 22   -- room for the scroll bar right of the rows

local function Shown(column)
    return not (column.optional and ns.db.compactList)
end

-- The window's width with the columns shown now.
local function Width()
    local width = PADDING * 2 + REMOVE_WIDTH + SCROLL_WIDTH
    for _, column in ipairs(COLUMNS) do
        if Shown(column) then width = width + column.width + COLUMN_GAP end
    end
    return width
end
local HEIGHT = HEADER_HEIGHT + HEADING_HEIGHT + ROW_HEIGHT * VISIBLE_ROWS + FOOTER_HEIGHT + 8

local window, footerLabel, footerHint, emptyLabel, scrollBar
local rowList   -- the scrolling list of rows (ns.RowList), one row per character
local laidOut   -- the compactList setting the columns were last placed for
local rows, headings = {}, {}
local list = {}
-- The character whose remove button was pressed once, and when.
local armedKey, armedAt

local function Fill(frame, r, g, b, a, layer)
    local texture = frame:CreateTexture(nil, layer or "BACKGROUND")
    texture:SetAllPoints()
    texture:SetColorTexture(r, g, b, a)
    return texture
end

local function Outline(frame, alpha)
    local function Edge(point1, point2, isVertical)
        local edge = frame:CreateTexture(nil, "BORDER")
        edge:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, alpha)
        edge:SetPoint(point1)
        edge:SetPoint(point2)
        if isVertical then edge:SetWidth(1) else edge:SetHeight(1) end
    end
    Edge("TOPLEFT", "TOPRIGHT", false)
    Edge("BOTTOMLEFT", "BOTTOMRIGHT", false)
    Edge("TOPLEFT", "BOTTOMLEFT", true)
    Edge("TOPRIGHT", "BOTTOMRIGHT", true)
end

local function Label(parent, font, justify)
    local label = parent:CreateFontString(nil, "OVERLAY", font)
    label:SetJustifyH(justify or "LEFT")
    label:SetWordWrap(false)
    return label
end

-- Money with the game's coin icons where it offers them, otherwise as text.
local function MoneyText(copper)
    local coins = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString
    if coins then
        local ok, text = pcall(coins, copper)
        if ok and ns.Usable(text) then return text end
    end
    return ns.Money(copper)
end

local function ClassColor(classFile)
    if classFile then
        local color = C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(classFile)
            or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile])
        if color and color.r then
            return color.r, color.g, color.b
        end
    end
    return 1, 1, 1
end

-- Each faction's crest (the game's own small icons) and colour: a red tint
-- for the Horde and a blue one for the Alliance, behind the whole row.
local FACTIONS = {
    Horde = { icon = "Interface\\FriendsFrame\\PlusManz-Horde", r = 0.75, g = 0.12, b = 0.10 },
    Alliance = { icon = "Interface\\FriendsFrame\\PlusManz-Alliance", r = 0.15, g = 0.35, b = 0.85 },
}
ns.FACTIONS = FACTIONS
local ICON_SIZE = 16

-- Short names, so every profession fits in its column ("Herb 34, Skin 75,
-- FA 23"); the row's tooltip has them in full, with their maximum.
local SHORT = {
    Alchemy = "Alch", Blacksmithing = "BS", Enchanting = "Ench", Engineering = "Eng", Herbalism = "Herb",
    Inscription = "Insc", Jewelcrafting = "JC", Leatherworking = "LW", Mining = "Mine", Skinning = "Skin",
    Tailoring = "Tail", Cooking = "Cook", ["First Aid"] = "FA", Fishing = "Fish", Archaeology = "Arch",
}
-- Each kind of realm in its own colour: PvP red, RP purple, Normal green.
local REALM_COLOURS = {
    ["RP PvP"] = { 1, 0.55, 0.75 }, PvP = { 1, 0.42, 0.38 }, RP = { 0.72, 0.6, 1 }, Normal = { 0.55, 0.9, 0.55 },
}
function ns.RealmTypeColor(kind)
    local colour = REALM_COLOURS[kind or ""]
    if colour then return colour[1], colour[2], colour[3] end
    return 0.7, 0.7, 0.7
end

local function ProfessionText(record)
    local parts = {}
    for _, profession in ipairs(record.professions or {}) do
        parts[#parts + 1] = ("%s %d"):format(SHORT[profession.name] or profession.name, profession.level)
    end
    local text = table.concat(parts, ", ")
    -- A profession cooldown ready to use: said in green after the professions.
    if ns.CharacterCooldowns then
        for _, cooldown in ipairs(ns.CharacterCooldowns(record.key)) do
            if cooldown.ready then return text .. "  |cff50d050(cooldown ready)|r" end
        end
    end
    return text
end

-- "+45%" of a level, with "~" in front when it is an estimate.
local function RestedText(record)
    local fraction, estimated = ns.Rested(record, record.isCurrent)
    if fraction <= 0.005 then return "" end
    if ns.IsFullyRested and ns.IsFullyRested(record, record.isCurrent) then return "|cff60a0fffull|r" end
    return ("%s+%d%%"):format(estimated and "~" or "", fraction * 100 + 0.5)
end

local CELLS = {
    -- The faction column shows the crest (row.faction), no text.
    faction = function() return "" end,
    -- The Bank alt column shows a tick box (row.bank), no text.
    bank = function() return "" end,
    name = function(record) return ns.DisplayName(record) end,
    level = function(record) return record.level and tostring(record.level) or "" end,
    money = function(record) return record.money and MoneyText(record.money) or "" end,
    zone = function(record) return record.zone or "" end,
    realmType = function(record) return ns.RealmType(ns.RealmOf(record.key, record)) or "" end,
    rested = RestedText,
    professions = ProfessionText,
    bags = function(record)
        return record.bagFree and ("%d / %d"):format(record.bagFree, record.bagTotal or 0) or ""
    end,
    seen = function(record)
        if record.isCurrent then return "now" end
        return record.seen and ns.Ago(record.seen) or ""
    end,
}

local function RowOnEnter(row)
    local record = row.record
    if not record then return end
    if not ns.PadHints.Own(row, "ANCHOR_RIGHT") then return end
    local r, g, b = ClassColor(record.classFile)
    GameTooltip:AddLine(ns.DisplayName(record), r, g, b)
    local who = {}
    if record.level then who[#who + 1] = "Level " .. record.level end
    if record.class then who[#who + 1] = record.class end
    if #who > 0 then GameTooltip:AddLine(table.concat(who, " "), 1, 1, 1) end
    local faction = FACTIONS[record.faction or ""]
    if faction then
        GameTooltip:AddLine(("|T%s:0|t %s"):format(faction.icon, record.faction),
            math.min(1, faction.r + 0.25), math.min(1, faction.g + 0.25), math.min(1, faction.b + 0.25))
    elseif record.faction then
        GameTooltip:AddLine(record.faction, 0.7, 0.7, 0.7)
    end
    local realm = ns.RealmOf(record.key, record)
    if realm and realm ~= "" then
        local kind = ns.RealmType(realm)
        GameTooltip:AddLine(kind and ("%s  (%s realm)"):format(realm, kind) or realm, 0.7, 0.7, 0.7)
    end
    if record.money then
        GameTooltip:AddLine(MoneyText(record.money), 1, 1, 1)
    end
    if record.xp and record.xpMax and record.xpMax > 0 then
        GameTooltip:AddLine(("%d%% of the way through the level"):format(record.xp / record.xpMax * 100), 1, 1, 1)
    end
    local fraction, estimated = ns.Rested(record, record.isCurrent)
    if fraction > 0.005 then
        GameTooltip:AddLine(("Rested: %d%% of a level%s"):format(fraction * 100 + 0.5,
            estimated and " (estimated from time away)" or ""), 0.6, 0.8, 1)
    end
    if ns.IsFullyRested and ns.IsFullyRested(record, record.isCurrent) then
        GameTooltip:AddLine("Fully rested: one and a half levels' worth", 0.6, 0.8, 1)
    elseif ns.SecondsToFullyRested then
        local seconds = ns.SecondsToFullyRested(record, record.isCurrent)
        if seconds then
            local days, hours = math.floor(seconds / 86400), math.floor(seconds / 3600) % 24
            GameTooltip:AddLine(days > 0 and ("Fully rested in %d %s %d h%s"):format(days, days == 1 and "day" or "days", hours,
                record.resting and "" or " (faster at an inn or in a city)")
                or ("Fully rested in %d h%s"):format(math.max(1, hours), record.resting and "" or " (faster at an inn or in a city)"), 0.5, 0.6, 0.8)
        end
    end
    for _, profession in ipairs(record.professions or {}) do
        GameTooltip:AddLine(profession.max and ("%s %d / %d"):format(profession.name, profession.level, profession.max)
            or ("%s %d"):format(profession.name, profession.level), 1, 0.82, 0)
    end
    if ns.CharacterCooldowns then
        for _, cooldown in ipairs(ns.CharacterCooldowns(record.key)) do
            if cooldown.ready then
                GameTooltip:AddLine(cooldown.name .. ": ready", 0.31, 0.82, 0.31)
            else
                GameTooltip:AddLine(("%s: ready %s"):format(cooldown.name, ns.WhenText(cooldown.at)), 0.7, 0.7, 0.7)
            end
        end
    end
    if record.seen and not record.isCurrent then
        GameTooltip:AddLine(("Last played %s, on %s"):format(ns.Ago(record.seen), date("%Y-%m-%d", record.seen)), 0.5, 0.5, 0.5)
    end
    GameTooltip:Show()
end

-- Places a row's cells for the columns shown now.
local function PlaceRow(row)
    row:SetSize(Width() - PADDING * 2 - SCROLL_WIDTH, ROW_HEIGHT)
    local x = 8
    for _, column in ipairs(COLUMNS) do
        local cell = row.cells[column.key]
        local shown = Shown(column)
        cell:ClearAllPoints()
        cell:SetPoint("LEFT", x, 0)
        cell:SetShown(shown)
        if column.key == "bank" then
            row.bank:ClearAllPoints()
            row.bank:SetPoint("LEFT", x + (column.width - 18) / 2, 0)
            row.bank:SetShown(shown)
        end
        if shown then x = x + column.width + COLUMN_GAP end
    end
end

local function CreateRow(index)
    local row = CreateFrame("Button", nil, rowList.child)
    row:SetSize(Width() - PADDING * 2 - SCROLL_WIDTH, ROW_HEIGHT)
    rowList:Place(row, index)
    if index % 2 == 0 then
        Fill(row, 1, 1, 1, 0.03)
    end
    -- The faction's colour, faintly, behind the row.
    row.tint = Fill(row, 1, 1, 1, 0, "BORDER")
    local hover = row:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.07)
    -- Marks the character being played.
    row.stripe = row:CreateTexture(nil, "ARTWORK")
    row.stripe:SetPoint("TOPLEFT")
    row.stripe:SetPoint("BOTTOMLEFT")
    row.stripe:SetWidth(3)
    row.stripe:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)

    -- The faction's crest, centred in the Faction column.
    row.faction = row:CreateTexture(nil, "ARTWORK")
    row.faction:SetSize(ICON_SIZE, ICON_SIZE)
    row.faction:SetPoint("LEFT", 8 + (COLUMNS[1].width - ICON_SIZE) / 2, 0)

    row.cells = {}
    for _, column in ipairs(COLUMNS) do
        local cell = Label(row, ns.Font("GameFontHighlightSmall"), column.justify)
        cell:SetWidth(column.width)
        row.cells[column.key] = cell
        if column.key == "bank" then
            -- A tick box: ticked for this realm and faction's bank alt.
            local box = CreateFrame("Button", nil, row)
            box:SetSize(18, 18)
            Fill(box, ACCENT_R, ACCENT_G, ACCENT_B, 0.7)
            local inside = box:CreateTexture(nil, "BORDER")
            inside:SetPoint("TOPLEFT", 1, -1)
            inside:SetPoint("BOTTOMRIGHT", -1, 1)
            inside:SetColorTexture(0.08, 0.08, 0.09, 1)
            box.tick = box:CreateTexture(nil, "ARTWORK")
            box.tick:SetPoint("TOPLEFT", 4, -4)
            box.tick:SetPoint("BOTTOMRIGHT", -4, 4)
            box.tick:SetColorTexture(0.4, 0.9, 0.4, 1)
            local glow = box:CreateTexture(nil, "HIGHLIGHT")
            glow:SetAllPoints()
            glow:SetColorTexture(1, 1, 1, 0.15)
            box:SetScript("OnClick", function(self)
                local record = row.record
                if record then ns.ToggleBankAlt(record.key) end
            end)
            box:SetScript("OnEnter", function(self)
                local record = row.record
                if not ns.PadHints.Own(self, "ANCHOR_RIGHT") then return end
                GameTooltip:AddLine("Bank alt", 1, 1, 1)
                GameTooltip:AddLine(("The character whose name the mailbox fills in, for %s on their realm. Click to %s."):format(
                    record and record.faction or "their faction",
                    record and ns.IsBankAlt(record.key) and "clear it" or "make " .. (record and ns.DisplayName(record) or "them") .. " the bank alt"),
                    0.8, 0.8, 0.8, true)
                GameTooltip:Show()
            end)
            box:SetScript("OnLeave", function() GameTooltip:Hide() end)
            row.bank = box
        end
    end
    PlaceRow(row)

    -- Removing takes two presses, so a slip does not lose a record.
    local remove = CreateFrame("Button", nil, row)
    remove:SetSize(REMOVE_WIDTH - 4, ROW_HEIGHT - 6)
    remove:SetPoint("RIGHT", -2, 0)
    -- Red while it waits for the second press.
    remove.armed = Fill(remove, 0.8, 0.15, 0.15, 0.75, "BORDER")
    remove.armed:Hide()
    local removeHover = remove:CreateTexture(nil, "HIGHLIGHT")
    removeHover:SetAllPoints()
    removeHover:SetColorTexture(0.9, 0.2, 0.2, 0.45)
    local removeLabel = Label(remove, ns.Font("GameFontDisableSmall"), "CENTER")
    removeLabel:SetPoint("CENTER")
    removeLabel:SetText("x")
    remove.label = removeLabel
    remove:SetScript("OnClick", function(self)
        local record = row.record
        if not record then return end
        if armedKey == record.key and GetTime() - armedAt < 6 then
            armedKey = nil
            GameTooltip:Hide()
            ns.Print(ns.RemovedText(ns.Forget(record.key)))
            ns.RefreshWindow()
        else
            armedKey, armedAt = record.key, GetTime()
            ns.Print(("Press the x again to remove %s from the list."):format(ns.DisplayName(record)))
            ns.RefreshWindow()
            -- The tooltip says so too, and the x goes back to normal after
            -- six seconds.
            local onEnter = self:GetScript("OnEnter")
            if onEnter and GameTooltip:IsOwned(self) then onEnter(self) end
            if C_Timer and C_Timer.After then C_Timer.After(6.1, function() ns.RefreshWindow() end) end
        end
    end)
    remove:SetScript("OnEnter", function(self)
        local record = row.record
        if not ns.PadHints.Own(self, "ANCHOR_RIGHT") then return end
        if record and armedKey == record.key and GetTime() - armedAt < 6 then
            GameTooltip:AddLine("Press again to remove", 1, 0.35, 0.3)
            GameTooltip:AddLine(("%s goes from the list (they come back if you log in to them)."):format(ns.DisplayName(record)), 0.8, 0.8, 0.8, true)
        else
            GameTooltip:AddLine("Remove from the list", 1, 1, 1)
            GameTooltip:AddLine("For a character you no longer have. Press twice.", 0.7, 0.7, 0.7)
        end
        GameTooltip:Show()
    end)
    remove:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row.remove = remove

    row:SetScript("OnEnter", RowOnEnter)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[index] = row
    return row
end

-- Places the headings and rows for the columns shown now, and sizes the
-- window to fit them.
local function Layout()
    laidOut = ns.db.compactList and true or false
    window:SetWidth(Width())
    local x = PADDING + 8
    for _, heading in ipairs(headings) do
        local column = heading.column
        heading:ClearAllPoints()
        heading:SetPoint("TOPLEFT", x, -HEADER_HEIGHT)
        heading:SetShown(Shown(column))
        if Shown(column) then x = x + column.width + COLUMN_GAP end
    end
    rowList:SetWidth(Width() - PADDING * 2 - SCROLL_WIDTH)
    for _, row in pairs(rows) do PlaceRow(row) end
    if window:IsShown() then ns.FitWindow(window) end
end

local function Refresh()
    if laidOut ~= (ns.db.compactList and true or false) then Layout() end
    local total
    list, total = ns.Characters()

    for index = 1, math.max(#list, #rows) do
        local record = list[index]
        local row = rows[index]
        if record then
            row = row or CreateRow(index)
            row.record = record
            for _, column in ipairs(COLUMNS) do
                row.cells[column.key]:SetText(CELLS[column.key](record))
            end
            row.cells.name:SetTextColor(ClassColor(record.classFile))
            row.cells.realmType:SetTextColor(ns.RealmTypeColor(row.cells.realmType:GetText()))
            local faction = FACTIONS[record.faction or ""]
            if faction then
                row.faction:SetTexture(faction.icon)
                row.faction:Show()
                row.tint:SetColorTexture(faction.r, faction.g, faction.b, 0.16)
            else
                row.faction:Hide()
                row.tint:SetColorTexture(1, 1, 1, 0)
            end
            row.stripe:SetShown(record.isCurrent)
            row.bank.tick:SetShown(ns.IsBankAlt and ns.IsBankAlt(record.key) or false)
            -- The character being played cannot be removed; it would only
            -- be recorded again straight away.
            row.remove:SetShown(not record.isCurrent)
            local armed = armedKey == record.key and GetTime() - armedAt < 6
            row.remove.armed:SetShown(armed)
            row.remove.label:SetTextColor(1, armed and 1 or 0.5, armed and 1 or 0.5)
            row:Show()
        elseif row then
            row.record = nil
            row:Hide()
        end
    end
    rowList:SetTotal(#list)

    -- An arrow on the heading the list is sorted by.
    for _, heading in ipairs(headings) do
        local column = heading.column
        local arrow = ""
        if column.sort and column.sort == ns.db.sortBy then
            arrow = ns.db.sortDescending and " v" or " ^"
        end
        heading.label:SetText(column.label .. arrow)
        -- Too wide for its column (big text, a handheld): the short name.
        local width = tonumber((heading.label:GetStringWidth())) or 0
        if column.short and width > column.width - 2 then heading.label:SetText(column.short .. arrow) end
    end

    -- No one yet, or only the character being played: say how the others
    -- get here.
    emptyLabel:SetShown(#list <= 1)
    emptyLabel:SetText(#list == 0 and "No characters recorded yet."
        or "Log in on your other characters once and they'll appear here.")
    -- Gold cannot cross between the factions, so each one's total is shown
    -- as well, behind its crest.
    local count, gold = {}, {}
    local me = ns.CurrentKey()
    local mine = me and ns.db.chars[me]
    for _, record in ipairs(list) do
        local key = FACTIONS[record.faction or ""] and record.faction or nil
        if key and mine and not ns.SameRealm(me, mine, record.key, record) then key = nil end
        if key then
            count[key] = (count[key] or 0) + 1
            gold[key] = (gold[key] or 0) + (record.money or 0)
        end
    end
    local text = ("%d character%s      Total: %s"):format(#list, #list == 1 and "" or "s", MoneyText(total))
    for _, key in ipairs({ "Horde", "Alliance" }) do
        if count[key] then
            text = text .. ("      |T%s:0|t %s on this realm: %d character%s, %s"):format(FACTIONS[key].icon, key,
                count[key], count[key] == 1 and "" or "s", MoneyText(gold[key]))
        end
    end
    footerLabel:SetText(text)
    -- Mouse words for the mouse, controller words for a controller.
    footerHint:SetText(not ns.PadUsed() and "Click a heading to sort."
        or ns.PadCursorOn() and ""   -- the bar under the window says it
        or ns.PadHints.Fill("{DPAD} scrolls.  {B} closes.", 18))
    if ns.PadCursorOn() then footerHint:Hide() else ns.FitFooter(footerLabel, footerHint, (tonumber(window:GetWidth()) or 0) - PADDING * 2) end
end

-- The totals and the hint share one line: when both don't fit, the hint
-- goes shorter, then away. The totals matter more.
function ns.FitFooter(label, hint, room)
    local function Fits()
        local words = tonumber((label:GetStringWidth())) or 0
        local more = tonumber((hint:GetStringWidth())) or 0
        return room <= 0 or words + more + 20 <= room
    end
    hint:Show()
    if Fits() then return end
    if ns.PadUsed() then
        hint:SetText(ns.PadHints.Fill("{B} closes.", 18))
        if Fits() then return end
    end
    hint:Hide()
end

local function SortBy(key)
    if ns.db.sortBy == key then
        ns.db.sortDescending = not ns.db.sortDescending
    else
        -- Names, zones and factions read best A to Z; numbers, biggest first.
        ns.db.sortBy = key
        ns.db.sortDescending = not (key == "name" or key == "zone" or key == "faction" or key == "realmType")
    end
    Refresh()
    rowList:ScrollTo(0)
end

local function CreateWindow()
    if not ns.db.compactChosen and not ns.db.compactList then
        local screen = UIParent.GetWidth and UIParent:GetWidth()
        if type(screen) == "number" and screen > 400 and Width() > screen - 40 then
            ns.db.compactList = true
            ns.Print("Fewer columns are on, to fit your screen. /alts compact shows every column.")
        end
    end
    window = CreateFrame("Frame", addonName .. "Window", UIParent)
    window:SetSize(Width(), HEIGHT)
    window:SetPoint("CENTER")
    window:SetFrameStrata("HIGH")
    window:SetToplevel(true)
    window:EnableMouse(true)
    window:SetMovable(true)
    window:SetClampedToScreen(true)
    window:Hide()
    Fill(window, 0.05, 0.05, 0.06, 0.97)
    Outline(window, 0.55)
    -- Lets Escape close the window.
    tinsert(UISpecialFrames, addonName .. "Window")
    ns.CloseWithPadB(window)
    -- The rows, one per character, scrolling inside the window.
    rowList = ns.RowList(window, Width() - PADDING * 2 - SCROLL_WIDTH, ROW_HEIGHT, VISIBLE_ROWS, function(first)
        if scrollBar then scrollBar:Update(first, rowList.total, VISIBLE_ROWS) end
    end)
    rowList.scroll:SetPoint("TOPLEFT", PADDING, -(HEADER_HEIGHT + HEADING_HEIGHT))
    window.rowList = rowList
    -- The game's controller cursor goes in: rows (their tooltips), headings,
    -- the Bank alt boxes, the remove x and the buttons at the top. Walking
    -- past the last row shown scrolls the list.
    ns.PadCursor(window)
    -- It starts on the character being played.
    window.padFirst = function()
        for _, row in ipairs(rows) do
            if row:IsShown() and row.record and row.record.isCurrent then return row end
        end
        return rows[1] and rows[1]:IsShown() and rows[1] or window.how
    end
    -- Without the game's cursor, the D-pad scrolls the list (the planner
    -- has it while open).
    ns.PadKey(window, "PADDUP", function() rowList:ScrollTo(rowList.offset - 1) end, 1, true)
    ns.PadKey(window, "PADDDOWN", function() rowList:ScrollTo(rowList.offset + 1) end, 1, true)

    local header = CreateFrame("Frame", nil, window)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(HEADER_HEIGHT)
    -- Drag the title bar to move it; it opens there next time.
    ns.MakeDraggable(header, window, "windowPosition")
    Fill(header, 0.16, 0.12, 0.08, 1)
    local title = Label(header, ns.Font("GameFontNormalLarge"))
    title:SetPoint("LEFT", PADDING, 0)
    title:SetText("AltGlance")
    title:SetTextColor(1, 0.9, 0.75)

    local close = CreateFrame("Button", nil, header)
    close:SetSize(HEADER_HEIGHT, HEADER_HEIGHT)
    close:SetPoint("RIGHT")
    local closeHover = close:CreateTexture(nil, "HIGHLIGHT")
    closeHover:SetAllPoints()
    closeHover:SetColorTexture(0.9, 0.2, 0.2, 0.45)
    -- The cross is two drawn strokes, so it needs no font glyph or texture.
    for _, direction in ipairs({ 1, -1 }) do
        local stroke = close:CreateLine(nil, "ARTWORK")
        stroke:SetThickness(2)
        stroke:SetColorTexture(0.9, 0.9, 0.9, 1)
        stroke:SetStartPoint("CENTER", close, -6, 6 * direction)
        stroke:SetEndPoint("CENTER", close, 6, -6 * direction)
    end
    close:SetScript("OnClick", function() window:Hide() end)

    -- Opens the profession planner.
    local planner = CreateFrame("Button", nil, header)
    planner:SetSize(110, HEADER_HEIGHT - 12)
    planner:SetPoint("RIGHT", close, "LEFT", -8, 0)
    Fill(planner, 0.30, 0.22, 0.12, 1)
    Outline(planner, 0.6)
    local plannerHover = planner:CreateTexture(nil, "HIGHLIGHT")
    plannerHover:SetAllPoints()
    plannerHover:SetColorTexture(1, 1, 1, 0.12)
    local plannerLabel = Label(planner, ns.Font("GameFontHighlight"), "CENTER")
    plannerLabel:SetPoint("CENTER")
    plannerLabel:SetText("Professions")
    planner:SetScript("OnClick", function() ns.TogglePlanner() end)
    window.plannerButton = planner

    -- Opens the Options window.
    local options = CreateFrame("Button", nil, header)
    options:SetSize(80, HEADER_HEIGHT - 12)
    options:SetPoint("RIGHT", planner, "LEFT", -8, 0)
    Fill(options, 0.16, 0.12, 0.08, 1)
    Outline(options, 0.45)
    local optionsHover = options:CreateTexture(nil, "HIGHLIGHT")
    optionsHover:SetAllPoints()
    optionsHover:SetColorTexture(1, 1, 1, 0.12)
    local optionsLabel = Label(options, ns.Font("GameFontHighlight"), "CENTER")
    optionsLabel:SetPoint("CENTER")
    optionsLabel:SetText("Options")
    options:SetScript("OnClick", function() ns.ToggleOptions() end)
    window.optionsButton = options

    -- Open the Cooldowns and Reputation pages (Pages.lua).
    local function PageButton(text, width, anchor, page)
        local button = CreateFrame("Button", nil, header)
        button:SetSize(width, HEADER_HEIGHT - 12)
        button:SetPoint("RIGHT", anchor, "LEFT", -8, 0)
        Fill(button, 0.30, 0.22, 0.12, 1)
        Outline(button, 0.6)
        local hover = button:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints()
        hover:SetColorTexture(1, 1, 1, 0.12)
        local label = Label(button, ns.Font("GameFontHighlight"), "CENTER")
        label:SetPoint("CENTER")
        label:SetText(text)
        button:SetScript("OnClick", function() ns.TogglePages(page) end)
        return button
    end
    window.cooldownsButton = PageButton("Cooldowns", 96, options, "cooldowns")
    window.reputationButton = PageButton("Reputation", 96, window.cooldownsButton, "reputation")
    -- Only with SwiftQuest, which knows the quests (every addon has loaded by now).
    if ns.HasClassQuests() then window.questsButton = PageButton("Class quests", 100, window.reputationButton, "quests") end
    window.how = PageButton("How to use", 96, window.questsButton or window.reputationButton)
    window.how:SetScript("OnClick", function() ns.ShowHowTo(window) end)

    -- Column headings; the sortable ones are buttons. Placed by Layout.
    for _, column in ipairs(COLUMNS) do
        local heading = CreateFrame(column.sort and "Button" or "Frame", nil, window)
        heading.padDoes = "Sort"
        heading:SetSize(column.width, HEADING_HEIGHT)
        heading.column = column
        heading.label = Label(heading, ns.Font("GameFontDisableSmall"), column.justify)
        heading.label:SetAllPoints()
        heading.label:SetTextColor(ACCENT_R, ACCENT_G, ACCENT_B, 0.9)
        if column.sort then
            local hover = heading:CreateTexture(nil, "HIGHLIGHT")
            hover:SetAllPoints()
            hover:SetColorTexture(1, 1, 1, 0.08)
            heading:SetScript("OnClick", function() SortBy(column.sort) end)
        end
        -- The full name, and what a click does.
        heading:EnableMouse(true)
        heading:SetScript("OnEnter", function(self)
            if not ns.PadHints.Own(self, "ANCHOR_TOP") then return end
            GameTooltip:AddLine(column.label, 1, 1, 1)
            if column.sort then
                GameTooltip:AddLine((ns.PadUsed() and "Press" or "Click") .. " to sort by this; again to reverse.", 0.8, 0.8, 0.8)
            end
            GameTooltip:Show()
        end)
        heading:SetScript("OnLeave", function() GameTooltip:Hide() end)
        headings[#headings + 1] = heading
    end
    Layout()

    emptyLabel = window:CreateFontString(nil, "OVERLAY", ns.Font("GameFontDisable"))
    emptyLabel:SetPoint("CENTER", 0, -20)
    emptyLabel:SetText("No characters recorded yet.")

    local footer = CreateFrame("Frame", nil, window)
    footer:SetPoint("BOTTOMLEFT", 1, 1)
    footer:SetPoint("BOTTOMRIGHT", -1, 1)
    footer:SetHeight(FOOTER_HEIGHT)
    Fill(footer, 0, 0, 0, 0.35)
    footerLabel = Label(footer, ns.Font("GameFontHighlight"))
    footerLabel:SetPoint("LEFT", PADDING, 0)
    footerHint = Label(footer, ns.Font("GameFontDisableSmall"), "RIGHT")
    footerHint:SetPoint("RIGHT", -PADDING, 0)
    footerHint:SetText("Click a heading to sort.")
    window.hint = footerHint

    window:EnableMouseWheel(true)
    window:SetScript("OnMouseWheel", function(_, delta)
        rowList:ScrollTo(rowList.offset - delta)
    end)
    -- A scroll bar too, for a controller or a list longer than the window.
    scrollBar = ns.CreateScrollBar(window, ROW_HEIGHT * VISIBLE_ROWS, function(value)
        rowList:ScrollTo(value)
    end)
    scrollBar:SetPoint("TOPRIGHT", -PADDING, -(HEADER_HEIGHT + HEADING_HEIGHT))
    window.scrollBar = scrollBar
end

function ns.ToggleWindow()
    if not window then CreateWindow() end
    if window:IsShown() then
        window:Hide()
    elseif not ns.HowToFirst(window) then
        ns.Snapshot()
        Refresh()
        ns.ShowWindow(window, "windowPosition")
        ns.CheckAccountSoon()
    end
end

-- The steps "How to use" shows (HowTo.lua): with one character known, how
-- the others get in; the mail only once there is someone to send to.
ns.HOWTO = {
    title = "How to use AltGlance",
    back = "To see this again: How to use, at the top of AltGlance's list.",
    toggle = "ToggleWindow",
    shown = function() return window ~= nil and window:IsShown() end,
    steps = function()
        local steps, known = {}, 0
        for _ in pairs(ns.db.chars) do known = known + 1 end
        local function Step(icon, head, text)
            steps[#steps + 1] = { icon = "Interface\\Icons\\" .. icon, head = head, text = text }
        end
        Step("INV_Misc_GroupLooking", "Log in once on each character",
            "Then they're all in one list, with their level, gold and professions."
            .. (known < 2 and " Only this one is known so far." or ""))
        if ns.db.itemTooltip then
            Step("INV_Misc_Bag_08", "Who has it?",
                "Point at any item, and its tooltip says which of your characters have it. Open each one's bank once to count that too.")
        end
        Step("Trade_BlackSmithing", "Want to craft something?",
            #ns.UnrecordedProfessions() > 0
                and "Press Professions, then Record. You'll see what each character can make, and who has the materials."
                or "Press Professions to see what each character can make, and who has the materials.")
        if known > 1 then
            Step("INV_Letter_15", "Send materials to another character",
                "At a mailbox, AltGlance's Send materials panel opens. Choose who gets them, go to the Send Mail tab, then press Send on the panel.")
        end
        Step("INV_Misc_PocketWatch_01", "Waiting for a transmute or a dungeon?",
            "Press Cooldowns to see when each character can do it again."
            .. (ns.HasClassQuests() and " Class quests shows who has one waiting." or ""))
        return steps
    end,
}

-- Called when a record changes.
function ns.RefreshWindow()
    if window and window:IsShown() then
        Refresh()
    end
end
