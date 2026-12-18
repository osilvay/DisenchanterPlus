---@class DP_EnchantWindow
local DP_EnchantWindow           = DP_ModuleLoader:CreateModule("DP_EnchantWindow")

---@type DP_CustomFunctions
local DP_CustomFunctions         = DP_ModuleLoader:ImportModule("DP_CustomFunctions")

---@type DP_CustomSounds
local DP_CustomSounds            = DP_ModuleLoader:ImportModule("DP_CustomSounds")

---@type DP_EnchantPatterns
local DP_EnchantPatterns         = DP_ModuleLoader:ImportModule("DP_EnchantPatterns")

---@type DP_DisenchantProcess
local DP_DisenchantProcess       = DP_ModuleLoader:ImportModule("DP_DisenchantProcess")

---@type DP_SlashCommands
local DP_SlashCommands           = DP_ModuleLoader:ImportModule("DP_SlashCommands")

---@type DP_MinimapIcon
local DP_MinimapIcon             = DP_ModuleLoader:ImportModule("DP_MinimapIcon")

---@type DP_BagsCheck
local DP_BagsCheck               = DP_ModuleLoader:ImportModule("DP_BagsCheck")

---@type DP_WelcomeWindow
local DP_WelcomeWindow           = DP_ModuleLoader:ImportModule("DP_WelcomeWindow")

---@type DP_EnchantProcess
local DP_EnchantProcess          = DP_ModuleLoader:ImportModule("DP_EnchantProcess")

---@type DP_CustomFrames
local DP_CustomFrames            = DP_ModuleLoader:ImportModule("DP_CustomFrames")

---@type DP_CustomUIStyle
local DP_CustomUIStyle           = DP_ModuleLoader:ImportModule("DP_CustomUIStyle")

---@type DP_TradeSkillCheck
local DP_TradeSkillCheck         = DP_ModuleLoader:ImportModule("DP_TradeSkillCheck")

---@class EnchantLineText : FontString
---@field lineID number
---@field numAvailable number

local ROW_IDLE_BG                = { 0.08, 0.10, 0.13, 0.9 }
local ROW_HOVER_BG               = { 0.83, 0.68, 0.21, 0.22 }
local ROW_SELECTED_BG            = { 0.83, 0.68, 0.21, 0.40 }
local ACTION_ICON_SIZE           = 22

local emptySlot                  = "Interface/AddOns/DisenchanterPlus/Images/Inventory/INVTYPE_SLOT"
local unknownSlot                = "Interface/AddOns/DisenchanterPlus/Images/Inventory/Unknown"

local uncommonIcon               = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\uncommon:16:16|t" --2
local rareIcon                   = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\rare:16:16|t"     --3
local epicIcon                   = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\epic:16:16|t"     --4
local uncommonIconFill           = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\uncommon_fill:16:16|t"
local rareIconFill               = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\rare_fill:16:16|t"
local epicIconFill               = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Qualities\\epic_fill:16:16|t"

local optimal                    = "ffff8040"
local medium                     = "ffffff00"
local easy                       = "ff40c040"
local trivial                    = "ff808080"

local EnchanterPlusBaseFrame
local windowOpened               = false
local itemToDisenchant
local ignoreWindowOpened         = false
local enchantContainerLines      = {}
local itemContainerLines         = {}
local numLinesInEnchantContainer = 0
local numLinesInItemContainer    = 0
local enchantSelected            = nil
local lastEnchantCurrent         = nil
local itemSelected               = nil
local lastItemCurrent            = nil
local enchanting                 = false
local hiddenByCombat             = false
local itemSource                 = "bags" -- "bags", "equipped" or "both"

local function ShowsEquipped() return itemSource ~= "bags" end
local function ShowsBags() return itemSource ~= "equipped" end

local function GetSelectedItem()
  local lines = EnchanterPlusBaseFrame.tabScrollContentFrame2.line
  return itemSelected and lines and lines[itemSelected]
end

local function MatchesEnchant(item, equipLocations)
  return equipLocations and (item.IsVellum or DP_CustomFunctions:TableHasValue(equipLocations, item.ItemEquipLoc))
end

local slotAliases = {
  INVTYPE_CHEST = { "CHESTSLOT", "INVTYPE_ROBE" },
  INVTYPE_ROBE = { "CHESTSLOT", "INVTYPE_CHEST" },
  INVTYPE_CLOAK = { "BACKSLOT" },
  INVTYPE_WRIST = { "WRISTSLOT" },
  INVTYPE_HAND = { "HANDSSLOT" },
  INVTYPE_FEET = { "FEETSLOT" },
  INVTYPE_WEAPON = { "MAINHANDSLOT", "SECONDARYHANDSLOT", "WEAPONS" },
  INVTYPE_2HWEAPON = { "MAINHANDSLOT", "INVTYPE_WEAPON", "WEAPONS" },
  INVTYPE_WEAPONMAINHAND = { "MAINHANDSLOT", "INVTYPE_WEAPON", "WEAPONS" },
  INVTYPE_WEAPONOFFHAND = { "SECONDARYHANDSLOT", "INVTYPE_WEAPON", "WEAPONS" },
  INVTYPE_SHIELD = { "SECONDARYHANDSLOT" },
  INVTYPE_HOLDABLE = { "SECONDARYHANDSLOT" },
}

local enchantSlotLabels = {
  INVTYPE_WEAPON = { "ENCHSLOT_WEAPON", "Weapon", "WEAPONS", "Weapons" },
  INVTYPE_2HWEAPON = { "ENCHSLOT_2HWEAPON", "2H Weapon" },
  INVTYPE_SHIELD = { "SHIELDSLOT", "Shield" },
}

local function FindSlotByLabel(labels, slots)
  for _, label in ipairs(labels or {}) do
    local slot = string.lower(_G[label] or label)
    if slots[slot] ~= nil then return slot end
  end
end

local function FindWeaponSlot(item, slots)
  if slots and item.ItemType == DisenchanterPlus:DP_i18n("Weapon") then
    return FindSlotByLabel(enchantSlotLabels.INVTYPE_WEAPON, slots)
  end
end

local function FindNativeSlot(equipLocation, slots, itemLink)
  if not slots or not equipLocation then return end

  -- The profession menu has weapon categories separate from the physical hand slots.
  local enchantSlot = FindSlotByLabel(enchantSlotLabels[equipLocation], slots)
  if enchantSlot then return enchantSlot end

  if itemLink and C_Item.GetItemInventoryTypeByID and C_Item.GetItemInventorySlotInfo then
    local inventoryType = C_Item.GetItemInventoryTypeByID(itemLink)
    local name = inventoryType and C_Item.GetItemInventorySlotInfo(inventoryType)
    if name and slots[string.lower(name)] ~= nil then
      return string.lower(name)
    end
  end
  local exactSlot = string.lower(_G[equipLocation] or equipLocation)
  if slots[exactSlot] ~= nil then return exactSlot end
  for _, key in ipairs(slotAliases[equipLocation] or {}) do
    local slot = string.lower(_G[key] or key)
    if slots[slot] then return slot end
  end
end

local function RefreshTabScrollBars()
  if not EnchanterPlusBaseFrame then return end
  if EnchanterPlusBaseFrame.tabScrollBar1 then EnchanterPlusBaseFrame.tabScrollBar1.dpRefresh() end
  if EnchanterPlusBaseFrame.tabScrollBar2 then EnchanterPlusBaseFrame.tabScrollBar2.dpRefresh() end
end

local function RefreshItemSource()
  itemSelected = nil
  lastItemCurrent = nil
  DP_EnchantWindow:DisableEnchantButton()
  DP_EnchantWindow:PopulateEnchantList()
  DP_EnchantWindow:PopulateItemList()
  DP_EnchantWindow:CheckReadyToEnchant()
end

local HEADER_BUTTON_SIZE = (DP_CustomUIStyle.Metrics and DP_CustomUIStyle.Metrics.closeButtonSize) or 26
local HEADER_BUTTON_Y = -9
local HEADER_ICON_SIZE = 22
local IMAGES_PATH = "Interface\\AddOns\\DisenchanterPlus\\Images\\"

---Gold look for the craft type buttons when enabled (same as the Disenchant quality buttons)
local function RefreshToggleVisual(button, enabled, hovered)
  if enabled then
    button:SetBackdropColor(0.24, 0.20, 0.09, 1)
    button:SetBackdropBorderColor(0.78, 0.63, 0.16, 1)
  else
    button:SetBackdropColor(0.08, 0.09, 0.11, 0.9)
    button:SetBackdropBorderColor(0.28, 0.30, 0.34, 1)
  end
  if hovered then
    if enabled then
      button:SetBackdropColor(0.33, 0.27, 0.12, 1)
      button:SetBackdropBorderColor(0.98, 0.82, 0.28, 1)
    else
      button:SetBackdropBorderColor(0.55, 0.58, 0.62, 1)
    end
  end
end

local WINDOW_MIN_WIDTH, WINDOW_MIN_HEIGHT = 624, 336
local LIST_MARGIN = 10
local LIST_TOP = -82
local LIST_BOTTOM = 54
local LIST_MIN_WIDTH = 200
local LIST_GAP = 48
-- the right list leaves room for its scroll bar (8px, placed 10px outside the list) plus the 10px frame padding
local LIST_RIGHT_MARGIN = 28
local SPLITTER_CENTER = 30
local SPLITTER_WIDTH = 12
local ROW_TEXT_INSET = 70

---Splits the window width between both lists, leftWidth is the preferred width of the left one
---@return number leftWidth
---@return number rightWidth
local function GetListsWidths(windowWidth, leftWidth)
  local available = windowWidth - LIST_MARGIN - LIST_RIGHT_MARGIN - LIST_GAP
  leftWidth = leftWidth or math.floor(available / 2)
  leftWidth = math.max(LIST_MIN_WIDTH, math.min(leftWidth, available - LIST_MIN_WIDTH))
  return leftWidth, available - leftWidth
end

---Sets the width of a list row and its text, leaving room for the select button
local function ApplyRowWidth(row, listWidth)
  row:SetWidth(listWidth)
  row.textButton:SetWidth(listWidth - ROW_TEXT_INSET)
  row.lineText:SetWidth(listWidth - ROW_TEXT_INSET)
end

