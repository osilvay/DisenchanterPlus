---@class DP_AppearanceGroup
local DP_AppearanceGroup = DP_ModuleLoader:CreateModule("DP_AppearanceGroup");

---@type DP_CustomConfig
local DP_CustomConfig = DP_ModuleLoader:ImportModule("DP_CustomConfig")

---@type DP_CustomUIStyle
local DP_CustomUIStyle = DP_ModuleLoader:ImportModule("DP_CustomUIStyle")

---Header
---@param order? number
---@return table
function DP_AppearanceGroup:Header(order)
  return DP_CustomConfig:CreateHeaderConfig(DisenchanterPlus:DP_i18n("Appearance"), order or 2, DisenchanterPlus:GetAddonColor())
end

---Config
---@param order? number
---@return table
function DP_AppearanceGroup:Config(order)
  return {
    type = "group",
    order = order,
    inline = true,
    name = "",
    args = {
      fontSize = {
        type = "range",
        order = 1,
        name = DisenchanterPlus:DP_i18n("Font size"),
        desc = DisenchanterPlus:DP_i18n("Font size of the addon windows."),
        width = "full",
        min = 10,
        max = 18,
        step = 1,
        get = function()
          return DP_CustomUIStyle:GetFontSize()
        end,
        set = function(info, value)
          DP_CustomUIStyle:SetFontSize(value)
        end,
      },
      windowOpacity = {
        type = "range",
        order = 2,
        name = DisenchanterPlus:DP_i18n("Window opacity"),
        desc = DisenchanterPlus:DP_i18n("Background opacity of the addon windows."),
        width = "full",
        min = 0.5,
        max = 1,
        step = 0.05,
        isPercent = true,
        get = function()
          return DP_CustomUIStyle:GetWindowOpacity()
        end,
        set = function(info, value)
          DP_CustomUIStyle:SetWindowOpacity(value)
        end,
      },
    },
  }
end
