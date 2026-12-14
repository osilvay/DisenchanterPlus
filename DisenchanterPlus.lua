---@type DP_SettingsDefaults
local DP_SettingsDefaults = DP_ModuleLoader:ImportModule("DP_SettingsDefaults")

---@type DP_EventHandler
local DP_EventHandler = DP_ModuleLoader:ImportModule("DP_EventHandler");

---@type DP_CustomFunctions
local DP_CustomFunctions = DP_ModuleLoader:ImportModule("DP_CustomFunctions")

---@type DP_DisenchantWindow
local DP_DisenchantWindow = DP_ModuleLoader:ImportModule("DP_DisenchantWindow")

---@type DP_EnchantWindow
local DP_EnchantWindow = DP_ModuleLoader:ImportModule("DP_EnchantWindow")

---@type DP_CustomColors
local DP_CustomColors = DP_ModuleLoader:ImportModule("DP_CustomColors")

local L = LibStub("AceLocale-3.0"):GetLocale("DisenchanterPlus")

DisenchanterPlus.DEBUG_CRITICAL = "|cff00f2e6[CRITICAL]|r"
DisenchanterPlus.DEBUG_ELEVATED = "|cffebf441[ELEVATED]|r"
DisenchanterPlus.DEBUG_INFO = "|cff00bc32[INFO]|r"
DisenchanterPlus.DEBUG_DEVELOP = "|cff7c83ff[DEVELOP]|r"
DisenchanterPlus.DEBUG_SPAM = "|cffff8484[SPAM]|r"
local AddonColor = "FFED6BFF"
local AddonColorDark = "FF75277F"
local AddonWindowBackgroundColor = "FF212121"
local AddonVersion = "3.0.4.2"

BINDING_NAME_DISENCHANTER_PLUS_ACCEPT_DISENCHANT = L["Accept disenchant"]
BINDING_NAME_DISENCHANTER_PLUS_CANCEL_DISENCHANT = L["Cancel disenchant"]
BINDING_NAME_DISENCHANTER_PLUS_IGNORE_DISENCHANT = L["Ignore item"]

function DisenchanterPlus:OnInitialize()
  DisenchanterPlus.db = LibStub("AceDB-3.0"):New("DisenchanterPlusDB", DP_SettingsDefaults:Load(), true)
  DisenchanterPlus.key = UnitName("player") .. " - " .. GetRealmName()
  DisenchanterPlus.started = false

  -- Migrar el antiguo toggle de Auctionator al selector de fuente de precios
  local general = DisenchanterPlus.db.char.general
  if general.priceSource == nil then
    general.priceSource = general.auctionatorIntegration and "auctionator" or "none"
  end
  general.auctionatorIntegration = nil

  -- Asegurar que la tabla minimap existe en el perfil
  if not DisenchanterPlus.db.profile.minimap then
    DisenchanterPlus.db.profile.minimap = {}
  end

  -- Inicializar valores por defecto si no existen
  DisenchanterPlus.db.profile.minimap.hide = DisenchanterPlus.db.profile.minimap.hide or false
end

---On enable addon
function DisenchanterPlus:OnEnable()
  -- Se ejecuta en PLAYER_LOGIN (AceAddon). No registramos PLAYER_LOGIN a mano
  -- en OnInitialize porque eso adelantaba el frame de AceEvent por delante del
  -- factory de oUF de ElvUI y rompía la inicialización de ElvUI_BenikUI.
  DP_EventHandler:PlayerLogin()
end

---Error message
function DisenchanterPlus:Error(message)
  DisenchanterPlus:Print("|cfffc8686[ERROR]|r " .. message)
end

---Warning message
function DisenchanterPlus:Warning(message)
  if DisenchanterPlus:IsDebugEnabled() then
    DisenchanterPlus:Print("|cfffcb986[WARNING]|r " .. message)
  end
end

---Info message
function DisenchanterPlus:Info(message)
  DisenchanterPlus:Print("|cff86f0fc[INFO]|r " .. message)
end

---Debug message
function DisenchanterPlus:Debug(message)
  if DisenchanterPlus:IsDebugEnabled() then
    if message == nil then message = 'nil' end
    DisenchanterPlus:Print("|cfffcfc86[DEBUG]|r " .. message)
  end
end

---Log message
function DisenchanterPlus:Log(message)
  if DisenchanterPlus:IsDebugEnabled() then
    DisenchanterPlus:Print("|cffa1a1a1[LOG]|r " .. message)
  end
end

---Log message
function DisenchanterPlus:Time(message)
  if DisenchanterPlus:IsDebugEnabled() then
    DisenchanterPlus:Print(string.format("|cffb2fc86[TIME]|r %d : %s ", GetServerTime(), message))
  end
end

---Dump message
function DisenchanterPlus:Dump(message)
  if DisenchanterPlus:IsDebugEnabled() then
    if message == nil then
      DisenchanterPlus:Print("|cffb3b2b8[DUMP]|r nil")
    end
    DisenchanterPlus:Print("|cffb3b2b8[DUMP]|r " .. DP_CustomFunctions:Dump(message))
  end
end

---Check debug enabled
function DisenchanterPlus:IsDebugEnabled()
  if DisenchanterPlus.db.char.advanced.debug == nil then
    return false
  end
  return DisenchanterPlus.db.char.advanced.debug