---Re-anchors both lists, tabs and splitter to the current window size
local function LayoutEnchantLists()
  local frame = EnchanterPlusBaseFrame
  if not frame or not frame.splitter then return end
  local leftWidth, rightWidth = GetListsWidths(frame:GetWidth(), frame.listLeftWidth)
  frame.listLeftWidth = leftWidth

  local left, right = frame.tabScrollFrame1, frame.tabScrollFrame2
  left:ClearAllPoints()
  left:SetPoint("TOPLEFT", frame, "TOPLEFT", LIST_MARGIN, LIST_TOP)
  left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", LIST_MARGIN, LIST_BOTTOM)
  left:SetWidth(leftWidth)
  right:ClearAllPoints()
  right:SetPoint("TOPLEFT", left, "TOPRIGHT", LIST_GAP, 0)
  right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -LIST_RIGHT_MARGIN, LIST_BOTTOM)

  frame.splitter:ClearAllPoints()
  frame.splitter:SetPoint("TOP", left, "TOPRIGHT", SPLITTER_CENTER, 0)
  frame.splitter:SetPoint("BOTTOM", left, "BOTTOMRIGHT", SPLITTER_CENTER, 0)

  -- tabs end just before the splitter and start just after it
  local splitterLeft = LIST_MARGIN + leftWidth + SPLITTER_CENTER - SPLITTER_WIDTH / 2
  frame.tab1Button:SetWidth(splitterLeft - 2 - 8)
  frame.tab2Button:SetWidth(frame:GetWidth() - 8 - (splitterLeft + SPLITTER_WIDTH + 2))

  -- center the "Have Materials" checkbox and label in its tab
  local check, label = frame.haveMaterialsCheck, frame.haveMaterialsLabel
  if check and label then
    local groupWidth = 24 + 2 + label:GetStringWidth()
    check:ClearAllPoints()
    check:SetPoint("LEFT", frame.tab1Button, "CENTER", -groupWidth / 2, 3)
  end

  frame.tabScrollContentFrame1:SetWidth(leftWidth)
  frame.tabScrollContentFrame2:SetWidth(rightWidth)
  for _, row in pairs(enchantContainerLines) do ApplyRowWidth(row, leftWidth) end
  for _, row in pairs(itemContainerLines) do ApplyRowWidth(row, rightWidth) end
  RefreshTabScrollBars()
end

---Saves the window size and its center as an offset from the screen center
local function SaveWindowGeometry()
  local frame = EnchanterPlusBaseFrame
  local xLeft, yTop = frame:GetLeft(), frame:GetTop()
  local xSize, ySize = frame:GetSize()
  local screenWidth = GetScreenWidth()
  local screenHeight = GetScreenHeight()
  local xPositionFromCenter = -((screenWidth / 2) - xLeft) + (xSize / 2)
  local yPositionFromCenter = -((screenHeight / 2) - yTop) - (ySize / 2)
  local general = DisenchanterPlus.db.char.general
  general.enchantFrameOffset.xOffset = tonumber(string.format("%.1f", xPositionFromCenter))
  general.enchantFrameOffset.yOffset = tonumber(string.format("%.1f", yPositionFromCenter))
  general.enchantFrameSize.width = math.floor(xSize + 0.5)
  general.enchantFrameSize.height = math.floor(ySize + 0.5)

  -- Resizing anchors the frame to its top-left corner, so restore the center anchor used on load
  frame:ClearAllPoints()
  frame:SetPoint("CENTER", UIParent, "CENTER", general.enchantFrameOffset.xOffset, general.enchantFrameOffset.yOffset)
end

---Makes the window bottom-right corner follow the cursor while keeping its top-left corner fixed
local function ResizeWindowToCursor()
  local frame = EnchanterPlusBaseFrame
  local scale = frame:GetEffectiveScale()
  local cursorX, cursorY = GetCursorPosition()
  cursorX, cursorY = cursorX / scale, cursorY / scale
  local left, top = frame:GetLeft(), frame:GetTop()
  local width = math.max(WINDOW_MIN_WIDTH, math.min(cursorX - left, UIParent:GetWidth()))
  local height = math.max(WINDOW_MIN_HEIGHT, math.min(top - cursorY, UIParent:GetHeight()))
  frame:ClearAllPoints()
  frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
  frame:SetSize(width, height)
end

