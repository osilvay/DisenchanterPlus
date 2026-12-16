---@class DP_CustomUIStyle
local DP_CustomUIStyle = DP_ModuleLoader:CreateModule("DP_CustomUIStyle")

local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local MINIMAL_SCROLLBAR_WIDTH = 8
local SCROLL_STEP = 40
local MIN_FONT_SIZE = 10
local MAX_FONT_SIZE = 18
local DEFAULT_FONT_SIZE = 15
local MIN_WINDOW_OPACITY = 0.5
local MAX_WINDOW_OPACITY = 1
local DEFAULT_WINDOW_OPACITY = 0.8

local COLORS = {
  windowBackground = { 0.07, 0.08, 0.11, 0.85 },
  windowBorder = { 0.26, 0.30, 0.38, 1 },
  cardBackground = { 0.10, 0.12, 0.16, 0.88 },
  cardBorder = { 0.20, 0.24, 0.32, 1 },
  headerBackground = { 0.30, 0.10, 0.33, 0.9 },
  headerBorder = { 0.22, 0.25, 0.32, 1 },
  gold = { 1.00, 0.85, 0.25 },
  goldSoft = { 0.95, 0.80, 0.28 },
  goldLine = { 0.79, 0.64, 0.15, 0.85 },
  text = { 0.92, 0.94, 0.98 },
  textMuted = { 0.65, 0.72, 0.82 },
  textDim = { 0.56, 0.60, 0.68 },
  purple = { 0.93, 0.42, 1.00 },
  purpleDark = { 0.46, 0.15, 0.50 },
}

local METRICS = {
  headerHeight = 42,
  headerIconSize = 24,
  closeButtonSize = 26,
  buttonHeight = 26,
  buttonPadding = 18,
  minButtonWidth = 60,
}

local BOX_STYLES = {
  window = { bg = COLORS.windowBackground, border = COLORS.windowBorder },
  card = { bg = COLORS.cardBackground, border = COLORS.cardBorder },
  header = { bg = COLORS.headerBackground, border = COLORS.headerBorder },
  flat = { bg = { 0.08, 0.10, 0.13, 1 }, border = { 0.22, 0.25, 0.32, 1 } },
  close = { bg = { 0.18, 0.14, 0.16, 1 }, border = { 0.38, 0.26, 0.30, 1 } },
  primary = { bg = { 0.24, 0.20, 0.09, 1 }, border = { 0.78, 0.63, 0.16, 1 } },
  danger = { bg = { 0.24, 0.11, 0.13, 1 }, border = { 0.62, 0.22, 0.26, 1 } },
}

local BUTTON_STYLES = {
  default = {
    bg = { 0.15, 0.18, 0.23, 1 },
    br = { 0.27, 0.31, 0.39, 1 },
    hoverBg = { 0.21, 0.25, 0.33, 1 },
    hoverBr = { 0.83, 0.68, 0.21, 1 },
    text = COLORS.text,
  },
  primary = {
    bg = { 0.24, 0.20, 0.09, 1 },
    br = { 0.78, 0.63, 0.16, 1 },
    hoverBg = { 0.33, 0.27, 0.12, 1 },
    hoverBr = { 0.98, 0.82, 0.28, 1 },
    text = { 1.00, 0.88, 0.35 },
  },
  danger = {
    bg = { 0.24, 0.11, 0.13, 1 },
    br = { 0.62, 0.22, 0.26, 1 },
    hoverBg = { 0.36, 0.15, 0.18, 1 },
    hoverBr = { 0.90, 0.32, 0.36, 1 },
    text = { 1.00, 0.65, 0.68 },
  },
  ghost = {
    bg = { 0.00, 0.00, 0.00, 0.00 },
    br = { 0.00, 0.00, 0.00, 0.00 },
    hoverBg = { 0.20, 0.17, 0.08, 0.85 },
    hoverBr = { 0.83, 0.68, 0.21, 1 },
    text = COLORS.text,
  },
  icon = {
    bg = { 0.00, 0.00, 0.00, 0.00 },
    br = { 0.00, 0.00, 0.00, 0.00 },
    hoverBg = { 0.20, 0.17, 0.08, 0.85 },
    hoverBr = { 0.83, 0.68, 0.21, 1 },
    text = COLORS.goldSoft,
  },
}

