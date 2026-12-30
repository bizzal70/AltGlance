local addonName, ns = ...

-- A button on the game's Settings page that closes the Settings window and
-- then does `after`. It presses the Settings window's own Close button as a
-- secure click, so the close is the player's own, as if they had pressed it.
-- Closing it from addon code (HideUIPanel) can leave the controller stuck.
local function CloseSettingsThen(button, after)
    button:RegisterForClicks("AnyUp", "AnyDown")
    local function Arm()
        if InCombatLockdown and InCombatLockdown() then return end
        local close = SettingsPanel and SettingsPanel.CloseButton
        button:SetAttribute("type", close and "click" or nil)
        button:SetAttribute("clickbutton", close)
    end
    Arm()
    button:HookScript("OnShow", Arm)
    local last = -1
    button:SetScript("PostClick", function(...)
        local now = GetTime and GetTime() or 0
        if now - last < 0.3 then return end
        last = now
        after(...)
    end)
end

-- The Options window: AltGlance's settings in one place. Each row can be
-- clicked or tapped, or reached with the controller's D-pad and pressed
-- with the right shoulder button. Opened with the Options button in the
-- list, /alts options, or Esc > Options > AddOns > AltGlance.

local ACCENT_R, ACCENT_G, ACCENT_B = 0.85, 0.63, 0.40
local WIDTH, PAD, HEADER, ROW_HEIGHT, ROW_GAP = 400, 14, 38, 30, 4

local window, bankLine, padHint
local rows = {}
local chosen = 1   -- the row the controller's D-pad is on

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
    local text = parent:CreateFontString(nil, "OVERLAY", ns.Font(font))
    text:SetJustifyH(justify or "LEFT")
    return text
end

-- Every AltGlance window back in the middle of the screen (handy if one was
-- dragged off a small screen).
-- The Send materials panel goes back beside the mailbox.
local POSITIONS = {
    { field = "windowPosition", frame = "AltGlanceWindow" },
    { field = "plannerPosition", frame = "AltGlancePlanner" },
    { field = "optionsPosition", frame = "AltGlanceOptions" },
    { field = "pagesPosition", frame = "AltGlancePages" },
    { field = "mailPanelPosition" },
}
function ns.ResetWindowPositions()
    for _, entry in ipairs(POSITIONS) do
        ns.db[entry.field] = nil
        local frame = entry.frame and _G[entry.frame]
        if frame and frame.ClearAllPoints then
            frame:ClearAllPoints()
            frame:SetPoint("CENTER")
        end
    end
    if ns.FollowMailbox then ns.FollowMailbox() end
end

-- The rows: a setting that turns on and off (get, toggle), or a button that
-- does something (action).
local ROWS = {
    { text = "Show the minimap button",
      get = function() return ns.db.minimapButton end,
      toggle = function()
          ns.db.minimapButton = not ns.db.minimapButton
          ns.UpdateMinimapButton()
      end },
    { text = "Item tooltips show each character's count",
      get = function() return ns.db.itemTooltip end,
      toggle = function() ns.db.itemTooltip = not ns.db.itemTooltip end },
    { text = "Item tooltips show your recipes that use a material",
      get = function() return ns.db.recipeTooltip ~= false end,
      toggle = function() ns.db.recipeTooltip = not (ns.db.recipeTooltip ~= false) end },
    { text = "Say how old bank counts are in tooltips",
      get = function() return ns.db.bankAge ~= false end,
      toggle = function() ns.db.bankAge = not (ns.db.bankAge ~= false) end },
    { text = "Say at login which profession cooldowns are ready", cooldownAlert = true,
      get = function() return ns.db.cooldownAlert ~= false end,
      toggle = function() ns.db.cooldownAlert = not (ns.db.cooldownAlert ~= false) end },
    { text = "Say when another character is fully rested",
      get = function() return ns.db.restedAlert ~= false end,
      toggle = function() ns.db.restedAlert = not (ns.db.restedAlert ~= false) end },
    { text = "Fewer columns in the list, for small screens",
      get = function() return ns.db.compactList end,
      toggle = function() ns.db.compactList = not ns.db.compactList; ns.db.compactChosen = true end },
    -- Each press: the next of this realm and faction's characters, then
    -- none. The same as the Bank alt boxes in the list (which Fewer columns
    -- hides), so it works on a handheld too.
    { text = "Bank alt",
      label = function()
          local record
          if ns.BankAlt then record = select(2, ns.BankAlt()) end
          return "Bank alt: " .. (record and ns.DisplayName(record) or "none")
      end,
      step = function() ns.StepBankAlt() end },
    { text = "Put the AltGlance windows back in the middle",
      action = function()
          ns.ResetWindowPositions()
          ns.Print("The AltGlance windows are back in the middle of the screen.")
      end },
}
ns.OPTION_ROWS = ROWS

