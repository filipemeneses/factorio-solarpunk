-- Retrofit workbench: a small timber frame where a machine you have outgrown is rebuilt into one of ours. It is an ordinary
-- crafting machine with a recipe category of its own, so it costs no script. It takes nothing apart: that is the recycler's
-- work. What it makes is in retrofits.lua, and prototypes/steps.lua opens it.
--
-- Art: factorio-art examples/retrofit-workbench, brought here by art/import_workbench.py. It has no frozen look: it can't
-- stand on Aquilo.

local wires = require("prototypes.circuit-wires")

local name = "solarpunk-retrofit-workbench"
local retrofitting = "solarpunk-retrofitting"
local icon = "__solarpunk__/graphics/icons/retrofit-workbench.png"
local wood = data.raw["item"]["wood"]
local graphics = require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-graphics")

-- Quieter than the assembling machine beside it, and in time with the pictures: an accent's `frame` counts the pictures of
-- the visualisation it names. The motor and the wheel are ours (art/sound/make_workbench.py), as loud as that machine's
-- hum and accents; the arm is the game's inserter, a new panel goes home as a wooden chest closes, an old one lands as
-- a repair pack taps.
local function sound(file, count, volume)
  local variations = {}
  for i = 1, count do
    variations[i] = {filename = file .. (count > 1 and "-" .. i or "") .. ".ogg", volume = volume}
  end
  return {variations = variations, audible_distance_modifier = 0.4}
end
local ours = "__solarpunk__/sound/retrofit-workbench-"
local function accent(during, frame, ...)
  return {sound = sound(...), play_for_working_visualisation = during, frame = frame}
end
local arm = {"__base__/sound/inserter-basic", 5, 0.35}
local working_sound =
{
  main_sounds =
  {
    {
      sound = {filename = ours .. "motor.ogg", volume = 0.45, audible_distance_modifier = 0.5},
      play_for_working_visualisations = {"fetches", "works", "pushes", "turns-back"},
      fade_in_ticks = 15,
      fade_out_ticks = 30,
    },
  },
  sound_accents =
  {
    accent("fetches", 1, table.unpack(arm)),
    accent("fetches", 9, table.unpack(arm)),
    accent("works", 2, table.unpack(arm)), -- it pushes the new panel in
    accent("works", 12, "__base__/sound/wooden-chest-close", 1, 0.12), -- which goes home
    accent("works", 15, ours .. "wheel", 3, 0.5), -- the wheel turns
    accent("works", 16, table.unpack(arm)), -- while the arm goes to fetch the next one
    accent("works", 23, "__base__/sound/manual-repair-simple", 5, 0.1), -- the old one lands on the pile
    accent("works", 28, table.unpack(arm)),
    accent("pushes", 2, table.unpack(arm)), -- the end of the work: the last panel goes in and the wheel turns back
    accent("pushes", 12, "__base__/sound/wooden-chest-close", 1, 0.12),
    accent("turns-back", 1, ours .. "wheel", 3, 0.5),
    accent("turns-back", 2, table.unpack(arm)),
    accent("turns-back", 9, "__base__/sound/manual-repair-simple", 5, 0.1),
  },
  max_sounds_per_prototype = 4,
}

local bench = table.deepcopy(data.raw["assembling-machine"]["assembling-machine-1"])
bench.name = name
bench.icon, bench.icon_size, bench.icons = icon, 64, nil
bench.minable = {mining_time = 0.2, result = name}
bench.max_health = 150
bench.corpse = name .. "-remnants"
bench.dying_explosion = "wooden-chest-explosion" -- it splinters
bench.resistances = nil
bench.impact_category = "wood"
bench.fast_replaceable_group, bench.next_upgrade = nil, nil
bench.collision_box = {{-0.7, -0.7}, {0.7, 0.7}}
bench.selection_box = {{-1, -1}, {1, 1}}
bench.circuit_connector = wires{26, 18, 16.5, 8}
bench.graphics_set, bench.graphics_set_flipped = graphics.graphics_set, nil
bench.working_sound = working_sound
bench.drawing_box_vertical_extension = 0.6
bench.water_reflection = -- from art/reflection.py
{
  pictures =
  {
    filename = "__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-reflection.png",
    priority = "extra-high",
    width = 20,
    height = 24,
    shift = {0, 1.094},
    variation_count = 1,
    scale = 5,
  },
  rotate = false,
  orientation_to_variation = false,
}
bench.crafting_categories = {retrofitting}
bench.crafting_speed = 1
-- A small motor turns the wheel the machine stands on. The assembling machine takes 75 kW for half the speed, and pollutes.
bench.energy_usage = "30kW"
bench.energy_source = {type = "electric", usage_priority = "secondary-input"}
bench.module_slots = 0
bench.allowed_effects = nil
bench.effect_receiver = {uses_module_effects = false, uses_beacon_effects = false, uses_surface_effects = true}

local remnants = table.deepcopy(data.raw["corpse"]["assembling-machine-1-remnants"])
remnants.name = bench.corpse
remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
remnants.tile_width, remnants.tile_height = 2, 2
remnants.selection_box = bench.selection_box
remnants.animation = graphics.remnants

data:extend({
  {type = "recipe-category", name = retrofitting},
  bench,
  remnants,
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "production-machine",
    order = "a[assembling-machine-1]-s[" .. name .. "]", -- beside the assembling machines, far from the timber bench
    inventory_move_sound = wood.inventory_move_sound,
    pick_sound = wood.pick_sound,
    drop_sound = wood.drop_sound,
    place_result = name,
    stack_size = 50,
  },
  {
    type = "recipe",
    name = name,
    enabled = false, -- opened by a step: prototypes/steps.lua
    energy_required = 0.5,
    ingredients =
    {
      {type = "item", name = "wood", amount = 10},
      {type = "item", name = "iron-plate", amount = 4},
      {type = "item", name = "iron-gear-wheel", amount = 5},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