function DP_EnchantWindow:CreateEnchantWindow()
  local xOffset = DisenchanterPlus.db.char.general.enchantFrameOffset.xOffset
  local yOffset = DisenchanterPlus.db.char.general.enchantFrameOffset.yOffset
  local frameSize = DisenchanterPlus.db.char.general.enchantFrameSize

  -- base frame ******************************************************************************************
  EnchanterPlusBaseFrame = CreateFrame("Frame", "EnchantWindow_BaseFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate")
  EnchanterPlusBaseFrame:SetPoint("CENTER", UIParent, "CENTER", xOffset, yOffset)
  EnchanterPlusBaseFrame:SetFrameStrata("HIGH")
  EnchanterPlusBaseFrame:SetFrameLevel(1)
  EnchanterPlusBaseFrame:SetSize(math.max(WINDOW_MIN_WIDTH, frameSize.width), math.max(WINDOW_MIN_HEIGHT, frameSize.height))
  EnchanterPlusBaseFrame.listLeftWidth = DisenchanterPlus.db.char.general.enchantListLeftWidth
  EnchanterPlusBaseFrame:SetMovable(true)
  EnchanterPlusBaseFrame:EnableMouse(true)
  EnchanterPlusBaseFrame:SetScript("OnMouseDown", DP_EnchantWindow.OnDragStart)
  EnchanterPlusBaseFrame:SetScript("OnMouseUp", DP_EnchantWindow.OnDragStop)

  DP_CustomUIStyle:ApplyBox(EnchanterPlusBaseFrame, "window")
  EnchanterPlusBaseFrame:SetScript("OnHide", function()
    -- La ventana tambien se puede ocultar con Escape (UISpecialFrames), no solo con CloseWindow.
    -- Si no se sincroniza el proceso, IsCraftingWindowOpen queda en true y la ventana no
    -- vuelve a abrirse hasta cerrar y reabrir la profesion.
    if windowOpened and not hiddenByCombat then
      windowOpened = false
      enchantSelected = nil
      lastEnchantCurrent = nil
      itemSelected = nil
      lastItemCurrent = nil
      DP_EnchantProcess:SetCraftingWindowOpen(false)
      DP_EnchantWindow:DisableEnchantButton()
    end

    -- Remover de UISpecialFrames cuando se oculta
    for i, frameName in ipairs(UISpecialFrames) do
      if frameName == "EnchantWindow_BaseFrame" then
        table.remove(UISpecialFrames, i)
        break
      end
    end
  end)

  local header = DP_CustomUIStyle:CreateHeader(
    EnchanterPlusBaseFrame,
    DisenchanterPlus:DP_i18n("Item enchanter"),
    "Interface\\AddOns\\DisenchanterPlus\\Images\\Menus\\enchanting_v2.tga",
    function()
      DP_EnchantWindow:CloseWindow()
    end,
    {
      closeIcon = "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\close_a",
      closeIconHover = "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\close",
      closeIconSize = 16,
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
  EnchanterPlusBaseFrame.header = header
  EnchanterPlusBaseFrame.titleText = header.Title
  EnchanterPlusBaseFrame.closeButton = header.CloseButton

  local footText = EnchanterPlusBaseFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  footText:SetTextColor(0.6, 0.6, 0.6)
  footText:SetPoint("BOTTOMLEFT", EnchanterPlusBaseFrame, 20, 20)
  footText:SetText("")
  EnchanterPlusBaseFrame.footText = footText

  -- help button ******************************************************************************************
  local helpButton = DP_CustomUIStyle:CreateButton(
    EnchanterPlusBaseFrame, HEADER_BUTTON_SIZE, HEADER_BUTTON_SIZE, "", "ghost",
    IMAGES_PATH .. "Interface\\help_a", "EnchantWindow_HelpButton", HEADER_ICON_SIZE
  )
  helpButton:SetPoint("TOPRIGHT", EnchanterPlusBaseFrame, -42, HEADER_BUTTON_Y)
  helpButton:SetFrameLevel(2)
  helpButton:SetIconColor(0.4, 0.7, 1)
  helpButton:HookScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Opens the welcome screen."), 1, 0.82, 0, 1, true)
    current:SetIcon(IMAGES_PATH .. "Interface\\help")
  end)
  helpButton:HookScript("OnLeave", function(current)
    GameTooltip:Hide()
    current:SetIcon(IMAGES_PATH .. "Interface\\help_a")
  end)
  helpButton:SetScript("OnClick", function()
    DP_CustomSounds:PlayCustomSound("ChatScrollButton")
    DP_WelcomeWindow:ShowWindow("enchant", true)
  end)

  -- settings button ******************************************************************************************
  local settingsButton = DP_CustomUIStyle:CreateButton(
    EnchanterPlusBaseFrame, HEADER_BUTTON_SIZE, HEADER_BUTTON_SIZE, "", "ghost",
    IMAGES_PATH .. "Interface\\settings_a", "EnchantWindow_SettingsButton", HEADER_ICON_SIZE
  )
  settingsButton:SetPoint("TOPRIGHT", EnchanterPlusBaseFrame, -76, HEADER_BUTTON_Y)
  settingsButton:SetFrameLevel(2)
  settingsButton:HookScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Opens settings window."), 1, 0.82, 0, 1, true)
    current:SetIcon(IMAGES_PATH .. "Interface\\settings")
  end)
  settingsButton:HookScript("OnLeave", function(current)
    GameTooltip:Hide()
    current:SetIcon(IMAGES_PATH .. "Interface\\settings_a")
  end)
  settingsButton:SetScript("OnClick", function()
    DP_CustomSounds:PlayCustomSound("WindowClose")
    DP_SlashCommands:OpenSettingsWindow()
    DP_EnchantWindow:CloseWindow()
  end)
  EnchanterPlusBaseFrame.settingsButton = settingsButton
  settingsButton:Hide()

  -- yes button ******************************************************************************************
  local yesBackdrop = CreateFrame("Frame", "EnchantWindow_YesBackdrop", EnchanterPlusBaseFrame, BackdropTemplateMixin and "BackdropTemplate")
  yesBackdrop:SetSize(100, 26)
  yesBackdrop:SetPoint("BOTTOMRIGHT", EnchanterPlusBaseFrame, -20, 20)
  yesBackdrop:SetFrameLevel(2)
  DP_CustomUIStyle:ApplyBox(yesBackdrop, "primary")
  yesBackdrop:Hide()

  -- Secure frame stays untouched; a plain frame behind it draws the dark-gold skin.
  local yesButton = CreateFrame("Button", "EnchantWindow_YesButton", EnchanterPlusBaseFrame, "SecureActionButtonTemplate")
  yesButton:SetEnabled(false)
  yesButton:SetSize(100, 26)
  yesButton:SetPoint("BOTTOMRIGHT", EnchanterPlusBaseFrame, -20, 20)
  yesButton:SetFrameLevel(3)

  -- Registrar los dos eventos es lo mismo que hace el boton de desencantamiento (probado).
  -- El cliente decide cual de los dos ejecuta la accion segun el CVar
  -- "ActionButtonUseKeyDown", asi que registrar solo uno puede dejar el boton sin efecto.
  yesButton:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
  -- Accion segura "spell" + target-bag/target-slot: el cliente castea el encantamiento
  -- y despues usa el item seleccionado, igual que el boton de desencantamiento.
  yesButton:SetAttribute("type", "spell")
  yesButton:SetAttribute("spell", "")
  -- Manejador original del template (SecureActionButton_OnClick). En los clientes modernos
  -- el boton usa un OnClick propio y hay que poder volver a este al cambiar la seleccion.
  yesButton.secureOnClick = yesButton:GetScript("OnClick") or SecureActionButton_OnClick

  DP_EnchantWindow:UpdateKeybindings()

  local yesText = yesButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  local yesIcon = yesButton:CreateTexture(nil, "OVERLAY")
  yesIcon:SetSize(ACTION_ICON_SIZE, ACTION_ICON_SIZE)
  yesIcon:SetTexture("Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept_a")
  yesIcon:SetVertexColor(0.35, 0.90, 0.35, 1)
  yesText:SetText(DisenchanterPlus:DP_i18n("Enchant"))
  local function layoutYesButton()
    DP_CustomUIStyle:ApplyFont(yesText, 0)
    local width = math.max(100, math.ceil(ACTION_ICON_SIZE + 4 + (yesText:GetStringWidth() or 0) + 24))
    yesBackdrop:SetWidth(width)
    yesButton:SetWidth(width)
    DP_CustomUIStyle:LayoutIconLabel(yesButton, yesText, yesIcon, ACTION_ICON_SIZE, true, 0)
  end
  layoutYesButton()
  DP_CustomUIStyle:RegisterFontTarget(yesText, layoutYesButton)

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
    if DisenchanterPlus.db.char.general.confirmEnchant ~= nil then
      keybind = " |cffeeeeff" .. DisenchanterPlus.db.char.general.confirmEnchant .. "|r"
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
  yesButton:SetScript("PreClick", function(current)
    DisenchanterPlus:Debug("Boton Enchant pulsado (enchanting=" .. tostring(enchanting) .. ")")
    if not enchanting then
      -- No deshabilitar el boton aqui: el cliente puede ejecutar la accion segura en el
      -- evento de soltar el boton, y un boton deshabilitado no recibe ese evento (el clic
      -- se quedaba "sin hacer nada"). Se deshabilita un momento despues del clic.
      EnchanterPlusBaseFrame.footText:SetText("|cffff00ff" .. DisenchanterPlus:DP_i18n("Enchanting...") .. "|r")
      C_Timer.After(0.2, function()
        DP_EnchantWindow:DisableEnchantButton()
      end)
      C_Timer.After(5.5, function()
        enchanting = false
        DP_EnchantWindow:PopulateItemList()
        DP_EnchantWindow:PopulateEnchantList()
        DP_EnchantWindow:CheckReadyToEnchant()
      end)
      enchanting = true
    end
  end)
  EnchanterPlusBaseFrame.yesButton = yesButton

  -- craft buttons ******************************************************************************************
  DP_EnchantWindow:DrawCraftButton("EnchantWindow_CraftTrivialButton", "trivial", DisenchanterPlus:DP_i18n("Trivial"), "4", -140, -10)
  DP_EnchantWindow:DrawCraftButton("EnchantWindow_CraftEasyButton", "easy", DisenchanterPlus:DP_i18n("Easy"), "3", -172, -10)
  DP_EnchantWindow:DrawCraftButton("EnchantWindow_CraftMediumButton", "medium", DisenchanterPlus:DP_i18n("Medium"), "2", -204, -10)
  DP_EnchantWindow:DrawCraftButton("EnchantWindow_CraftOptimalButton", "optimal", DisenchanterPlus:DP_i18n("Optimal"), "1", -236, -10)

  -- custom buttons
  local refreshButton = DP_CustomUIStyle:CreateButton(
    EnchanterPlusBaseFrame, HEADER_BUTTON_SIZE, HEADER_BUTTON_SIZE, "", "ghost",
    IMAGES_PATH .. "Interface\\refresh_a", "EnchantWindow_RefreshButton", HEADER_ICON_SIZE
  )
  refreshButton:SetPoint("TOPRIGHT", EnchanterPlusBaseFrame, -108, HEADER_BUTTON_Y)
  refreshButton:SetFrameLevel(2)
  refreshButton:HookScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Refresh enchants"), nil, nil, nil, nil, true)
    current:SetIcon(IMAGES_PATH .. "Interface\\refresh")
  end)
  refreshButton:HookScript("OnLeave", function(current)
    GameTooltip:Hide()
    current:SetIcon(IMAGES_PATH .. "Interface\\refresh_a")
  end)
  refreshButton:SetScript("OnClick", function()
    DP_CustomSounds:PlayCustomSound("ChatScrollButton")
    enchantSelected = nil
    lastEnchantCurrent = nil
    RefreshItemSource()
  end)
  -- tab1 ******************************************************************************************
  local tab1Button = DP_CustomFrames:CreateTab(EnchanterPlusBaseFrame, "EnchantWindow_Tab1", 1, "", true, 302, 24)
  tab1Button:SetPoint("TOPLEFT", EnchanterPlusBaseFrame, "TOPLEFT", 8, -50);

  EnchanterPlusBaseFrame.tab1Button = tab1Button
  tab1Button:Show()

  -- tab1 scroll frame
  local tabScrollFrame1 = CreateFrame("ScrollFrame", "EnchantWindow_TabScrollFrame1", EnchanterPlusBaseFrame, "UIPanelScrollFrameTemplate")
  tabScrollFrame1:SetPoint("TOPLEFT", EnchanterPlusBaseFrame, "TOPLEFT", 10, -82)
  tabScrollFrame1:SetSize(275, 200)

  local tabScrollContentFrame1 = CreateFrame("Frame", "EnchantWindow_EnchantList", EnchanterPlusBaseFrame)
  tabScrollContentFrame1:SetPoint("TOPLEFT", tabScrollFrame1, "TOPLEFT", 0, 0)
  tabScrollContentFrame1:SetSize(275, 200)
  tabScrollFrame1:SetScrollChild(tabScrollContentFrame1)
  EnchanterPlusBaseFrame.tabScrollContentFrame1 = tabScrollContentFrame1
  tabScrollFrame1:Show()
  EnchanterPlusBaseFrame.tabScrollBar1 = DP_CustomUIStyle:StyleScrollBar(tabScrollFrame1)
  EnchanterPlusBaseFrame.tabScrollFrame1 = tabScrollFrame1

  local haveMaterialsCheck
  local function syncHaveMaterialsCheck()
    if haveMaterialsCheck then
      haveMaterialsCheck:SetChecked(DP_TradeSkillCheck:GetRecipeFilter("filterWithoutMaterials") and true or false)
    end
  end
  local function refreshRecipes(resetScroll)
    DP_EnchantWindow:DisableEnchantButton()
    DP_EnchantWindow:PopulateEnchantList()
    DP_EnchantWindow:PopulateItemList()
    DP_EnchantWindow:CheckReadyToEnchant()
    syncHaveMaterialsCheck()
    if resetScroll then tabScrollFrame1:SetVerticalScroll(0) end
  end
  local function toggleHaveMaterials()
    if InCombatLockdown() then
      syncHaveMaterialsCheck()
      return
    end
    DP_TradeSkillCheck:SetRecipeFilter("filterWithoutMaterials", not DP_TradeSkillCheck:GetRecipeFilter("filterWithoutMaterials"))
    refreshRecipes(true)
  end

  haveMaterialsCheck = CreateFrame("CheckButton", nil, tab1Button, "UICheckButtonTemplate")
  haveMaterialsCheck:SetSize(24, 24)
  local haveMaterialsLabel = haveMaterialsCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  haveMaterialsLabel:SetPoint("LEFT", haveMaterialsCheck, "RIGHT", 2, 0)
  haveMaterialsLabel:SetText(DisenchanterPlus:DP_i18n("Have Materials"))
  EnchanterPlusBaseFrame.haveMaterialsCheck = haveMaterialsCheck
  EnchanterPlusBaseFrame.haveMaterialsLabel = haveMaterialsLabel
  haveMaterialsCheck:SetScript("OnClick", toggleHaveMaterials)
  syncHaveMaterialsCheck()
  if DisenchanterPlus.IsForever then
    tab1Button:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
    tab1Button:RegisterEvent("PLAYER_REGEN_ENABLED")
    tab1Button:SetScript("OnEvent", function(button)
      if button:IsVisible() and not InCombatLockdown()
          and DP_EnchantProcess:IsEnchantingProfessionOpen() then
        refreshRecipes()
      end
    end)
  end

  -- tab2 ******************************************************************************************
  local tab2Button = DP_CustomFrames:CreateTab(EnchanterPlusBaseFrame, "EnchantWindow_Tab2", 1, "", true, 302, 24)
  tab2Button:SetPoint("TOPRIGHT", EnchanterPlusBaseFrame, "TOPRIGHT", -8, -50);

  EnchanterPlusBaseFrame.tab2Button = tab2Button
  tab2Button:Show()

  -- tab1 scroll frame
  local tabScrollFrame2 = CreateFrame("ScrollFrame", "EnchantWindow_TabScrollFrame2", EnchanterPlusBaseFrame, "UIPanelScrollFrameTemplate")
  tabScrollFrame2:SetPoint("TOPRIGHT", EnchanterPlusBaseFrame, "TOPRIGHT", -LIST_RIGHT_MARGIN, -82)
  tabScrollFrame2:SetSize(275, 200)

  local tabScrollContentFrame2 = CreateFrame("Frame", "EnchantWindow_ItemList", EnchanterPlusBaseFrame)
  tabScrollContentFrame2:SetPoint("TOPLEFT", tabScrollFrame2, "TOPLEFT", 0, 0)
  tabScrollContentFrame2:SetSize(275, 200)
  tabScrollFrame2:SetScrollChild(tabScrollContentFrame2)
  EnchanterPlusBaseFrame.tabScrollContentFrame2 = tabScrollContentFrame2
  tabScrollFrame2:Show()
  EnchanterPlusBaseFrame.tabScrollBar2 = DP_CustomUIStyle:StyleScrollBar(tabScrollFrame2)
  EnchanterPlusBaseFrame.tabScrollFrame2 = tabScrollFrame2

  -- splitter between both lists, drag it to give more room to one side ******************************
  local splitter = CreateFrame("Frame", "EnchantWindow_Splitter", EnchanterPlusBaseFrame)
  splitter:SetWidth(SPLITTER_WIDTH)
  splitter:SetFrameLevel(EnchanterPlusBaseFrame:GetFrameLevel() + 5)
  splitter:EnableMouse(true)
  splitter:SetScript("OnMouseDown", DP_EnchantWindow.OnSplitterStart)
  splitter:SetScript("OnMouseUp", DP_EnchantWindow.OnSplitterStop)
  local splitterHighlight = splitter:CreateTexture(nil, "ARTWORK")
  splitterHighlight:SetAllPoints()
  splitterHighlight:SetColorTexture(1, 1, 1, 1)
  -- faint by default so users can see it is draggable; brighter on hover
  splitterHighlight:SetAlpha(0.12)
  splitter:SetScript("OnEnter", function() splitterHighlight:SetAlpha(0.35) end)
  splitter:SetScript("OnLeave", function() splitterHighlight:SetAlpha(0.12) end)
  EnchanterPlusBaseFrame.splitter = splitter

  -- resize grip in the bottom right corner ***********************************************************
  local grip = CreateFrame("Button", "EnchantWindow_ResizeGrip", EnchanterPlusBaseFrame)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", EnchanterPlusBaseFrame, "BOTTOMRIGHT", -3, 3)
  grip:SetFrameLevel(EnchanterPlusBaseFrame:GetFrameLevel() + 10)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:SetScript("OnMouseDown", DP_EnchantWindow.OnResizeStart)
  grip:SetScript("OnMouseUp", DP_EnchantWindow.OnResizeStop)

  -- keep lists, tabs and rows in sync with the window size and splitter position
  EnchanterPlusBaseFrame:SetScript("OnSizeChanged", LayoutEnchantLists)
  LayoutEnchantLists()

  local sourceLabels = {
    bags = DisenchanterPlus:DP_i18n("Items in bags"),
    equipped = DisenchanterPlus:DP_i18n("Items on me"),
    both = DisenchanterPlus:DP_i18n("Both"),
  }
  local sourceOrder = { "bags", "equipped", "both" }
  local savedSource = DisenchanterPlus.db.char.general.enchantItemSource
  if savedSource == nil then
    -- migrate the old boolean setting
    savedSource = DisenchanterPlus.db.char.general.enchantShowEquippedItems == true and "equipped" or "bags"
  end
  itemSource = sourceLabels[savedSource] and savedSource or "bags"
  local function selectedSource()
    return itemSource
  end
  local function selectSource(value)
    if InCombatLockdown() then return end
    if itemSource == value then return end
    itemSource = value
    DisenchanterPlus.db.char.general.enchantItemSource = value
    RefreshItemSource()
    tabScrollFrame2:SetVerticalScroll(0)
  end

  if WowStyle1FilterDropdownMixin then
    local dropdown = CreateFrame("DropdownButton", nil, tab2Button, "WowStyle1FilterDropdownTemplate")
    dropdown:SetPoint("CENTER", tab2Button, "CENTER", 0, 1)
    dropdown:SetText(sourceLabels[selectedSource()])
    dropdown:SetupMenu(function(_, root)
      for _, value in ipairs(sourceOrder) do
        root:CreateRadio(sourceLabels[value], function(source)
          return selectedSource() == source
        end, function(source)
          selectSource(source)
          dropdown:SetText(sourceLabels[selectedSource()])
        end, value)
      end
    end)
  else
    local dropdown = LibStub("AceGUI-3.0"):Create("Dropdown")
    dropdown:SetList(sourceLabels, sourceOrder)
    dropdown:SetValue(selectedSource())
    dropdown:SetWidth(160)
    -- AceGUI doesn't expose its frame publicly, but it must be reparented onto the tab button
    ---@diagnostic disable-next-line: invisible
    local dropdownFrame = dropdown.frame
    dropdownFrame:SetParent(tab2Button)
    dropdownFrame:SetPoint("CENTER", tab2Button, "CENTER")
    dropdown:SetCallback("OnValueChanged", function(widget, _, value)
      selectSource(value)
      widget:SetValue(selectedSource())
    end)
    dropdownFrame:Show()
  end

  local itemsChanged = false
  local recipesChanged = false
  tab2Button:RegisterEvent("BAG_UPDATE_DELAYED")
  tab2Button:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
  tab2Button:RegisterEvent("PLAYER_REGEN_ENABLED")
  tab2Button:SetScript("OnEvent", function(button, event)
    if not button:IsVisible() then return end
    if (ShowsEquipped() and event == "PLAYER_EQUIPMENT_CHANGED")
        or (ShowsBags() and event == "BAG_UPDATE_DELAYED") then
      itemsChanged = true
    end
    if not DisenchanterPlus.IsForever and event == "BAG_UPDATE_DELAYED" then
      recipesChanged = true
    end
    if InCombatLockdown() or not (itemsChanged or recipesChanged) then return end

    local rebuildItems, rebuildRecipes = itemsChanged, recipesChanged
    itemsChanged, recipesChanged = false, false
    if rebuildItems and ShowsEquipped() then
      RefreshItemSource()
    else
      if rebuildRecipes then DP_EnchantWindow:PopulateEnchantList() end
      if rebuildItems then DP_EnchantWindow:PopulateItemList() end
      DP_EnchantWindow:CheckReadyToEnchant()
    end
  end)

  EnchanterPlusBaseFrame:Hide()

  DP_EnchantWindow:PopulateEnchantList()

  return EnchanterPlusBaseFrame
