-- Our own crafting tab, for everything of ours. What stands where is in prototypes/tab-list.lua.
local GROUP = "solarpunk"

data:extend({
  {
    type = "item-group",
    name = GROUP,
    order = "e-a", -- after the game's own tabs for things to build
    icon = "__solarpunk__/graphics/icons/solarpunk-tab.png", -- the gear of the mod's picture in fewer shapes (art/thumbnail/build_tab_gear.py)
    icon_size = 128,
  },
})

for i, row in ipairs(require("prototypes.tab-list")) do
  local subgroup = GROUP .. "-" .. row[1]
  data:extend({{type = "item-subgroup", name = subgroup, group = GROUP, order = string.format("%02d", i)}})

  for place = 2, #row do
    local name, order = "solarpunk-" .. row[place], string.format("%02d", place - 1)
    local function put(kinds)
      for kind in pairs(kinds) do
        local one = data.raw[kind] and data.raw[kind][name]
        if one then one.subgroup, one.order = subgroup, order end
      end
    end
    put(defines.prototypes.item)
    put({recipe = true})
    put(defines.prototypes.entity) -- for the planners' lists: what is copied from one of the game's may still name its row
  end
end