-- Weak keys so dynamically created rows/buttons do not leak on rebuild.
local fontTargets = setmetatable({}, { __mode = "k" })
local fontListeners = {}
-- Frames whose background alpha follows the window opacity setting.
local opacityTargets = setmetatable({}, { __mode = "k" })
local OPACITY_STYLES = { window = true, card = true, header = true }

-- Returns an integer inside [lo, hi]; non-numeric input uses the fallback.
local function boundedInteger(value, lo, hi, fallback)
  local n = tonumber(value) or fallback
  if n < lo then
    return lo
  end
  if n > hi then
    return hi
  end
  return math.floor(n)
end

local function currentProfile()
  local addon = _G.DisenchanterPlus
  return addon and addon.db and addon.db.profile
end

function DP_CustomUIStyle:GetFontSize()
  local profile = currentProfile()
  return boundedInteger(profile and profile.uiFontSize, MIN_FONT_SIZE, MAX_FONT_SIZE, DEFAULT_FONT_SIZE)
end

function DP_CustomUIStyle:SetFontSize(size)
  local value = boundedInteger(size, MIN_FONT_SIZE, MAX_FONT_SIZE, DEFAULT_FONT_SIZE)
  local profile = currentProfile()
  if profile then
    profile.uiFontSize = value
  end
  for _, listener in ipairs(fontListeners) do
    pcall(listener, value)
  end
  for _, updater in pairs(fontTargets) do
    pcall(updater, value)
  end
  return value
end

local function clampWindowOpacity(value)
  local opacity = tonumber(value) or DEFAULT_WINDOW_OPACITY
  opacity = math.min(math.max(opacity, MIN_WINDOW_OPACITY), MAX_WINDOW_OPACITY)
  return math.floor(opacity * 100 + 0.5) / 100
end

function DP_CustomUIStyle:GetWindowOpacity()
  local addon = _G.DisenchanterPlus
  local profile = addon and addon.db and addon.db.profile
  local configured = profile and tonumber(profile.uiOpacity)
  return clampWindowOpacity(configured or DEFAULT_WINDOW_OPACITY)
end

function DP_CustomUIStyle:SetWindowOpacity(value)
  local clamped = clampWindowOpacity(value)
  local addon = _G.DisenchanterPlus
  local profile = addon and addon.db and addon.db.profile
  if profile then
    profile.uiOpacity = clamped
  end
  for frame, background in pairs(opacityTargets) do
    frame:SetBackdropColor(background[1], background[2], background[3], clamped)
  end
  return clamped
end

function DP_CustomUIStyle:RegisterFontListener(listener)
  if type(listener) == "function" then
    table.insert(fontListeners, listener)
  end
end

function DP_CustomUIStyle:RegisterFontTarget(owner, updater)
  if owner and type(updater) == "function" then
    fontTargets[owner] = updater
  end
end

function DP_CustomUIStyle:ApplyFont(fontString, delta, overrideFlags)
  if not (fontString and fontString.GetFont and fontString.SetFont) then
    return
  end
  local path, _, currentFlags = fontString:GetFont()
  if not path and GameFontNormal then
    path, _, currentFlags = GameFontNormal:GetFont()
  end
  if not path then
    return
  end
  local size = math.max(9, self:GetFontSize() + (delta or 0))
  fontString:SetFont(path, size, overrideFlags or currentFlags or "")
end

local function paintBackdrop(frame, bg, border, alpha)
  -- One physical pixel, whatever the UI scale is.
  local scale = frame:GetEffectiveScale()
  local edge = (scale and scale > 0) and (1 / scale) or 1
  frame:SetBackdrop({
    bgFile = WHITE_TEXTURE,
    edgeFile = WHITE_TEXTURE,
    tile = false,
    edgeSize = edge,
    insets = { left = edge, right = edge, top = edge, bottom = edge },
  })
  frame:SetBackdropColor(bg[1], bg[2], bg[3], alpha)
  frame:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
