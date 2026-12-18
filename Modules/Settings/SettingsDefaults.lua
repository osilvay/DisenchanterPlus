---@class DP_SettingsDefaults
local DP_SettingsDefaults = DP_ModuleLoader:CreateModule("DP_SettingsDefaults");

function DP_SettingsDefaults:Load()
  return {
    profile = {
      minimap = {
        hide = false,
        minimapPos = 220,
      },
      uiFontSize = 15,
      uiOpacity = 0.8,
    },
    global = {
      data = {
        items = {},
        dusts = {},
        essences = {},
        shards = {},
        crystals = {},
        unknown = {},
      },
      characters = {
        char = {
          info = {
          },
        },
      },
    },
    char = {
      advanced = {
        debug = false,
      },
      general = {
        disableAll = false,
        hideWelcomeScreen = false,
        muteSounds = false,
        hideInCombat = true,
        disenchanProcessEnabled = true,
        tooltipsEnabled = true,
        keybindingEnabled = false,
        keybindingCharacterSpecific = false,
        acceptDisenchant = nil,
        pressKeyDown = "1_none",
        showTitle = true,
        showItemID = false,
        zeroValues = true,
        itemsToShow = 5,
        showExpectedEssences = true,
        showAuctionPriceRange = false,
        showExpectedValue = false,
        showRealEssences = true,
        showDistribution = true,
        autoDisenchantEnabled = true,
        autoDisenchantDbTimeout = 10,
        itemQuality = {
          ["2"] = true,
          ["3"] = true,
          ["4"] = true,
        },
        disenchantFrameOffset = {
          xOffset = 0,
          yOffset = 200
        },
        enchantFrameOffset = {
          xOffset = 0,
          yOffset = 200
        },
        enchantFrameSize = {
          width = 624,
          height = 336
        },
        enchantFrameSize = {
          width = 624,
          height = 336
        },
        permanentIgnoredItems = {
        },
        sessionIgnoredItems = {
        },
        onlySoulbound = false,
        showItemQuality = true,
        enchantEnabled = true,
        filterWithoutMaterials = false,
        pendingEnchantRecipeFilters = {},
        enchantItemSource = "bags",
        enchantItemQuality = {
          ["2"] = true,
          ["3"] = true,
          ["4"] = true,
        },
        enchantCraftType = {
          ["1"] = true,
          ["2"] = true,
          ["3"] = true,
          ["4"] = true,
        }
      },
    },
  }
end
