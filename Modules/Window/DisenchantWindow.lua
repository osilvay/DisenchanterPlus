---@class DP_DisenchantWindow
local DP_DisenchantWindow = DP_ModuleLoader:CreateModule("DP_DisenchantWindow")

---@type DP_CustomFunctions
local DP_CustomFunctions = DP_ModuleLoader:ImportModule("DP_CustomFunctions")

---@type DP_CustomSounds
local DP_CustomSounds = DP_ModuleLoader:ImportModule("DP_CustomSounds")

---@type DP_Database
local DP_Database = DP_ModuleLoader:ImportModule("DP_Database")

---@type DP_WelcomeWindow
local DP_WelcomeWindow = DP_ModuleLoader:ImportModule("DP_WelcomeWindow")

---@type DP_DisenchantProcess
local DP_DisenchantProcess = DP_ModuleLoader:ImportModule("DP_DisenchantProcess")

---@type DP_SlashCommands
local DP_SlashCommands = DP_ModuleLoader:ImportModule("DP_SlashCommands")

---@type DP_MinimapIcon
local DP_MinimapIcon = DP_ModuleLoader:ImportModule("DP_MinimapIcon")

---@type DP_CustomMedias
local DP_CustomMedias = DP_ModuleLoader:ImportModule("DP_CustomMedias")

---@type DP_IgnoredWindow
local DP_IgnoredWindow = DP_ModuleLoader:ImportModule("DP_IgnoredWindow")

---@type DP_EnchantProcess
local DP_EnchantProcess = DP_ModuleLoader:ImportModule("DP_EnchantProcess")

---@type DP_TradeSkillCheck
local DP_TradeSkillCheck = DP_ModuleLoader:ImportModule("DP_TradeSkillCheck")

---@type DP_CustomUIStyle
local DP_CustomUIStyle = DP_ModuleLoader:ImportModule("DP_CustomUIStyle")

local LibStub = LibStub
--local AceGUI = LibStub("AceGUI-3.0")

local emptySlot = "Interface/AddOns/DisenchanterPlus/Images/Inventory/INVTYPE_SLOT"
local unknownSlot = "Interface/AddOns/DisenchanterPlus/Images/Inventory/Unknown"

local uncommonIcon = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\uncommon:16:16|t" --2
local rareIcon = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\rare:16:16|t"         --3
local epicIcon = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\epic:16:16|t"         --4
local uncommonIconFill = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\uncommon_fill:16:16|t"
local rareIconFill = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\rare_fill:16:16|t"
local epicIconFill = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\epic_fill:16:16|t"

local DisenchanterPlusBaseFrame
local windowOpened = false
local itemToDisenchant
local ignoreWindowOpened = false

---Set the visual state of the ignored list toggle button
---@param button table|nil
---@param active boolean
local function setIgnoreToggleState(button, active)
  if not button then return end
  button._ignoreActive = active
  local icon = active and "clean_list2" or "clean_list2_a"
  button:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\" .. icon)
  if active then
    button:SetIconColor(1, 0.85, 0.2)
  else
    button:SetIconColor(0.6, 0.6, 0.6)
  end
end

-- Icon buttons in the header share the close button's size.
local HEADER_BUTTON_SIZE = (DP_CustomUIStyle.Metrics and DP_CustomUIStyle.Metrics.closeButtonSize) or 26
local HEADER_BUTTON_Y = -9
local HEADER_ICON_SIZE = 22
local ACTION_ICON_SIZE = 22