end

function DP_CustomUIStyle:ApplyBox(frame, style)
  if not frame then
    return nil
  end
  if not frame.SetBackdrop and BackdropTemplateMixin and Mixin then
    Mixin(frame, BackdropTemplateMixin)
  end
  if not frame.SetBackdrop then
    return frame
  end
  local key = type(style) == "string" and style or nil
  local spec = (key and BOX_STYLES[key]) or (type(style) == "table" and style) or BOX_STYLES.window
  local bg = spec.bg or COLORS.windowBackground
  local border = spec.border or spec.br or COLORS.windowBorder
  local alpha = bg[4] or 1
  if key and OPACITY_STYLES[key] then
    alpha = self:GetWindowOpacity()
    opacityTargets[frame] = bg
  end
  paintBackdrop(frame, bg, border, alpha)
  return frame
end

function DP_CustomUIStyle:FormatIconText(icon, text, size)
  if not icon then
    return text or ""
  end
  local path = tostring(icon)
  local px = math.max(1, math.floor(tonumber(size) or 14))
  local label = (text ~= nil and text ~= "") and (" " .. tostring(text)) or ""
  local isSpellIcon = type(icon) == "number" or path:find("^Interface\\Icons\\") ~= nil
  local crop = isSpellIcon and ":64:64:5:59:5:59" or ""
  return ("|T%s:%d:%d:0:0%s|t%s"):format(path, px, px, crop, label)
end

function DP_CustomUIStyle:LayoutIconLabel(frame, label, iconTexture, iconSize, hasText, offsetY)
  local dy = offsetY or 0
  label:ClearAllPoints()
  iconTexture:ClearAllPoints()
  if not iconTexture:IsShown() then
    label:SetJustifyH("CENTER")
    label:SetPoint("CENTER", frame, "CENTER", 0, dy)
  elseif not hasText then
    iconTexture:SetPoint("CENTER", frame, "CENTER", 0, dy)
  else
    local gap = 4
    local total = iconSize + gap + (label:GetStringWidth() or 0)
    label:SetJustifyH("LEFT")
    iconTexture:SetPoint("LEFT", frame, "CENTER", -total / 2, dy)
    label:SetPoint("LEFT", iconTexture, "RIGHT", gap, dy)
  end
end

local function refreshButton(button, hovered)
  local style = button._style
  local label = button.Label
  if not style or not label then
    return
  end
  if not button:IsEnabled() then
    button:SetBackdropColor(0.10, 0.11, 0.14, 0.85)
    button:SetBackdropBorderColor(0.18, 0.20, 0.25, 0.85)
    label:SetTextColor(0.42, 0.45, 0.50)
  elseif hovered then
    button:SetBackdropColor(style.hoverBg[1], style.hoverBg[2], style.hoverBg[3], style.hoverBg[4])
    button:SetBackdropBorderColor(style.hoverBr[1], style.hoverBr[2], style.hoverBr[3], style.hoverBr[4])
    label:SetTextColor(1, 1, 1)
  else
    button:SetBackdropColor(style.bg[1], style.bg[2], style.bg[3], style.bg[4])
    button:SetBackdropBorderColor(style.br[1], style.br[2], style.br[3], style.br[4])
    label:SetTextColor(style.text[1], style.text[2], style.text[3])
  end
end

