---@class DP_IgnoredWindow
local DP_IgnoredWindow = DP_ModuleLoader:CreateModule("DP_IgnoredWindow")

---@type DP_CustomFunctions
local DP_CustomFunctions = DP_ModuleLoader:ImportModule("DP_CustomFunctions")

---@type DP_CustomUIStyle
local DP_CustomUIStyle = DP_ModuleLoader:ImportModule("DP_CustomUIStyle")

---@type DP_CustomSounds
local DP_CustomSounds = DP_ModuleLoader:ImportModule("DP_CustomSounds")

---@type DP_DisenchantGroup
local DP_DisenchantGroup = DP_ModuleLoader:ImportModule("DP_DisenchantGroup")

---@type DP_DisenchantWindow
local DP_DisenchantWindow = DP_ModuleLoader:ImportModule("DP_DisenchantWindow")

local LibStub = LibStub
local AceGUI = LibStub("AceGUI-3.0")

local emptySlot = "Interface/AddOns/DisenchanterPlus/Images/Inventory/INVTYPE_SLOT"
local DELETE_ICON = "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\delete"
local TAB_TEXT_ACTIVE = { 1.00, 0.85, 0.25 }
local TAB_TEXT_INACTIVE = { 0.65, 0.72, 0.82 }
local ROW_HEIGHT = 32
local ROW_GAP = 2
local ROW_BG_ODD = { 0.08, 0.10, 0.13, 0.9 }
local ROW_BG_EVEN = { 0.10, 0.12, 0.16, 0.9 }
local ROW_BORDER = { 0.20, 0.24, 0.32, 1 }
local ROW_HOVER_BG = { 0.83, 0.68, 0.21, 0.22 }

local IgnoredWindowBaseFrame
local windowOpened = false
local hiddenByCombat = false
local linesInScrollContainer = {}
local numLinesInScrollContainer = 0
local ignoreListType = {
  Permanent = "permanent",
  Session = "session",
}
local activeListType = ignoreListType.Session

local function setTabActive(tab, active)
  tab.active = active
  tab.underline:SetShown(active)
  local color = active and TAB_TEXT_ACTIVE or TAB_TEXT_INACTIVE
  tab.text:SetTextColor(color[1], color[2], color[3])
end

local function createTabUnderline(tab)
  local underline = tab:CreateTexture(nil, "OVERLAY")
  underline:SetColorTexture(0.79, 0.64, 0.15, 1)
  underline:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 6, 0)
  underline:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -6, 0)
  underline:SetHeight(2)
  tab.underline = underline
  -- CreateButton resets the label colour on leave, so reapply the tab state.
  tab:HookScript("OnLeave", function(self)
    setTabActive(self, self.active)
  end)
end

local function styleRow(row, index)
  local bg = index % 2 == 0 and ROW_BG_EVEN or ROW_BG_ODD
  row.dpBg = bg
  row:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
  row:SetBackdropBorderColor(ROW_BORDER[1], ROW_BORDER[2], ROW_BORDER[3], ROW_BORDER[4])
end

local function setRowHover(row, hovered)
  local color = hovered and ROW_HOVER_BG or row.dpBg
  row:SetBackdropColor(color[1], color[2], color[3], color[4])
end