end

---@param message string
---@return string string
function DisenchanterPlus:DP_i18n(message)
  return tostring(L[message])
end

---Prints message
---@param message string
function DisenchanterPlus:Print(message)
  print(string.format("|c%sDP|r: %s", DisenchanterPlus:GetAddonColor(), message))
end

local cachedTitle
---Get addon version info
function DisenchanterPlus:GetAddonVersionInfo()
  if (not cachedTitle) then
    local _, title, _, _, _ = C_AddOns.GetAddOnInfo("DisenchanterPlus")
    cachedTitle = title
  end
  -- %d = digit, %p = punctuation character, %x = hexadecimal digits.
  local major, minor, patch, build = string.match(cachedTitle, "(%d+)%p(%d+)%p(%d+)%p(%d+)")
  if not major then
    major, minor, patch = string.match(cachedTitle, "(%d+)%p(%d+)%p(%d+)")
  end
  return tonumber(major), tonumber(minor), tonumber(patch), tonumber(build)
end

---Get addon version string
function DisenchanterPlus:GetAddonVersionString()
  local major, minor, patch, build = DisenchanterPlus:GetAddonVersionInfo()
  local version = "v" .. tostring(major) .. "." .. tostring(minor) .. "." .. tostring(patch)
  if build ~= nil then
    version = version .. "." .. tostring(build)
  end
  return version
end

---Return addon colored
---@param message? string
function DisenchanterPlus:MessageWithAddonColor(message)
  if message == nil then
    return AddonColor
  else
    return string.format("|c%s%s|r", AddonColor, message)
  end
end

---Gets addon color
function DisenchanterPlus:GetAddonColor()
  return AddonColor
end

function DisenchanterPlus:GetAddonColorDark()
  return AddonColorDark
end

function DisenchanterPlus:GetAddonWindowBackgroundColor()
  return AddonWindowBackgroundColor
end

---Get addon dark color as CreateColor (FFA033AE converted to RGB)
function DisenchanterPlus:GetAddonColorDarkRGB()
  local colorDark = DP_CustomColors:HexToRgb(DisenchanterPlus:GetAddonColorDark(), true)
  return CreateColor(colorDark.r, colorDark.g, colorDark.b, colorDark.a)
end

function DisenchanterPlus:GetAddonWindowBackgroundColorRGB()
  local colorDark = DP_CustomColors:HexToRgb(DisenchanterPlus:GetAddonWindowBackgroundColor(), true)
  return CreateColor(colorDark.r, colorDark.g, colorDark.b, colorDark.a)
end

function DisenchanterPlus:GetAddonVersion()
  return AddonVersion
end

function DisenchanterPlus:GetAddonColoredVersion()
  return string.format("|cff9191a1v%s|r", AddonVersion)
end

function DisenchanterPlus:GetAddonColoredName()
  return string.format("|cffe1e1e1Disenchanter|r |c%sPlus|r", DisenchanterPlus:GetAddonColor())
end

function DisenchanterPlus:RunKeybindAcceptDisenchant()
  if not DisenchanterPlus.started then return end
  --DisenchanterPlus:Debug("Run accept disenchant")
  DP_DisenchantWindow:RunKeybindAcceptDisenchant()
end

function DisenchanterPlus:RunKeybindCancelDisenchant()
  if not DisenchanterPlus.started then return end
  --DisenchanterPlus:Debug("Run cancel disenchant")
  DP_DisenchantWindow:RunKeybindCancelDisenchant()
end

function DisenchanterPlus:RunKeybindIgnoreDisenchant()
  if not DisenchanterPlus.started then return end
  --DisenchanterPlus:Debug("Run ignore disenchant")
  DP_DisenchantWindow:RunKeybindIgnoreDisenchant()
end

function DisenchanterPlus:RunKeybindConfirmEnchant()
  if not DisenchanterPlus.started then return end
  --DisenchanterPlus:Debug("Run confirm enchant")
  DP_EnchantWindow:RunKeybindConfirmEnchant()
end

---Save the addon keybindings to the character-specific set (2) when enabled, otherwise to the active set
function DisenchanterPlus:SaveKeybindings()
  local set = DisenchanterPlus.db.char.general.keybindingCharacterSpecific and 2 or GetCurrentBindingSet()
  SaveBindings(set)
end

---Bind a key to an addon action, releasing the previous key, and persist it
---@param field string key in db.char.general
---@param action string binding action name
---@param newKey string
---@param refresh fun() refreshes the click bindings of the affected window
function DisenchanterPlus:SetAddonKeybinding(field, action, newKey, refresh)
  local general = DisenchanterPlus.db.char.general
  local oldKey = general[field]
  -- Release the previous key so it no longer triggers this action (or its click)
  if oldKey and oldKey ~= newKey then SetBinding(oldKey) end
  general[field] = newKey
  local oldAction = GetBindingAction(newKey)
  if oldAction ~= "" and oldAction ~= action then
    self:Print(string.format(self:DP_i18n("Action |cffff3300%s|r is no longer assigned."), GetBindingText(newKey, "BINDING_NAME_")))
  else
    self:Print(self:DP_i18n("Keyboard configured correctly."))
  end
  SetBinding(newKey, action)
  refresh()
  self:SaveKeybindings()
end