function DP_CustomUIStyle:CreateButton(parent, width, height, text, variant, icon, name, iconSize)
  if not parent then
    return nil
  end
  local button = CreateFrame("Button", name, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  local style = BUTTON_STYLES[variant or "default"] or BUTTON_STYLES.default
  button._style = style
  button._rawText = text or ""
  button._icon = icon
  button._iconSize = iconSize or 14
  button._fixedWidth = width
  button._fixedHeight = height
  button:SetHeight(height or math.max(METRICS.buttonHeight, self:GetFontSize() + 13))
  if width then
    button:SetWidth(width)
  end
  self:ApplyBox(button, style)

  local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  label:SetPoint("CENTER", button, "CENTER", 0, 0)
  label:SetJustifyH("CENTER")
  label:SetWordWrap(false)
  self:ApplyFont(label, -1)
  label:SetTextColor(style.text[1], style.text[2], style.text[3])

  -- Icon and text are drawn separately so the pair can be centered by measuring the text.
  local iconTexture = button:CreateTexture(nil, "OVERLAY")
  iconTexture:SetSize(button._iconSize, button._iconSize)
  iconTexture:SetVertexColor(1, 1, 1, 1)

  local function layoutLabel(self, dy)
    DP_CustomUIStyle:LayoutIconLabel(self, label, iconTexture, self._iconSize, self._rawText ~= "", dy)
  end

  button._layoutLabel = layoutLabel

  local function relayout()
    DP_CustomUIStyle:ApplyFont(label, -1)
    local fixedWidth = button._fixedWidth
    if fixedWidth then
      button:SetWidth(fixedWidth)
      label:SetWidth(math.max(1, fixedWidth - 8))
    else
      label:SetWidth(0)
      local span = label:GetStringWidth() or 0
      if iconTexture:IsShown() and button._rawText ~= "" then
        span = span + button._iconSize + 4
      end
      button:SetWidth(math.max(METRICS.minButtonWidth, math.ceil(span + METRICS.buttonPadding)))
    end
    button:SetHeight(button._fixedHeight or math.max(METRICS.buttonHeight, DP_CustomUIStyle:GetFontSize() + 13))
    layoutLabel(button)
  end

  local function redraw()
    label:SetText(button._rawText)
    if button._icon then
      iconTexture:SetTexture(button._icon)
      iconTexture:Show()
    else
      iconTexture:Hide()
    end
    relayout()
  end

  button.Label = label
  button.text = label
  button.Text = label

  function button:UpdateSize()
    relayout()
  end

  function button:SetFixedWidth(value)
    self._fixedWidth = value
    relayout()
  end

  function button:SetText(value)
    self._rawText = value or ""
    redraw()
  end

  function button:SetIcon(value)
    self._icon = value
    redraw()
  end

  function button:SetIconColor(r, g, b)
    iconTexture:SetVertexColor(r, g, b, 1)
  end

  function button:GetFontString()
    return label
  end

  redraw()

  button:SetScript("OnEnter", function(self)
    refreshButton(self, true)
  end)
  button:SetScript("OnLeave", function(self)
    refreshButton(self, false)
  end)
  button:SetScript("OnMouseDown", function(self)
    if self:IsEnabled() then
      self._layoutLabel(self, -1)
    end
  end)
  button:SetScript("OnMouseUp", function(self)
    self._layoutLabel(self, 0)
    refreshButton(self, self:IsMouseOver())
  end)
  hooksecurefunc(button, "Enable", function(self)
    refreshButton(self, false)
  end)
  hooksecurefunc(button, "Disable", function(self)
    refreshButton(self, false)
  end)
  hooksecurefunc(button, "SetEnabled", function(self)
    refreshButton(self, self:IsMouseOver())
  end)

  self:RegisterFontTarget(button, function()
    button:UpdateSize()
  end)

  return button
end

local HOVER_CLOSE = {
  bg = { 0.68, 0.18, 0.22, 1 },
  border = { 0.95, 0.35, 0.40, 1 },
}
local CLOSE_TINT = { 0.92, 0.75, 0.78, 1 }

local function buildCloseButton(header, onClose, options)
  local button = CreateFrame("Button", nil, header, BackdropTemplateMixin and "BackdropTemplate" or nil)
  button:SetSize(METRICS.closeButtonSize, METRICS.closeButtonSize)
  button:SetPoint("RIGHT", header, "RIGHT", -8, 0)
  DP_CustomUIStyle:ApplyBox(button, "close")

  local glyphSize = options.closeIconSize or 14
  local glyphIdle = options.closeIcon or "Interface\\Buttons\\UI-StopButton"
  local tintIdle = options.closeIcon and { 1, 1, 1, 1 } or CLOSE_TINT
  local glyph = button:CreateTexture(nil, "OVERLAY")
  glyph:SetSize(glyphSize, glyphSize)
  glyph:SetPoint("CENTER", button, "CENTER", 0, 0)

  local function showIdle()
    glyph:SetTexture(glyphIdle)
    glyph:SetVertexColor(tintIdle[1], tintIdle[2], tintIdle[3], tintIdle[4])
  end

  local function setHover(hovered)
    local bg = hovered and HOVER_CLOSE.bg or BOX_STYLES.close.bg
    local border = hovered and HOVER_CLOSE.border or BOX_STYLES.close.border
    button:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
    button:SetBackdropBorderColor(border[1], border[2], border[3], border[4])
    if hovered then
      if options.closeIconHover then
        glyph:SetTexture(options.closeIconHover)
      end
      glyph:SetVertexColor(1, 1, 1, 1)
    else
      showIdle()
    end
  end

  showIdle()
  button:SetScript("OnEnter", function()
    setHover(true)
  end)
  button:SetScript("OnLeave", function()
    setHover(false)
  end)
  button:SetScript("OnClick", function()
    if options.closeSound then
      pcall(options.closeSound)
    end
    if onClose then
      onClose()
    end
  end)
  return button
end

-- Builds the "A- size A+" group to the left of the close button; returns the leftmost control.
local function buildFontControls(self, header, anchor)
  local plus = self:CreateButton(header, 30, 24, "A+", "default")
  plus:SetPoint("RIGHT", anchor, "LEFT", -6, 0)
  plus:SetScript("OnClick", function()
    self:SetFontSize(self:GetFontSize() + 1)
  end)

  local indicator = CreateFrame("Frame", nil, header, BackdropTemplateMixin and "BackdropTemplate" or nil)
  indicator:SetSize(38, 24)
  indicator:SetPoint("RIGHT", plus, "LEFT", -3, 0)
  self:ApplyBox(indicator, "flat")

  local readout = indicator:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  readout:SetPoint("CENTER", indicator, "CENTER", 0, 0)
  readout:SetTextColor(COLORS.goldSoft[1], COLORS.goldSoft[2], COLORS.goldSoft[3])
  readout:SetText(self:GetFontSize() .. "pt")
  self:ApplyFont(readout, -1)

  local minus = self:CreateButton(header, 30, 24, "A-", "default")
  minus:SetPoint("RIGHT", indicator, "LEFT", -3, 0)
  minus:SetScript("OnClick", function()
    self:SetFontSize(self:GetFontSize() - 1)
  end)

  header.FontPlusButton = plus
  header.FontLabel = readout
  header.FontIndicator = indicator
  header.FontMinusButton = minus
  return minus
end

function DP_CustomUIStyle:CreateHeader(parent, titleText, iconTexture, onClose, options)
  if not parent then
    return nil
  end
  options = options or {}
  local height = options.height or (options.compact and 34 or METRICS.headerHeight)

  local header = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  header:SetPoint("TOPLEFT", parent, "TOPLEFT", 1, -1)
  header:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -1, -1)
  header:SetHeight(height)
  header:SetFrameLevel((parent:GetFrameLevel() or 1) + 1)
  self:ApplyBox(header, "header")

  local rule = header:CreateTexture(nil, "OVERLAY")
  rule:SetColorTexture(COLORS.goldLine[1], COLORS.goldLine[2], COLORS.goldLine[3], COLORS.goldLine[4])
  rule:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
  rule:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
  rule:SetHeight(1)
  header.Accent = rule

  if iconTexture then
    local iconDim = options.compact and 20 or METRICS.headerIconSize
    local icon = header:CreateTexture(nil, "ARTWORK")
    icon:SetSize(iconDim, iconDim)
    icon:SetPoint("LEFT", header, "LEFT", 12, 0)
    icon:SetTexture(iconTexture)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    header.Icon = icon
  end

  local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  if header.Icon then
    title:SetPoint("LEFT", header.Icon, "RIGHT", 10, 0)
  else
    title:SetPoint("LEFT", header, "LEFT", 14, 0)
  end
  title:SetJustifyH("LEFT")
  title:SetWordWrap(false)
  title:SetText(titleText or "")
  title:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
  self:ApplyFont(title, 1)
  header.Title = title

  local close = buildCloseButton(header, onClose, options)
  header.CloseButton = close

  local rightmost = close
  if options.showFontControls then
    rightmost = buildFontControls(self, header, close)
  end

  if options.badge then
    local badge = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    badge:SetPoint("RIGHT", rightmost, "LEFT", -10, 0)
    badge:SetText(options.badge)
    badge:SetTextColor(COLORS.textMuted[1], COLORS.textMuted[2], COLORS.textMuted[3])
    self:ApplyFont(badge, 0)
    header.Badge = badge
  end

  self:RegisterFontTarget(header, function()
    self:ApplyFont(title, 1)
    if header.Badge then
      self:ApplyFont(header.Badge, 0)
    end
    if header.FontLabel then
      header.FontLabel:SetText(self:GetFontSize() .. "pt")
      self:ApplyFont(header.FontLabel, -1)
    end
  end)

  if options.draggable then
    header:EnableMouse(true)
    header:SetScript("OnMouseDown", function(_, mouseButton)
      if mouseButton == "LeftButton" and parent:IsMovable() then
        parent:StartMoving()
      end
    end)
    header:SetScript("OnMouseUp", function()
      if parent:IsMovable() then
        parent:StopMovingOrSizing()
        if parent.OnMoved then
          parent:OnMoved()
        end
      end
    end)
  else
    header:EnableMouse(false)
  end

  return header
