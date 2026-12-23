-- Sun lily: a flower of solar panels that floats on water and rides its waves.
--
-- It takes three entities at one position, and scripts/sun-lily.lua keeps them together:
--   the lily   a simple-entity-with-owner, since a solar panel's picture can't move. The engine plays its loop.
--   -power     a hidden solar panel, which makes the power: so day and night, each planet's sunlight and quality need
--              no script.
--   -pole      a hidden electric pole on its hub, since poles can't stand in water. They wire themselves from lily to
--              lily and to a pole on the shore.
--
-- Art: factorio-art, examples/sun-lily (build.py, then sheet.py final), after the floating flowers on Hapcheon Dam.
local unlock = require("prototypes.unlock")
local swell = require("prototypes.base.swell")

local name = "solarpunk-sun-lily"
local path = "__solarpunk__/graphics/entity/" .. name .. "/sun-lily"
local icon = "__solarpunk__/graphics/icons/sun-lily.png"
local panel = data.raw["solar-panel"]["solar-panel"]
local POWER = 180 -- kW at noon
local order = "d[solar-panel]-b[sun-lily]"

local pier = "solarpunk_pier"
data:extend({{type = "collision-layer", name = pier}})
for _, tile in pairs(data.raw["tile"]) do
  if tile.name:find("^solarpunk%-pier") then tile.collision_mask.layers[pier] = true end
end

-- The loop, once for each variation: the same pictures, started a bit later.
local animations = {}
for phase = 0, swell.phases - 1 do
  local sequence = {}
  for i = 0, swell.frames - 1 do sequence[i + 1] = (i + phase * swell.frames / swell.phases) % swell.frames + 1 end
  animations[phase + 1] = {layers =
  {
    {
      filename = path .. "-shadow.png", width = 448, height = 320, scale = 0.5, draw_as_shadow = true,
      repeat_count = swell.frames, animation_speed = swell.speed,
    },
    {
      filename = path .. ".png", width = 448, height = 320, scale = 0.5,
      frame_count = swell.frames, line_length = 8, frame_sequence = sequence, animation_speed = swell.speed,
    },
  }}
end

-- What the game says of a solar panel, as the lily isn't one.
local function kilowatts(multiplier)
  return {"", string.format("%.4g ", POWER * multiplier), {"si-prefix-symbol-kilo"}, {"si-unit-symbol-watt"}}
end
local output = {name = {"description.maximum-power-output"}, value = kilowatts(1), quality_header = "quality-tooltip.maximum-power-output", quality_values = {}}
for quality, spec in pairs(data.raw["quality"]) do
  output.quality_values[quality] = kilowatts(spec.default_multiplier or 1 + 0.3 * spec.level)
end

local hidden_flags =
{
  "not-on-map", "not-blueprintable", "not-deconstructable", "not-selectable-in-game", "not-upgradable",
  "not-in-kill-statistics", "placeable-off-grid", "hide-alt-info",
}

local wreck = table.deepcopy(data.raw["corpse"]["solar-panel-remnants"])
wreck.name = name .. "-remnants"
wreck.localised_name = {"entity-name." .. wreck.name} -- the copy carries the solar panel's
wreck.icon, wreck.icon_size, wreck.icons = icon, 64, nil
wreck.selection_box = {{-3, -2}, {3, 2}}
wreck.tile_width, wreck.tile_height = 6, 4
wreck.animation = {filename = path .. "-remnants.png", width = 448, height = 320, scale = 0.5, direction_count = 1}
wreck.animation_overlay = nil

local item = table.deepcopy(data.raw["item"]["solar-panel"])
item.name = name
item.icon, item.icon_size, item.icons = icon, 64, nil
item.place_result = name
item.order = order
item.stack_size = 10

data:extend({
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.5, result = name},
    max_health = 300,
    corpse = wreck.name,
    -- The game drops the corpse of whatever dies over water, so this lays it there.
    dying_trigger_effect = {type = "create-entity", entity_name = wreck.name},
    dying_explosion = "solar-panel-explosion",
    damaged_trigger_effect = table.deepcopy(panel.damaged_trigger_effect),
    impact_category = "glass",
    collision_box = {{-2.85, -1.85}, {2.85, 1.85}},
    selection_box = {{-3, -2}, {3, 2}},
    -- Water stops whatever has the player layer, so the lily goes without. It is no walkway: the water still stops
    -- people. ground_tile keeps it off land, and keeps landfill from being laid under it. The pier has a layer of its
    -- own for the same: people walk on it.
    collision_mask = {layers = {object = true, is_object = true, is_lower_object = true, ground_tile = true, [pier] = true}},
    tile_buildability_rules =
    {
      {
        area = {{-2.9, -2.9}, {2.9, 1.9}}, -- a tile more to the north, where the shore's steep edge hangs over the water
        required_tiles = {layers = {water_tile = true}},
        colliding_tiles = {layers = {ground_tile = true, lava_tile = true}},
      },
      -- Only water too deep to wade through, or people would walk over the panels.
      {area = {{-2.9, -1.9}, {2.9, 1.9}}, required_tiles = {layers = {player = true}}, colliding_tiles = {layers = {}}},
    },
    render_layer = "object",
    random_variation_on_create = false, -- the script picks it, so that a wave runs from lily to lily
    animations = animations,
    custom_tooltip_fields = {output},
  },
  wreck,
  {
    type = "solar-panel",
    name = name .. "-power",
    localised_name = {"entity-name." .. name}, -- the electric stats list it as the lily
    icon = icon,
    icon_size = 64,
    hidden = true,
    flags = hidden_flags,
    collision_box = {{-2.85, -1.85}, {2.85, 1.85}},
    collision_mask = {layers = {}},
    energy_source = {type = "electric", usage_priority = "solar"},
    production = POWER .. "kW",
    picture = util.empty_sprite(),
  },
  {
    type = "electric-pole",
    name = name .. "-pole",
    localised_name = {"entity-name." .. name},
    icon = icon,
    icon_size = 64,
    hidden = true,
    flags = hidden_flags,
    collision_box = {{-0.1, -0.1}, {0.1, 0.1}},
    collision_mask = {layers = {}},
    maximum_wire_distance = 10, -- the next lily is 6 tiles off sideways, 4 up or down
    supply_area_distance = 0.5, -- its own lily, nothing else
    draw_copper_wires = true,
    draw_circuit_wires = false,
    connection_points = {{wire = {copper = {0, -0.45}}, shadow = {copper = {0.45, 0}}}}, -- the lamp on the mast
  },
  item,
  {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = 10,
    ingredients =
    {
      {type = "item", name = "solar-panel", amount = 3},
      {type = "item", name = "steel-plate", amount = 8},
      {type = "item", name = "copper-cable", amount = 8},
      {type = "item", name = "wood", amount = 10},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
unlock("solar-energy", name)