---Initilize
function DP_IgnoredWindow:CreateIgnoredWindow()
  local xOffset = DisenchanterPlus.db.char.general.disenchantFrameOffset.xOffset
  local yOffset = DisenchanterPlus.db.char.general.disenchantFrameOffset.yOffset

  -- base frame ******************************************************************************************
  IgnoredWindowBaseFrame = CreateFrame("Frame", "DisenchanterPlus_Ignored", UIParent, BackdropTemplateMixin and "BackdropTemplate")
  IgnoredWindowBaseFrame:SetPoint("CENTER", UIParent, "CENTER", xOffset, yOffset - 215)
  IgnoredWindowBaseFrame:SetFrameStrata("MEDIUM")
  IgnoredWindowBaseFrame:SetFrameLevel(0)
  IgnoredWindowBaseFrame:SetSize(458, 240)
  IgnoredWindowBaseFrame:SetMovable(true)
  IgnoredWindowBaseFrame:EnableMouse(true)
  --IgnoredWindowBaseFrame:SetScript("OnMouseDown", DP_IgnoredWindow.OnDragStart)
  --IgnoredWindowBaseFrame:SetScript("OnMouseUp", DP_IgnoredWindow.OnDragStop)
  IgnoredWindowBaseFrame:SetScript("OnEnter", function()
  end)
  IgnoredWindowBaseFrame:SetScript("OnLeave", function()
  end)

  DP_CustomUIStyle:ApplyBox(IgnoredWindowBaseFrame, "window")

  -- header ******************************************************************************************
  local header = DP_CustomUIStyle:CreateHeader(
    IgnoredWindowBaseFrame,
    DisenchanterPlus:DP_i18n("Items ignored"),
    nil,
    function()
      DP_IgnoredWindow:CloseWindow()
    end,
    {
      closeIcon = "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\close_a",
      closeIconHover = "Interface\\AddOns\\DisenchanterPlus\\Images\\Interface\\close",
      closeSound = function()
        DP_CustomSounds:PlayCustomSound("WindowClose")
      end,
    }
  )
  header.CloseButton:HookScript("OnEnter", function(current)
    GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
    GameTooltip:SetText(DisenchanterPlus:DP_i18n("Close window."), nil, nil, nil, nil, true)
  end)
  header.CloseButton:HookScript("OnLeave", function()
    GameTooltip:Hide()
  end)
  IgnoredWindowBaseFrame.header = header
  IgnoredWindowBaseFrame.titleText = header.Title
  IgnoredWindowBaseFrame.closeButton = header.CloseButton

  -- tab1 ******************************************************************************************
  local TAB_WIDTH = (424 - 40) / 2
  local tab1Button = DP_CustomUIStyle:CreateButton(IgnoredWindowBaseFrame, TAB_WIDTH, 28, DisenchanterPlus:DP_i18n("Session items"), "ghost")
  tab1Button:SetPoint("TOPLEFT", IgnoredWindowBaseFrame, "TOPLEFT", 20, -50)
  createTabUnderline(tab1Button)

  IgnoredWindowBaseFrame.tab1Button = tab1Button
  tab1Button:Show()

  -- tab1 frame
  local tabScrollFrame = CreateFrame("ScrollFrame", "IgnoreWindow_TabScrollFrame1", IgnoredWindowBaseFrame, "UIPanelScrollFrameTemplate")
  tabScrollFrame:SetPoint("TOPLEFT", IgnoredWindowBaseFrame, "TOPLEFT", 16, -84)
  tabScrollFrame:SetPoint("BOTTOMRIGHT", IgnoredWindowBaseFrame, "BOTTOMRIGHT", -34, 10)
  --
  local tabScrollContentFrame = CreateFrame("Frame", "IgnoreWindow_ItemListFrame", IgnoredWindowBaseFrame)
  tabScrollContentFrame:SetPoint("CENTER", 0, 0)
  tabScrollContentFrame:SetSize(360, 150)
  tabScrollFrame:SetScrollChild(tabScrollContentFrame)
  IgnoredWindowBaseFrame.tabScrollContentFrame = tabScrollContentFrame
  IgnoredWindowBaseFrame.tabScrollFrame = tabScrollFrame
  IgnoredWindowBaseFrame.tabScrollBar = DP_CustomUIStyle:StyleScrollBar(tabScrollFrame)
  tabScrollFrame:Show()

  -- tab2 ******************************************************************************************
  local tab2Button = DP_CustomUIStyle:CreateButton(IgnoredWindowBaseFrame, TAB_WIDTH, 28, DisenchanterPlus:DP_i18n("Permanent items"), "ghost")
  tab2Button:SetPoint("LEFT", tab1Button, "RIGHT", 0, 0)
  createTabUnderline(tab2Button)
  setTabActive(tab1Button, true)
  setTabActive(tab2Button, false)

  IgnoredWindowBaseFrame.tab2Button = tab2Button
  tab2Button:Show()

  -- tab click events
  tab1Button:SetScript("OnClick", function()
    setTabActive(tab1Button, true)
    setTabActive(tab2Button, false)
    activeListType = ignoreListType.Session
    IgnoredWindowBaseFrame.tabScrollContentFrame:Hide()
    DP_IgnoredWindow.PopulateIgnoreList(activeListType, IgnoredWindowBaseFrame.tabScrollContentFrame)
  end)
  tab2Button:SetScript("OnClick", function()
    setTabActive(tab1Button, false)
    setTabActive(tab2Button, true)
    activeListType = ignoreListType.Permanent
    IgnoredWindowBaseFrame.tabScrollContentFrame:Hide()
    DP_IgnoredWindow.PopulateIgnoreList(activeListType, IgnoredWindowBaseFrame.tabScrollContentFrame)
  end)

  DP_IgnoredWindow.PopulateIgnoreList(ignoreListType.Session, IgnoredWindowBaseFrame.tabScrollContentFrame)
  IgnoredWindowBaseFrame:Hide()
  return IgnoredWindowBaseFrame
end