end

---Replaces a UIPanelScrollFrameTemplate scrollbar with Blizzard's MinimalScrollBar, kept in sync with the scroll frame.
---Call bar.dpRefresh() after the scroll child changes height.
---@param scrollFrame Frame
---@return Frame bar
function DP_CustomUIStyle:StyleScrollBar(scrollFrame)
  local name = scrollFrame:GetName()
  local templateBar = scrollFrame.ScrollBar or (name and _G[name .. "ScrollBar"])
  if templateBar then
    templateBar:SetAlpha(0)
    templateBar:EnableMouse(false)
  end

  local bar = CreateFrame("EventFrame", nil, scrollFrame:GetParent(), "MinimalScrollBar")
  bar:SetWidth(MINIMAL_SCROLLBAR_WIDTH)
  bar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", 10, 0)
  bar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", 10, 0)

  local syncing = false
  local function getMaxScroll()
    local child = scrollFrame:GetScrollChild()
    return math.max(0, (child and child:GetHeight() or 0) - scrollFrame:GetHeight())
  end

  bar:RegisterCallback(ScrollBarMixin.Event.OnScroll, function(_, percentage)
    if syncing then return end
    syncing = true
    scrollFrame:SetVerticalScroll(percentage * getMaxScroll())
    syncing = false
  end, bar)
  scrollFrame:HookScript("OnVerticalScroll", function(_, offset)
    local range = getMaxScroll()
    if syncing or range <= 0 then return end
    syncing = true
    bar:SetScrollPercentage(offset / range, true)
    syncing = false
  end)

  bar.dpRefresh = function()
    local range = getMaxScroll()
    bar:SetShown(range > 0)
    if range <= 0 then return end
    local viewHeight = scrollFrame:GetHeight()
    local contentHeight = viewHeight + range
    bar:SetVisibleExtentPercentage(viewHeight / contentHeight)
    bar:SetPanExtentPercentage(SCROLL_STEP / contentHeight)
    syncing = true
    bar:SetScrollPercentage(scrollFrame:GetVerticalScroll() / range, true)
    syncing = false
  end
  bar.dpRefresh()
  return bar
end

DP_CustomUIStyle.Colors = COLORS
DP_CustomUIStyle.Metrics = METRICS
DP_CustomUIStyle.BoxStyles = BOX_STYLES
DP_CustomUIStyle.ButtonStyles = BUTTON_STYLES