---Initilize
function DP_DisenchantWindow:CreateAutoDisenchantWindow()
  local xOffset = DisenchanterPlus.db.char.general.disenchantFrameOffset.xOffset
  local yOffset = DisenchanterPlus.db.char.general.disenchantFrameOffset.yOffset

  -- base frame ******************************************************************************************
  DisenchanterPlusBaseFrame = CreateFrame("Frame", "DisenchanterPlus_AutoDisenchant", UIParent, BackdropTemplateMixin and "BackdropTemplate")
  DisenchanterPlusBaseFrame:SetPoint("CENTER", UIParent, "CENTER", xOffset, yOffset)
  DisenchanterPlusBaseFrame:SetFrameStrata("MEDIUM")
  DisenchanterPlusBaseFrame:SetFrameLevel(0)
  DisenchanterPlusBaseFrame:SetSize(458, 190)
  DisenchanterPlusBaseFrame:SetMovable(true)
  DisenchanterPlusBaseFrame:EnableMouse(true)
  DisenchanterPlusBaseFrame:SetScript("OnMouseDown", DP_DisenchantWindow.OnDragStart)
  DisenchanterPlusBaseFrame:SetScript("OnMouseUp", DP_DisenchantWindow.OnDragStop)

  DP_CustomUIStyle:ApplyBox(DisenchanterPlusBaseFrame, "window")
  DisenchanterPlusBaseFrame:SetScript("OnHide", function()
    -- Sincronizar estado cuando se oculta la ventana (tambien con Escape, no solo con CloseWindow).
    -- Si itemToDisenchant queda con un valor, ScanForItems no vuelve a abrir la ventana.
    windowOpened = false
    itemToDisenchant = nil
    DP_DisenchantProcess:ResetItemState()

    -- Escape oculta esta ventana sin pasar por CloseWindow: cerrar tambien la lista de ignorados (fuera de combate).
    if not (InCombatLockdown() or UnitAffectingCombat("player")) and DP_IgnoredWindow:IsWindowOpened() then
      ignoreWindowOpened = true
      DP_IgnoredWindow:CloseWindow()
    end

    -- Remover de UISpecialFrames cuando se oculta
    for i, frameName in ipairs(UISpecialFrames) do
      if frameName == "DisenchanterPlus_AutoDisenchant" then
        table.remove(UISpecialFrames, i)
        break
      end
    end
  end)

  local header = DP_CustomUIStyle:CreateHeader(
    DisenchanterPlusBaseFrame,
    DisenchanterPlus:DP_i18n("Auto disenchant"),
    "Interface\\AddOns\\DisenchanterPlus\\Images\\Menus\\disenchanterplus_v2.tga",
    function()
      DP_DisenchantProcess:CloseDisenchantProcess()
    end,
    {
      closeIcon = "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\close_a",
      closeIconHover = "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\close",
      closeIconSize = HEADER_ICON_SIZE,
      closeSound = function()
        DP_CustomSounds:PlayCustomSound("WindowClose")
      end,
    }
  )
  header.CloseButton:HookScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Close window until next iteration."), 1, 0.82, 0, 1, true)
  end)
  header.CloseButton:HookScript("OnLeave", function()
    GameTooltip:Hide()
  end)
  DisenchanterPlusBaseFrame.header = header
  DisenchanterPlusBaseFrame.titleText = header.Title

  local itemLeftText = DisenchanterPlusBaseFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  itemLeftText:SetTextColor(0.65, 0.72, 0.82)
  itemLeftText:SetPoint("BOTTOMLEFT", DisenchanterPlusBaseFrame, 20, 50)
  itemLeftText:SetText(string.format("%s : |cffffcc00%d|r", DisenchanterPlus:DP_i18n("Items left"), 0))
  DP_CustomUIStyle:ApplyFont(itemLeftText, -1)
  DP_CustomUIStyle:RegisterFontTarget(itemLeftText, function()
    DP_CustomUIStyle:ApplyFont(itemLeftText, -1)
  end)
  DisenchanterPlusBaseFrame.itemLeftText = itemLeftText

  local footText = DisenchanterPlusBaseFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  footText:SetTextColor(0.92, 0.94, 0.98)
  footText:SetPoint("TOPLEFT", DisenchanterPlusBaseFrame, 20, -108)
  footText:SetText("")
  DP_CustomUIStyle:ApplyFont(footText, -1)
  DP_CustomUIStyle:RegisterFontTarget(footText, function()
    DP_CustomUIStyle:ApplyFont(footText, -1)
  end)
  DisenchanterPlusBaseFrame.footText = footText

  -- qualities
  DP_DisenchantWindow:DrawQualityButton("DienchantWindow_UncommonButton", "uncommon", DisenchanterPlus:DP_i18n("Uncommon"), "2", -172, HEADER_BUTTON_Y)
  DP_DisenchantWindow:DrawQualityButton("DienchantWindow_RareButton", "rare", DisenchanterPlus:DP_i18n("Rare"), "3", -204, HEADER_BUTTON_Y)
  DP_DisenchantWindow:DrawQualityButton("DienchantWindow_EpicButton", "epic", DisenchanterPlus:DP_i18n("Epic"), "4", -236, HEADER_BUTTON_Y)

  -- item ******************************************************************************************
  local itemBackdrop = CreateFrame("Frame", nil, DisenchanterPlusBaseFrame, BackdropTemplateMixin and "BackdropTemplate")
  itemBackdrop:SetSize(50, 50)
  itemBackdrop:SetPoint("TOPLEFT", DisenchanterPlusBaseFrame, "TOPLEFT", 19, -55)
  itemBackdrop:SetFrameLevel(0)
  DP_CustomUIStyle:ApplyBox(itemBackdrop, "card")

  local itemButton = CreateFrame("Button", "AutoDisenchant_ItemFrame", DisenchanterPlusBaseFrame)
  itemButton:SetPoint("TOPLEFT", DisenchanterPlusBaseFrame, "TOPLEFT", 20, -56)
  itemButton:SetNormalTexture(unknownSlot)
  itemButton:SetText(string.format("|T%s:%s:%s|t", unknownSlot, "48", "48"))
  itemButton:SetHeight(48)
  itemButton:SetWidth(48)
  itemButton:SetScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    local bagIndex = tonumber(DisenchanterPlusBaseFrame.yesButton:GetAttribute("target-bag"))
    local slot = tonumber(DisenchanterPlusBaseFrame.yesButton:GetAttribute("target-slot"))
    if (bagIndex and slot) then
      local containerInfo = C_Container.GetContainerItemInfo(bagIndex, slot)
      if containerInfo and containerInfo.hyperlink then
        GameTooltip:SetHyperlink(containerInfo.hyperlink)
      end
    end
    GameTooltip:Show()
  end)
  itemButton:SetScript("OnLeave", function(current)
    GameTooltip:Hide()
  end)
  DisenchanterPlusBaseFrame.item = itemButton

  local itemText = itemButton:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  itemText:SetTextColor(0.92, 0.94, 0.98)
  itemText:SetPoint("LEFT", itemButton, 56, 0)
  itemText:SetJustifyH("LEFT")
  itemText:SetJustifyV("MIDDLE")
  itemText:SetSize(330, 48)
  itemText:SetText("")
  DP_CustomUIStyle:ApplyFont(itemText, 0)
  DP_CustomUIStyle:RegisterFontTarget(itemText, function()
    DP_CustomUIStyle:ApplyFont(itemText, 0)
  end)
  itemButton.text = itemText

  -- help button ******************************************************************************************
  local helpButton = DP_CustomUIStyle:CreateButton(
    DisenchanterPlusBaseFrame, HEADER_BUTTON_SIZE, HEADER_BUTTON_SIZE, "", "ghost",
    "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\help_a",
    "AutoDisenchant_HelpButton", HEADER_ICON_SIZE
  )
  helpButton:SetPoint("TOPRIGHT", DisenchanterPlusBaseFrame, -42, HEADER_BUTTON_Y)
  helpButton:SetFrameLevel(2)
  helpButton:SetIconColor(0.4, 0.7, 1)
  helpButton:HookScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Opens the welcome screen."), 1, 0.82, 0, 1, true)
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\help")
  end)
  helpButton:HookScript("OnLeave", function(current)
    GameTooltip:Hide()
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\help_a")
  end)
  helpButton:SetScript("OnClick", function()
    DP_CustomSounds:PlayCustomSound("ChatScrollButton")
    DP_WelcomeWindow:ShowWindow("disenchant", true)
  end)

  -- settings button ******************************************************************************************
  local settingsButton = DP_CustomUIStyle:CreateButton(
    DisenchanterPlusBaseFrame, HEADER_BUTTON_SIZE, HEADER_BUTTON_SIZE, "", "ghost",
    "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\settings_a",
    "AutoDisenchant_SettingsButton", HEADER_ICON_SIZE
  )
  settingsButton:SetPoint("TOPRIGHT", DisenchanterPlusBaseFrame, -76, HEADER_BUTTON_Y)
  settingsButton:SetFrameLevel(2)
  settingsButton:HookScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Opens settings window."), 1, 0.82, 0, 1, true)
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\settings")
  end)
  settingsButton:HookScript("OnLeave", function(current)
    GameTooltip:Hide()
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\settings_a")
  end)
  settingsButton:SetScript("OnClick", function()
    DP_CustomSounds:PlayCustomSound("WindowClose")
    DP_SlashCommands:OpenSettingsWindow()
    DP_DisenchantWindow:CloseWindow()
  end)
  DisenchanterPlusBaseFrame.settingsButton = settingsButton
  settingsButton:Hide()

  -- pause button ******************************************************************************************
  local pauseButton = DP_CustomUIStyle:CreateButton(
    DisenchanterPlusBaseFrame, HEADER_BUTTON_SIZE, HEADER_BUTTON_SIZE, "", "ghost",
    "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\pause_a",
    "AutoDisenchant_PauseButton", HEADER_ICON_SIZE
  )
  pauseButton:SetPoint("TOPRIGHT", DisenchanterPlusBaseFrame, -108, HEADER_BUTTON_Y)
  pauseButton:SetFrameLevel(2)
  pauseButton:HookScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Pause the disenchantment process."), 1, 0.82, 0, 1, true)
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\pause")
  end)
  pauseButton:HookScript("OnLeave", function(current)
    GameTooltip:Hide()
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\pause_a")
  end)
  pauseButton:SetScript("OnClick", function()
    DP_CustomSounds:PlayCustomSound("ChatScrollButton")
    if InCombatLockdown() or UnitAffectingCombat("player") then return end
    DP_DisenchantWindow:CloseWindow()
    DisenchanterPlusBaseFrame.pauseButton:Hide()
    DisenchanterPlusBaseFrame.playButton:Show()
    DP_DisenchantProcess:PauseDisenchantProcess()
    DP_MinimapIcon:UpdateIcon(DP_CustomMedias:GetMediaFile("disenchanterplus_paused"))
  end)
  DisenchanterPlusBaseFrame.pauseButton = pauseButton
  pauseButton:Hide()

  -- play button ******************************************************************************************
  local playButton = DP_CustomUIStyle:CreateButton(
    DisenchanterPlusBaseFrame, HEADER_BUTTON_SIZE, HEADER_BUTTON_SIZE, "", "ghost",
    "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\play_a",
    "AutoDisenchant_PlayButton", HEADER_ICON_SIZE
  )
  playButton:SetPoint("TOPRIGHT", DisenchanterPlusBaseFrame, -108, HEADER_BUTTON_Y)
  playButton:SetFrameLevel(2)
  playButton:HookScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Starts the disenchantment process."), 1, 0.82, 0, 1, true)
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\play")
  end)
  playButton:HookScript("OnLeave", function(current)
    GameTooltip:Hide()
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\play_a")
  end)
  playButton:SetScript("OnClick", function()
    DP_CustomSounds:PlayCustomSound("ChatScrollButton")
    if InCombatLockdown() or UnitAffectingCombat("player") then return end
    DP_DisenchantWindow:CloseWindow()
    DisenchanterPlusBaseFrame.pauseButton:Show()
    DisenchanterPlusBaseFrame.playButton:Hide()
    DisenchanterPlus.db.char.general.autoDisenchantEnabled = true
    DP_DisenchantProcess:StartsDisenchantProcess()
    DP_MinimapIcon:UpdateIcon(DP_CustomMedias:GetMediaFile("disenchanterplus_running"))
  end)
  DisenchanterPlusBaseFrame.playButton = playButton
  playButton:Hide()

  -- enchant button ******************************************************************************************
  local enchantButton = DP_CustomUIStyle:CreateButton(
    DisenchanterPlusBaseFrame, HEADER_BUTTON_SIZE, HEADER_BUTTON_SIZE, "", "ghost",
    "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\wand_a",
    "AutoDisenchant_EnchantButton", HEADER_ICON_SIZE
  )
  enchantButton:SetPoint("TOPRIGHT", DisenchanterPlusBaseFrame, -140, HEADER_BUTTON_Y)
  enchantButton:SetFrameLevel(2)
  enchantButton:SetIconColor(1, 0.6, 0.85)
  enchantButton:HookScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Open enchant window."), 1, 0.82, 0, 1, true)
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\wand")
  end)
  enchantButton:HookScript("OnLeave", function(current)
    GameTooltip:Hide()
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\wand_a")
  end)
  enchantButton:SetScript("OnClick", function()
    if DP_EnchantProcess:RequestEnchantWindow() then
      DP_CustomSounds:PlayCustomSound("WindowOpen")
      DP_DisenchantWindow:CloseWindow()
    end
  end)
  DisenchanterPlusBaseFrame.enchantButton = enchantButton
  enchantButton:Show()

  -- no button ******************************************************************************************
  local noButton = DP_CustomUIStyle:CreateButton(
    DisenchanterPlusBaseFrame, 95, 26, DisenchanterPlus:DP_i18n("Cancel"), "default",
    "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\close_a",
    "AutoDisenchant_NoButton", ACTION_ICON_SIZE
  )
  noButton:SetPoint("BOTTOMRIGHT", DisenchanterPlusBaseFrame, -130, 20)
  noButton:SetIconColor(1.00, 0.55, 0.15)
  noButton:SetFrameLevel(2)
  noButton:SetEnabled(false)
  noButton:HookScript("OnEnter", function(current)
    local keybind = ""
    if DisenchanterPlus.db.char.general.cancelDisenchant ~= nil then
      keybind = " |cffeeeeff" .. DisenchanterPlus.db.char.general.cancelDisenchant .. "|r"
    end
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Do not disenchant this item during this game session.") .. keybind, 1, 0.82, 0, 1, true)
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\close")
  end)
  noButton:HookScript("OnLeave", function(current)
    GameTooltip:Hide()
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\close_a")
  end)
  noButton:SetScript("OnClick", function()
    DP_CustomSounds:PlayCustomSound("WindowClose")
    if itemToDisenchant ~= nil then
      DP_DisenchantProcess:AddSessionIgnoredItem(itemToDisenchant)
    end
  end)
  DisenchanterPlusBaseFrame.noButton = noButton
  noButton:Hide()

  -- yes button ******************************************************************************************
  local yesBackdrop = CreateFrame("Frame", "AutoDisenchant_YesBackdrop", DisenchanterPlusBaseFrame, BackdropTemplateMixin and "BackdropTemplate")
  yesBackdrop:SetSize(100, 26)
  yesBackdrop:SetPoint("BOTTOMRIGHT", DisenchanterPlusBaseFrame, -20, 20)
  yesBackdrop:SetFrameLevel(2)
  DP_CustomUIStyle:ApplyBox(yesBackdrop, "primary")
  yesBackdrop:Hide()

  -- Secure frame stays untouched; a plain frame behind it draws the dark-gold skin.
  local yesButton = CreateFrame("Button", "AutoDisenchant_YesButton", DisenchanterPlusBaseFrame, "SecureActionButtonTemplate")
  yesButton:SetSize(100, 26)
  yesButton:SetPoint("BOTTOMRIGHT", DisenchanterPlusBaseFrame, -20, 20)
  yesButton:SetFrameLevel(3)
  yesButton:SetEnabled(false)

  yesButton:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
  yesButton:SetAttribute("unit", "none")
  yesButton:SetAttribute("type", "spell")
  yesButton:SetAttribute("target-item", nil)

  DP_DisenchantWindow:UpdateKeybindings()

  local yesText = yesButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  local yesIcon = yesButton:CreateTexture(nil, "OVERLAY")
  yesIcon:SetSize(ACTION_ICON_SIZE, ACTION_ICON_SIZE)
  yesIcon:SetTexture("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept_a")
  yesIcon:SetVertexColor(0.35, 0.90, 0.35, 1)
  yesText:SetText(DisenchanterPlus:DP_i18n("Proceed"))
  local function layoutYesButton()
    DP_CustomUIStyle:ApplyFont(yesText, 0)
    local width = math.max(100, math.ceil(ACTION_ICON_SIZE + 4 + (yesText:GetStringWidth() or 0) + 24))
    yesBackdrop:SetWidth(width)
    yesButton:SetWidth(width)
    DP_CustomUIStyle:LayoutIconLabel(yesButton, yesText, yesIcon, ACTION_ICON_SIZE, true, 0)
    -- Keep cancel just left of the proceed button, whatever its width is for the current language.
    noButton:ClearAllPoints()
    noButton:SetPoint("BOTTOMRIGHT", DisenchanterPlusBaseFrame, -(20 + width + 10), 20)
  end
  layoutYesButton()
  DP_CustomUIStyle:RegisterFontTarget(yesText, layoutYesButton)
  yesButton.text = yesText

  local function updateYesButtonVisual(hovered)
    if not yesButton:IsEnabled() then
      yesBackdrop:SetBackdropColor(0.10, 0.11, 0.14, 0.85)
      yesBackdrop:SetBackdropBorderColor(0.18, 0.20, 0.25, 0.85)
      yesText:SetTextColor(0.42, 0.45, 0.50)
    elseif hovered then
      yesBackdrop:SetBackdropColor(0.33, 0.27, 0.12, 1)
      yesBackdrop:SetBackdropBorderColor(0.98, 0.82, 0.28, 1)
      yesText:SetTextColor(1, 0.92, 0.55)
    else
      yesBackdrop:SetBackdropColor(0.24, 0.20, 0.09, 1)
      yesBackdrop:SetBackdropBorderColor(0.78, 0.63, 0.16, 1)
      yesText:SetTextColor(1.00, 0.88, 0.35)
    end
  end

  yesButton:SetScript("OnShow", function()
    yesBackdrop:Show()
  end)
  yesButton:SetScript("OnHide", function()
    yesBackdrop:Hide()
  end)
  yesButton:SetScript("OnEnter", function(current)
    local keybind = ""
    if DisenchanterPlus.db.char.general.acceptDisenchant ~= nil then
      keybind = " |cffeeeeff" .. DisenchanterPlus.db.char.general.acceptDisenchant .. "|r"
    end
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Proceed with the enchantment.") .. keybind, 1, 0.82, 0, 1, true)
    yesIcon:SetTexture("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept")
    updateYesButtonVisual(true)
  end)
  yesButton:SetScript("OnLeave", function()
    GameTooltip:Hide()
    yesIcon:SetTexture("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept_a")
    updateYesButtonVisual(false)
  end)
  hooksecurefunc(yesButton, "Enable", function()
    updateYesButtonVisual(false)
  end)
  hooksecurefunc(yesButton, "Disable", function()
    updateYesButtonVisual(false)
  end)

  updateYesButtonVisual(false)
  yesButton.RefreshVisual = function()
    updateYesButtonVisual(yesButton:IsMouseOver())
  end
  DisenchanterPlusBaseFrame.yesButton = yesButton
  yesButton:Hide()

  -- ignore button ******************************************************************************************
  local ignoreButton = DP_CustomUIStyle:CreateButton(
    DisenchanterPlusBaseFrame, 90, 26, DisenchanterPlus:DP_i18n("Ignore"), "default",
    "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\cancel1_a",
    "AutoDisenchant_IgnoreButton", ACTION_ICON_SIZE
  )
  ignoreButton:SetPoint("BOTTOMLEFT", DisenchanterPlusBaseFrame, 20, 20)
  ignoreButton:SetIconColor(1.00, 0.85, 0.20)
  ignoreButton:SetFrameLevel(2)
  ignoreButton:SetEnabled(false)
  ignoreButton:HookScript("OnEnter", function(current)
    local keybind = ""
    if DisenchanterPlus.db.char.general.ignoreDisenchant ~= nil then
      keybind = " |cffeeeeff" .. DisenchanterPlus.db.char.general.ignoreDisenchant .. "|r"
    end
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Add this item to the permanent ignore list.") .. keybind, 1, 0.82, 0, 1, true)
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\cancel1")
  end)
  ignoreButton:HookScript("OnLeave", function(current)
    GameTooltip:Hide()
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\cancel1_a")
  end)
  ignoreButton:SetScript("OnClick", function()
    DP_CustomSounds:PlayCustomSound("WindowClose")
    if itemToDisenchant ~= nil then
      DP_DisenchantProcess:AddPermanentIgnoredItem(itemToDisenchant)
    end
  end)
  DisenchanterPlusBaseFrame.ignoreButton = ignoreButton
  ignoreButton:Hide()

  -- clear permanent button ******************************************************************************************
  local clearPermanentButton = DP_CustomUIStyle:CreateButton(
    DisenchanterPlusBaseFrame, 32, 26, "", "default",
    "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\clean_list2_a",
    "AutoDisenchant_ClearIgnoredButton", HEADER_ICON_SIZE
  )
  clearPermanentButton:SetPoint("BOTTOMLEFT", DisenchanterPlusBaseFrame, 120, 20)
  clearPermanentButton:SetFrameLevel(2)
  setIgnoreToggleState(clearPermanentButton, false)
  clearPermanentButton:HookScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Open ignored items list."), 1, 0.82, 0, 1, true)
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\clean_list2")
  end)
  clearPermanentButton:HookScript("OnLeave", function(current)
    GameTooltip:Hide()
    local icon = current._ignoreActive and "clean_list2" or "clean_list2_a"
    current:SetIcon("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\" .. icon)
  end)
  clearPermanentButton:SetScript("OnClick", function()
    DP_DisenchantWindow:OpenIgnoreWindow()
  end)
  DisenchanterPlusBaseFrame.clearPermanentButton = clearPermanentButton
  clearPermanentButton:Hide()

  DisenchanterPlusBaseFrame:Hide()
  return DisenchanterPlusBaseFrame
end

function DP_DisenchantWindow:UpdateItemsLeft(itemsLeft)
  --DisenchanterPlus:Debug("Items left : " .. tostring(itemsLeft))
  DisenchanterPlusBaseFrame.itemLeftText:SetText(string.format("%s : |cffffcc00%d|r", DisenchanterPlus:DP_i18n("Items left"), itemsLeft))
end

---Open auto disenchant window
---@param bagItems table
---@param tradeskill table
---Open window
function DP_DisenchantWindow:OpenWindow(bagItems, tradeskill)
  if not DisenchanterPlusBaseFrame then
    DisenchanterPlusBaseFrame = DP_DisenchantWindow:CreateAutoDisenchantWindow()
  end

  if bagItems ~= nil then
    C_Timer.After(0.2, function()
      DP_DisenchantWindow:PopulateItem(bagItems, tradeskill)
    end)
  end

  --DisenchanterPlus:Debug(tostring(windowOpened))
  -- Permitir abrir si no está visible (en lugar de solo verificar windowOpened)
  if not DisenchanterPlusBaseFrame:IsVisible() then
    C_Timer.After(0.2, function()
      DisenchanterPlusBaseFrame:Show()
      DisenchanterPlusBaseFrame.settingsButton:Show()

      if DP_DisenchantProcess:IsProcessRunning() then
        DisenchanterPlusBaseFrame.pauseButton:Show()
        DisenchanterPlusBaseFrame.playButton:Hide()
      else
        DisenchanterPlusBaseFrame.pauseButton:Hide()
        DisenchanterPlusBaseFrame.playButton:Show()
      end

      DisenchanterPlusBaseFrame.yesButton:Show()
      DisenchanterPlusBaseFrame.noButton:Show()

      if DP_DisenchantProcess:PermanentIgnoredItemsHasElements() or DP_DisenchantProcess:SessionIgnoredItemsHasElements() then
        DisenchanterPlusBaseFrame.clearPermanentButton:Show()
      else
        DisenchanterPlusBaseFrame.clearPermanentButton:Hide()
      end

      DisenchanterPlusBaseFrame.ignoreButton:Show()
      -- Agregar a UISpecialFrames solo si no está ya
      local isInUISpecialFrames = false
      for _, frameName in ipairs(UISpecialFrames) do
        if frameName == "DisenchanterPlus_AutoDisenchant" then
          isInUISpecialFrames = true
          break
        end
      end
      if not isInUISpecialFrames then
        table.insert(UISpecialFrames, "DisenchanterPlus_AutoDisenchant")
      end
      windowOpened = true
      DP_WelcomeWindow:ShowIfNeeded("disenchant")
      --DP_DisenchantWindow:RedrawQualities()
    end)
  end

  if ignoreWindowOpened then
    DP_DisenchantWindow:OpenIgnoreWindow()
  end
end

function DP_DisenchantWindow:IsWindowOpened()
  return windowOpened
end

---Close window
function DP_DisenchantWindow:CloseWindow()
  if InCombatLockdown() or UnitAffectingCombat("player") then return end
  if DisenchanterPlusBaseFrame == nil then return end

  if DP_IgnoredWindow:IsWindowOpened() then
    ignoreWindowOpened = true
    DP_IgnoredWindow:CloseWindow()
  else
    ignoreWindowOpened = false
  end

  DisenchanterPlusBaseFrame:Hide()
  for i, frameName in ipairs(UISpecialFrames) do
    if frameName == "DisenchanterPlus_AutoDisenchant" then
      table.remove(UISpecialFrames, i)
      break
    end
  end

  windowOpened = false
  itemToDisenchant = nil
  -- Limpiar estado en DisenchantProcess
  DP_DisenchantProcess:ResetItemState()
  DP_DisenchantWindow:RemoveItemFromWindow()

  DisenchanterPlusBaseFrame.yesButton:SetAttribute("target-bag", nil)
  DisenchanterPlusBaseFrame.yesButton:SetAttribute("target-slot", nil)
  DisenchanterPlusBaseFrame.yesButton:SetAttribute("spell", nil)
end

---Drag start
function DP_DisenchantWindow.OnDragStart()
  DisenchanterPlusBaseFrame:StartMoving()
  DP_IgnoredWindow.OnDragStart()
end

---Drag stop
function DP_DisenchantWindow.OnDragStop()
  local frameX = DisenchanterPlusBaseFrame:GetCenter()
  local xLeft, yTop, xRight, yBottom = DisenchanterPlusBaseFrame:GetLeft(), DisenchanterPlusBaseFrame:GetTop(), DisenchanterPlusBaseFrame:GetRight(), DisenchanterPlusBaseFrame:GetBottom()
  local xSize, ySize = DisenchanterPlusBaseFrame:GetSize()
  local screenWidth = GetScreenWidth()
  local xcreenHeight = GetScreenHeight()
  local xPositionFromCenter = -((screenWidth / 2) - xLeft) + (xSize / 2)
  local yPositionFromCenter = -((xcreenHeight / 2) - yTop) - (ySize / 2)
  DisenchanterPlus.db.char.general.disenchantFrameOffset.xOffset = tonumber(string.format("%.1f", xPositionFromCenter))
  DisenchanterPlus.db.char.general.disenchantFrameOffset.yOffset = tonumber(string.format("%.1f", yPositionFromCenter))
  DisenchanterPlusBaseFrame:StopMovingOrSizing()
  C_Timer.After(0.1, function()
    DP_IgnoredWindow.OnDragStop()
  end)
end

---Populate items to disenchant
---@param itemInfo table
---@param tradeskill table
function DP_DisenchantWindow:PopulateItem(itemInfo, tradeskill)
  --DisenchanterPlus:Dump(itemInfo)
  if itemInfo ~= nil and not DP_CustomFunctions:TableIsEmpty(itemInfo) and not DP_CustomFunctions:TableIsEmpty(tradeskill) then
    local canDisenchant = DP_Database:CheckSkillLevelForItem(tradeskill.Level, itemInfo.ItemLevel, itemInfo.ItemMinLevel, itemInfo.ItemQuality)
    DisenchanterPlusBaseFrame.item:SetNormalTexture(itemInfo.ItemIcon or unknownSlot)
    DisenchanterPlusBaseFrame.item.text:SetText(itemInfo.ItemLink)
    DisenchanterPlusBaseFrame.yesButton:SetAttribute("target-bag", itemInfo.BagIndex)
    DisenchanterPlusBaseFrame.yesButton:SetAttribute("target-slot", itemInfo.Slot)
    DisenchanterPlusBaseFrame.yesButton:SetAttribute("spell", itemInfo.SpellID)
    itemToDisenchant = itemInfo.ItemID

    if not canDisenchant then
      DisenchanterPlusBaseFrame.yesButton:SetEnabled(false)
      local footText = "|cffff033d" .. DisenchanterPlus:DP_i18n("You don't have enough skill level.") .. "|r"
      DisenchanterPlusBaseFrame.footText:SetText(footText)
    else
      DisenchanterPlusBaseFrame.yesButton:SetEnabled(true)
      local footText = "|cff1cff00" .. DisenchanterPlus:DP_i18n("You have enough skill level.") .. "|r"
      DisenchanterPlusBaseFrame.footText:SetText(footText)
    end
    if DisenchanterPlusBaseFrame.yesButton.RefreshVisual then
      DisenchanterPlusBaseFrame.yesButton.RefreshVisual()
    end
    DisenchanterPlusBaseFrame.noButton:SetEnabled(true)
    DisenchanterPlusBaseFrame.ignoreButton:SetEnabled(true)
  else
    DP_DisenchantWindow:RemoveItemFromWindow()
  end
end

---Remove item from window
function DP_DisenchantWindow:RemoveItemFromWindow()
  DisenchanterPlusBaseFrame.item:SetNormalTexture(unknownSlot)
  DisenchanterPlusBaseFrame.item.text:SetText("")

  local footText = "|cffffc700" .. DisenchanterPlus:DP_i18n("No item found to disenchant.") .. "|r"
  local autoDisenchantEnabled = DP_DisenchantProcess:IsProcessRunning()
  if not autoDisenchantEnabled then
    footText = "|cffffc700" .. DisenchanterPlus:DP_i18n("Auto disenchant process paused.") .. "|r"
  end
  local tradeskill = DP_TradeSkillCheck:GetTradeSkill()
  if DP_CustomFunctions:TableIsEmpty(tradeskill) then
    footText = "|cffff033d" .. DisenchanterPlus:DP_i18n("You don't have the enchanting skill.") .. "|r"
  end

  DisenchanterPlusBaseFrame.footText:SetText(footText)
  DisenchanterPlusBaseFrame.yesButton:SetAttribute("target-bag", nil)
  DisenchanterPlusBaseFrame.yesButton:SetAttribute("target-slot", nil)
  DisenchanterPlusBaseFrame.yesButton:SetAttribute("spell", nil)
  itemToDisenchant = nil

  DisenchanterPlusBaseFrame.yesButton:SetEnabled(false)
  if DisenchanterPlusBaseFrame.yesButton.RefreshVisual then
    DisenchanterPlusBaseFrame.yesButton.RefreshVisual()
  end
  DisenchanterPlusBaseFrame.noButton:SetEnabled(false)
  DisenchanterPlusBaseFrame.ignoreButton:SetEnabled(false)
end

---Hide the window during combat, returns true if it was visible
---@return boolean
function DP_DisenchantWindow:HideForCombat()
  if not DisenchanterPlusBaseFrame or not DisenchanterPlusBaseFrame:IsVisible() then return false end
  DisenchanterPlusBaseFrame:Hide()
  return true
end

function DP_DisenchantWindow:DisableButtons()
  if not DisenchanterPlusBaseFrame then return end
  DisenchanterPlusBaseFrame.yesButton:SetEnabled(false)
  if DisenchanterPlusBaseFrame.yesButton.RefreshVisual then
    DisenchanterPlusBaseFrame.yesButton.RefreshVisual()
  end
  DisenchanterPlusBaseFrame.noButton:SetEnabled(false)
  DisenchanterPlusBaseFrame.ignoreButton:SetEnabled(false)
end

function DP_DisenchantWindow:EnableButtons()
  if not DisenchanterPlusBaseFrame then return end
  DisenchanterPlusBaseFrame.yesButton:SetEnabled(true)
  if DisenchanterPlusBaseFrame.yesButton.RefreshVisual then
    DisenchanterPlusBaseFrame.yesButton.RefreshVisual()
  end
  DisenchanterPlusBaseFrame.noButton:SetEnabled(true)
  DisenchanterPlusBaseFrame.ignoreButton:SetEnabled(true)
end

---Item to disenchant
---@return boolean
function DP_DisenchantWindow:ItemToDisenchant()
  return itemToDisenchant
end

---Get item to disenchant
---@return string|nil
---@return string|nil
---@return integer|nil
---@return integer|nil
function DP_DisenchantWindow:GetItemToDisenchant()
  local itemName, itemLink, itemIcon, itemID
  if DisenchanterPlusBaseFrame ~= nil then
    local bagIndex = tonumber(DisenchanterPlusBaseFrame.yesButton:GetAttribute("target-bag")) or nil
    local slot = tonumber(DisenchanterPlusBaseFrame.yesButton:GetAttribute("target-slot")) or nil
    if bagIndex ~= nil and slot ~= nil then
      itemID = C_Container.GetContainerItemID(bagIndex, slot);
      itemName, itemLink, _, _, _, _, _, _, _, itemIcon, _, _, _, _, _, _, _ = C_Item.GetItemInfo(itemID)
    end
  end
  return itemName, itemLink, itemIcon, itemID
end

function DP_DisenchantWindow:RunKeybindAcceptDisenchant()
  if not DisenchanterPlusBaseFrame or not DisenchanterPlusBaseFrame.yesButton then return end
  if DisenchanterPlusBaseFrame.yesButton:IsEnabled() then
    DisenchanterPlusBaseFrame.yesButton:Click("LeftButton")
  end
end

function DP_DisenchantWindow:RunKeybindCancelDisenchant()
  DP_CustomSounds:PlayCustomSound("WindowClose")
  if itemToDisenchant ~= nil then
    DP_DisenchantProcess:AddSessionIgnoredItem(itemToDisenchant)
  end
end

function DP_DisenchantWindow:RunKeybindIgnoreDisenchant()
  DP_CustomSounds:PlayCustomSound("WindowClose")
  if itemToDisenchant ~= nil then
    DP_DisenchantProcess:AddPermanentIgnoredItem(itemToDisenchant)
  end
end

---Update keybindings
function DP_DisenchantWindow:UpdateKeybindings()
  if DisenchanterPlus.db.char.general.acceptDisenchant ~= nil then
    SetBindingClick(DisenchanterPlus.db.char.general.acceptDisenchant, "AutoDisenchant_YesButton", "LeftButton")
  end
end

---Close ignore window
function DP_DisenchantWindow:CloseIgnoreWindow()
  setIgnoreToggleState(DisenchanterPlusBaseFrame.clearPermanentButton, false)
end

---Open ignore window
function DP_DisenchantWindow:OpenIgnoreWindow()
  if DP_IgnoredWindow:IsWindowOpened() then
    DP_CustomSounds:PlayCustomSound("WindowClose")
    DP_IgnoredWindow:CloseWindow()
    DP_DisenchantWindow:CloseIgnoreWindow()
  else
    DP_CustomSounds:PlayCustomSound("WindowOpen")
    setIgnoreToggleState(DisenchanterPlusBaseFrame.clearPermanentButton, true)
    DP_IgnoredWindow:OpenWindow()
  end
end

---Draw craft button
---@param name string
---@param icon string
---@param tooltipText string
---@param qualityIndex string
---@param x number
---@param y number
function DP_DisenchantWindow:DrawQualityButton(name, icon, tooltipText, qualityIndex, x, y)
  if not DisenchanterPlusBaseFrame.qualityButtons then
    DisenchanterPlusBaseFrame.qualityButtons = {}
  end

  local qualityPaths = "Interface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\"
  local qualityButton = DP_CustomUIStyle:CreateButton(
    DisenchanterPlusBaseFrame, HEADER_BUTTON_SIZE, HEADER_BUTTON_SIZE, "", "ghost",
    qualityPaths .. icon, name, 16
  )
  qualityButton.qualityIndex = qualityIndex
  qualityButton:SetPoint("TOPRIGHT", DisenchanterPlusBaseFrame, x, y)
  qualityButton:SetFrameLevel(2)

  local function refreshQualityVisual(hovered)
    local enabled = DP_DisenchantWindow:CheckQualityButtonStatus(qualityIndex)
    local iconPath = qualityPaths .. icon
    if enabled then
      iconPath = qualityPaths .. icon .. "_fill"
      qualityButton:SetBackdropColor(0.24, 0.20, 0.09, 1)
      qualityButton:SetBackdropBorderColor(0.86, 0.82, 0.74, 0.6)
    else
      qualityButton:SetBackdropColor(0.08, 0.09, 0.11, 0.9)
      qualityButton:SetBackdropBorderColor(0.28, 0.30, 0.34, 1)
      qualityButton.text:SetTextColor(0.55, 0.58, 0.62)
    end
    if hovered then
      if enabled then
        qualityButton:SetBackdropColor(0.33, 0.27, 0.12, 1)
        qualityButton:SetBackdropBorderColor(0.96, 0.93, 0.87, 0.6)
      else
        qualityButton:SetBackdropBorderColor(0.55, 0.58, 0.62, 1)
      end
    end
    qualityButton:SetAlpha(1)
    qualityButton:SetIcon(iconPath)
  end
  qualityButton.RefreshVisual = refreshQualityVisual

  qualityButton:SetScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(tooltipText, 1, 0.82, 0, 1, true)
    refreshQualityVisual(true)
  end)
  qualityButton:SetScript("OnLeave", function(current)
    GameTooltip:Hide()
    refreshQualityVisual(false)
  end)
  qualityButton:SetScript("OnClick", function()
    DP_DisenchantWindow:ClickQualityButton(qualityIndex, icon)
    refreshQualityVisual(true)
  end)

  refreshQualityVisual(false)

  DisenchanterPlusBaseFrame.qualityButtons[qualityIndex] = qualityButton
  qualityButton:Show()
