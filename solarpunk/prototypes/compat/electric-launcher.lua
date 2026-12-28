-- The electric launcher throws small parcels up to ships (loaded only with Space Age). To the game it is a rocket silo with a fifth of the lift, so ships are served by
-- their own requests, in orders as small as what fits in a parcel. It needs no script.
--
-- A smaller rocket, not a cheaper one: 200 kg cost a fifth of the electronics and metal of the rocket's 1,000 kg, and electricity in place of most of the fuel. It takes no modules
-- and no beacons, as productivity would give every few parcels for nothing. Quality makes it faster and lifts no more. If another mod changes the rocket's price,
-- prototypes/final/launcher-parcel.lua changes the parcel's with it.
--
-- It comes from Fulgora: the coils that turn its arm are superconductors, its store is five cells of two supercapacitors each. What a parcel takes lies in the scrap there.
--
-- Art: factorio-art, examples/electric-launcher.
local graphics = "__solarpunk__/graphics/"
local name = "solarpunk-electric-launcher"
local parcel = "solarpunk-launcher-parcel"
local icon = graphics .. "icons/electric-launcher.png"
local HALF = 3.5 -- it covers 7 x 7 tiles

local function item(name, amount) return {type = "item", name = name, amount = amount} end
local function copy(v) return v and table.deepcopy(v) end

local silo, silo_item = data.raw["rocket-silo"]["rocket-silo"], data.raw["item"]["rocket-silo"]

local launcher = copy(silo)
launcher.name = name
launcher.icon, launcher.icon_size, launcher.icons = icon, 64, nil
launcher.minable = {mining_time = 1, result = name}
launcher.max_health = 1500
launcher.corpse = name .. "-remnants"
launcher.fast_replaceable_group = nil
launcher.next_upgrade = nil
launcher.collision_box = {{0.3 - HALF, 0.3 - HALF}, {HALF - 0.3, HALF - 0.3}}
launcher.selection_box = {{-HALF, -HALF}, {HALF, HALF}}
launcher.factoriopedia_simulation = nil

launcher.lift_weight = 200 * kg
launcher.crafting_categories = {parcel}
launcher.fixed_recipe = parcel
launcher.rocket_parts_required = 1
launcher.rocket_parts_storage_cap = 0 -- no second parcel while one waits
launcher.rocket_entity = name .. "-parcel"
launcher.launch_to_space_platforms = true
launcher.can_launch_without_landing_pads = false -- it sends to ships only
launcher.module_slots = 0
launcher.allowed_effects = {}
launcher.energy_usage = "20MW"
launcher.active_energy_usage = "1MW" -- on top, for the seconds of the throw
launcher.lamp_energy_usage = "0kW"
launcher.energy_source = {type = "electric", usage_priority = "secondary-input", drain = "100kW"}
launcher.heating_energy = "200kW"

-- No countdown and no engine to warm up. Its door is the shutter over the chute.
launcher.alarm_sound, launcher.quick_alarm_sound, launcher.clamps_on_sound, launcher.clamps_off_sound = nil, nil, nil, nil
launcher.doors_sound, launcher.raise_rocket_sound = nil, nil
launcher.alarm_trigger, launcher.clamps_on_trigger, launcher.clamps_off_trigger, launcher.doors_trigger, launcher.raise_rocket_trigger = nil, nil, nil, nil, nil
launcher.times_to_blink = 1
launcher.light_blinking_speed = 1
launcher.door_opening_speed = 1 / 30
launcher.rocket_rising_delay = 1
launcher.launch_wait_time = 140 -- ticks from a ship's call to the throw. Not less: the pictures that cover the silo's arms while they get ready have to be over (see the graphics file)

local flight = copy(data.raw["rocket-silo-rocket"]["rocket-silo-rocket"])
flight.name = launcher.rocket_entity
flight.rising_speed = 1
flight.engine_starting_speed = 1
flight.flying_speed = 0.325 / 256 -- of its way of 256 tiles, a tick. It sets out a little below the chute and shows as it leaves the disc (see the graphics file)
flight.flying_acceleration = 0.02 -- 2% faster each tick
for _, part in ipairs({"glow_light", "rocket_glare_overlay_sprite", "rocket_flame_animation", "rocket_flame_left_animation", "rocket_flame_right_animation",
                       "rocket_smoke_top1_animation", "rocket_smoke_top2_animation", "rocket_smoke_top3_animation",
                       "rocket_smoke_bottom1_animation", "rocket_smoke_bottom2_animation"}) do
  flight[part] = nil
end
flight.flying_sound = nil -- no engine: the throw has a sound of its own

