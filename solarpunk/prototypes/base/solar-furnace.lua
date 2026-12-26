-- Solar furnaces: they smelt by daylight with no fuel and no smoke, and rest at night. Two tiers,
-- like vanilla's stone and steel furnaces:
--
-- * Solar kiln (2x2): a stone kiln under a sun-tracking Fresnel lens, at crafting speed 1. Cheap
--   and early: it unlocks with Lamp, the first red-science technology with a lens in it.
-- * Solar furnace (3x3): a cut-down steel tank, patched with salvaged plate, under the same lens.
--   Its working glow and the light on its body follow vanilla's electric furnace.
--   Crafting speed 2, like the electric furnace, but one module slot and no beacons. It opens
--   after the first kiln (prototypes/steps.lua). It kept its prototype name and size when it was rebuilt in steel, so
--   furnaces already placed in a save stay as they are.
--
-- Each is a copy of a vanilla furnace with a void energy source: no fuel slot and no pollution.
-- scripts/solar-furnace.lua pauses them while the surface is dark. With Space Age they freeze on
-- Aquilo unless heated, like vanilla's electric furnace: snow and icicles cover them (their packed
-- frozen_patch) and they stop until heat reaches them.
--
-- Art: factorio-art examples/solar-kiln and examples/solar-furnace-steel (the packed sheets from
-- mods/fa-solar-kiln and mods/fa-solar-furnace-steel, copied with their paths renamed).

local unlock = require("prototypes.unlock")
local wires = require("prototypes.circuit-wires")

-- The focused sunlight lights the ground in front of the mouth while it works: the first working
-- visualisation flickers and carries the light. `body_light`, a sheet of the fire's light on the
-- furnace's own body (art/make_furnace_light.py), is drawn as glow in the same visualisation, so the
-- body catches the light by day as well and flickers with the fire, as on vanilla's electric furnace.
local function light_the_mouth(graphics, light, body_light)
  for _, visualisation in pairs(graphics.working_visualisations or {}) do
    visualisation.effect = "flicker"
    visualisation.light = light
    if body_light then
      visualisation.animation = {layers = {visualisation.animation, util.sprite_load(body_light,
        {scale = 0.5, priority = "high", repeat_count = 64, draw_as_glow = true, blend_mode = "additive"})}}
    end
    break
  end
  return graphics
end

-- A vanilla furnace turned into a sun-powered one.
local function solar_furnace(spec)
  local furnace = table.deepcopy(data.raw["furnace"][spec.copy])
  furnace.name = spec.name
  furnace.icon = spec.icon
  furnace.icon_size = 64
  furnace.icons = nil
  furnace.minable = {mining_time = 0.3, result = spec.name}
  furnace.next_upgrade = nil
  furnace.fast_replaceable_group = "furnace" -- swaps with vanilla furnaces of the same size
  local graphics = require(spec.graphics)
  local remnants
  if graphics.remnants then -- its own wreck; without one it leaves the vanilla furnace's
    remnants = table.deepcopy(data.raw["corpse"][furnace.corpse])
    remnants.name = spec.name .. "-remnants"
    remnants.localised_name = {"remnant-name", {"entity-name." .. spec.name}}
    remnants.icon, remnants.icon_size, remnants.icons = spec.icon, 64, nil
    remnants.animation = graphics.remnants
    graphics.remnants = nil
    furnace.corpse = remnants.name
  end
  furnace.graphics_set = light_the_mouth(graphics, spec.light, spec.body_light)
  furnace.graphics_set_flipped = nil
  furnace.water_reflection = nil -- vanilla's has its own machine's shape; `overrides` gives ours
  furnace.circuit_connector = wires(spec.wires) -- vanilla's is placed for its own sprite
  furnace.crafting_categories = {"smelting"}
  furnace.crafting_speed = spec.crafting_speed
  furnace.energy_source = {type = "void"}
  for key, value in pairs(spec.overrides or {}) do furnace[key] = value end
  if feature_flags["freezing"] then -- Space Age: without the feature the game rejects heating_energy
    furnace.heating_energy = spec.heating_energy
  end

  local item = table.deepcopy(data.raw["item"][spec.copy])
  item.name = spec.name
  item.icon = spec.icon
  item.icon_size = 64
  item.icons = nil
  item.place_result = spec.name
  item.order = item.order .. "-s[" .. spec.name .. "]"

  local recipe =
  {
    type = "recipe",
    name = spec.name,
    enabled = false,
    energy_required = spec.energy_required,
    ingredients = spec.ingredients,
    results = {{type = "item", name = spec.name, amount = 1}},
  }

  data:extend({furnace, item, recipe})
  if remnants then data:extend({remnants}) end
  if spec.technology then unlock(spec.technology, spec.name) end
