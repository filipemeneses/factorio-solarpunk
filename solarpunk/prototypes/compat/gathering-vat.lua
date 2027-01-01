-- Gathering vat (5x5): bacteria draw holmium out of the concrete that scrap leaves over, on bioflux from Gleba (loaded only with Space Age).
--
-- Why it is worth a ship from Gleba (the balance solver, 2026-12-31): on Fulgora concrete is worth nothing, and a third of what a late factory costs hangs on
-- holmium. A thousand scrap give 10 holmium ore and 60 concrete. At 30 concrete an ore that is a fifth more holmium from the same scrap, and an ore
-- 18% cheaper: as much as the game's own steps are worth. At 40 few would feel it, at 20 it would be more than those steps. It lives on what scrap leaves: concrete
-- made for it, or flown in, never paid in any run of the solver.
--
-- 3 concrete a second is what an express belt of scrap brings: one bare vat for a belt. Water costs a tenth of the ice that comes with the concrete.
--
-- Two module slots: with the best productivity modules an ore comes 25% cheaper, with four slots it would be 31%. No script. A better one is faster, as every machine.
--
-- It makes one thing, so it needs no telling (`fixed_recipe`). The price: such a machine takes only parts of normal quality. Better concrete would ask for bioflux as
-- good, and the ore ends in a fluid that knows no quality.
local wires = require("prototypes.circuit-wires")
local item_sounds = require("__base__.prototypes.item_sounds")

local name, gathering = "solarpunk-gathering-vat", "solarpunk-holmium-gathering"
local icon = "__solarpunk__/graphics/icons/gathering-vat.png"
local FULGORA = {{property = "magnetic-field", min = 99}} -- as the game's own things of Fulgora

local function item(what, amount) return {type = "item", name = what, amount = amount} end

local graphics = require("graphics.entity.solarpunk-gathering-vat.solarpunk-gathering-vat-graphics")
-- As large as the game's foundry: icons on it, its wreck's time and its noises when hit are the foundry's.
local foundry = data.raw["assembling-machine"]["foundry"]

-- Water runs through from side to side, so vats stand in a row on one pipe, and it is the same from everywhere.
local joins = {}
for side, at in pairs({north = {0, -2}, east = {2, 0}, south = {0, 2}, west = {-2, 0}}) do
  joins[#joins + 1] = {flow_direction = "input-output", direction = defines.direction[side], position = at}
end

-- The drum turns in the water, and under it, 5 dB quieter, slabs are ground. Made with ElevenLabs, cut and levelled by factorio-art's tools/sound.py, which also says
-- how loud each is to play: examples/gathering-vat/sound/sounds.yaml. The lumps fall in time with the pictures; they have no edge, as one hears them all the time.
local function sound(file, volume, count)
  local variations = {}
  for i = 1, count or 1 do
    variations[i] = {filename = "__solarpunk__/sound/gathering-vat-" .. file .. (count and "-" .. i or "") .. ".ogg", volume = volume}
  end
  return {variations = variations, audible_distance_modifier = 0.6}
end
-- A lump lands in the tray in these pictures of the drum (3 ticks each): the five largest of eleven, and of those two that land together only one.
local lands = {}
for i, frame in ipairs{18, 31, 45, 54} do lands[i] = {sound = sound("lump", 0.32, 5), frame = frame} end
local working_sound =
{
  main_sounds =
  {
    {sound = sound("turn", 0.63), fade_in_ticks = 30, fade_out_ticks = 40},
    {sound = sound("grind", 0.35), fade_in_ticks = 30, fade_out_ticks = 30},
  },
  sound_accents = lands,
  max_sounds_per_prototype = 2, -- as the foundry
}

data:extend(
{
  {type = "recipe-category", name = gathering},
  {
    type = "recipe",
    name = gathering,
    categories = {gathering},
    icons =
    {
      {icon = "__space-age__/graphics/icons/holmium-ore.png", icon_size = 64},
      {icon = "__base__/graphics/icons/concrete.png", icon_size = 64, scale = 0.25, shift = {-8, -8}, draw_background = true},
    },
    subgroup = "fulgora-processes",
    order = "b[holmium]-a[holmium-ore]-b[gathering]",
    enabled = false, -- prototypes/steps.lua opens both
    allow_productivity = true,
    auto_recycle = false, -- or a recycler would make concrete out of holmium ore
    allow_decomposition = false, -- "Total raw" goes on counting ore, not concrete and bioflux
    energy_required = 20,
    ingredients = {item("concrete", 60), item("bioflux", 1), {type = "fluid", name = "water", amount = 100}},
    results = {item("holmium-ore", 2)},
  },
  {
    type = "assembling-machine",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "placeable-player", "player-creation"},
    minable = {mining_time = 0.3, result = name},
    max_health = 400,
    corpse = name .. "-remnants",
    dying_explosion = "foundry-explosion",
    collision_box = {{-2.2, -2.2}, {2.2, 2.2}},
    selection_box = {{-2.5, -2.5}, {2.5, 2.5}},
    damaged_trigger_effect = foundry.damaged_trigger_effect,
    surface_conditions = FULGORA,
    crafting_categories = {gathering},
    fixed_recipe = gathering,
    crafting_speed = 1,
    perceived_performance = {minimum = 0.25, maximum = 4}, -- past five times its pace the breaker's rolls would seem to stand still
    module_slots = 2,
    allowed_effects = {"consumption", "speed", "productivity", "pollution", "quality"},
    energy_usage = "500kW",
    energy_source = {type = "electric", usage_priority = "secondary-input"},
    -- Bioflux that spoils in here needs no place of its own: the game puts the spoilage among the products, as in a biochamber. The inserter that fetches the
    -- ore fetches it as well, and until then the vat waits (measured in 2.1.28; `trash_inventory_size` changes nothing).
    fluid_boxes =
    {
      {production_type = "input", filter = "water", volume = 300, pipe_covers = pipecoverspictures(), pipe_connections = joins},
    },
    rotated_sound = require("prototypes.quiet-turn"),
    circuit_connector = wires{26, 58, 59.5, 8}, -- on the foot of the ore's tray
    circuit_wire_max_distance = assembling_machine_circuit_wire_max_distance,
    icon_draw_specification = table.deepcopy(foundry.icon_draw_specification), -- as large as on the game's machines of this size
    icons_positioning = table.deepcopy(foundry.icons_positioning),
    graphics_set = graphics.graphics_set,
    drawing_box_vertical_extension = 1, -- the breaker and the jar stand out over the back
    working_sound = working_sound,
    open_sound = foundry.open_sound,
    close_sound = foundry.close_sound,
    impact_category = "stone",
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "production-machine",
    order = "g[electromagnetic-plant]-s[" .. name .. "]",
    inventory_move_sound = item_sounds.steam_inventory_move,
    pick_sound = item_sounds.steam_inventory_pickup,
    drop_sound = item_sounds.steam_inventory_move,
    place_result = name,
    stack_size = 20,
    default_import_location = "fulgora",
  },
  {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = 10,
    ingredients = {item("steel-plate", 50), item("holmium-plate", 20), item("carbon-fiber", 20), item("processing-unit", 10), item("pipe", 20)},
    results = {item(name, 1)},
  },
})

local remnants = table.deepcopy(data.raw["corpse"][foundry.corpse])
remnants.name = name .. "-remnants"
remnants.localised_name = {"entity-name." .. remnants.name} -- the copy carries the foundry's
remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
remnants.animation = graphics.remnants
remnants.order = remnants.order .. "-b[" .. name .. "]"
data:extend({remnants})