end

---Open auto enchant window
function DP_EnchantWindow:OpenWindow()
  if not EnchanterPlusBaseFrame then
    EnchanterPlusBaseFrame = DP_EnchantWindow:CreateEnchantWindow()
  end

  --DisenchanterPlus:Debug(tostring(windowOpened))
  -- Permitir abrir si no está visible (en lugar de solo verificar windowOpened)
  if not EnchanterPlusBaseFrame:IsVisible() then
    C_Timer.After(0.2, function()
      -- Si la profesion se cerro antes de que se mostrara la ventana, no mostrarla.
      if not DP_EnchantProcess:IsCraftingWindowOpen() then return end
      EnchanterPlusBaseFrame:Show()
      EnchanterPlusBaseFrame.settingsButton:Show()
      DP_EnchantWindow:PopulateItemList()
      -- Agregar a UISpecialFrames solo si no está ya
      local isInUISpecialFrames = false
      for _, frameName in ipairs(UISpecialFrames) do
        if frameName == "EnchantWindow_BaseFrame" then
          isInUISpecialFrames = true
          break
        end
      end
      if not isInUISpecialFrames then
        table.insert(UISpecialFrames, "EnchantWindow_BaseFrame")
      end
      windowOpened = true
      DP_WelcomeWindow:ShowIfNeeded("enchant")
    end)
  end
end

function DP_EnchantWindow:IsWindowOpened()
  return windowOpened
end

---Is an enchant being cast from this window (used to auto confirm replacement dialogs)
---@return boolean
function DP_EnchantWindow:IsEnchanting()
  return enchanting
end

---Close window
function DP_EnchantWindow:CloseWindow()
  if InCombatLockdown() or UnitAffectingCombat("player") or EnchanterPlusBaseFrame == nil then return end
  if EnchanterPlusBaseFrame == nil then return end

  if lastEnchantCurrent then
    lastEnchantCurrent.text:SetTextColor(1, 1, 1, 0.1)
      lastEnchantCurrent.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept:24:24|t")
    if EnchanterPlusBaseFrame.tabScrollContentFrame1.line and EnchanterPlusBaseFrame.tabScrollContentFrame1.line[lastEnchantCurrent.lineID] then
      EnchanterPlusBaseFrame.tabScrollContentFrame1.line[lastEnchantCurrent.lineID]:SetBackdropColor(unpack(ROW_IDLE_BG))
    end
    enchantSelected = nil
    lastEnchantCurrent = nil
    itemSelected = nil
    lastItemCurrent = nil
    DP_EnchantWindow:PopulateItemList()
  end
  DP_EnchantProcess:SetCraftingWindowOpen(false)
  DP_EnchantWindow:DisableEnchantButton()
  for i, frameName in ipairs(UISpecialFrames) do
    if frameName == "EnchantWindow_BaseFrame" then
      table.remove(UISpecialFrames, i)
      break
    end
  end
  EnchanterPlusBaseFrame:Hide()
  windowOpened = false
end

---Drag start
function DP_EnchantWindow.OnDragStart()
  if InCombatLockdown() or UnitAffectingCombat("player") then return end
  EnchanterPlusBaseFrame:StartMoving()
end

---Hide the window during combat, returns true if it was visible
---@return boolean
function DP_EnchantWindow:HideForCombat()
  if not EnchanterPlusBaseFrame or not EnchanterPlusBaseFrame:IsVisible() then return false end
  hiddenByCombat = true
  EnchanterPlusBaseFrame:Hide()
  return true
end

---Show the window again after combat, or close it if the profession was closed meanwhile
function DP_EnchantWindow:ShowAfterCombat()
  if not hiddenByCombat then return end
  hiddenByCombat = false
  if not DP_EnchantProcess:IsCraftingWindowOpen() then
    DP_EnchantWindow:CloseWindow()
    return
  end
  EnchanterPlusBaseFrame:Show()
  EnchanterPlusBaseFrame.settingsButton:Show()
  table.insert(UISpecialFrames, "EnchantWindow_BaseFrame")
end

---Drag stop
function DP_EnchantWindow.OnDragStop()
  if InCombatLockdown() or UnitAffectingCombat("player") then return end
  EnchanterPlusBaseFrame:StopMovingOrSizing()
  SaveWindowGeometry()
end

---Resize grip press: follow the cursor until the mouse is released
function DP_EnchantWindow.OnResizeStart()
  if InCombatLockdown() or UnitAffectingCombat("player") then return end
  EnchanterPlusBaseFrame:SetScript("OnUpdate", ResizeWindowToCursor)
end

---Resize grip release: stop following the cursor and persist the new size
function DP_EnchantWindow.OnResizeStop()
  EnchanterPlusBaseFrame:SetScript("OnUpdate", nil)
  SaveWindowGeometry()
end

---Splitter press: the left list width follows the cursor until the mouse is released
function DP_EnchantWindow.OnSplitterStart()
  if InCombatLockdown() or UnitAffectingCombat("player") then return end
  local frame = EnchanterPlusBaseFrame
  frame.splitter:SetScript("OnUpdate", function()
    local scale = frame:GetEffectiveScale()
    local cursorX = GetCursorPosition() / scale
    frame.listLeftWidth = cursorX - frame:GetLeft() - LIST_MARGIN - SPLITTER_CENTER
    LayoutEnchantLists()
  end)
end

---Splitter release: stop following the cursor and persist the list split
function DP_EnchantWindow.OnSplitterStop()
  EnchanterPlusBaseFrame.splitter:SetScript("OnUpdate", nil)
  DisenchanterPlus.db.char.general.enchantListLeftWidth = EnchanterPlusBaseFrame.listLeftWidth
end

function DP_EnchantWindow:DisableButtons()
  if not EnchanterPlusBaseFrame or not EnchanterPlusBaseFrame.yesButton then return end
  EnchanterPlusBaseFrame.yesButton:SetEnabled(false)
end

function DP_EnchantWindow:EnableButtons()
  if not EnchanterPlusBaseFrame or not EnchanterPlusBaseFrame.yesButton then return end
  DP_EnchantWindow:CheckReadyToEnchant()
end

---Run the "confirm enchant" keybind by clicking the secure action button
function DP_EnchantWindow:RunKeybindConfirmEnchant()
  if not EnchanterPlusBaseFrame or not EnchanterPlusBaseFrame.yesButton then return end
  if EnchanterPlusBaseFrame.yesButton:IsEnabled() then
    EnchanterPlusBaseFrame.yesButton:Click("LeftButton")
  end
end