end

-- Recipes confirmed by the user (DESIGN.md).
solar_furnace
{
  name = "solarpunk-solar-kiln",
  copy = "stone-furnace",
  icon = "__solarpunk__/graphics/icons/solar-kiln.png",
  graphics = "__solarpunk__/graphics/entity/solarpunk-solar-kiln/solarpunk-solar-kiln-graphics",
  light = {{intensity = 0.9, size = 2.1, shift = {0.012, 1.366}, color = {1, 0.5, 0.15}}},
  wires = {26, 18, 16.5, 8},
  crafting_speed = 1,
  heating_energy = "50kW", -- on Aquilo; vanilla's 2x2 machines would take this, by their size
  overrides =
  {
    drawing_box_vertical_extension = 1,
    water_reflection = -- from art/reflection.py
    {
      pictures =
      {
        filename = "__solarpunk__/graphics/entity/solarpunk-solar-kiln/solarpunk-solar-kiln-reflection.png",
        priority = "extra-high",
        width = 20,
        height = 24,
        shift = {0, 1.406},
        variation_count = 1,
        scale = 5,
      },
      rotate = false,
      orientation_to_variation = false,
    },
  },
  -- brick kiln, iron frame, copper for the lens's mount, gears for the tracking
  energy_required = 2,
  ingredients =
  {
    {type = "item", name = "stone-brick", amount = 10},
    {type = "item", name = "iron-plate", amount = 5},
    {type = "item", name = "copper-plate", amount = 5},
    {type = "item", name = "iron-gear-wheel", amount = 2},
  },
  technology = "lamp",
}

solar_furnace
{
  name = "solarpunk-solar-furnace",
  copy = "steel-furnace",
  icon = "__solarpunk__/graphics/icons/solar-furnace.png",
  graphics = "__solarpunk__/graphics/entity/solarpunk-solar-furnace/solarpunk-solar-furnace-graphics",
  light = {{intensity = 0.9, size = 3.2, shift = {0, 1.999}, color = {1, 0.5, 0.15}}},
  body_light = "__solarpunk__/graphics/entity/solarpunk-solar-furnace/solarpunk-solar-furnace-light",
  wires = {24, -17, 6.5, 8},
  crafting_speed = 2,
  heating_energy = "100kW", -- on Aquilo, as vanilla's electric furnace
  overrides =
  {
    collision_box = {{-1.2, -1.2}, {1.2, 1.2}},
    selection_box = {{-1.5, -1.5}, {1.5, 1.5}},
    drawing_box_vertical_extension = 1.5,
    corpse = "electric-furnace-remnants", -- the 3x3 metal furnace's
    dying_explosion = "electric-furnace-explosion",
    -- one module slot, where the electric furnace has two: with no power to pay for and no pollution,
    -- modules cost it less. Beacons don't reach it
    module_slots = 1,
    allowed_effects = {"consumption", "speed", "productivity", "pollution", "quality"},
    effect_receiver = {uses_module_effects = true, uses_beacon_effects = false, uses_surface_effects = true},
    icon_draw_specification = {shift = {0, -0.1}},
    icons_positioning = {{inventory_index = defines.inventory.crafter_modules, shift = {0, 0.8}}},
  },
  -- salvaged steel, a brick lining, copper for the lens's mount, gears for the tracking
  energy_required = 5,
  ingredients =
  {
    {type = "item", name = "steel-plate", amount = 10},
    {type = "item", name = "stone-brick", amount = 10},
    {type = "item", name = "copper-plate", amount = 10},
    {type = "item", name = "iron-gear-wheel", amount = 5},
  },
}

-- Up to 0.12.0 the solar furnace had two module slots, and the game drops what a lost slot holds without a word.
-- migrations/solarpunk-0.13.0.json gives those furnaces this name, so that saves keep both modules, and
-- scripts/solar-furnace.lua turns each into the furnace above and hands the second module back.
local old = table.deepcopy(data.raw["furnace"]["solarpunk-solar-furnace"])
old.name = "solarpunk-solar-furnace-two-modules"
old.localised_name = {"entity-name.solarpunk-solar-furnace"}
old.localised_description = {"entity-description.solarpunk-solar-furnace"}
old.placeable_by = {item = "solarpunk-solar-furnace", count = 1}
old.module_slots = 2
old.hidden = true
data:extend({old})
