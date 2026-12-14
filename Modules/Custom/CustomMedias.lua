---@class DP_CustomMedias
local DP_CustomMedias = DP_ModuleLoader:CreateModule("DP_CustomMedias")

local disenchanterPlusIcons
local disenchanterPlusMedias

disenchanterPlusIcons = {
  ["accept"]        = "Interface/AddOns/DisenchanterPlus/Images/Interface/accept",
  ["accept_a"]      = "Interface/AddOns/DisenchanterPlus/Images/Interface/accept_a",
  ["accept_c"]      = "Interface/AddOns/DisenchanterPlus/Images/Interface/accept_c",
  ["back"]          = "Interface/AddOns/DisenchanterPlus/Images/Interface/back",
  ["back_a"]        = "Interface/AddOns/DisenchanterPlus/Images/Interface/back_a",
  ["cleanup"]       = "Interface/AddOns/DisenchanterPlus/Images/Interface/cleanup",
  ["cleanup_a"]     = "Interface/AddOns/DisenchanterPlus/Images/Interface/cleanup_a",
  ["close"]         = "Interface/AddOns/DisenchanterPlus/Images/Interface/close",
  ["close_a"]       = "Interface/AddOns/DisenchanterPlus/Images/Interface/close_a",
  ["close_c"]       = "Interface/AddOns/DisenchanterPlus/Images/Interface/close_c",
  ["cancel"]        = "Interface/AddOns/DisenchanterPlus/Images/Interface/cancel",
  ["cancel_a"]      = "Interface/AddOns/DisenchanterPlus/Images/Interface/cancel_a",
  ["cancel1"]       = "Interface/AddOns/DisenchanterPlus/Images/Interface/cancel1",
  ["cancel1_a"]     = "Interface/AddOns/DisenchanterPlus/Images/Interface/cancel1_a",
  ["color"]         = "Interface/AddOns/DisenchanterPlus/Images/Interface/color",
  ["color_a"]       = "Interface/AddOns/DisenchanterPlus/Images/Interface/color_a",
  ["consolidate"]   = "Interface/AddOns/DisenchanterPlus/Images/Interface/consolidate",
  ["consolidate_a"] = "Interface/AddOns/DisenchanterPlus/Images/Interface/consolidate_a",
  ["copy"]          = "Interface/AddOns/DisenchanterPlus/Images/Interface/copy",
  ["copy_a"]        = "Interface/AddOns/DisenchanterPlus/Images/Interface/copy_a",
  ["cut"]           = "Interface/AddOns/DisenchanterPlus/Images/Interface/cut",
  ["cut_a"]         = "Interface/AddOns/DisenchanterPlus/Images/Interface/cut_a",
  ["delete"]        = "Interface/AddOns/DisenchanterPlus/Images/Interface/delete",
  ["delete_a"]      = "Interface/AddOns/DisenchanterPlus/Images/Interface/delete_a",
  ["edit"]          = "Interface/AddOns/DisenchanterPlus/Images/Interface/edit",
  ["edit_a"]        = "Interface/AddOns/DisenchanterPlus/Images/Interface/edit_a",
  ["exit"]          = "Interface/AddOns/DisenchanterPlus/Images/Interface/exit",
  ["exit_a"]        = "Interface/AddOns/DisenchanterPlus/Images/Interface/exit_a",
  ["lock"]          = "Interface/AddOns/DisenchanterPlus/Images/Interface/lock",
  ["lock_a"]        = "Interface/AddOns/DisenchanterPlus/Images/Interface/lock_a",
  ["minus"]         = "Interface/AddOns/DisenchanterPlus/Images/Interface/minus",
  ["minus_a"]       = "Interface/AddOns/DisenchanterPlus/Images/Interface/minus_a",
  ["paste"]         = "Interface/AddOns/DisenchanterPlus/Images/Interface/paste",
  ["paste_a"]       = "Interface/AddOns/DisenchanterPlus/Images/Interface/paste_a",
  ["play"]          = "Interface/AddOns/DisenchanterPlus/Images/Interface/play",
  ["play_a"]        = "Interface/AddOns/DisenchanterPlus/Images/Interface/play_a",
  ["plus"]          = "Interface/AddOns/DisenchanterPlus/Images/Interface/plus",
  ["plus_a"]        = "Interface/AddOns/DisenchanterPlus/Images/Interface/plus_a",
  ["purge"]         = "Interface/AddOns/DisenchanterPlus/Images/Interface/purge",
  ["purge_a"]       = "Interface/AddOns/DisenchanterPlus/Images/Interface/purge_a",
  ["settings"]      = "Interface/AddOns/DisenchanterPlus/Images/Interface/settings",
  ["settings_a"]    = "Interface/AddOns/DisenchanterPlus/Images/Interface/settings_a",
  ["update"]        = "Interface/AddOns/DisenchanterPlus/Images/Interface/update",
  ["update_a"]      = "Interface/AddOns/DisenchanterPlus/Images/Interface/update_a",
  ["clean_list1"]   = "Interface/AddOns/DisenchanterPlus/Images/Interface/clean_list1",
  ["clean_list1_a"] = "Interface/AddOns/DisenchanterPlus/Images/Interface/clean_list1_a",
  ["clean_list2"]   = "Interface/AddOns/DisenchanterPlus/Images/Interface/clean_list2",
  ["clean_list2_a"] = "Interface/AddOns/DisenchanterPlus/Images/Interface/clean_list2_a",
  ["wand"]          = "Interface/AddOns/DisenchanterPlus/Images/Interface/wand",
  ["wand_a"]        = "Interface/AddOns/DisenchanterPlus/Images/Interface/wand_a",
  ["refresh"]       = "Interface/AddOns/DisenchanterPlus/Images/Interface/wand",
  ["refresh_a"]     = "Interface/AddOns/DisenchanterPlus/Images/Interface/wand_a",
}