---Open auto disenchant window
function DP_IgnoredWindow:OpenWindow()
  if not IgnoredWindowBaseFrame then
    IgnoredWindowBaseFrame = DP_IgnoredWindow:CreateIgnoredWindow()
  end

  if not windowOpened then
    C_Timer.After(0.2, function()
      IgnoredWindowBaseFrame:Show()
      windowOpened = true
      DP_IgnoredWindow.UpdatePosition()
      DP_IgnoredWindow.PopulateIgnoreList(activeListType, IgnoredWindowBaseFrame.tabScrollContentFrame)
      DP_IgnoredWindow:UpdateTabQuantities()
    end)
  end
end

function DP_IgnoredWindow:UpdateTabQuantities()
  if not DP_IgnoredWindow:IsWindowOpened() then return end
  -- tab 1
  local sessionQuantity = DP_CustomFunctions:TableLength(DP_DisenchantGroup:GetSessionIgnoreList())
  local sessionQuantityString = string.format("|cff666666%d|r", sessionQuantity)
  if sessionQuantity > 0 then
    sessionQuantityString = string.format("|cffffcc66%d|r", sessionQuantity)
  end
  local permanentQuantity = DP_CustomFunctions:TableLength(DP_DisenchantGroup:GetPermanentIgnoreList())
  local permanentQuantityString = string.format("|cff666666%d|r", permanentQuantity)
  if permanentQuantity > 0 then
    permanentQuantityString = string.format("|cffffcc66%d|r", permanentQuantity)
  end

  IgnoredWindowBaseFrame.tab1Button:SetText(DisenchanterPlus:DP_i18n("Session items") .. " " .. sessionQuantityString)
  IgnoredWindowBaseFrame.tab2Button:SetText(DisenchanterPlus:DP_i18n("Permanent items") .. " " .. permanentQuantityString)
end

function DP_IgnoredWindow:IsWindowOpened()
  return windowOpened
end

---close window
function DP_IgnoredWindow:CloseWindow()
  if IgnoredWindowBaseFrame == nil then return end
  IgnoredWindowBaseFrame:Hide()
  windowOpened = false
  DP_DisenchantWindow:CloseIgnoreWindow()
end

---Hide the window during combat, returns true if it was visible
---@return boolean
function DP_IgnoredWindow:HideForCombat()
  if not IgnoredWindowBaseFrame or not IgnoredWindowBaseFrame:IsVisible() then return false end
  hiddenByCombat = true
  IgnoredWindowBaseFrame:Hide()
  return true
end

---Show the window again after combat
function DP_IgnoredWindow:ShowAfterCombat()
  if not hiddenByCombat then return end
  hiddenByCombat = false
  if windowOpened then IgnoredWindowBaseFrame:Show() end
end

---Drag start
function DP_IgnoredWindow.OnDragStart()
  if IgnoredWindowBaseFrame == nil then return end
  IgnoredWindowBaseFrame:Hide()
end

---Drag stop
function DP_IgnoredWindow.OnDragStop()
  if IgnoredWindowBaseFrame == nil then return end
  if not DP_IgnoredWindow:IsWindowOpened() then return end
  DP_IgnoredWindow.UpdatePosition()
  IgnoredWindowBaseFrame:Show()
end

function DP_IgnoredWindow.UpdatePosition()
  local xOffset = DisenchanterPlus.db.char.general.disenchantFrameOffset.xOffset
  local yOffset = DisenchanterPlus.db.char.general.disenchantFrameOffset.yOffset
  IgnoredWindowBaseFrame:SetPoint("CENTER", UIParent, "CENTER", xOffset, yOffset - 215)
end

