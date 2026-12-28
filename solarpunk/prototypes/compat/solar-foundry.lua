-- Solar foundry (5x5): the game's foundry on sunlight, the third after the solar kiln and the solar furnace (loaded only with Space Age).
-- Three lenses melt the ore, without power and pollution. When the sun is weak or gone, electric coils take over if a pole reaches it, and without
-- power it rests: scripts/solar-furnace.lua runs it with the other two, scripts/solar-foundry.lua its coils.
--
-- Like them it works as fast as the machine it follows, has half its module slots and no beacons, and needs air, so it stays off space platforms:
-- there is no night up there, and it would melt for less than half of what the game's foundry costs.
--
-- Recipes, pipes and size are the foundry's own, and both are in one group for fast replacement. So one laid over the other keeps the recipe, the
-- fluids and the work under way. prototypes/final/solar-foundry.lua looks again after other mods have changed the foundry.
--
-- Art: factorio-art examples/solar-foundry.

local wires = require("prototypes.circuit-wires")
local retrofit = require("prototypes.base.retrofits")

local name = "solarpunk-solar-foundry"
local icon = "__solarpunk__/graphics/icons/solar-foundry.png"
local graphics = require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-graphics")
local vanilla = data.raw["assembling-machine"]["foundry"]

-- What another mod may have written on the game's own, and what doesn't hold for ours.
local function ours(prototype)
  for _, field in pairs({"localised_name", "localised_description", "placeable_by", "next_upgrade", "main_product", "icons", "hidden"}) do prototype[field] = nil end
  prototype.name = name
  return prototype
end

-- In time with the pictures: an accent's `frame` counts the pictures of the visualisation it names. The ore's sound swells 7 to 16 ticks after
-- it begins, the pot thuds after 21 to 43, so each begins that much before something lands. A load of ore is heard every two seconds for as long as a foundry works: it is one
-- low swell without an edge, quieter than the metal's own sound. Knocking stones rattled there. Made with ElevenLabs, cut and levelled by factorio-art's
-- tools/sound.py, which also says how loud each is to play: examples/solar-foundry/sound/sounds.yaml.
local function sound(file, volume, count)
  local variations = {}
  for i = 1, count or 1 do
    variations[i] = {filename = "__solarpunk__/sound/solar-foundry-" .. file .. (count and "-" .. i or "") .. ".ogg", volume = volume}
  end
  return {variations = variations, audible_distance_modifier = 0.6}
end
local function accent(during, frame, ...)
  return {sound = sound(...), play_for_working_visualisation = during, frame = frame}
end
local ore, pot = {"sinks", 0.15, 3}, {"tilt", 0.37, 3}
local working_sound =
{
  main_sounds =
  {
    {sound = sound("melt", 0.84), play_for_working_visualisations = {"wakes", "melt"}, fade_in_ticks = 40, fade_out_ticks = 30},
  },
  sound_accents =
  {
    accent("wakes", 3, table.unpack(pot)), -- the pot leans over
    accent("slides-wakes", 21, table.unpack(ore)), -- a load of ore lands in the metal
    accent("slides", 24, table.unpack(ore)),
    accent("sleeps", 2, table.unpack(pot)), -- the pot stands up
  },
  max_sounds_per_prototype = 2, -- as the foundry
}

local foundry = ours(table.deepcopy(vanilla))
foundry.icon, foundry.icon_size = icon, 64
foundry.minable = {mining_time = 0.3, result = name}
foundry.corpse = name .. "-remnants"
foundry.energy_source = {type = "void"}
foundry.module_slots = 2
foundry.effect_receiver = {base_effect = {productivity = 0.5}, uses_module_effects = true, uses_beacon_effects = false, uses_surface_effects = true}
-- Sun and air: the rule for all that works by sunlight (compat/space-age.lua).
foundry.surface_conditions = {{property = "solar-power", min = 1}, {property = "pressure", min = 10}}
foundry.circuit_connector = wires{26, 62.5, 59, 8} -- on the door of the coils' cabinet
foundry.perceived_performance = {minimum = 0.25, maximum = 7}
foundry.working_sound = working_sound

local remnants = table.deepcopy(data.raw["corpse"][vanilla.corpse])
remnants.name = foundry.corpse
remnants.localised_name = {"remnant-name", {"entity-name." .. name}}
remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
remnants.animation = graphics.remnants
graphics.remnants = nil

for _, box in pairs(foundry.fluid_boxes) do
  if type(box) == "table" and box.pipe_picture_frozen then box.pipe_picture_frozen = graphics.pipes_frozen end
end
graphics.pipes_frozen = nil
for part, animation in pairs(graphics.coils) do -- scripts/solar-foundry.lua lays them over the coils that draw power
  animation.type, animation.name = "animation", name .. "-" .. part
  data:extend({animation})
end
graphics.coils = nil
foundry.water_reflection = nil -- its graphics have their own
foundry.graphics_set, foundry.graphics_set_flipped = graphics, nil

local item = ours(table.deepcopy(data.raw["item"]["foundry"]))
item.icon, item.icon_size = icon, 64
item.place_result = name
item.order = item.order .. "-s[" .. name .. "]"

-- What a foundry is made of, and for the lenses and the coils 50 tungsten plates and 50 steel plates more. Steel costs next to nothing once there are foundries,
-- the tungsten is what makes the price. Made where a foundry can be made: on Vulcanus.
local recipe = ours(table.deepcopy(data.raw["recipe"]["foundry"]))
recipe.icon, recipe.icon_size = nil, nil
recipe.results = {{type = "item", name = name, amount = 1}}
local extra = {{"tungsten-plate", 50}, {"steel-plate", 50}}
for _, part in ipairs(extra) do
  local there
  for _, ingredient in pairs(recipe.ingredients) do
    if ingredient.name == part[1] then ingredient.amount, there = ingredient.amount + part[2], true end
  end
  if not there then table.insert(recipe.ingredients, 2, {type = "item", name = part[1], amount = part[2]}) end
end

-- What draws the power while the sun is away: hidden under the foundry, as large as it is, so it joins a network wherever the foundry stands in a
-- pole's reach. scripts/solar-foundry.lua places it and tells it how much to draw. A foundry that no pole reaches only rests, so nothing blinks.
local coils =
{
  type = "electric-energy-interface",
  name = name .. "-coils",
  localised_name = {"entity-name." .. name}, -- the electric statistics list it as the foundry
  icon = icon,
  icon_size = 64,
  hidden = true,
  flags =
  {
    "not-on-map", "not-blueprintable", "not-deconstructable", "not-selectable-in-game", "not-upgradable", "placeable-off-grid",
    "not-flammable", "hide-alt-info",
  },
  max_health = 100,
  collision_box = vanilla.collision_box,
  collision_mask = {layers = {}},
  gui_mode = "none",
  allow_copy_paste = false,
  energy_source =
  {
    type = "electric", usage_priority = "secondary-input", -- as every machine
    buffer_capacity = "100kJ", -- the script sets it
    render_no_power_icon = false, render_no_network_icon = false,
  },
  energy_production = "0kW",
  energy_usage = vanilla.energy_usage, -- the most it draws without modules
}

data:extend({foundry, remnants, item, recipe, coils})
retrofit(name, "foundry", extra) -- wherever the workbench stands: the foundry was made on Vulcanus
data.raw["assembling-machine"]["solarpunk-retrofit-workbench"].localised_description =
  {"", {"entity-description.solarpunk-retrofit-workbench"}, " ", {"solarpunk.retrofit-foundry-too"}}