disenchanterPlusMedias = {
  ["disenchanterplus"]          = "Interface/AddOns/DisenchanterPlus/Images/Menus/disenchanterplus",
  ["disenchanterplus_a"]        = "Interface/AddOns/DisenchanterPlus/Images/Menus/disenchanterplus",
  ["disenchanterplus_paused"]   = "Interface/AddOns/DisenchanterPlus/Images/Menus/disenchanterplus_paused",
  ["disenchanterplus_running"]  = "Interface/AddOns/DisenchanterPlus/Images/Menus/disenchanterplus_running",
  ["disenchanterplus_disabled"] = "Interface/AddOns/DisenchanterPlus/Images/Menus/disenchanterplus_disabled",
  ["Alliance_icon"]             = "Interface/AddOns/DisenchanterPlus/Images/Factions/icon_alliance",
  ["Horde_icon"]                = "Interface/AddOns/DisenchanterPlus/Images/Factions/icon_horde",
  ["alliance_flag"]             = "Interface/AddOns/DisenchanterPlus/Images/Factions/flag_alliance",
  ["horde_flag"]                = "Interface/AddOns/DisenchanterPlus/Images/Factions/flag_horde",
}

---Return icon
---@param typeSelected string
---@return string file
function DP_CustomMedias:GetIconFile(typeSelected)
  if typeSelected == nil or disenchanterPlusIcons[typeSelected] == nil then return "" end
  return disenchanterPlusIcons[typeSelected]
end

---Get media
---@param typeSelected any
---@return string
function DP_CustomMedias:GetMediaFile(typeSelected)
  if typeSelected == nil or disenchanterPlusMedias[typeSelected] == nil then return "" end
  return disenchanterPlusMedias[typeSelected]
end

---Return icon as link
---@param typeSelected any
---@param sizeX any
---@param sizeY any
---@return string
function DP_CustomMedias:GetIconFileAsLink(typeSelected, sizeX, sizeY)
  if typeSelected == nil or disenchanterPlusIcons[typeSelected] == nil then return "" end
  return string.format("|T%s:%s:%s|t", disenchanterPlusIcons[typeSelected], tostring(sizeX), tostring(sizeY))
end

---Return media as link
---@param typeSelected any
---@param sizeX any
---@param sizeY any
---@return string
function DP_CustomMedias:GetMediaFileAsLink(typeSelected, sizeX, sizeY)
  if typeSelected == nil or disenchanterPlusMedias[typeSelected] == nil then return "" end
  return string.format("|T%s:%s:%s|t", disenchanterPlusMedias[typeSelected], tostring(sizeX), tostring(sizeY))
end