local remnants = copy(data.raw["corpse"]["rocket-silo-remnants"])
remnants.name = launcher.corpse
remnants.localised_name = {"remnant-name", {"entity-name." .. name}} -- the game's own words
remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
remnants.order = remnants.order .. "-b[" .. name .. "]"
remnants.selection_box = launcher.selection_box
remnants.tile_width, remnants.tile_height = 2 * HALF, 2 * HALF

require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-graphics")(launcher, flight, remnants)
assert(launcher.circuit_connector, "the launcher takes circuit wires, as the silo does")

-- What one hears (factorio-art examples/electric-launcher/sound): one long run-up, cut into a file for each speed of the graphics file: slow whooshes that one can count, faster and faster, until they melt
-- into the one tone of the disc. Each file goes on for half a second and is cut from the same piece as the next one, so nothing is heard of the joins. While a parcel waits the game plays no working sound,
-- only the idle one, and that as well when the launcher stands empty: so the parcel itself has the tone of the disc, from when it is made until it is thrown.
local ours = "__solarpunk__/sound/electric-launcher-"
local DISC = {filename = ours .. "disc.ogg", volume = 1.00, audible_distance_modifier = 0.7}
local run_up = {{sound = DISC, play_for_working_visualisations = {"air-full"}, fade_in_ticks = 20, fade_out_ticks = 40}}
for i, volume in ipairs({0.68, 0.70, 0.72, 0.68, 0.77, 0.74, 0.79, 0.79, 0.84, 0.84, 0.89, 0.91, 0.92, 0.93, 0.97, 0.95, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00}) do
  run_up[#run_up + 1] = {
    sound = {filename = ours .. "air-" .. i .. ".ogg", volume = volume, audible_distance_modifier = 0.7},
    play_for_working_visualisations = {"air-" .. i},
    fade_in_ticks = i == 1 and 60 or 20,
    fade_out_ticks = 20,
  }
end
launcher.working_sound = {
  main_sounds = run_up,
  sound_accents = {{sound = {variations = sound_variations(ours .. "lift", 2, 0.32), audible_distance_modifier = 0.4}, play_for_working_visualisation = "load", frame = 6}}, -- the parcel rises, and the claw has it
  idle_sound = {filename = ours .. "idle.ogg", volume = 0.14, audible_distance_modifier = 0.3},
  max_sounds_per_prototype = 3,
}
local settled = copy(DISC) settled.volume = 0.75 -- softer than the last of the run-up: a parcel may wait for hours
flight.working_sound = {sound = settled, fade_in_ticks = 40, fade_out_ticks = 6, max_sounds_per_prototype = 3}
local once = {max_count = 3, remove = true, count_already_playing = true}
launcher.doors_sound = {filename = ours .. "shutter.ogg", volume = 0.35, audible_distance_modifier = 0.5, aggregation = once}
launcher.clamps_off_sound = {variations = sound_variations(ours .. "throw", 2, 0.84), aggregation = once} -- as the parcel sets out

local part = copy(data.raw["item"]["rocket-part"])
part.name = parcel
part.icon, part.icon_size, part.icons = graphics .. "icons/launcher-parcel.png", 64, nil
part.order = part.order .. "-b[" .. parcel .. "]"
part.stack_size = 1
part.weight = 200 * kg

data:extend({
  launcher,
  flight,
  remnants,
  part,
  {type = "recipe-category", name = parcel},
  {
    type = "recipe",
    name = parcel,
    categories = {parcel},
    enabled = false, -- opened with the launcher
    hide_from_player_crafting = true,
    auto_recycle = false,
    energy_required = 500, -- 10 GJ
    ingredients = {item("processing-unit", 10), item("low-density-structure", 10), item("rocket-fuel", 2)},
    results = {item(parcel, 1)},
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = silo_item.subgroup,
    order = silo_item.order .. "-b[" .. name .. "]", -- after the rocket silo
    flags = copy(silo_item.flags),
    inventory_move_sound = silo_item.inventory_move_sound,
    pick_sound = silo_item.pick_sound,
    drop_sound = silo_item.drop_sound,
    place_result = name,
    weight = 1000 * kg, -- a rocket carries one
    stack_size = 1,
  },
  {
    type = "recipe",
    name = name,
    enabled = false, -- opened by a step: prototypes/steps.lua
    energy_required = 30,
    ingredients = {item("steel-plate", 100), item("concrete", 200), item("processing-unit", 40), item("superconductor", 40), item("supercapacitor", 10)},
    results = {item(name, 1)},
  },
})
