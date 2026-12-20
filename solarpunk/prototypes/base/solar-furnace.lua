-- Solar furnace: a stone kiln under a sun-tracking Fresnel lens. It smelts by daylight with no
-- fuel and no smoke, and rests at night.
--
-- A 3x3 furnace with a void energy source: no fuel slot and no pollution. scripts/solar-furnace.lua
-- pauses it while the surface is dark. As fast as a steel furnace while the sun is up.
--
-- Art: factorio-art mods/fa-solar-furnace (graphics.lua there, copied with its paths renamed).

local unlock = require("prototypes.unlock")
local graphics = require("__solarpunk__/graphics/entity/solarpunk-solar-furnace/solarpunk-solar-furnace-graphics")

local name = "solarpunk-solar-furnace"
local icon = "__solarpunk__/graphics/icons/solar-furnace.png"

-- The focused sunlight lights the ground in front of the mouth while it works.
for _, visualisation in pairs(graphics.working_visualisations or {}) do
  visualisation.effect = "flicker"
  visualisation.light = {{intensity = 0.9, size = 3.2, shift = {0.018, 2.050}, color = {1, 0.5, 0.15}}}
  break
end

local furnace = table.deepcopy(data.raw["furnace"]["steel-furnace"])
furnace.name = name
furnace.icon = icon
furnace.icon_size = 64
furnace.icons = nil
furnace.minable = {mining_time = 0.3, result = name}
furnace.next_upgrade = nil
furnace.fast_replaceable_group = nil -- 3x3, so it can't replace the 2x2 furnaces
furnace.collision_box = {{-1.2, -1.2}, {1.2, 1.2}}
furnace.selection_box = {{-1.5, -1.5}, {1.5, 1.5}}
furnace.drawing_box_vertical_extension = 1.5
furnace.graphics_set = graphics
furnace.graphics_set_flipped = nil
furnace.water_reflection = nil
furnace.circuit_connector = nil -- placed for the 2x2 steel furnace
furnace.circuit_wire_max_distance = nil
furnace.crafting_categories = {"smelting"}
furnace.crafting_speed = 2
furnace.energy_source = {type = "void"}

local item = table.deepcopy(data.raw["item"]["steel-furnace"])
item.name = name
item.icon = icon
item.icon_size = 64
item.icons = nil
item.place_result = name
item.order = item.order .. "-s[" .. name .. "]"

-- Placeholder recipe (DESIGN.md): brick kiln, steel frame, copper mirror, gears for the tracking.
local recipe =
{
  type = "recipe",
  name = name,
  enabled = false,
  energy_required = 5,
  ingredients =
  {
    {type = "item", name = "stone-brick", amount = 20},
    {type = "item", name = "steel-plate", amount = 8},
    {type = "item", name = "copper-plate", amount = 10},
    {type = "item", name = "iron-gear-wheel", amount = 5},
  },
  results = {{type = "item", name = name, amount = 1}},
}

data:extend({furnace, item, recipe})
unlock("solar-energy", name)
