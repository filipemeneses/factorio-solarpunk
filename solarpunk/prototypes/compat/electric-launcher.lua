-- The electric launcher throws small parcels up to ships (loaded only with Space Age). To the game it is a rocket silo with a fifth of the lift, so ships are served by
-- their own requests, in orders as small as what fits in a parcel. While it packs one, it stores the electricity for the throw; its arm turns only at the throw. It needs no script.
--
-- A smaller rocket, not a cheaper one: 200 kg cost a fifth of the electronics and metal of the rocket's 1,000 kg, and electricity in place of most of the fuel. Modules, beacons and the
-- endless research for rocket parts do for it what they do for the silo, or one of the two would become the cheaper way. They and quality only change the packing: it lifts no more, and the throw
-- keeps its pace. If another mod changes the rocket's price or that research, prototypes/final/launcher-parcel.lua changes the parcel's with it.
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
launcher.module_slots = 4 -- as many as the silo, for the same effects
launcher.icons_positioning = {{inventory_index = defines.inventory.crafter_modules, shift = {0, 2.3}}}
launcher.energy_usage = "20MW"
launcher.active_energy_usage = "1kW" -- nothing for the throw: that is what it has stored. The game wants more than 0
launcher.lamp_energy_usage = "0kW"
launcher.energy_source = {type = "electric", usage_priority = "secondary-input", drain = "100kW"}
launcher.heating_energy = "200kW"

-- No countdown and no engine to warm up. Its door is the shutter over the chute.
launcher.alarm_sound, launcher.quick_alarm_sound, launcher.clamps_on_sound, launcher.clamps_off_sound = nil, nil, nil, nil
launcher.doors_sound, launcher.raise_rocket_sound = nil, nil
launcher.alarm_trigger, launcher.clamps_on_trigger, launcher.clamps_off_trigger, launcher.doors_trigger, launcher.raise_rocket_trigger = nil, nil, nil, nil, nil
-- It waits for a second before the shutter opens and, what counts, before it shuts. With the research for rocket parts a second parcel may be left over, and the silo sets to it as soon as the shutter is shut.
-- The first one must have flown off by then, 78 ticks after the silo begins to close, or the game stops with an error.
launcher.times_to_blink = 1
launcher.light_blinking_speed = 1 / 60
launcher.door_opening_speed = 1 / 30
launcher.rocket_rising_delay = 1
launcher.launch_wait_time = 1 -- the arm sets off as soon as a ship calls
-- At every quality, and beside beacons, the parcel is loaded and thrown at the same pace, or the arm would let go before the parcel flies. Only the packing gets faster.
launcher.arms_speed_modifier_per_quality_level, launcher.rocket_rising_speed_modifier_per_quality_level, launcher.rocket_engine_starting_speed_modifier_per_quality_level = 0, 0, 0

local flight = copy(data.raw["rocket-silo-rocket"]["rocket-silo-rocket"])
flight.name = launcher.rocket_entity
flight.rising_speed = 1
flight.engine_starting_speed = 1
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

local shows = require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-graphics")(launcher, flight, remnants)
assert(launcher.circuit_connector, "the launcher takes circuit wires, as the silo does")

-- The throw is a chain of explosions with nothing but a picture: the silo sets off the first one, each of the others waits for its tick. They stop if the launcher is taken away.
local SOUTH = 3.3 -- tiles: they lie over the launcher, and under what stands before it
local function explosion(kind, picture, sound)
  for _, layer in ipairs(picture.layers) do layer.shift = util.add_shift(layer.shift, {0, -SOUTH}) end -- the picture back to where the launcher stands
  return {
    type = "explosion",
    name = name .. "-" .. kind,
    localised_name = {"entity-name." .. name},
    icon = icon,
    icon_size = 64,
    flags = {"not-on-map", "placeable-off-grid"},
    hidden = true,
    height = 0,
    render_layer = "object",
    animations = {picture},
    sound = sound,
  }
end
local function make(kind) return {type = "create-explosion", entity_name = name .. "-" .. kind, offsets = {{0, SOUTH}}} end
local ours = "__solarpunk__/sound/electric-launcher-"
local once = {max_count = 3, remove = true, count_already_playing = true}
local prototypes, throw = {explosion("full", shows.full)}, {}
for i, stretch in ipairs(shows.throw) do
  local kind, at = "throw-" .. i, stretch[1]
  prototypes[#prototypes + 1] = explosion(kind, stretch[2], i == #shows.throw and {variations = sound_variations(ours .. "throw", 2, 1), aggregation = once} or nil)
  if at == 0 then throw[#throw + 1] = make(kind) else
    prototypes[#prototypes + 1] = {
      type = "delayed-active-trigger",
      name = name .. "-" .. kind,
      delay = at,
      cancel_when_source_is_destroyed = true,
      action = {type = "direct", action_delivery = {type = "instant", source_effects = {make(kind)}}},
    }
    throw[#throw + 1] = {type = "nested-result", action = {type = "direct", action_delivery = {type = "delayed", delayed_trigger = name .. "-" .. kind}}}
  end
end
data:extend(prototypes)
launcher.alarm_trigger = {make("full")} -- the parcel is done
launcher.clamps_off_trigger = throw -- a ship has called

-- What one hears (factorio-art examples/electric-launcher/sound): a very soft hum while the store fills, a little higher with each cell; the parcel that rises into the claw; and at the throw one long piece, cut in two:
-- the whooshes of the arm, slow at first, then faster and faster until they melt into one tone, and over them the sparks of a tesla coil, one for each coil that the arm passes, with a zap as each cell begins to empty; then, with
-- the last explosion, a breath of silence as the store is empty, the blow with which the parcel goes, and the arm that comes to rest.
local hum = {}
for cell = 1, 5 do
  local names = {}
  for bar = 1, 5 do names[bar] = "bar-" .. (cell - 1) * 5 + bar end
  hum[cell] = {sound = {filename = ours .. "charge.ogg", volume = 0.45, speed = 1 + 0.06 * (cell - 1), audible_distance_modifier = 0.4}, play_for_working_visualisations = names, fade_in_ticks = 60, fade_out_ticks = 60}
end
launcher.working_sound = {
  main_sounds = hum,
  idle_sound = {filename = ours .. "idle.ogg", volume = 0.2, audible_distance_modifier = 0.4},
  max_sounds_per_prototype = 3,
}
launcher.doors_sound = {filename = ours .. "shutter.ogg", volume = 0.35, audible_distance_modifier = 0.5, aggregation = once}
launcher.clamps_on_sound = {variations = sound_variations(ours .. "lift", 2, 0.32), audible_distance_modifier = 0.4, aggregation = once} -- the parcel rises, and the claw has it
launcher.clamps_off_sound = {filename = ours .. "run-up.ogg", volume = 0.83, aggregation = once} -- in step with the volume of the throw, as the two are cut from one piece

local part = copy(data.raw["item"]["rocket-part"])
part.name = parcel
part.icon, part.icon_size, part.icons = graphics .. "icons/launcher-parcel.png", 64, nil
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
    energy_required = 60, -- 1.2 GJ. The store in the graphics file is timed to it
    allow_productivity = true,
    ingredients = {item("processing-unit", 10), item("low-density-structure", 10), item("rocket-fuel", 2)},
    results = {item(parcel, 1)},
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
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