local function ShowEnchantTooltip(recipe)
  GameTooltip:SetOwner(recipe, "ANCHOR_RIGHT")
  GameTooltip:SetWidth(140)

  local name = string.format("|c%s%s|r", DP_EnchantWindow:GetColorByCraftType(recipe.craftType), recipe.craftName)
  GameTooltip:AddLine(name, 1, 1, 1, true)
  GameTooltip:AddLine(recipe.craftDescription, 0.8, 0.8, 0.8, true)
  GameTooltip:AddLine("\n")
  GameTooltip:AddLine(DisenchanterPlus:DP_i18n("Reagents") .. ":", 1, 0.8, 0, true)

  local reagents = recipe.reagents or {}
  local settings = DisenchanterPlus.db.char.general
  local useAuctionator = settings.priceSource == "auctionator"
      or (settings.priceSource == nil and settings.auctionatorIntegration)
  local auctionAPI = Auctionator and Auctionator.API and Auctionator.API.v1
  local formatMoney = Auctionator and Auctionator.Utilities and Auctionator.Utilities.CreatePaddedMoneyString
  local showCosts = useAuctionator and auctionAPI and auctionAPI.GetAuctionPriceByItemID and formatMoney
  local totalCost = 0
  for _, reagent in ipairs(reagents) do
    local label = string.format(" + |T%d:0|t |cffe1e1e1%s|r |cff91c1f1x|r |cff6191f1%d|r",
      reagent.Texture or 134400, reagent.Name, reagent.Count)
    if showCosts then
      local unitPrice = reagent.ItemID and auctionAPI.GetAuctionPriceByItemID("DisenchanterPlus", reagent.ItemID)
      local cost = unitPrice and unitPrice * reagent.Count
      totalCost = totalCost and cost and (totalCost + cost)
      local priceText = cost and formatMoney(cost) or DisenchanterPlus:DP_i18n("No data")
      GameTooltip:AddDoubleLine(label, priceText)
    else
      GameTooltip:AddLine(label)
    end
  end
  if showCosts and #reagents > 0 then
    local totalText = totalCost and formatMoney(totalCost) or DisenchanterPlus:DP_i18n("No data")
    GameTooltip:AddDoubleLine(DisenchanterPlus:DP_i18n("Total cost"), totalText)
  end
  GameTooltip:Show()
end