end

---Chceck craft type
---@param qualityIndex string
---@return boolean
function DP_DisenchantWindow:CheckQualityButtonStatus(qualityIndex)
  if DisenchanterPlus.db.char.general.itemQuality[qualityIndex] == nil or DisenchanterPlus.db.char.general.itemQuality[qualityIndex] == true then
    return true
  else
    return false
  end
end

---Click craft button
---@param qualityIndex string
---@param icon string
function DP_DisenchantWindow:ClickQualityButton(qualityIndex, icon)
  if DP_DisenchantWindow:CheckQualityButtonStatus(qualityIndex) then
    DisenchanterPlus.db.char.general.itemQuality[qualityIndex] = false
  else
    DisenchanterPlus.db.char.general.itemQuality[qualityIndex] = true
  end
  DP_CustomSounds:PlayCustomSound("ChatScrollButton")
  DP_DisenchantWindow:RedrawQualityButton(qualityIndex, icon)
end

---Redraw craft button
---@param qualityIndex string
---@param icon string
function DP_DisenchantWindow:RedrawQualityButton(qualityIndex, icon)
  local craftButton = DisenchanterPlusBaseFrame.qualityButtons[qualityIndex]
  if craftButton and craftButton.RefreshVisual then
    craftButton.RefreshVisual(false)
  end
end
