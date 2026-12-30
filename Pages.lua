local addonName, ns = ...

-- Two more pages, in a window of their own beside the list: Reputation
-- (every faction your characters have met, the best standing first, every
-- character's in the tooltip) and Cooldowns (profession cooldowns and
-- dungeon/raid lockouts, per character, what's ready first). Tabs at the
-- top switch between them; the list's Reputation and Cooldowns buttons,
-- /alts rep and /alts cd open them.
--
-- Controller: the game's cursor goes in (ns.PadCursor): the D-pad walks the
-- rows (scrolling as it goes) and the tabs, and a row's tooltip shows as the
-- cursor lands on it. The shoulder buttons switch pages; B closes. Without
-- the game's cursor the D-pad moves a highlight over the rows instead, and
-- left/right switches All characters / This character.

local ACCENT_R, ACCENT_G, ACCENT_B = 0.85, 0.63, 0.40
local WIDTH, PADDING = 480, 12
local HEADER, BAR, FOOTER = 38, 30, 30
local ROW_HEIGHT, VISIBLE_ROWS = 22, 14
local SCROLL_WIDTH = 22
local ROW_WIDTH = WIDTH - PADDING * 2 - SCROLL_WIDTH
local HEIGHT = HEADER + BAR + ROW_HEIGHT * VISIBLE_ROWS + FOOTER + 10
local BAR_X, BAR_WIDTH = 296, ROW_WIDTH - 300

local window, rowList, scrollBar, emptyLabel, barLabel, viewButton, footerHint
local tabs = {}
local rows = {}
local lines = {}
local chosen   -- the row the D-pad highlight is on, without the game's cursor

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
    local label = parent:CreateFontString(nil, "OVERLAY", ns.Font(font))
    label:SetJustifyH(justify or "LEFT")
    label:SetWordWrap(false)
    return label
end

local function ClassColor(record)
    local classFile = record and record.classFile
    if classFile then
        local color = C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(classFile)
            or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile])
        if color and color.r then return color.r, color.g, color.b end
    end
    return 1, 1, 1
end

local function Page() return ns.db.page == "cooldowns" and "cooldowns" or "reputation" end
local function RepMode() return ns.db.repView == "me" and "me" or "all" end

---------------------------------------------------------------------------
-- What each page shows, as lines: { kind = "header" | "faction" |
-- "cooldown" | "lockout", ... }
---------------------------------------------------------------------------