function DP_IgnoredWindow.PopulateIgnoreList(listType, tabFrame)
  DP_IgnoredWindow:UpdateTabQuantities()

  local itemNum = 1
  local offsetV = ROW_HEIGHT + ROW_GAP
  tabFrame.line = {}

  local ignoreList

  if listType == ignoreListType.Permanent then
    ignoreList = DP_DisenchantGroup:GetPermanentIgnoreList()
  else
    ignoreList = DP_DisenchantGroup:GetSessionIgnoreList()
  end

  if numLinesInScrollContainer > 0 then
    for i = 1, numLinesInScrollContainer, 1 do
      linesInScrollContainer[tostring(i)]:Hide()
    end
  end

  for itemID, itemLink in pairs(ignoreList) do
    if linesInScrollContainer[tostring(itemNum)] == nil then
      local itemLineFrame = CreateFrame("Frame", "IgnoreWindow_ItemFrame" .. itemNum, tabFrame, BackdropTemplateMixin and "BackdropTemplate")
      itemLineFrame:SetPoint("TOPLEFT", tabFrame, "TOPLEFT", 0, -(offsetV * (itemNum - 1)))
      itemLineFrame:SetSize((458 - 40) + 8, ROW_HEIGHT)
      DP_CustomUIStyle:ApplyBox(itemLineFrame, "flat")

      local deleteButton = CreateFrame("Button", "AutoDisenchant_DeleteButton" .. itemNum, itemLineFrame, BackdropTemplateMixin and "BackdropTemplate")
      deleteButton.lineID = itemNum
      deleteButton.itemID = itemID
      deleteButton.listType = listType

      deleteButton:SetSize(ROW_HEIGHT, ROW_HEIGHT)
      deleteButton:SetPoint("RIGHT", itemLineFrame, -28, 0)
      deleteButton:SetScript("OnEnter", function(current)
        GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
        GameTooltip:SetText(DisenchanterPlus:DP_i18n("Remove."), nil, nil, nil, nil, true)
        deleteButton.icon:SetVertexColor(1, 0.35, 0.38, 1)
        setRowHover(itemLineFrame, true)
      end)
      deleteButton:SetScript("OnLeave", function()
        GameTooltip:Hide()
        deleteButton.icon:SetVertexColor(0.6, 0.6, 0.6, 1)
        setRowHover(itemLineFrame, false)
      end)
      deleteButton:SetScript("OnClick", function(current)
        if current.listType == ignoreListType.Permanent then
          DP_DisenchantGroup:RemovePermanentIgnoreListItem(current.itemID)
        else
          DP_DisenchantGroup:RemoveSessionIgnoreListItem(current.itemID)
        end
        DP_IgnoredWindow.PopulateIgnoreList(current.listType, tabFrame)
      end)
      itemLineFrame.deleteButton = deleteButton

      local deleteIcon = deleteButton:CreateTexture(nil, "OVERLAY")
      deleteIcon:SetSize(20, 20)
      deleteIcon:SetPoint("CENTER", deleteButton, "CENTER")
      deleteIcon:SetTexture(DELETE_ICON)
      deleteIcon:SetVertexColor(0.6, 0.6, 0.6, 1)
      deleteButton.icon = deleteIcon

      local itemText = itemLineFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalMed1")
      itemText.lineID = itemNum
      itemText:SetSize((458 - 40) + 8 - ROW_HEIGHT, ROW_HEIGHT)
      itemText:SetPoint("LEFT", itemLineFrame, 10, 0)
      itemText:SetText(itemLink)
      itemText:SetJustifyH("LEFT")
      itemText:SetScript("OnEnter", function(current)
        GameTooltip:SetOwner(current, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(itemID)
        GameTooltip:Show()
        setRowHover(itemLineFrame, true)
      end)
      itemText:SetScript("OnLeave", function()
        GameTooltip:Hide()
        setRowHover(itemLineFrame, false)
      end)
      itemLineFrame.itemText = itemText
      DP_CustomUIStyle:ApplyFont(itemText, 0)
      DP_CustomUIStyle:RegisterFontTarget(itemText, function()
        DP_CustomUIStyle:ApplyFont(itemText, 0)
      end)
      tabFrame.line[itemNum] = itemLineFrame
      linesInScrollContainer[tostring(itemNum)] = itemLineFrame
    else
      local itemLineFrame = linesInScrollContainer[tostring(itemNum)]
      local deleteButton = itemLineFrame.deleteButton
      deleteButton.itemID = itemID
      deleteButton.listType = listType

      local itemText = itemLineFrame.itemText
      itemText:SetText(itemLink)

      tabFrame.line[itemNum] = itemLineFrame
      linesInScrollContainer[tostring(itemNum)] = itemLineFrame
      itemLineFrame:Show()
    end
    styleRow(tabFrame.line[itemNum], itemNum)
    itemNum = itemNum + 1
  end
  tabFrame:Show()

  -- El alto sigue a las filas y la scrollbar solo aparece si hay algo que desplazar
  local scrollFrame = IgnoredWindowBaseFrame.tabScrollFrame
  local visibleHeight = scrollFrame:GetHeight()
  local rowsHeight = itemNum > 1 and ((itemNum - 2) * offsetV + ROW_HEIGHT) or 0
  local hasOverflow = rowsHeight > visibleHeight
  tabFrame:SetHeight(math.max(rowsHeight, visibleHeight))
  IgnoredWindowBaseFrame.tabScrollBar.dpRefresh()
  if not hasOverflow then
    scrollFrame:SetVerticalScroll(0)
  end
  numLinesInScrollContainer = DP_CustomFunctions:TableLength(tabFrame.line)
  --DisenchanterPlus:Debug(tostring(DP_CustomFunctions:TableLength(tabFrame.line)))
end
