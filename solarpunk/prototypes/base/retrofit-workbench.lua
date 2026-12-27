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

local bench = table.deepcopy(data.raw["assembling-machine"]["assembling-machine-1"])
bench.name = name
bench.icon, bench.icon_size, bench.icons = icon, 64, nil
bench.minable = {mining_time = 0.2, result = name}
bench.max_health = 150
bench.resistances = nil
bench.impact_category = "wood"
bench.fast_replaceable_group, bench.next_upgrade = nil, nil
bench.collision_box = {{-0.7, -0.7}, {0.7, 0.7}}
bench.selection_box = {{-1, -1}, {1, 1}}
bench.circuit_connector = wires{26, 18, 16.5, 8}
bench.crafting_categories = {retrofitting}
bench.crafting_speed = 1
-- A small motor turns the wheel the machine stands on. The assembling machine takes 75 kW for half the speed, and pollutes.
bench.energy_usage = "30kW"
bench.energy_source = {type = "electric", usage_priority = "secondary-input"}
bench.module_slots = 0
bench.allowed_effects = nil
bench.effect_receiver = {uses_module_effects = false, uses_beacon_effects = false, uses_surface_effects = true}

data:extend({
  {type = "recipe-category", name = retrofitting},
  bench,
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