function ns.ReputationLines(mode)
    local out, header = {}, false
    for _, faction in ipairs(ns.ReputationList(mode)) do
        if faction.header ~= header then
            header = faction.header
            out[#out + 1] = { kind = "header", text = header or "Other" }
        end
        out[#out + 1] = { kind = "faction", faction = faction }
    end
    return out
end

function ns.CooldownLines()
    local out = {}
    for _, character in ipairs(ns.CooldownCharacters()) do
        out[#out + 1] = { kind = "header", text = ns.DisplayName(character.record), record = character.record,
            isCurrent = character.isCurrent }
        for _, item in ipairs(character.cooldowns) do
            out[#out + 1] = { kind = "cooldown", item = item, record = character.record }
        end
        for _, lockout in ipairs(character.lockouts) do
            out[#out + 1] = { kind = "lockout", lockout = lockout, record = character.record }
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Tooltips
---------------------------------------------------------------------------

local function FactionTooltip(row, faction)
    if not ns.PadHints.Own(row, "ANCHOR_RIGHT") then return end
    GameTooltip:AddLine(faction.name, 1, 1, 1)
    -- Every character's standing, also on "This character".
    local everyone = faction
    for _, other in ipairs(ns.ReputationList("all")) do
        if other.id == faction.id then everyone = other end
    end
    GameTooltip:AddLine("Your characters, best first:", 0.7, 0.7, 0.7)
    for _, entry in ipairs(everyone.chars) do
        local r, g, b = ns.StandingColor(entry.rep.standing)
        local who = ns.DisplayName(entry.record) .. (entry.key == ns.CurrentKey() and " (you)" or "")
        GameTooltip:AddDoubleLine(who, ns.RepText(entry.rep), 1, 1, 1, math.min(1, r + 0.2), math.min(1, g + 0.2), math.min(1, b + 0.2))
    end
    GameTooltip:AddLine("Characters who haven't met this faction aren't listed.", 0.5, 0.5, 0.5, true)
    GameTooltip:Show()
end

local function CooldownTooltip(row, line)
    if not ns.PadHints.Own(row, "ANCHOR_RIGHT") then return end
    if line.kind == "cooldown" then
        local item = line.item
        GameTooltip:AddLine(item.name, 1, 1, 1)
        if item.ready then
            GameTooltip:AddLine("Ready to use now on " .. ns.DisplayName(line.record) .. ".", 0.31, 0.82, 0.31, true)
        else
            GameTooltip:AddLine(("Ready %s (%s)."):format(ns.WhenText(item.at), date("%a %d %b, %H:%M", item.at)), 0.8, 0.8, 0.8, true)
        end
        if item.names and #item.names > 1 then
            GameTooltip:AddLine("Recipes:", 0.7, 0.7, 0.7)
            for _, name in ipairs(item.names) do GameTooltip:AddLine("  " .. name, 0.8, 0.8, 0.8) end
        end
    else
        local lockout = line.lockout
        local name, status = ns.LockoutText(lockout)
        GameTooltip:AddLine(name, 1, 1, 1)
        GameTooltip:AddLine(lockout.raid and "Raid" or "Dungeon", 0.7, 0.7, 0.7)
        GameTooltip:AddLine(status, 1, 0.65, 0.3, true)
        GameTooltip:AddLine(("Resets %s."):format(date("%a %d %b, %H:%M", lockout.resets)), 0.8, 0.8, 0.8)
    end
    GameTooltip:Show()
end

local function RowOnEnter(row)
    local line = row.line
    if not line or line.kind == "header" then return end
    if line.kind == "faction" then FactionTooltip(row, line.faction) else CooldownTooltip(row, line) end
end

---------------------------------------------------------------------------
-- Rows
---------------------------------------------------------------------------

local function CreateRow(index)
    local row = CreateFrame("Button", nil, rowList.child)
    row:SetSize(ROW_WIDTH, ROW_HEIGHT)
    rowList:Place(row, index)
    row.stripe = Fill(row, 1, 1, 1, index % 2 == 0 and 0.03 or 0)
    row.hover = row:CreateTexture(nil, "HIGHLIGHT")
    row.hover:SetAllPoints()
    row.hover:SetColorTexture(1, 1, 1, 0.07)
    -- Where the D-pad highlight is (without the game's cursor).
    row.chosen = Fill(row, ACCENT_R, ACCENT_G, ACCENT_B, 0.22, "BORDER")
    row.chosen:Hide()
    row.text = Label(row, "GameFontHighlightSmall")
    row.text:SetPoint("LEFT", 8, 0)
    row.text:SetWidth(BAR_X - 100)
    row.who = Label(row, "GameFontDisableSmall")
    row.who:SetPoint("LEFT", BAR_X - 88, 0)
    row.who:SetWidth(84)
    row.right = Label(row, "GameFontHighlightSmall", "RIGHT")
    row.right:SetPoint("RIGHT", -8, 0)
    row.right:SetWidth(ROW_WIDTH - 200)
    -- The standing bar: the game's standing colour, filled as far as the
    -- character is through that standing, with its name on it.
    row.bar = CreateFrame("Frame", nil, row)
    row.bar:SetSize(BAR_WIDTH, 14)
    row.bar:SetPoint("LEFT", BAR_X, 0)
    Fill(row.bar, 0, 0, 0, 0.55)
    row.fill = row.bar:CreateTexture(nil, "ARTWORK")
    row.fill:SetPoint("TOPLEFT", 1, -1)
    row.fill:SetPoint("BOTTOMLEFT", 1, 1)
    row.fill:SetWidth(1)
    row.barText = Label(row.bar, "GameFontHighlightSmall", "CENTER")
    row.barText:SetPoint("CENTER")
    row:SetScript("OnEnter", RowOnEnter)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[index] = row
    return row
end

local function ShowLine(row, line)
    row.line = line
    local header = line.kind == "header"
    -- Headers are labels: the cursor and the mouse pass over them.
    row.padSkip = header or nil
    row:EnableMouse(not header)
    row.bar:SetShown(line.kind == "faction")
    row.who:SetText("")
    row.right:SetText("")
    if header then
        row.text:SetPoint("LEFT", 4, 0)
        row.text:SetText(line.text .. (line.isCurrent and "  (you)" or ""))
        if line.record then row.text:SetTextColor(ClassColor(line.record))
        else row.text:SetTextColor(ACCENT_R, ACCENT_G, ACCENT_B) end
        return
    end
    row.text:SetPoint("LEFT", 16, 0)
    row.text:SetTextColor(1, 1, 1)
    if line.kind == "faction" then
        local faction = line.faction
        local best = faction.best
        row.text:SetText(faction.name)
        if RepMode() == "all" then
            row.who:SetText(best.record.name or ns.DisplayName(best.record))
        elseif best.rep.standing ~= 8 and (best.rep.max or 0) > 0 then
            row.who:SetText(("%d / %d"):format(best.rep.cur or 0, best.rep.max))
        end
        local r, g, b = ns.StandingColor(best.rep.standing)
        row.fill:SetColorTexture(r, g, b, 0.9)
        local share = best.rep.standing ~= 8 and (best.rep.max or 0) > 0 and math.min(1, (best.rep.cur or 0) / best.rep.max) or 1
        row.fill:SetWidth(math.max(1, (BAR_WIDTH - 2) * share))
        row.barText:SetText(ns.StandingLabel(best.rep.standing))
    elseif line.kind == "cooldown" then
        local item = line.item
        row.text:SetText(item.name)
        row.right:SetText(ns.WhenText(item.at))
        if item.ready then row.right:SetTextColor(0.31, 0.82, 0.31) else row.right:SetTextColor(0.75, 0.75, 0.75) end
    else
        local name, status = ns.LockoutText(line.lockout)
        row.text:SetText(name)
        row.right:SetText(status)
        row.right:SetTextColor(1, 0.65, 0.3)
    end
end

-- The rows the D-pad highlight can be on.
local function Pickable(index) return lines[index] and lines[index].kind ~= "header" end

local function ShowChosen()
    local cursor = ns.PadCursorOn()
    for index, row in pairs(rows) do
        row.chosen:SetShown(not cursor and ns.PadUsed() and index == chosen and row:IsShown() or false)
    end
end

local function Refresh()
    if not window then return end
    local page = Page()
    for name, tab in pairs(tabs) do
        tab.on:SetShown(name == page)
        tab.label:SetTextColor(name == page and 1 or 0.7, name == page and 0.9 or 0.7, name == page and 0.75 or 0.7)
    end
    if page == "reputation" then
        lines = ns.ReputationLines(RepMode())
        barLabel:SetText(RepMode() == "all" and "Best standing of all your characters." or "This character's standings.")
        viewButton.label:SetText(RepMode() == "all" and "All characters" or "This character")
        viewButton:Show()
        emptyLabel:SetText(RepMode() == "all"
            and "No reputations recorded yet.\nThey're read as each of your characters logs in."
            or "No reputations recorded for this character yet.\nThey're read a few seconds after logging in.")
    else
        lines = ns.CooldownLines()
        barLabel:SetText("Profession cooldowns and dungeon lockouts. Ready first.")
        viewButton:Hide()
        emptyLabel:SetText("Nothing to show yet.\nTransmutes, Mooncloth, the Salt Shaker and dungeon or raid\nlockouts appear here for each character once they have one.\nLog in on each character once to read theirs.")
    end
    for index = 1, math.max(#lines, #rows) do
        local line = lines[index]
        local row = rows[index]
        if line then
            row = row or CreateRow(index)
            ShowLine(row, line)
            row:Show()
        elseif row then
            row.line = nil
            row:Hide()
        end
    end
    rowList:SetTotal(#lines)
    emptyLabel:SetShown(#lines == 0)
    if chosen and not Pickable(chosen) then chosen = nil end
    ShowChosen()
    local cursor = ns.PadCursorOn()
    if not ns.PadUsed() then
        footerHint:SetText(page == "reputation" and "Hover over a faction to see every character's standing."
            or "Hover over a line for when exactly it's ready.")
    elseif cursor then
        footerHint:SetText("Land on a row for details.")
    else
        footerHint:SetText(ns.PadHints.Fill(page == "reputation" and "{LB} / {RB} switch page.  {DPAD} picks a row; left or right: whose.  {B} closes."
            or "{LB} / {RB} switch page.  {DPAD} picks a row.  {B} closes.", 18))
    end
end
ns.RefreshPages = function()
    if window and window:IsShown() then Refresh() end
end

local function SetPage(page)
    if ns.db.page ~= page then
        ns.db.page = page
        chosen = nil
        GameTooltip:Hide()
        if rowList then rowList:ScrollTo(0) end
    end
    Refresh()
end
ns.SetPage = SetPage

function ns.ToggleRepView()
    ns.db.repView = RepMode() == "all" and "me" or "all"
    Refresh()
end

-- D-pad without the game's cursor: the next row that isn't a heading.
local function Step(delta)
    local index = chosen or (delta > 0 and 0 or #lines + 1)
    repeat index = index + delta until index < 1 or index > #lines or Pickable(index)
    if index < 1 or index > #lines then return end
    chosen = index
    rowList:Reveal(rows[index])
    ShowChosen()
    RowOnEnter(rows[index])
end
ns.PagesStep = Step

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

local function HeaderButton(parent, text, width)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, HEADER - 12)
    Fill(button, 0.16, 0.12, 0.08, 1)
    Outline(button, 0.45)
    button.on = Fill(button, 0.36, 0.26, 0.14, 1, "BORDER")
    button.on:Hide()
    local hover = button:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.12)
    button.label = Label(button, "GameFontHighlight", "CENTER")
    button.label:SetPoint("CENTER")
    button.label:SetText(text)
    return button
end

local function CreateWindow()
    window = CreateFrame("Frame", addonName .. "Pages", UIParent)
    window:SetSize(WIDTH, HEIGHT)
    window:SetPoint("CENTER")
    window:SetFrameStrata("HIGH")
    window:SetToplevel(true)
    window:EnableMouse(true)
    window:SetMovable(true)
    window:SetClampedToScreen(true)
    window:Hide()
    Fill(window, 0.05, 0.05, 0.06, 1)
    Outline(window, 0.55)
    tinsert(UISpecialFrames, addonName .. "Pages")
    ns.CloseWithPadB(window)
    window.padHints = { front = "{LB}{RB} Page" }

    rowList = ns.RowList(window, ROW_WIDTH, ROW_HEIGHT, VISIBLE_ROWS, function(first)
        if scrollBar then scrollBar:Update(first, rowList.total, VISIBLE_ROWS) end
    end)
    rowList.scroll:SetPoint("TOPLEFT", PADDING, -(HEADER + BAR))
    window.rowList = rowList
    -- The game's cursor goes in; its tooltips come up as it lands (Core.lua).
    ns.PadCursor(window, function(button)
        if button and button.padIndex and button.padList == rowList then chosen = button.padIndex end
    end)
    -- It starts on the first line that says something, else on the open page's tab.
    window.padFirst = function()
        for index, row in ipairs(rows) do
            if row:IsShown() and Pickable(index) then return row end
        end
        return tabs[Page()]
    end
    -- The shoulders switch pages (always borrowed while open, like the
    -- planner's); the D-pad keys are only for when the game's cursor isn't in.
    ns.PadKey(window, "PADLSHOULDER", function() SetPage("reputation") end, 2.5)
    ns.PadKey(window, "PADRSHOULDER", function() SetPage("cooldowns") end, 2.5)
    ns.PadKey(window, "PADDUP", function() Step(-1) end, 2.5, true)
    ns.PadKey(window, "PADDDOWN", function() Step(1) end, 2.5, true)
    ns.PadKey(window, "PADDLEFT", function() if Page() == "reputation" then ns.ToggleRepView() end end, 2.5, true)
    ns.PadKey(window, "PADDRIGHT", function() if Page() == "reputation" then ns.ToggleRepView() end end, 2.5, true)

    local header = CreateFrame("Frame", nil, window)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(HEADER)
    ns.MakeDraggable(header, window, "pagesPosition")
    Fill(header, 0.16, 0.12, 0.08, 1)
    local title = Label(header, "GameFontNormalLarge")
    title:SetPoint("LEFT", PADDING, 0)
    title:SetText("AltGlance")
    title:SetTextColor(1, 0.9, 0.75)

    local close = CreateFrame("Button", nil, header)
    close:SetSize(HEADER, HEADER)
    close:SetPoint("RIGHT")
    local closeHover = close:CreateTexture(nil, "HIGHLIGHT")
    closeHover:SetAllPoints()
    closeHover:SetColorTexture(0.9, 0.2, 0.2, 0.45)
    local closeLabel = Label(close, "GameFontHighlightLarge", "CENTER")
    closeLabel:SetPoint("CENTER")
    closeLabel:SetText("x")
    close:SetScript("OnClick", function() window:Hide() end)

    -- The tabs.
    tabs.cooldowns = HeaderButton(header, "Cooldowns", 100)
    tabs.cooldowns:SetPoint("RIGHT", close, "LEFT", -8, 0)
    tabs.cooldowns:SetScript("OnClick", function() SetPage("cooldowns") end)
    tabs.reputation = HeaderButton(header, "Reputation", 100)
    tabs.reputation:SetPoint("RIGHT", tabs.cooldowns, "LEFT", -6, 0)
    tabs.reputation:SetScript("OnClick", function() SetPage("reputation") end)
    window.tabs = tabs

    -- Under the title: what the page shows, and (Reputation) whose.
    local bar = CreateFrame("Frame", nil, window)
    bar:SetPoint("TOPLEFT", 1, -(HEADER + 1))
    bar:SetPoint("TOPRIGHT", -1, -(HEADER + 1))
    bar:SetHeight(BAR - 2)
    barLabel = Label(bar, "GameFontDisableSmall")
    barLabel:SetPoint("LEFT", PADDING, 0)
    viewButton = HeaderButton(bar, "All characters", 120)
    viewButton:SetHeight(BAR - 8)
    viewButton:SetPoint("RIGHT", -PADDING, 0)
    viewButton:SetScript("OnClick", function() ns.ToggleRepView() end)
    viewButton:SetScript("OnEnter", function(self)
        if not ns.PadHints.Own(self, "ANCHOR_TOP") then return end
        GameTooltip:AddLine("Whose standings", 1, 1, 1)
        GameTooltip:AddLine(RepMode() == "all" and "Showing the best of all your characters. Press for this character only."
            or "Showing this character only. Press for the best of all your characters.", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    viewButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
    window.viewButton = viewButton

    emptyLabel = window:CreateFontString(nil, "OVERLAY", ns.Font("GameFontDisable"))
    emptyLabel:SetPoint("CENTER", 0, -10)
    emptyLabel:SetWidth(WIDTH - 40)
    emptyLabel:SetJustifyH("CENTER")
    window.emptyLabel = emptyLabel

    local footer = CreateFrame("Frame", nil, window)
    footer:SetPoint("BOTTOMLEFT", 1, 1)
    footer:SetPoint("BOTTOMRIGHT", -1, 1)
    footer:SetHeight(FOOTER)
    Fill(footer, 0, 0, 0, 0.35)
    footerHint = Label(footer, "GameFontDisableSmall")
    footerHint:SetPoint("LEFT", PADDING, 0)
    footerHint:SetPoint("RIGHT", -PADDING, 0)
    window.hint = footerHint

    window:EnableMouseWheel(true)
    window:SetScript("OnMouseWheel", function(_, delta) rowList:ScrollTo(rowList.offset - delta) end)
    scrollBar = ns.CreateScrollBar(window, ROW_HEIGHT * VISIBLE_ROWS, function(value) rowList:ScrollTo(value) end)
    scrollBar:SetPoint("TOPRIGHT", -PADDING, -(HEADER + BAR))
    window.scrollBar = scrollBar
end

-- Opens the window on `page` ("reputation" or "cooldowns"); pressed again
-- on the page it's showing, closes it.
function ns.TogglePages(page)
    if not window then CreateWindow() end
    page = page or Page()
    if window:IsShown() and Page() == page then
        window:Hide()
        return
    end
    -- Fresh figures for the character being played (never in a fight).
    if not (InCombatLockdown and InCombatLockdown()) then
        if page == "reputation" then ns.Try("ReadReputation", ns.ReadReputation)
        else ns.Try("ReadKnownCooldowns", ns.ReadKnownCooldowns) end
    end
    if window:IsShown() then
        SetPage(page)
    else
        ns.db.page = page
        chosen = nil
        Refresh()
        ns.ShowWindow(window, "pagesPosition")
    end
end
