-- Living wall: a stone wall grown through with ivy and moss, whose plants hold it together and close its cracks, so that it is whole
-- again some minutes after an attack (scripts/living-wall.lua). In all else it is the game's stone wall: as strong, joined to it and to
-- gates, and either can be placed over the other.
--
-- Art: factorio-art, examples/living-wall.
local name = "solarpunk-living-wall"
local icon = "__solarpunk__/graphics/icons/living-wall.png"

local wall = table.deepcopy(data.raw["wall"]["stone-wall"])
wall.name = name
wall.icon, wall.icon_size, wall.icons = icon, 64, nil
wall.minable.result = name
wall.next_upgrade = nil
wall.custom_tooltip_fields = {{name = {"solarpunk.mends"}, value = {"solarpunk.in-clean-air", "10"}}}

local item = table.deepcopy(data.raw["item"]["stone-wall"])
item.name = name
item.icon, item.icon_size, item.icons = icon, 64, nil
item.order = "a[stone-wall]-a[stone-wall]-b[" .. name .. "]"
item.place_result = name

data:extend({
  wall,
  item,
  {
    type = "recipe",
    name = name,
    enabled = false, -- opened by a step: prototypes/steps.lua
    energy_required = 0.5,
    ingredients =
    {
      {type = "item", name = "stone-wall", amount = 1},
      {type = "item", name = "solarpunk-garden-grass", amount = 1},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
