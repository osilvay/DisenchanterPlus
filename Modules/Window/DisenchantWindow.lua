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

local LibStub = LibStub
--local AceGUI = LibStub("AceGUI-3.0")

local DEFAULT_DIALOG_BACKDROP = {
  bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
  edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
  tile = true,
  tileSize = 24,
  edgeSize = 24,
  insets = {
    left = 4,
    right = 4,
    top = 4,
    bottom = 4,
  },
}
local CUSTOM_DIALOG_BACKDROP = {
  bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
  tile = true,
  edgeSize = 1,
  insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local emptySlot = "Interface/AddOns/DisenchanterPlus/Images/Inventory/INVTYPE_SLOT"
local unknownSlot = "Interface/AddOns/DisenchanterPlus/Images/Inventory/Unknown"

local uncommonIcon = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\uncommon:16:16|t" --2
local rareIcon = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\rare:16:16|t"         --3
local epicIcon = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\epic:16:16|t"         --4
local uncommonIconFill = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\uncommon_fill:16:16|t"
local rareIconFill = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\rare_fill:16:16|t"
local epicIconFill = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\epic_fill:16:16|t"

local DisenchanterPlusBaseFrame
local textFrameBgColorAlpha = 0.75
local windowOpened = false
local itemToDisenchant
local ignoreWindowOpened = false

---Initilize
function DP_DisenchantWindow:CreateAutoDisenchantWindow()
  local xOffset = DisenchanterPlus.db.char.general.disenchantFrameOffset.xOffset
  local yOffset = DisenchanterPlus.db.char.general.disenchantFrameOffset.yOffset

  -- base frame ******************************************************************************************
  DisenchanterPlusBaseFrame = CreateFrame("Frame", "DisenchanterPlus_AutoDisenchant", UIParent, BackdropTemplateMixin and "BackdropTemplate")
  DisenchanterPlusBaseFrame:SetPoint("CENTER", UIParent, "CENTER", xOffset, yOffset)
  DisenchanterPlusBaseFrame:SetFrameStrata("MEDIUM")
  DisenchanterPlusBaseFrame:SetFrameLevel(0)
  DisenchanterPlusBaseFrame:SetSize(424, 190)
  DisenchanterPlusBaseFrame:SetMovable(true)
  DisenchanterPlusBaseFrame:EnableMouse(true)
  DisenchanterPlusBaseFrame:SetScript("OnMouseDown", DP_DisenchantWindow.OnDragStart)
  DisenchanterPlusBaseFrame:SetScript("OnMouseUp", DP_DisenchantWindow.OnDragStop)

  DisenchanterPlusBaseFrame:SetBackdrop(DEFAULT_DIALOG_BACKDROP)
  DisenchanterPlusBaseFrame:SetBackdropColor(0, 0, 0, 0)
  DisenchanterPlusBaseFrame:SetBackdropBorderColor(0.8, 0.8, 0.8, 1)
  DisenchanterPlusBaseFrame:SetScript("OnHide", function()
    -- Sincronizar estado cuando se oculta la ventana (tambien con Escape, no solo con CloseWindow).
    -- Si itemToDisenchant queda con un valor, ScanForItems no vuelve a abrir la ventana.
    windowOpened = false
    itemToDisenchant = nil
    DP_DisenchantProcess:ResetItemState()

    -- Remover de UISpecialFrames cuando se oculta
    for i, frameName in ipairs(UISpecialFrames) do
      if frameName == "DisenchanterPlus_AutoDisenchant" then
        table.remove(UISpecialFrames, i)
        break
      end
    end
  end)

  local titleBar = CreateFrame("Frame", "EnchantWindow_BaseFrameTitleBackground", DisenchanterPlusBaseFrame)
  titleBar:SetPoint("TOPLEFT", DisenchanterPlusBaseFrame, "TOPLEFT", 0, 0)
  titleBar:SetSize(424, 36)
  titleBar:SetMovable(false)
  titleBar:SetFrameStrata("HIGH")
  titleBar:SetFrameLevel(1)
  DisenchanterPlusBaseFrame.titleBar = titleBar

  local titleBackground = DisenchanterPlusBaseFrame:CreateTexture(nil, "BORDER")
  titleBackground:SetDrawLayer("BACKGROUND", 2)
  titleBackground:SetHeight(36)
  titleBackground:SetPoint("TOPLEFT", DisenchanterPlusBaseFrame, 4, -4)
  titleBackground:SetPoint("BOTTOMRIGHT", DisenchanterPlusBaseFrame, -4, 154)
  titleBackground:SetColorTexture(DisenchanterPlus:GetAddonColorDarkRGB():GetRGB())
  titleBackground:SetAlpha(0.8)
  DisenchanterPlusBaseFrame.titleBackground = titleBackground

  local windowBackground = DisenchanterPlusBaseFrame:CreateTexture(nil, "BACKGROUND")
  windowBackground:SetDrawLayer("BACKGROUND", 1)
  windowBackground:SetPoint("TOPLEFT", DisenchanterPlusBaseFrame, 4, -4)
  windowBackground:SetPoint("BOTTOMRIGHT", DisenchanterPlusBaseFrame, -4, 4)
  windowBackground:SetColorTexture(DisenchanterPlus:GetAddonWindowBackgroundColorRGB():GetRGB())
  windowBackground:SetAlpha(0.8)
  DisenchanterPlusBaseFrame.windowBackground = windowBackground

  -- texts
  local titleText = DisenchanterPlusBaseFrame:CreateFontString(nil, nil, "GameFontNormalLarge")
  titleText:SetTextColor(0.8, 0.8, 0.8)
  titleText:SetPoint("TOPLEFT", DisenchanterPlusBaseFrame, 20, -10)
  titleText:SetText(DisenchanterPlus:DP_i18n("Auto disenchant"))
  DisenchanterPlusBaseFrame.titleText = titleText

  local itemLeftText = DisenchanterPlusBaseFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  itemLeftText:SetTextColor(0.6, 0.6, 0.6)
  itemLeftText:SetPoint("BOTTOMLEFT", DisenchanterPlusBaseFrame, 20, 50)
  itemLeftText:SetText(string.format("%s : |cffffcc00%d|r", DisenchanterPlus:DP_i18n("Items left"), 0))
  DisenchanterPlusBaseFrame.itemLeftText = itemLeftText

  local footText = DisenchanterPlusBaseFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  footText:SetTextColor(1, 1, 1)
  footText:SetPoint("TOPLEFT", DisenchanterPlusBaseFrame, 20, -103)
  footText:SetText("")
  DisenchanterPlusBaseFrame.footText = footText

  -- qualities
  DP_DisenchantWindow:DrawQualityButton("DienchantWindow_UncommonButton", "uncommon", DisenchanterPlus:DP_i18n("Uncommon"), "2", -138, -12)
  DP_DisenchantWindow:DrawQualityButton("DienchantWindow_RareButton", "rare", DisenchanterPlus:DP_i18n("Rare"), "3", -170, -12)
  DP_DisenchantWindow:DrawQualityButton("DienchantWindow_EpicButton", "epic", DisenchanterPlus:DP_i18n("Epic"), "4", -202, -12)

  -- item ******************************************************************************************
  local itemButton = CreateFrame("Button", "AutoDisenchant_ItemFrame", DisenchanterPlusBaseFrame)
  itemButton:SetPoint("TOPLEFT", DisenchanterPlusBaseFrame, "TOPLEFT", 20, -50)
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
  itemText:SetTextColor(1, 1, 1)
  itemText:SetPoint("LEFT", itemButton, 56, 0)
  itemText:SetJustifyH("LEFT")
  itemText:SetJustifyV("MIDDLE")
  itemText:SetSize(330, 48)
  itemText:SetText("")
  itemButton.text = itemText

  -- close button ******************************************************************************************
  local closeButton = CreateFrame("Button", "AutoDisenchant_CloseButton", DisenchanterPlusBaseFrame, BackdropTemplateMixin and "BackdropTemplate")
  closeButton:SetSize(32, 22)
  closeButton:SetPoint("TOPRIGHT", DisenchanterPlusBaseFrame, -10, -12)
  closeButton:SetFrameLevel(2)
  closeButton:SetScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Close window until next iteration."), 1, 0.82, 0, 1, true)
    closeButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\close:16:16|t ")
    closeButton:SetAlpha(0.8)
  end)
  closeButton:SetScript("OnLeave", function(current)
    GameTooltip:Hide()
    closeButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\close_a:16:16|t ")
    closeButton:SetAlpha(0.6)
  end)
  closeButton:SetScript("OnClick", function(current)
    DP_CustomSounds:PlayCustomSound("WindowClose")
    --DP_DisenchantWindow:CloseWindow()
    DP_DisenchantProcess:CloseDisenchantProcess()
    --DP_MinimapIcon:UpdateIcon(DP_CustomMedias:GetMediaFile("disenchanterplus_paused"))
  end)
  closeButton:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    tile = true,
    edgeSize = 2,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
  })
  closeButton:SetBackdropColor(0.0, 0.0, 0.0, 0.0)
  closeButton:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
  closeButton:SetAlpha(0.6)

  local closeText = closeButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  closeText:SetPoint("CENTER", closeButton, 2, 0)
  closeText:SetJustifyH("CENTER")
  closeText:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\close_a:16:16|t ")
  closeButton.text = closeText

  DisenchanterPlusBaseFrame.closeButton = closeButton
  closeButton:Show()

  -- settings button ******************************************************************************************
  local settingsButton = CreateFrame("Button", "AutoDisenchant_SettingsButton", DisenchanterPlusBaseFrame, BackdropTemplateMixin and "BackdropTemplate")
  settingsButton:SetSize(32, 22)
  settingsButton:SetPoint("TOPRIGHT", DisenchanterPlusBaseFrame, -42, -12)
  settingsButton:SetFrameLevel(2)
  settingsButton:SetScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Opens settings window."), 1, 0.82, 0, 1, true)
    settingsButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\settings:16:16|t ")
    settingsButton:SetAlpha(0.8)
  end)
  settingsButton:SetScript("OnLeave", function(current)
    GameTooltip:Hide()
    settingsButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\settings_a:16:16|t ")
    settingsButton:SetAlpha(0.6)
  end)
  settingsButton:SetScript("OnClick", function(current)
    DP_CustomSounds:PlayCustomSound("WindowClose")
    DP_SlashCommands:OpenSettingsWindow()
    DP_DisenchantWindow:CloseWindow()
  end)
  DisenchanterPlusBaseFrame.settingsButton = settingsButton

  local settingsText = settingsButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  settingsText:SetPoint("CENTER", settingsButton, 2, 0)
  settingsText:SetJustifyH("CENTER")
  settingsText:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\settings_a:16:16|t ")
  settingsButton:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    tile = true,
    edgeSize = 2,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
  })
  settingsButton:SetBackdropColor(0.0, 0.0, 0.0, 0.0)
  settingsButton:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
  settingsButton:SetAlpha(0.6)
  settingsButton.text = settingsText

  settingsButton:Hide()

  -- pause button ******************************************************************************************
  local pauseButton = CreateFrame("Button", "AutoDisenchant_PauseButton", DisenchanterPlusBaseFrame, BackdropTemplateMixin and "BackdropTemplate")
  pauseButton:SetSize(32, 22)
  pauseButton:SetPoint("TOPRIGHT", DisenchanterPlusBaseFrame, -74, -12)
  pauseButton:SetFrameLevel(2)
  pauseButton:SetScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Pause the disenchantment process."), 1, 0.82, 0, 1, true)
    pauseButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\pause:16:16|t ")
    pauseButton:SetAlpha(0.8)
  end)
  pauseButton:SetScript("OnLeave", function(current)
    GameTooltip:Hide()
    pauseButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\pause_a:16:16|t ")
    pauseButton:SetAlpha(0.6)
  end)
  pauseButton:SetScript("OnClick", function(current)
    DP_CustomSounds:PlayCustomSound("ChatScrollButton")
    if InCombatLockdown() or UnitAffectingCombat("player") then return end
    DP_DisenchantWindow:CloseWindow()
    DisenchanterPlusBaseFrame.pauseButton:Hide()
    DisenchanterPlusBaseFrame.playButton:Show()
    DP_DisenchantProcess:PauseDisenchantProcess()
    DP_MinimapIcon:UpdateIcon(DP_CustomMedias:GetMediaFile("disenchanterplus_paused"))
  end)
  DisenchanterPlusBaseFrame.pauseButton = pauseButton

  local pauseText = pauseButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  pauseText:SetPoint("CENTER", pauseButton, 2, 0)
  pauseText:SetJustifyH("CENTER")
  pauseText:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\pause_a:16:16|t ")
  pauseButton:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    tile = true,
    edgeSize = 2,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
  })
  pauseButton:SetBackdropColor(0.0, 0.0, 0.0, 0.0)
  pauseButton:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
  pauseButton:SetAlpha(0.6)
  pauseButton.text = pauseText

  pauseButton:Hide()

  -- play button ******************************************************************************************
  local playButton = CreateFrame("Button", "AutoDisenchant_PlayButton", DisenchanterPlusBaseFrame, BackdropTemplateMixin and "BackdropTemplate")
  playButton:SetSize(32, 22)
  playButton:SetPoint("TOPRIGHT", DisenchanterPlusBaseFrame, -74, -12)
  playButton:SetFrameLevel(2)
  playButton:SetScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Starts the disenchantment process."), 1, 0.82, 0, 1, true)
    playButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\play:16:16|t ")
    playButton:SetAlpha(0.8)
  end)
  playButton:SetScript("OnLeave", function(current)
    GameTooltip:Hide()
    playButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\play_a:16:16|t ")
    playButton:SetAlpha(0.6)
  end)
  playButton:SetScript("OnClick", function(current)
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

  local playText = playButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  playText:SetPoint("CENTER", playButton, 2, 0)
  playText:SetJustifyH("CENTER")
  playText:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\play_a:16:16|t ")
  playButton:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    tile = true,
    edgeSize = 2,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
  })
  playButton:SetBackdropColor(0.0, 0.0, 0.0, 0.0)
  playButton:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
  playButton:SetAlpha(0.6)
  playButton.text = playText

  playButton:Hide()

  -- enchant button ******************************************************************************************
  local enchantButton = CreateFrame("Button", "AutoDisenchant_EnchantButton", DisenchanterPlusBaseFrame, BackdropTemplateMixin and "BackdropTemplate")
  enchantButton:SetSize(32, 22)
  enchantButton:SetPoint("TOPRIGHT", DisenchanterPlusBaseFrame, -106, -12)
  enchantButton:SetFrameLevel(2)
  enchantButton:SetScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Open enchant window."), 1, 0.82, 0, 1, true)
    enchantButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\wand:16:16|t ")
    enchantButton:SetAlpha(0.8)
  end)
  enchantButton:SetScript("OnLeave", function(current)
    GameTooltip:Hide()
    enchantButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\wand_a:16:16|t ")
    enchantButton:SetAlpha(0.6)
  end)
  enchantButton:SetScript("OnClick", function(current)
    if DP_EnchantProcess:RequestEnchantWindow() then
      DP_CustomSounds:PlayCustomSound("WindowOpen")
      DP_DisenchantWindow:CloseWindow()
    end
  end)
  DisenchanterPlusBaseFrame.enchantButton = enchantButton

  local enchantText = enchantButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  enchantText:SetPoint("CENTER", enchantButton, 2, 0)
  enchantText:SetJustifyH("CENTER")
  enchantText:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\wand_a:16:16|t ")
  enchantButton:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    tile = true,
    edgeSize = 2,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
  })
  enchantButton:SetBackdropColor(0.0, 0.0, 0.0, 0.0)
  enchantButton:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
  enchantButton:SetAlpha(0.6)
  enchantButton.text = enchantText

  enchantButton:Show()

  -- no button ******************************************************************************************
  local noButton = CreateFrame("Button", "AutoDisenchant_NoButton", DisenchanterPlusBaseFrame, BackdropTemplateMixin and "UIPanelButtonTemplate")
  noButton:SetEnabled(false)
  noButton:SetSize(95, 26)
  noButton:SetPoint("BOTTOMRIGHT", DisenchanterPlusBaseFrame, -130, 20)
  noButton:SetFrameLevel(2)
  noButton:SetScript("OnEnter", function(current)
    local keybind = ""
    if DisenchanterPlus.db.char.general.cancelDisenchant ~= nil then
      keybind = " |cffeeeeff" .. DisenchanterPlus.db.char.general.cancelDisenchant .. "|r"
    end
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Do not disenchant this item during this game session.") .. keybind, 1, 0.82, 0, 1, true)
    noButton.text:SetTextColor(1, 1, 1)
    noButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Icons\\close:14:14|t " .. DisenchanterPlus:DP_i18n("Cancel"))
  end)
  noButton:SetScript("OnLeave", function(current)
    GameTooltip:Hide()
    noButton.text:SetTextColor(0.6, 0.6, 0.6)
    noButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Icons\\close_a:14:14|t " .. DisenchanterPlus:DP_i18n("Cancel"))
  end)
  noButton:SetScript("OnClick", function(current)
    DP_CustomSounds:PlayCustomSound("WindowClose")
    if itemToDisenchant ~= nil then
      DP_DisenchantProcess:AddSessionIgnoredItem(itemToDisenchant)
    end
  end)
  DisenchanterPlusBaseFrame.noButton = noButton

  local noText = noButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  local noString = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Icons\\close_a:14:14|t " .. DisenchanterPlus:DP_i18n("Cancel")
  noText:SetPoint("CENTER", noButton, "CENTER")
  noText:SetText(noString)
  noText:SetTextColor(0.6, 0.6, 0.6)
  noButton.text = noText

  noButton:Hide()

  -- yes button ******************************************************************************************
  local yesButton = CreateFrame("Button", "AutoDisenchant_YesButton", DisenchanterPlusBaseFrame, "SecureActionButtonTemplate")
  yesButton:SetEnabled(false)
  yesButton:SetSize(100, 26)
  yesButton:SetPoint("BOTTOMRIGHT", DisenchanterPlusBaseFrame, -20, 20)
  yesButton:SetFrameLevel(2)

  local yesDummyButton = CreateFrame("Button", "AutoDisenchant_YesDummyButton", DisenchanterPlusBaseFrame, "UIPanelButtonTemplate")
  yesDummyButton:SetSize(90, 22)
  yesDummyButton:SetPoint("BOTTOMRIGHT", DisenchanterPlusBaseFrame, -20, 20)
  yesDummyButton:Hide()

  local texture = yesButton:CreateTexture(nil, nil, "UIPanelButtonUpTexture")
  yesButton:SetNormalTexture(texture)
  yesButton:SetHighlightTexture(yesDummyButton:GetHighlightTexture())

  local disabledTexture = yesDummyButton:CreateTexture(nil, nil, "UIPanelButtonDisabledTexture")
  yesButton:SetDisabledTexture(disabledTexture)

  yesButton:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
  yesButton:SetAttribute("unit", "none")
  yesButton:SetAttribute("type", "spell")
  yesButton:SetAttribute("target-item", nil)

  DP_DisenchantWindow:UpdateKeybindings()

  yesButton:SetScript("OnEnter", function(current)
    local keybind = ""
    if DisenchanterPlus.db.char.general.acceptDisenchant ~= nil then
      keybind = " |cffeeeeff" .. DisenchanterPlus.db.char.general.acceptDisenchant .. "|r"
    end
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Proceed with the enchantment.") .. keybind, 1, 0.82, 0, 1, true)
    yesButton.text:SetTextColor(1, 1, 1)
    yesButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Icons\\accept:14:14|t " .. DisenchanterPlus:DP_i18n("Proceed"))
  end)
  yesButton:SetScript("OnLeave", function(current)
    GameTooltip:Hide()
    yesButton.text:SetTextColor(0.6, 0.6, 0.6)
    yesButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Icons\\accept_a:14:14|t " .. DisenchanterPlus:DP_i18n("Proceed"))
  end)
  DisenchanterPlusBaseFrame.yesButton = yesButton

  local yesText = yesButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  local yesString = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Icons\\accept_a:14:14|t " .. DisenchanterPlus:DP_i18n("Proceed")
  yesText:SetPoint("CENTER", yesButton, "CENTER")
  yesText:SetText(yesString)
  yesText:SetTextColor(0.6, 0.6, 0.6)
  yesButton.text = yesText
  yesButton:Hide()

  -- ignore button ******************************************************************************************
  local ignoreButton = CreateFrame("Button", "AutoDisenchant_IgnoreButton", DisenchanterPlusBaseFrame, "UIPanelButtonTemplate")
  ignoreButton:SetEnabled(false)
  ignoreButton:SetSize(90, 26)
  ignoreButton:SetPoint("BOTTOMLEFT", DisenchanterPlusBaseFrame, 20, 20)
  ignoreButton:SetFrameLevel(2)
  ignoreButton:SetScript("OnEnter", function(current)
    local keybind = ""
    if DisenchanterPlus.db.char.general.ignoreDisenchant ~= nil then
      keybind = " |cffeeeeff" .. DisenchanterPlus.db.char.general.ignoreDisenchant .. "|r"
    end
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Add this item to the permanent ignore list.") .. keybind, 1, 0.82, 0, 1, true)
    ignoreButton.text:SetTextColor(1, 1, 1)
    ignoreButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Icons\\cancel1:14:14|t " .. DisenchanterPlus:DP_i18n("Ignore"))
  end)
  ignoreButton:SetScript("OnLeave", function(current)
    GameTooltip:Hide()
    ignoreButton.text:SetTextColor(0.6, 0.6, 0.6)
    ignoreButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Icons\\cancel1_a:14:14|t " .. DisenchanterPlus:DP_i18n("Ignore"))
  end)
  ignoreButton:SetScript("OnClick", function(current)
    DP_CustomSounds:PlayCustomSound("WindowClose")
    if itemToDisenchant ~= nil then
      DP_DisenchantProcess:AddPermanentIgnoredItem(itemToDisenchant)
    end
  end)
  DisenchanterPlusBaseFrame.ignoreButton = ignoreButton

  local ignoreText = ignoreButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  local ignoreString = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Icons\\cancel1_a:14:14|t " .. DisenchanterPlus:DP_i18n("Ignore")
  ignoreText:SetPoint("CENTER", ignoreButton, "CENTER")
  ignoreText:SetText(ignoreString)
  ignoreText:SetTextColor(0.6, 0.6, 0.6)
  ignoreButton.text = ignoreText
  ignoreButton:Hide()

  -- clear permanent button ******************************************************************************************
  --local clearPermanentButton = CreateFrame("Button", "AutoDisenchant_ClearIgnoredButton", DisenchanterPlusBaseFrame, BackdropTemplateMixin and "BackdropTemplate")
  local clearPermanentButton = CreateFrame("Button", "AutoDisenchant_ClearIgnoredButton", DisenchanterPlusBaseFrame, BackdropTemplateMixin and "UIPanelButtonTemplate")
  clearPermanentButton:SetSize(32, 26)
  clearPermanentButton:SetPoint("BOTTOMLEFT", DisenchanterPlusBaseFrame, 120, 20)
  clearPermanentButton:SetFrameLevel(2)
  clearPermanentButton:SetScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Open ignored items list."), 1, 0.82, 0, 1, true)
    clearPermanentButton.text:SetTextColor(1, 1, 1)
    clearPermanentButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Icons\\clean_list2:16:16|t")
  end)
  clearPermanentButton:SetScript("OnLeave", function(current)
    GameTooltip:Hide()
    clearPermanentButton.text:SetTextColor(0.6, 0.6, 0.6)
    clearPermanentButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Icons\\clean_list2_a:16:16|t")
  end)
  clearPermanentButton:SetScript("OnClick", function(current)
    DP_DisenchantWindow:OpenIgnoreWindow()
  end)
  DisenchanterPlusBaseFrame.clearPermanentButton = clearPermanentButton

  local clearPermanentText = clearPermanentButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  local clearPermanentString = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Icons\\clean_list2_a:16:16|t"
  clearPermanentText:SetPoint("CENTER", clearPermanentButton, "CENTER")
  clearPermanentText:SetText(clearPermanentString)
  clearPermanentText:SetTextColor(0.6, 0.6, 0.6)
  clearPermanentButton.text = clearPermanentText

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
      DisenchanterPlusBaseFrame:SetBackdropColor(0, 0, 0, textFrameBgColorAlpha)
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
      local disabledTexture = DisenchanterPlusBaseFrame.yesButton:CreateTexture(nil, nil, "UIPanelButtonDisabledTexture")
      DisenchanterPlusBaseFrame.yesButton:SetDisabledTexture(disabledTexture)
      DisenchanterPlusBaseFrame.yesButton:SetEnabled(false)
      local footText = "|cffff033d" .. DisenchanterPlus:DP_i18n("You don't have enough skill level.") .. "|r"
      DisenchanterPlusBaseFrame.footText:SetText(footText)
    else
      local enabledTexture = DisenchanterPlusBaseFrame.yesButton:CreateTexture(nil, nil, "UIPanelButtonUpTexture")
      DisenchanterPlusBaseFrame.yesButton:SetNormalTexture(enabledTexture)
      DisenchanterPlusBaseFrame.yesButton:SetEnabled(true)
      local footText = "|cff1cff00" .. DisenchanterPlus:DP_i18n("You have enough skill level.") .. "|r"
      DisenchanterPlusBaseFrame.footText:SetText(footText)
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

  local disabledTexture = DisenchanterPlusBaseFrame.yesButton:CreateTexture(nil, nil, "UIPanelButtonDisabledTexture")
  DisenchanterPlusBaseFrame.yesButton:SetDisabledTexture(disabledTexture)
  DisenchanterPlusBaseFrame.yesButton:SetEnabled(false)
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
  DisenchanterPlusBaseFrame.noButton:SetEnabled(false)
  DisenchanterPlusBaseFrame.ignoreButton:SetEnabled(false)