---Populate enchant list
function DP_EnchantWindow:PopulateEnchantList()
  DP_TradeSkillCheck:ApplyPendingRecipeFilters()
  local existingLines = EnchanterPlusBaseFrame.tabScrollContentFrame1.line
  local selectedRecipe = enchantSelected and existingLines and existingLines[enchantSelected]
  local selectedRecipeID = selectedRecipe and selectedRecipe.index
  enchantSelected = nil
  lastEnchantCurrent = nil
  local itemNum = 1
  local offsetV = 34
  local tradeSkillLines, nativeFiltersApplied = DP_EnchantProcess:GetTradeSkillLines()
  local filterWithoutMaterials = not nativeFiltersApplied and DP_TradeSkillCheck:GetRecipeFilter("filterWithoutMaterials")
  EnchanterPlusBaseFrame.tabScrollContentFrame1.line = {}

  -- filter craft types
  local craftTypesIndex = {}
  craftTypesIndex["1"] = "optimal"
  craftTypesIndex["2"] = "medium"
  craftTypesIndex["3"] = "easy"
  craftTypesIndex["4"] = "trivial"

  local craftTypes = DisenchanterPlus.db.char.general.enchantCraftType or {}
  local craftTypesList = {}

  -- Same rule as CheckCraftTypeStatus: a missing key counts as enabled, so the list matches the button state
  for craftIndex, craftTypeName in pairs(craftTypesIndex) do
    if craftTypes[craftIndex] ~= false then
      table.insert(craftTypesList, craftTypeName)
    end
  end

  -- filter exclusions
  local enchantExclusions = DP_EnchantPatterns:GetEnchantExclusions()

  -- draw
  if numLinesInEnchantContainer > 0 then
    for i = 1, numLinesInEnchantContainer, 1 do
      enchantContainerLines[tostring(i)]:Hide()
      enchantContainerLines[tostring(i)].acceptEnchantButton.text:SetTextColor(1, 1, 1, 0.1)
      enchantContainerLines[tostring(i)].acceptEnchantButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept_a:24:24|t")
    end
  end

  --DisenchanterPlus:Dump(enchantExclusions)
  local totalEnchants = 0
  local enchantsByCraftType = 0
  local enchantsByMaterials = 0

  for _, lineInfo in ipairs(tradeSkillLines) do
    totalEnchants = totalEnchants + 1
    local filterByCraftType = DP_CustomFunctions:TableHasValue(craftTypesList, lineInfo.CraftType)
    local filtarByExclusion = DP_CustomFunctions:TableHasValue(enchantExclusions, string.lower(lineInfo.CraftName))
    --DisenchanterPlus:Debug(string.format("%s = %s", lineInfo.CraftName, tostring(filtarByExclusion)))
    local filterByNumAvailable = not filterWithoutMaterials or (lineInfo.NumAvailable or 0) > 0
    local isItemEnchant = DP_EnchantWindow:GetEquipLocationFromEnchant(lineInfo.CraftName) ~= nil

    if filterByCraftType then
      enchantsByCraftType = enchantsByCraftType + 1
      if filterByNumAvailable then
        enchantsByMaterials = enchantsByMaterials + 1
      end
    end

    if filterByCraftType and isItemEnchant and not filtarByExclusion and filterByNumAvailable then
      if enchantContainerLines[tostring(itemNum)] == nil then
        local enchantLineFrame = CreateFrame("Frame", "EnchantWindow_EnchantLine" .. itemNum, EnchanterPlusBaseFrame.tabScrollContentFrame1, BackdropTemplateMixin and "BackdropTemplate")
        enchantLineFrame.enchantCorrect = false
        enchantLineFrame.enchant = lineInfo.CraftName
        enchantLineFrame.index = lineInfo.Index

        enchantLineFrame:SetPoint("TOPLEFT", EnchanterPlusBaseFrame.tabScrollContentFrame1, "TOPLEFT", 0, -(offsetV * (itemNum - 1)))
        enchantLineFrame:SetHeight(32)
        DP_CustomUIStyle:ApplyBox(enchantLineFrame, "flat")
        enchantLineFrame:SetBackdropColor(unpack(ROW_IDLE_BG))
        enchantLineFrame:EnableMouse(true)

        -- select button
        local acceptEnchantButton = CreateFrame("Button", "EnchantWindow_SelectButton" .. itemNum, enchantLineFrame, BackdropTemplateMixin and "BackdropTemplate")
        acceptEnchantButton.lineID = itemNum
        acceptEnchantButton.numAvailable = lineInfo.NumAvailable or 0
        acceptEnchantButton.craftType = lineInfo.CraftType
        acceptEnchantButton.canSkillUp = lineInfo.CanSkillUp
        acceptEnchantButton.craftName = lineInfo.CraftName
        acceptEnchantButton.craftDescription = lineInfo.CraftDescription
        acceptEnchantButton.reagents = lineInfo.Reagents

        acceptEnchantButton:SetSize(32, 32)
        acceptEnchantButton:SetPoint("RIGHT", enchantLineFrame, -10, 0)
        local function onEnchantEnter()
          local current = acceptEnchantButton
          ShowEnchantTooltip(current)
          if enchantSelected ~= current.lineID then
            current.text:SetTextColor(1, 1, 1, 0.6)
            current.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept:24:24|t")
            if EnchanterPlusBaseFrame.tabScrollContentFrame1.line and EnchanterPlusBaseFrame.tabScrollContentFrame1.line[current.lineID] then
              EnchanterPlusBaseFrame.tabScrollContentFrame1.line[current.lineID]:SetBackdropColor(unpack(ROW_HOVER_BG))
            end
          end
        end
        local function onEnchantLeave()
          local current = acceptEnchantButton
          GameTooltip:Hide()
          if enchantSelected ~= current.lineID then
            current.text:SetTextColor(1, 1, 1, 0.1)
            current.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept_a:24:24|t")
            if EnchanterPlusBaseFrame.tabScrollContentFrame1.line and EnchanterPlusBaseFrame.tabScrollContentFrame1.line[current.lineID] then
              EnchanterPlusBaseFrame.tabScrollContentFrame1.line[current.lineID]:SetBackdropColor(unpack(ROW_IDLE_BG))
            end
          end
        end
        acceptEnchantButton:SetScript("OnEnter", onEnchantEnter)
        acceptEnchantButton:SetScript("OnLeave", onEnchantLeave)
        acceptEnchantButton:SetScript("OnClick", function(current)
          if ShowsEquipped() and InCombatLockdown() then return end
          if enchantSelected ~= current.lineID then
            if lastEnchantCurrent then
              lastEnchantCurrent.text:SetTextColor(1, 1, 1, 0.1)
                        lastEnchantCurrent.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept:24:24|t")
              if EnchanterPlusBaseFrame.tabScrollContentFrame1.line and EnchanterPlusBaseFrame.tabScrollContentFrame1.line[lastEnchantCurrent.lineID] then
                EnchanterPlusBaseFrame.tabScrollContentFrame1.line[lastEnchantCurrent.lineID]:SetBackdropColor(unpack(ROW_IDLE_BG))
              end
            end
            current.text:SetTextColor(1, 1, 1, 1)
            if EnchanterPlusBaseFrame.tabScrollContentFrame1.line and EnchanterPlusBaseFrame.tabScrollContentFrame1.line[current.lineID] then
              EnchanterPlusBaseFrame.tabScrollContentFrame1.line[current.lineID]:SetBackdropColor(unpack(ROW_SELECTED_BG))
            end
            enchantSelected = current.lineID
            lastEnchantCurrent = current
            -- Al cambiar de encantamiento el macro del boton "Enchant" todavia apunta al
            -- encantamiento/item anterior: hay que deshabilitarlo hasta elegir un item.
            DP_EnchantWindow:DisableEnchantButton()
            if current.numAvailable and current.numAvailable > 0 then
              current.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept_c:24:24|t")
            else
              current.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\close_c:24:24|t")
            end
          else
            current.text:SetTextColor(1, 1, 1, 0.1)
            current.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept:24:24|t")
            if EnchanterPlusBaseFrame.tabScrollContentFrame1.line and EnchanterPlusBaseFrame.tabScrollContentFrame1.line[current.lineID] then
              EnchanterPlusBaseFrame.tabScrollContentFrame1.line[current.lineID]:SetBackdropColor(unpack(ROW_IDLE_BG))
            end
            enchantSelected = nil
            lastEnchantCurrent = nil
            DP_EnchantWindow:DisableEnchantButton()
          end
          DP_EnchantWindow:PopulateItemList()
          DP_EnchantWindow:CheckReadyToEnchant()
        end)
        acceptEnchantButton:SetBackdrop({
          bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
          tile = true,
          edgeSize = 2,
          insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        acceptEnchantButton:SetBackdropColor(0, 0, 0, 0)
        enchantLineFrame.acceptEnchantButton = acceptEnchantButton

        local acceptEnchantText = acceptEnchantButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        local acceptEnchantString = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept_a:24:24|t"
        acceptEnchantText:SetPoint("CENTER", acceptEnchantButton, "CENTER")
        acceptEnchantText:SetTextColor(1, 1, 1, 0.1)
        acceptEnchantText:SetText(acceptEnchantString)
        acceptEnchantButton.text = acceptEnchantText

        -- clickeable text button (invisible overlay)
        local enchantTextButton = CreateFrame("Button", "EnchantWindow_TextButton" .. itemNum, enchantLineFrame)
        enchantTextButton.lineID = itemNum
        enchantTextButton:SetHeight(32)
        enchantTextButton:SetPoint("LEFT", enchantLineFrame, 10, 0)
        enchantTextButton:SetScript("OnEnter", onEnchantEnter)
        enchantTextButton:SetScript("OnLeave", onEnchantLeave)
        enchantTextButton:SetScript("OnClick", function(current)
          if EnchanterPlusBaseFrame.tabScrollContentFrame1.line and EnchanterPlusBaseFrame.tabScrollContentFrame1.line[current.lineID] then
            EnchanterPlusBaseFrame.tabScrollContentFrame1.line[current.lineID].acceptEnchantButton:Click()
          end
        end)
        enchantLineFrame.enchantTextButton = enchantTextButton
        enchantLineFrame.textButton = enchantTextButton

        -- enchant text
        local enchantLineText = enchantLineFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        ---@cast enchantLineText EnchantLineText
        enchantLineText.lineID = itemNum
        enchantLineText.numAvailable = lineInfo.NumAvailable or 0

        enchantLineText:SetHeight(32)
        enchantLineText:SetPoint("LEFT", enchantLineFrame, 10, 0)

        local fontPath, _, outline = GameFontNormal:GetFont()
        enchantLineText:SetFont(fontPath, 15, outline or "")

        enchantLineText:SetText(string.format("|c%s%s %s|r",
          DP_EnchantWindow:GetColorByCraftType(lineInfo.CraftType),
          (lineInfo.NumAvailable and lineInfo.NumAvailable > 0) and "[" .. lineInfo.NumAvailable .. "]" or "-",
          lineInfo.CraftName))
        enchantLineText:SetJustifyH("LEFT")
        enchantLineText:SetMaxLines(1)
        enchantLineFrame.enchantLineText = enchantLineText
        enchantLineFrame.lineText = enchantLineText
        EnchanterPlusBaseFrame.tabScrollContentFrame1.line[itemNum] = enchantLineFrame
        enchantContainerLines[tostring(itemNum)] = enchantLineFrame
      else
        local enchantLineFrame = enchantContainerLines[tostring(itemNum)]
        enchantLineFrame.enchantCorrect = false
        enchantLineFrame.enchant = lineInfo.CraftName
        enchantLineFrame.index = lineInfo.Index

        local acceptEnchantButton = enchantLineFrame.acceptEnchantButton
        acceptEnchantButton.lineID = itemNum
        acceptEnchantButton.numAvailable = lineInfo.NumAvailable or 0
        acceptEnchantButton.craftType = lineInfo.CraftType
        acceptEnchantButton.canSkillUp = lineInfo.CanSkillUp
        acceptEnchantButton.craftName = lineInfo.CraftName
        acceptEnchantButton.craftDescription = lineInfo.CraftDescription
        acceptEnchantButton.reagents = lineInfo.Reagents

        local enchantTextButton = enchantLineFrame.enchantTextButton
        enchantTextButton.lineID = itemNum

        enchantLineFrame:SetBackdropColor(unpack(ROW_IDLE_BG))

        local enchantLineText = enchantLineFrame.enchantLineText
        enchantLineText.lineID = itemNum
        enchantLineText.numAvailable = lineInfo.NumAvailable or 0

        enchantLineText:SetText(string.format("|c%s%s %s|r",
          DP_EnchantWindow:GetColorByCraftType(lineInfo.CraftType),
          (lineInfo.NumAvailable and lineInfo.NumAvailable > 0) and "[" .. lineInfo.NumAvailable .. "]" or "-",
          lineInfo.CraftName))

        EnchanterPlusBaseFrame.tabScrollContentFrame1.line[itemNum] = enchantLineFrame
        enchantContainerLines[tostring(itemNum)] = enchantLineFrame
        enchantLineFrame:Show()
      end
      if selectedRecipeID and selectedRecipeID == lineInfo.Index then
        local line = EnchanterPlusBaseFrame.tabScrollContentFrame1.line[itemNum]
        lastEnchantCurrent = line.acceptEnchantButton
        enchantSelected = itemNum
        local icon = lastEnchantCurrent.numAvailable > 0 and "accept_c" or "close_c"
        lastEnchantCurrent.text:SetTextColor(1, 1, 1, 1)
        lastEnchantCurrent.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\" .. icon .. ":24:24|t")
        line:SetBackdropColor(unpack(ROW_SELECTED_BG))
      end
      itemNum = itemNum + 1
    end
  end
  EnchanterPlusBaseFrame.tabScrollContentFrame1:Show()
  numLinesInEnchantContainer = DP_CustomFunctions:TableLength(EnchanterPlusBaseFrame.tabScrollContentFrame1.line)

  -- El scroll child debe crecer con las filas; si no, las listas largas no se pueden scrollear.
  local enchantListHeight = offsetV * math.max(numLinesInEnchantContainer - 1, 0) + 32 + 8
  EnchanterPlusBaseFrame.tabScrollContentFrame1:SetHeight(math.max(200, enchantListHeight))
  LayoutEnchantLists()

  if selectedRecipeID and not enchantSelected then
    DP_EnchantWindow:DisableEnchantButton()
    DP_EnchantWindow:PopulateItemList()
  end

  if enchanting then
    EnchanterPlusBaseFrame.footText:SetText("|cffff00ff" .. DisenchanterPlus:DP_i18n("Enchanting...") .. "|r")
  elseif numLinesInEnchantContainer == 0 then
    -- Distinguish an empty profession list from a list emptied by the active filters.
    if totalEnchants == 0 and not nativeFiltersApplied then
      EnchanterPlusBaseFrame.footText:SetText("|cffff0a30" .. DisenchanterPlus:DP_i18n("You need to open the enchanting tradeskill book and click refresh.") .. "|r")
    elseif #craftTypesList == 0 then
      EnchanterPlusBaseFrame.footText:SetText("|cffff650a" .. DisenchanterPlus:DP_i18n("No enchantment difficulty is selected in the filters.") .. "|r")
    elseif totalEnchants > 0 and enchantsByCraftType == 0 then
      EnchanterPlusBaseFrame.footText:SetText("|cffff650a" .. DisenchanterPlus:DP_i18n("No enchantments match the selected difficulty filters.") .. "|r")
    elseif filterWithoutMaterials and enchantsByMaterials == 0 then
      EnchanterPlusBaseFrame.footText:SetText("|cffff650a" .. DisenchanterPlus:DP_i18n("No enchantments can be crafted with the materials you have.") .. "|r")
    else
      EnchanterPlusBaseFrame.footText:SetText("|cffff650a" .. DisenchanterPlus:DP_i18n("No enchantments match the selected filters.") .. "|r")
    end
  elseif lastEnchantCurrent and not itemSelected then
    EnchanterPlusBaseFrame.footText:SetText("|cffffc700" .. DisenchanterPlus:DP_i18n("Select an item from the right list.") .. "|r")
  else
    EnchanterPlusBaseFrame.footText:SetText("|cffffc700" .. DisenchanterPlus:DP_i18n("Select an enchantment from the left list.") .. "|r")
  end
end

---Get color by craft type
---@param craftType string
---@return string
function DP_EnchantWindow:GetColorByCraftType(craftType)
  if craftType == nil or craftType == "trivial" then
    return trivial
  elseif craftType == "easy" then
    return easy
  elseif craftType == "medium" then
    return medium
  elseif craftType == "optimal" then
    return optimal
  else
    return trivial
  end
end

---Get equip location from enchant
---@param enchant string
---@return table|nil
function DP_EnchantWindow:GetEquipLocationFromEnchant(enchant)
  local equipoLocations = DP_EnchantPatterns:GetEquipLocationsForEnchantTypes()
  --DisenchanterPlus:Dump(equipoLocations)
  for pattern, equipLocation in pairs(equipoLocations) do
    local search = string.find(string.lower(enchant), pattern)
    if search then
      --DisenchanterPlus:Dump(equipLocation)
      return equipLocation
    end
  end
  return nil
end

local function GetEquippedEnchantItems()
  local items = {}
  local qualities = DisenchanterPlus.db.char.general.enchantItemQuality or {}
  for slot = INVSLOT_FIRST_EQUIPPED or 1, INVSLOT_LAST_EQUIPPED or 19 do
    local link = GetInventoryItemLink("player", slot)
    if link then
      local name, _, quality, _, _, itemType, _, _, equipLocation = C_Item.GetItemInfo(link)
      if qualities[tostring(quality)]
          and (itemType == DisenchanterPlus:DP_i18n("Armor") or itemType == DisenchanterPlus:DP_i18n("Weapon")) then
        table.insert(items, {
          ItemID = GetInventoryItemID("player", slot),
          ItemName = name,
          ItemLink = link,
          ItemType = itemType,
          ItemEquipLoc = equipLocation,
          EquippedSlot = slot,
        })
      end
    end
  end
  return items
end

---Populate item list
function DP_EnchantWindow:PopulateItemList()
  local selectedItem = GetSelectedItem()
  local previousItem = selectedItem and selectedItem.itemData
  itemSelected = nil
  lastItemCurrent = nil
  local itemNum = 1
  local offsetV = 34
  local items = {}
  if ShowsEquipped() then
    for _, item in ipairs(GetEquippedEnchantItems()) do
      table.insert(items, item)
    end
  end
  if ShowsBags() then
    for _, item in ipairs(DP_BagsCheck:GetItemsInBags()) do
      table.insert(items, item)
    end
  end

  -- Hiding a line under the mouse fires its OnLeave, which reads the line table, so reset it after hiding
  if numLinesInItemContainer > 0 then
    for i = 1, numLinesInItemContainer, 1 do
      itemContainerLines[tostring(i)]:Hide()
    end
  end
  EnchanterPlusBaseFrame.tabScrollContentFrame2.line = {}
  -- Items are only listed once an enchant is selected
  if not lastEnchantCurrent then
    items = {}
  end
  local equipLocations = lastEnchantCurrent and DP_EnchantWindow:GetEquipLocationFromEnchant(lastEnchantCurrent.craftName)
  local nativeSlots = DP_TradeSkillCheck:GetEnchantSlotFilters()
  for i = #items, 1, -1 do
    local item = items[i]
    local matchesSlot = item.IsVellum or not nativeSlots
        or nativeSlots[FindNativeSlot(item.ItemEquipLoc, nativeSlots, item.ItemLink)]
        or nativeSlots[FindWeaponSlot(item, nativeSlots)]
    if not MatchesEnchant(item, equipLocations) or not matchesSlot then
      table.remove(items, i)
    end
  end

  if DP_CustomFunctions:TableIsEmpty(items) then
    EnchanterPlusBaseFrame.tabScrollContentFrame2:SetHeight(200)
    RefreshTabScrollBars()
    if previousItem then DP_EnchantWindow:PopulateEnchantList() end
    if lastEnchantCurrent then
      EnchanterPlusBaseFrame.footText:SetText("|cffff650a" .. DisenchanterPlus:DP_i18n("There are no items for this enchantment.") .. "|r")
    end
    return
  end

  for _, lineInfo in ipairs(items) do
    if itemContainerLines[tostring(itemNum)] == nil then
      local itemLineFrame = CreateFrame("Frame", "EnchantWindow_ItemLine" .. itemNum, EnchanterPlusBaseFrame.tabScrollContentFrame2, BackdropTemplateMixin and "BackdropTemplate")
      itemLineFrame.itemCorrect = false
      itemLineFrame.itemID = lineInfo.ItemID
      itemLineFrame.itemName = lineInfo.ItemName
      itemLineFrame.itemBag = lineInfo.BagIndex
      itemLineFrame.itemSlot = lineInfo.Slot
      itemLineFrame.equippedSlot = lineInfo.EquippedSlot

      itemLineFrame:SetPoint("TOPLEFT", EnchanterPlusBaseFrame.tabScrollContentFrame2, "TOPLEFT", 0, -(offsetV * (itemNum - 1)))
      itemLineFrame:SetHeight(32)
      DP_CustomUIStyle:ApplyBox(itemLineFrame, "flat")
      itemLineFrame:SetBackdropColor(unpack(ROW_IDLE_BG))
      itemLineFrame:EnableMouse(true)

      -- select button ***************************************************************************************************************************************
      local acceptItemButton = CreateFrame("Button", "EnchantWindow_SelectItemButton" .. itemNum, itemLineFrame, BackdropTemplateMixin and "BackdropTemplate")
      acceptItemButton.lineID = itemNum

      acceptItemButton:SetSize(32, 32)
      acceptItemButton:SetPoint("RIGHT", itemLineFrame, -10, 0)
      acceptItemButton:SetScript("OnEnter", function(current)
        GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
        GameTooltip:SetText(DisenchanterPlus:DP_i18n("Select"), 1, 0.82, 0, 1, true)
        if itemSelected ~= current.lineID then
          current.text:SetTextColor(1, 1, 1, 0.6)
          current.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept:24:24|t")
          EnchanterPlusBaseFrame.tabScrollContentFrame2.line[current.lineID]:SetBackdropColor(unpack(ROW_HOVER_BG))
        end
      end)
      acceptItemButton:SetScript("OnLeave", function(current)
        GameTooltip:Hide()
        if itemSelected ~= current.lineID then
          current.text:SetTextColor(1, 1, 1, 0.1)
          current.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept_a:24:24|t")
          EnchanterPlusBaseFrame.tabScrollContentFrame2.line[current.lineID]:SetBackdropColor(unpack(ROW_IDLE_BG))
        end
      end)
      acceptItemButton:SetScript("OnClick", function(current)
        if ShowsEquipped() and InCombatLockdown() then return end
        if itemSelected ~= current.lineID then
          if lastItemCurrent then
            lastItemCurrent.text:SetTextColor(1, 1, 1, 0.1)
            lastItemCurrent.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept:24:24|t")
            EnchanterPlusBaseFrame.tabScrollContentFrame2.line[lastItemCurrent.lineID]:SetBackdropColor(unpack(ROW_IDLE_BG))
          end
          current.text:SetTextColor(1, 1, 1, 1)
          current.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept_c:24:24|t")
          EnchanterPlusBaseFrame.tabScrollContentFrame2.line[current.lineID]:SetBackdropColor(unpack(ROW_SELECTED_BG))
          itemSelected = current.lineID
          lastItemCurrent = current
        else
          current.text:SetTextColor(1, 1, 1, 0.1)
          current.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept:24:24|t")
          EnchanterPlusBaseFrame.tabScrollContentFrame2.line[current.lineID]:SetBackdropColor(unpack(ROW_IDLE_BG))
          itemSelected = nil
          lastItemCurrent = nil
          DP_EnchantWindow:DisableEnchantButton()
        end
        DP_EnchantWindow:PopulateEnchantList()
        DP_EnchantWindow:CheckReadyToEnchant()
      end)
      acceptItemButton:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        tile = true,
        edgeSize = 2,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
      })
      acceptItemButton:SetBackdropColor(0, 0, 0, 0)
      itemLineFrame.acceptItemButton = acceptItemButton

      -- button text ***************************************************************************************************************************************
      local acceptItemText = acceptItemButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
      local acceptItemString = "|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept_a:24:24|t"
      acceptItemText:SetPoint("CENTER", acceptItemButton, "CENTER")
      acceptItemText:SetText(acceptItemString)
      acceptItemText:SetTextColor(1, 1, 1, 0.1)
      acceptItemButton.text = acceptItemText

      -- clickeable item text button (invisible overlay)
      local itemTextButton = CreateFrame("Button", "EnchantWindow_ItemTextButton" .. itemNum, itemLineFrame)
      itemTextButton.lineID = itemNum
      itemTextButton:SetHeight(32)
      itemTextButton:SetPoint("LEFT", itemLineFrame, 10, 0)
      itemTextButton:SetScript("OnClick", function(current)
        if EnchanterPlusBaseFrame.tabScrollContentFrame2.line and EnchanterPlusBaseFrame.tabScrollContentFrame2.line[current.lineID] then
          EnchanterPlusBaseFrame.tabScrollContentFrame2.line[current.lineID].acceptItemButton:Click()
        end
      end)
      itemLineFrame.itemTextButton = itemTextButton
      itemLineFrame.textButton = itemTextButton

      -- item text
      local itemLineText = itemLineFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
      ---@cast itemLineText EnchantLineText
      itemLineText.lineID = itemNum

      itemLineText:SetHeight(32)
      itemLineText:SetPoint("LEFT", itemLineFrame, 10, 0)

      local fontPath, _, outline = GameFontNormal:GetFont()
      itemLineText:SetFont(fontPath, 15, outline or "")

      itemLineText:SetText(string.format("%s", lineInfo.ItemLink))
      itemLineText:SetJustifyH("LEFT")
      itemLineText:SetMaxLines(1)
      itemLineText:SetScript("OnEnter", function(current)
        if itemSelected ~= current.lineID then
          local tabFrame = EnchanterPlusBaseFrame.tabScrollContentFrame2.line[current.lineID]
          tabFrame.acceptItemButton.text:SetTextColor(1, 1, 1, 0.6)
          tabFrame.acceptItemButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept:24:24|t")
          tabFrame:SetBackdropColor(unpack(ROW_HOVER_BG))
        end
      end)
      itemLineText:SetScript("OnLeave", function(current)
        if itemSelected ~= current.lineID then
          local tabFrame = EnchanterPlusBaseFrame.tabScrollContentFrame2.line[current.lineID]
          tabFrame.acceptItemButton.text:SetTextColor(1, 1, 1, 0.1)
          tabFrame.acceptItemButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept_a:24:24|t")
          tabFrame:SetBackdropColor(unpack(ROW_IDLE_BG))
        end
      end)
      itemLineFrame.itemLineText = itemLineText
      itemLineFrame.lineText = itemLineText
      EnchanterPlusBaseFrame.tabScrollContentFrame2.line[itemNum] = itemLineFrame
      itemContainerLines[tostring(itemNum)] = itemLineFrame
    else
      local itemLineFrame = itemContainerLines[tostring(itemNum)]
      itemLineFrame:SetBackdropColor(unpack(ROW_IDLE_BG))
      itemLineFrame.itemCorrect = false
      itemLineFrame.itemID = lineInfo.ItemID
      itemLineFrame.itemName = lineInfo.ItemName
      itemLineFrame.itemBag = lineInfo.BagIndex
      itemLineFrame.itemSlot = lineInfo.Slot
      itemLineFrame.equippedSlot = lineInfo.EquippedSlot

      local acceptItemButton = itemLineFrame.acceptItemButton
      acceptItemButton.text:SetTextColor(1, 1, 1, 0.1)
      acceptItemButton.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept_a:24:24|t")
      acceptItemButton.lineID = itemNum
      acceptItemButton.numAvailable = lineInfo.NumAvailable or 0

      local itemTextButton = itemLineFrame.itemTextButton
      itemTextButton.lineID = itemNum

      local itemLineText = itemLineFrame.itemLineText
      itemLineText.lineID = itemNum
      itemLineText:SetText(string.format("%s", lineInfo.ItemLink))

      EnchanterPlusBaseFrame.tabScrollContentFrame2.line[itemNum] = itemLineFrame
      itemContainerLines[tostring(itemNum)] = itemLineFrame

      itemLineFrame:Show()
    end
    local line = EnchanterPlusBaseFrame.tabScrollContentFrame2.line[itemNum]
    line.itemData = lineInfo
    if previousItem and previousItem.ItemLink == lineInfo.ItemLink
        and previousItem.BagIndex == lineInfo.BagIndex and previousItem.Slot == lineInfo.Slot
        and previousItem.EquippedSlot == lineInfo.EquippedSlot then
      itemSelected = itemNum
      lastItemCurrent = line.acceptItemButton
      lastItemCurrent.text:SetTextColor(1, 1, 1, 1)
      lastItemCurrent.text:SetText("|TInterface\\AddOns\\DisenchanterPlus\\Images\\Interface\\accept_c:24:24|t")
      line:SetBackdropColor(unpack(ROW_SELECTED_BG))
    end
    itemNum = itemNum + 1
  end

  EnchanterPlusBaseFrame.tabScrollContentFrame2:Show()
  numLinesInItemContainer = DP_CustomFunctions:TableLength(EnchanterPlusBaseFrame.tabScrollContentFrame2.line)

  -- El scroll child debe crecer con las filas; si no, las listas largas no se pueden scrollear.
  local itemListHeight = offsetV * math.max(numLinesInItemContainer - 1, 0) + 32 + 8
  EnchanterPlusBaseFrame.tabScrollContentFrame2:SetHeight(math.max(200, itemListHeight))
  LayoutEnchantLists()

  if previousItem and not itemSelected then DP_EnchantWindow:PopulateEnchantList() end
  if lastEnchantCurrent and not itemSelected then
    EnchanterPlusBaseFrame.footText:SetText("|cffffc700" .. DisenchanterPlus:DP_i18n("Select an item from the right list.") .. "|r")
  end