local function Refresh()
    if not window then return end
    local gamepad = ns.PadUsed()
    local cursor = ns.PadCursorOn()
    for index, row in ipairs(rows) do
        local option = ROWS[index]
        if option.get then row.tick:SetShown(option.get() and true or false) end
        if option.label then row.label:SetText(option.label()) end
        -- The game's cursor has its own highlight.
        row.chosen:SetShown(gamepad and not cursor and index == chosen)
    end
    local record
    if ns.BankAlt then record = select(2, ns.BankAlt()) end
    local others = ns.MailRecipients and #ns.MailRecipients() or 0
    if record then
        bankLine:SetText(("At the mailbox, %s's name is filled in and Send materials mails to them. Press Bank alt for another (or none)."):format(ns.DisplayName(record)))
    elseif others > 0 then
        bankLine:SetText("No bank alt on this realm and faction. Press Bank alt to choose one of your characters here.")
    else
        bankLine:SetText("No bank alt yet: log in once to another character on this realm and faction, then choose them here.")
    end
    padHint:SetText(ns.PadHints.Fill("Controller: {DPAD} up/down picks a row, {RB} changes it, {B} closes.", 18))
    padHint:SetShown(gamepad and not cursor)   -- the bar under the window says it
end
ns.RefreshOptions = Refresh

-- Presses a row: turns its setting on or off, or does its job.
local function Press(index)
    local option = ROWS[index]
    if not option then return end
    chosen = index
    if option.toggle then option.toggle()
    elseif option.step then option.step()
    else option.action() end
    Refresh()
    if ns.RefreshWindow then ns.RefreshWindow() end
end
ns.PressOption = Press

local function CreateRow(index, y)
    local option = ROWS[index]
    local row = CreateFrame("Button", nil, window)
    row:SetSize(WIDTH - PAD * 2, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", PAD, y)
    Fill(row, 1, 1, 1, 0.04)
    local hover = row:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.08)
    -- Where the controller's D-pad is.
    row.chosen = Fill(row, ACCENT_R, ACCENT_G, ACCENT_B, 0.22, "BORDER")
    row.chosen:Hide()
    local label = Label(row, "GameFontHighlight", option.action and "CENTER" or "LEFT")
    row.label = label
    if option.action then
        Outline(row, 0.45)
        label:SetPoint("CENTER")
    elseif option.step then
        -- A choice that steps on with each press: what it is now, and "Change".
        Outline(row, 0.3)
        label:SetPoint("LEFT", 12, 0)
        label:SetPoint("RIGHT", -70, 0)
        local change = Label(row, "GameFontDisableSmall", "RIGHT")
        change:SetPoint("RIGHT", -10, 0)
        change:SetText("Change >")
    else
        local box = CreateFrame("Frame", nil, row)
        box:SetSize(16, 16)
        box:SetPoint("LEFT", 8, 0)
        Fill(box, 0, 0, 0, 0.5)
        Outline(box, 0.7)
        row.tick = box:CreateTexture(nil, "ARTWORK")
        row.tick:SetPoint("TOPLEFT", 3, -3)
        row.tick:SetPoint("BOTTOMRIGHT", -3, 3)
        row.tick:SetColorTexture(0.4, 0.9, 0.4, 1)
        label:SetPoint("LEFT", box, "RIGHT", 10, 0)
        label:SetPoint("RIGHT", -8, 0)
    end
    label:SetText(option.label and option.label() or option.text)
    row.optionIndex = index
    row:SetScript("OnClick", function() Press(index) end)
    rows[index] = row
end