end

function DP_DisenchantWindow:EnableButtons()
  if not DisenchanterPlusBaseFrame then return end
  DisenchanterPlusBaseFrame.yesButton:SetEnabled(true)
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
  local normalTexture = DisenchanterPlusBaseFrame.clearPermanentButton:CreateTexture(nil, nil, "UIPanelButtonUpTexture")
  DisenchanterPlusBaseFrame.clearPermanentButton:SetNormalTexture(normalTexture)
end

---Open ignore window
function DP_DisenchantWindow:OpenIgnoreWindow()
  if DP_IgnoredWindow:IsWindowOpened() then
    DP_CustomSounds:PlayCustomSound("WindowClose")
    DP_IgnoredWindow:CloseWindow()
  else
    DP_CustomSounds:PlayCustomSound("WindowOpen")
    local highlightTexture = DisenchanterPlusBaseFrame.clearPermanentButton:CreateTexture(nil, nil, "UIPanelButtonHighlightTexture")
    DisenchanterPlusBaseFrame.clearPermanentButton:SetNormalTexture(highlightTexture)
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

  local qualityButton = CreateFrame("Button", name, DisenchanterPlusBaseFrame, BackdropTemplateMixin and "BackdropTemplate")
  qualityButton.qualityIndex = qualityIndex
  qualityButton:SetSize(32, 22)
  qualityButton:SetPoint("TOPRIGHT", DisenchanterPlusBaseFrame, x, y)
  qualityButton:SetFrameLevel(2)
  qualityButton:SetScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(tooltipText, 1, 0.82, 0, 1, true)
    current.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\" .. icon .. "_fill:16:16|t ") --.. DisenchanterPlus:DP_i18n("Settings")
    current:SetAlpha(0.8)
  end)
  qualityButton:SetScript("OnLeave", function(current)
    GameTooltip:Hide()
    local qualityString = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\" .. icon .. ":16:16|t "
    if DP_DisenchantWindow:CheckQualityButtonStatus(current.qualityIndex) then
      qualityString = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\" .. icon .. "_fill:16:16|t "
    end
    current.text:SetText(qualityString)
    current:SetAlpha(0.6)
  end)
  qualityButton:SetScript("OnClick", function(current)
    DP_DisenchantWindow:ClickQualityButton(qualityIndex, icon)
  end)
  qualityButton:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    tile = true,
    edgeSize = 2,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
  })
  qualityButton:SetBackdropColor(0.0, 0.0, 0.0, 0.0)
  qualityButton:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
  qualityButton:SetAlpha(0.6)

  local craftText = qualityButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  local qualityString = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\" .. icon .. ":16:16|t "
  if DP_DisenchantWindow:CheckQualityButtonStatus(qualityIndex) then
    qualityString = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\" .. icon .. "_fill:16:16|t "
  end

  craftText:SetPoint("CENTER", qualityButton, 2, 0)
  craftText:SetJustifyH("CENTER")
  craftText:SetText(qualityString)
  qualityButton.text = craftText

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
  if craftButton then
    local qualityString = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\" .. icon .. ":16:16|t "
    if DP_DisenchantWindow:CheckQualityButtonStatus(qualityIndex) then
      qualityString = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\" .. icon .. "_fill:16:16|t "
    end
    craftButton.text:SetText(qualityString)
    C_Timer.After(0.1, function()
    end)
  end
end