end

---Get enchant and item selected
---@return string|nil
---@return string|nil
function DP_EnchantWindow:CheckReadyToEnchant()
  if ShowsEquipped() and InCombatLockdown() then return end
  if enchanting then return end
  if lastEnchantCurrent and lastEnchantCurrent.numAvailable <= 0 then
    DP_EnchantWindow:DisableEnchantButton()
    EnchanterPlusBaseFrame.footText:SetText("|cffff0a30" .. DisenchanterPlus:DP_i18n("You don't have any materials for that enchantment.") .. "|r")
    return
  end
  if not lastEnchantCurrent or not lastItemCurrent then
    DP_EnchantWindow:DisableEnchantButton()
    return
  end

  if not (EnchanterPlusBaseFrame.tabScrollContentFrame1.line and EnchanterPlusBaseFrame.tabScrollContentFrame1.line[lastEnchantCurrent.lineID] and
        EnchanterPlusBaseFrame.tabScrollContentFrame2.line and EnchanterPlusBaseFrame.tabScrollContentFrame2.line[lastItemCurrent.lineID]) then
    DP_EnchantWindow:DisableEnchantButton()
    return
  end

  local enchantLine = EnchanterPlusBaseFrame.tabScrollContentFrame1.line[lastEnchantCurrent.lineID]
  local enchant = enchantLine.enchant
  local recipeID = enchantLine.index
  local itemInfo = EnchanterPlusBaseFrame.tabScrollContentFrame2.line[lastItemCurrent.lineID]
  if not MatchesEnchant(itemInfo.itemData, DP_EnchantWindow:GetEquipLocationFromEnchant(enchant)) then
    DP_EnchantWindow:DisableEnchantButton()
    return
  end
  local itemName = itemInfo.itemName

  local yesButton = EnchanterPlusBaseFrame.yesButton
  if not yesButton then return end

  -- Hay dos formas de aplicar el encantamiento y el boton tiene que usar la que soporta el
  -- cliente en el que esta corriendo el addon:
  --   * Clasico: el encantamiento es un hechizo del libro; se castea y despues se usa el item.
  --     Se hace con una accion segura (type="spell" + target-bag/target-slot, igual que el
  --     boton de desencantamiento).
  --   * Cliente moderno (UI de profesiones con C_TradeSkillUI): el encantamiento no es un
  --     hechizo casteable desde el addon; se aplica con C_TradeSkillUI.CraftEnchant, que es
  --     exactamente lo que hace el boton "Crear" de la ventana de profesion.
  -- La confirmacion de "reemplazar encantamiento" la resuelve DP_EnchantProcess aceptando
  -- el popup en el mismo frame en que el cliente lo muestra.
  if DP_EnchantWindow:ShouldUseCraftEnchant(recipeID) then
    -- Con un OnClick propio basta un evento: si se registran los dos, CraftEnchant se
    -- llamaria dos veces por clic.
    yesButton:RegisterForClicks("LeftButtonUp")
    yesButton:SetScript("OnClick", function()
      DP_EnchantWindow:CraftEnchantOnItem(recipeID, itemInfo.itemBag, itemInfo.itemSlot, itemInfo.equippedSlot)
    end)
    yesButton:SetAttribute("type", nil)
    yesButton:SetAttribute("spell", nil)
    yesButton:SetAttribute("macrotext", nil)
    yesButton:SetAttribute("target-bag", nil)
    yesButton:SetAttribute("target-slot", nil)
    yesButton:SetAttribute("target-item", nil)
    DisenchanterPlus:Debug(string.format("Enchant button: CraftEnchant(recipeID=%s, bag=%s, slot=%s)",
      tostring(recipeID), tostring(itemInfo.itemBag), tostring(itemInfo.itemSlot)))
  elseif itemInfo.equippedSlot then
    yesButton:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
    yesButton:SetScript("OnClick", yesButton.secureOnClick)
    yesButton:SetAttribute("type", "macro")
    yesButton:SetAttribute("macrotext", string.format("/cast [nocombat] %s\n/use [nocombat] %d\n", enchant, itemInfo.equippedSlot))
    yesButton:SetAttribute("spell", nil)
    yesButton:SetAttribute("target-bag", nil)
    yesButton:SetAttribute("target-slot", nil)
    yesButton:SetAttribute("target-item", nil)
  elseif itemInfo.itemBag ~= nil and itemInfo.itemSlot ~= nil then
    yesButton:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
    yesButton:SetScript("OnClick", yesButton.secureOnClick)
    yesButton:SetAttribute("type", "spell")
    yesButton:SetAttribute("spell", enchant)
    yesButton:SetAttribute("target-bag", itemInfo.itemBag)
    yesButton:SetAttribute("target-slot", itemInfo.itemSlot)
    yesButton:SetAttribute("target-item", nil)
    yesButton:SetAttribute("macrotext", nil)
    DisenchanterPlus:Debug(string.format("Enchant button: spell=%s, bag=%s, slot=%s", tostring(enchant), tostring(itemInfo.itemBag), tostring(itemInfo.itemSlot)))
  else
    -- Respaldo por si la lista no guardo la posicion en bolsa: se usa el nombre del item.
    -- (El nombre puede ser ambiguo, por eso el camino normal usa target-bag/target-slot.)
    yesButton:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
    yesButton:SetScript("OnClick", yesButton.secureOnClick)
    yesButton:SetAttribute("type", "macro")
    yesButton:SetAttribute("macrotext", string.format("/cast %s\n/use %s\n", enchant, itemName))
    yesButton:SetAttribute("target-bag", nil)
    yesButton:SetAttribute("target-slot", nil)
    yesButton:SetAttribute("target-item", nil)
    DisenchanterPlus:Debug(string.format("Enchant button: sin bolsa/slot, macro /cast %s + /use %s", tostring(enchant), tostring(itemName)))
  end

  local selectedItem = lastItemCurrent
  C_Timer.After(0.2, function()
    if enchanting or lastItemCurrent ~= selectedItem or not lastEnchantCurrent or lastEnchantCurrent.numAvailable <= 0 then return end
    DP_EnchantWindow:EnableEnchantButton()
    local footText = "|cff1cee1c" .. DisenchanterPlus:DP_i18n("You can start to enchant.") .. "|r"
    if lastEnchantCurrent.canSkillUp == false then
      -- Blizzard hides the skill-up icon here, so warn that this craft will not raise skill
      footText = footText .. " |cffff650a" .. DisenchanterPlus:DP_i18n("This enchantment won't increase your skill.") .. "|r"
    end
    EnchanterPlusBaseFrame.footText:SetText(footText)
  end)