local function CreateWindow()
    window = CreateFrame("Frame", addonName .. "Options", UIParent)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:SetToplevel(true)
    window:EnableMouse(true)
    window:SetMovable(true)
    window:SetClampedToScreen(true)
    window:Hide()
    Fill(window, 0.05, 0.05, 0.06, 1)
    Outline(window, 0.55)
    tinsert(UISpecialFrames, addonName .. "Options")
    ns.CloseWithPadB(window)
    -- The game's controller cursor goes in: the D-pad moves between the
    -- rows and A presses one. The right shoulder presses the row the cursor
    -- is on too.
    ns.PadCursor(window, function(button)
        if button and button.optionIndex then chosen = button.optionIndex end
    end)
    window.padFirst = function() return rows[1] end
    -- Without the game's cursor the D-pad moves between the rows and the
    -- right shoulder button presses one (ahead of the other AltGlance
    -- windows). Not A: the game's loot window uses it.
    ns.PadKey(window, "PADDUP", function() chosen = math.max(1, chosen - 1); Refresh() end, 3, true)
    ns.PadKey(window, "PADDDOWN", function() chosen = math.min(#ROWS, chosen + 1); Refresh() end, 3, true)
    ns.PadKey(window, "PADRSHOULDER", function() Press(chosen) end, 3)

    local header = CreateFrame("Frame", nil, window)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(HEADER)
    ns.MakeDraggable(header, window, "optionsPosition")
    Fill(header, 0.16, 0.12, 0.08, 1)
    local title = Label(header, "GameFontNormalLarge")
    title:SetPoint("LEFT", PAD, 0)
    title:SetText("AltGlance  -  Options")
    title:SetTextColor(1, 0.9, 0.75)
    local close = CreateFrame("Button", nil, header)
    close:SetSize(HEADER - 6, HEADER - 6)
    close:SetPoint("RIGHT", -3, 0)
    local closeHover = close:CreateTexture(nil, "HIGHLIGHT")
    closeHover:SetAllPoints()
    closeHover:SetColorTexture(0.9, 0.2, 0.2, 0.45)
    local closeLabel = Label(close, "GameFontHighlightLarge", "CENTER")
    closeLabel:SetPoint("CENTER")
    closeLabel:SetText("x")
    close:SetScript("OnClick", function() window:Hide() end)

    local y = -(HEADER + PAD)
    for index = 1, #ROWS do
        CreateRow(index, y)
        y = y - ROW_HEIGHT - ROW_GAP
    end
    y = y - 6
    bankLine = Label(window, "GameFontHighlightSmall")
    bankLine:SetPoint("TOPLEFT", PAD, y)
    bankLine:SetWidth(WIDTH - PAD * 2)
    bankLine:SetWordWrap(true)
    y = y - 36
    local more = Label(window, "GameFontDisableSmall")
    more:SetPoint("TOPLEFT", PAD, y)
    more:SetWidth(WIDTH - PAD * 2)
    more:SetWordWrap(true)
    more:SetText("What Send materials mails is chosen on its panel at the mailbox.")
    y = y - 18
    padHint = Label(window, "GameFontDisableSmall")
    padHint:SetPoint("TOPLEFT", PAD, y)
    padHint:SetText(ns.PadHints.Fill("Controller: {DPAD} up/down picks a row, {RB} changes it, {B} closes.", 18))
    y = y - 18 - PAD
    window:SetSize(WIDTH, -y)
end

function ns.ToggleOptions()
    if not window then CreateWindow() end
    if window:IsShown() then
        window:Hide()
    else
        Refresh()
        ns.ShowWindow(window, "optionsPosition")
    end
end

-- Listed in Esc > Options > AddOns: a short description and buttons that
-- open AltGlance's own windows (its settings live in its Options window).
local function RegisterSettings()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local panel = CreateFrame("Frame")
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("AltGlance")
    local text = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    text:SetWidth(520)
    text:SetJustifyH("LEFT")
    text:SetText("All your characters at a glance: level, gold, where they are, rested experience, professions and bag space. Its settings are in its own Options window. Type /alts for the list.")
    local options = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate,SecureActionButtonTemplate")
    options:SetSize(220, 26)
    -- A secure button can't be anchored to a line of text (the game refuses
    -- and the page is never listed): to the page, just below the text.
    options:SetPoint("TOPLEFT", text:GetParent(), "TOPLEFT", 16, -58 - math.max(15, text.GetStringHeight and tonumber((text:GetStringHeight())) or 30))
    options:SetText("Open AltGlance options")
    CloseSettingsThen(options, function()
        if not (window and window:IsShown()) then ns.ToggleOptions() end
    end)
    local list = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate,SecureActionButtonTemplate")
    list:SetSize(220, 26)
    list:SetPoint("LEFT", options, "RIGHT", 12, 0)
    list:SetText("Open the character list")
    CloseSettingsThen(list, function()
        if not (AltGlanceWindow and AltGlanceWindow:IsShown()) then ns.ToggleWindow() end
    end)
    panel.options, panel.list = options, list
    ns.settingsPanel = panel
    local category = Settings.RegisterCanvasLayoutCategory(panel, "AltGlance")
    Settings.RegisterAddOnCategory(category)
    ns.settingsCategory = category
end
ns.Try("RegisterSettings", RegisterSettings)
