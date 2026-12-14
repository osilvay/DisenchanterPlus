---@class DP_KeybindingsGroup
local DP_KeybindingsGroup = DP_ModuleLoader:CreateModule("DP_KeybindingsGroup");

---@type DP_CustomConfig
local DP_CustomConfig = DP_ModuleLoader:ImportModule("DP_CustomConfig")

---@type DP_DisenchantWindow
local DP_DisenchantWindow = DP_ModuleLoader:ImportModule("DP_DisenchantWindow")

---@type DP_EnchantWindow
local DP_EnchantWindow = DP_ModuleLoader:ImportModule("DP_EnchantWindow")

---Header
---@param order? number
---@return table
function DP_KeybindingsGroup:Header(order)
  return DP_CustomConfig:CreateHeaderConfig(DisenchanterPlus:DP_i18n("Keybinding"), order or 1, DisenchanterPlus:GetAddonColor())
end

---Config
---@param order? number
---@return table
function DP_KeybindingsGroup:Config(order)
  return {
    type = "group",
    order = order,
    inline = true,
    name = "",
    args = {
      keybindingEnabled = {
        type = "toggle",
        order = 1,
        name = DisenchanterPlus:DP_i18n("Enable"),
        desc = DisenchanterPlus:DP_i18n("Enable use keybinding."),
        width = "full",
        disabled = function() return DisenchanterPlus.db.char.general.disableAll end,
        get = function()
          return DisenchanterPlus.db.char.general.keybindingEnabled
        end,
        set = function(info, value)
          DisenchanterPlus.db.char.general.keybindingEnabled = value
        end,
      },
      keybindingCharacterSpecific = {
        type = "toggle",
        order = 1.5,
        name = DisenchanterPlus:DP_i18n("Character-specific keybindings"),
        desc = DisenchanterPlus:DP_i18n("Save keybindings only for this character. Enabling it copies the current keybindings to this character."),
        width = "full",
        disabled = function() return not DisenchanterPlus.db.char.general.keybindingEnabled end,
        get = function()
          return DisenchanterPlus.db.char.general.keybindingCharacterSpecific
        end,
        set = function(info, value)
          DisenchanterPlus.db.char.general.keybindingCharacterSpecific = value
          -- Copy the current bindings into the character-specific set
          if value then SaveBindings(2) end
          DisenchanterPlus:SaveKeybindings()
        end,
      },
      acceptDisenchant = {
        type = "keybinding",
        order = 2,
        name = DisenchanterPlus:DP_i18n("Accept disenchant"),
        desc = DisenchanterPlus:DP_i18n("Accept current item disenchant."),
        width = "full",
        disabled = function() return not DisenchanterPlus.db.char.general.keybindingEnabled end,
        get = function(info)
          return DisenchanterPlus.db.char.general.acceptDisenchant
        end,
        set = function(info, value)
          DisenchanterPlus:SetAddonKeybinding("acceptDisenchant", "DISENCHANTER_PLUS_ACCEPT_DISENCHANT", value, function() DP_DisenchantWindow:UpdateKeybindings() end)
        end,
      },
      cancelDisenchant = {
        type = "keybinding",
        order = 3,
        name = DisenchanterPlus:DP_i18n("Cancel disenchant"),
        desc = DisenchanterPlus:DP_i18n("Ignore this item during this session."),
        width = "full",
        disabled = function() return not DisenchanterPlus.db.char.general.keybindingEnabled end,
        get = function(info)
          return DisenchanterPlus.db.char.general.cancelDisenchant
        end,
        set = function(info, value)
          DisenchanterPlus:SetAddonKeybinding("cancelDisenchant", "DISENCHANTER_PLUS_CANCEL_DISENCHANT", value, function() DP_DisenchantWindow:UpdateKeybindings() end)
        end,
      },
      ignoreDisenchant = {
        type = "keybinding",
        order = 4,
        name = DisenchanterPlus:DP_i18n("Ignore item"),
        desc = DisenchanterPlus:DP_i18n("Ignore this item permanently."),
        width = "full",
        disabled = function() return not DisenchanterPlus.db.char.general.keybindingEnabled end,
        get = function(info)
          return DisenchanterPlus.db.char.general.ignoreDisenchant
        end,
        set = function(info, value)
          DisenchanterPlus:SetAddonKeybinding("ignoreDisenchant", "DISENCHANTER_PLUS_IGNORE_DISENCHANT", value, function() DP_DisenchantWindow:UpdateKeybindings() end)
        end,
      },
      confirmEnchant = {
        type = "keybinding",
        order = 5,
        name = DisenchanterPlus:DP_i18n("Confirm enchant"),
        desc = DisenchanterPlus:DP_i18n("Confirm enchant in selected item."),
        width = "full",
        disabled = function() return not DisenchanterPlus.db.char.general.keybindingEnabled end,
        get = function(info)
          return DisenchanterPlus.db.char.general.confirmEnchant
        end,
        set = function(info, value)
          DisenchanterPlus:SetAddonKeybinding("confirmEnchant", "DISENCHANTER_PLUS_CONFIRM_ENCHANT", value, function() DP_EnchantWindow:UpdateKeybindings() end)
        end,
      },
    }
  }
end