end

---Does this client apply enchants through the profession API instead of casting a spell?
---En los clientes modernos (UI de profesiones) la receta no se castea: se aplica con
---C_TradeSkillUI.CraftEnchant, igual que el boton "Crear" de la ventana de profesion.
---@param recipeID number|nil
---@return boolean
function DP_EnchantWindow:ShouldUseCraftEnchant(recipeID)
  if not DisenchanterPlus.IsForever then return false end
  if type(C_TradeSkillUI) ~= "table" or type(C_TradeSkillUI.CraftEnchant) ~= "function" then return false end
  if type(recipeID) ~= "number" then return false end
  return true
end

---Apply an enchant through the profession API
---@param recipeID number|nil
---@param bag number|nil
---@param slot number|nil
---@param equippedSlot number|nil
function DP_EnchantWindow:CraftEnchantOnItem(recipeID, bag, slot, equippedSlot)
  if type(recipeID) ~= "number" or not ItemLocation then return end

  local itemLocation
  if equippedSlot then
    if InCombatLockdown() or not ItemLocation.CreateFromEquipmentSlot then return end
    itemLocation = ItemLocation:CreateFromEquipmentSlot(equippedSlot)
  elseif bag ~= nil and slot ~= nil and ItemLocation.CreateFromBagAndSlot then
    itemLocation = ItemLocation:CreateFromBagAndSlot(bag, slot)
  end
  if not itemLocation or not itemLocation:IsValid() then
    DisenchanterPlus:Debug("CraftEnchant: posicion de item invalida")
    return
  end

  local ok, err = pcall(C_TradeSkillUI.CraftEnchant, recipeID, 1, nil, itemLocation)
  DisenchanterPlus:Debug(string.format("CraftEnchant(%s, 1, nil, bag=%s slot=%s) -> ok=%s err=%s",
    tostring(recipeID), tostring(bag), tostring(slot), tostring(ok), tostring(err or "")))
  if not ok then
    DisenchanterPlus:Print("|cffff4040CraftEnchant: " .. tostring(err) .. "|r")
  end
end

---Enable enchant button
function DP_EnchantWindow:EnableEnchantButton()
  if not EnchanterPlusBaseFrame or not EnchanterPlusBaseFrame.yesButton then return end
  if not lastItemCurrent or not lastEnchantCurrent then return end
  EnchanterPlusBaseFrame.yesButton:SetEnabled(true)
end

---Disable enchant button
function DP_EnchantWindow:DisableEnchantButton()
  if not EnchanterPlusBaseFrame or not EnchanterPlusBaseFrame.yesButton then return end
  EnchanterPlusBaseFrame.yesButton:SetEnabled(false)
end

---Update key bindings
function DP_EnchantWindow:UpdateKeybindings()
  if DisenchanterPlus.db.char.general.confirmEnchant ~= nil then
    SetBindingClick(DisenchanterPlus.db.char.general.confirmEnchant, "EnchantWindow_YesButton", "LeftButton")
  end
end

---Draw craft button
---@param name string
---@param icon string
---@param tooltipText string
---@param craftIndex string
---@param x number
---@param y number
function DP_EnchantWindow:DrawCraftButton(name, icon, tooltipText, craftIndex, x, y)
  if not EnchanterPlusBaseFrame.craftButton then
    EnchanterPlusBaseFrame.craftButton = {}
  end

  local craftPath = IMAGES_PATH .. "CraftTypes\\" .. icon
  local craftButton = DP_CustomUIStyle:CreateButton(
    EnchanterPlusBaseFrame, HEADER_BUTTON_SIZE, HEADER_BUTTON_SIZE, "", "ghost",
    craftPath, name, 16
  )
  craftButton.craftIndex = craftIndex
  craftButton:SetPoint("TOPRIGHT", EnchanterPlusBaseFrame, x, y)
  craftButton:SetFrameLevel(2)

  local function refreshCraftVisual(hovered)
    local enabled = DP_EnchantWindow:CheckCraftTypeStatus(craftIndex)
    craftButton:SetIcon(enabled and craftPath .. "_fill" or craftPath)
    RefreshToggleVisual(craftButton, enabled, hovered)
  end
  craftButton.RefreshVisual = refreshCraftVisual

  craftButton:SetScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(tooltipText, 1, 0.82, 0, 1, true)
    refreshCraftVisual(true)
  end)
  craftButton:SetScript("OnLeave", function()
    GameTooltip:Hide()
    refreshCraftVisual(false)
  end)
  craftButton:SetScript("OnClick", function()
    DP_EnchantWindow:ClickCraftTypeButton(craftIndex, icon)
  end)

  refreshCraftVisual(false)
  EnchanterPlusBaseFrame.craftButton[craftIndex] = craftButton
  craftButton:Show()
end

---Chceck craft type
---@param craftIndex string
---@return boolean
function DP_EnchantWindow:CheckCraftTypeStatus(craftIndex)
  if DisenchanterPlus.db.char.general.enchantCraftType[craftIndex] == nil or DisenchanterPlus.db.char.general.enchantCraftType[craftIndex] == true then
    return true
  else
    return false
  end
end

---Click craft button
---@param craftIndex string
---@param icon string
function DP_EnchantWindow:ClickCraftTypeButton(craftIndex, icon)
  if DP_EnchantWindow:CheckCraftTypeStatus(craftIndex) then
    DisenchanterPlus.db.char.general.enchantCraftType[craftIndex] = false
  else
    DisenchanterPlus.db.char.general.enchantCraftType[craftIndex] = true
  end
  DP_CustomSounds:PlayCustomSound("ChatScrollButton")
  DP_EnchantWindow:RedrawCraftButton(craftIndex, icon)
end

---Redraw craft button
---@param craftIndex string
---@param icon string
function DP_EnchantWindow:RedrawCraftButton(craftIndex, icon)
  local craftButton = EnchanterPlusBaseFrame.craftButton[craftIndex]
  if craftButton then
    craftButton.RefreshVisual(craftButton:IsMouseOver())
    C_Timer.After(0.1, function()
      enchantSelected = nil
      lastEnchantCurrent = nil
      RefreshItemSource()
    end)
  end
end
