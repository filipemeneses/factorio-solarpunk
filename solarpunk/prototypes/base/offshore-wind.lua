-- Offshore wind: the largest turbine, which stands in the water, and the substation that gathers a wind farm and hands its power to land.
--
-- The turbine is run by scripts/wind-turbine.lua, like those on land. It carries no pole of its own that a player could see or wire: the
-- substation reaches out to it. scripts/offshore-substation.lua lays the cables, from the substation to a hidden pole (-cable) under each
-- turbine. They lie on the sea floor, so nobody sees them. To land the player runs an ordinary copper wire, as from every pole.
--
-- Its supply area is an ordinary one and small, or it would power every machine on the shore. How far it gathers turbines is a rule of the
-- script, and the ring that shows it is part of the supply area's picture: the first layer is stretched over the supply area, and a second
-- one grows with it.
--
-- Art: factorio-art, examples/offshore-wind-turbine and examples/offshore-substation.
local turbine = require("prototypes.base.wind-turbine")
local REACH = require("prototypes.base.offshore-reach")

local TURBINE, SUBSTATION = "solarpunk-offshore-wind-turbine", "solarpunk-offshore-substation"
local sounds = require("__base__/prototypes/entity/sounds")
local hit_effects = require("__base__/prototypes/entity/hit-effects")
local lily = data.raw["simple-entity-with-owner"]["solarpunk-sun-lily"]

-- The foam is a ring: packed as 4x4 pieces, the empty middle stays out of video memory.
local function ring(foam)
  foam.animation.dice = 4
  return foam
end

-- What a building needs to stand in water, as the sun lily does (prototypes/base/sun-lily.lua says why). half: half its size in tiles
local function on_water(entity, half, wreck)
  local edge = half - 0.1
  entity.collision_mask = table.deepcopy(lily.collision_mask)
  entity.tile_buildability_rules =
  {
    { -- a tile more to the north, where the shore's steep edge hangs over the water
      area = {{-edge, -edge - 1}, {edge, edge}},
      required_tiles = {layers = {water_tile = true}},
      colliding_tiles = {layers = {ground_tile = true, lava_tile = true}},
    },
    {area = {{-edge, -edge}, {edge, edge}}, required_tiles = {layers = {player = true}}, colliding_tiles = {layers = {}}}, -- too deep to wade
  }
  entity.dying_trigger_effect = {type = "create-entity", entity_name = wreck}
end

turbine{
  name = TURBINE,
  size = 8, height = 13, health = 1000, power = "8MW",
  order = "b[steam-power]-c[wind-turbine]-c[offshore]-a",
  ingredients =
  {
    {type = "item", name = "steel-plate", amount = 100},
    {type = "item", name = "low-density-structure", amount = 10},
    {type = "item", name = "electric-engine-unit", amount = 10},
    {type = "item", name = "processing-unit", amount = 5},
  },
  technology = false, -- prototypes/steps.lua
}
on_water(data.raw["electric-energy-interface"][TURBINE], 4, TURBINE .. "-remnants")
ring(data.raw["electric-energy-interface"][TURBINE].stateless_visualisation)

local path = "__solarpunk__/graphics/entity/" .. SUBSTATION .. "/"
local icon = "__solarpunk__/graphics/icons/offshore-substation.png"
local graphics = require(path .. SUBSTATION .. "-graphics")
local order = "b[steam-power]-c[wind-turbine]-c[offshore]-b"
local SUPPLY = 4

local substation =
{
  type = "electric-pole",
  name = SUBSTATION,
  icon = icon,
  icon_size = 64,
  flags = {"placeable-neutral", "player-creation"},
  subgroup = "energy",
  order = order,
  minable = {mining_time = 0.5, result = SUBSTATION},
  max_health = 800,
  corpse = SUBSTATION .. "-remnants",
  dying_explosion = "substation-explosion",
  damaged_trigger_effect = hit_effects.entity({{-2, -4}, {2, 1}}),
  resistances = {{type = "fire", percent = 90}},
  impact_category = "metal",
  collision_box = {{-2.8, -2.8}, {2.8, 2.8}},
  selection_box = {{-3, -3}, {3, 3}},
  drawing_box_vertical_extension = 10, -- the radio mast
  tall = true,
  -- The game takes the shorter reach of the two ends: a big pole's 32 tiles to land, all of this to another one at sea. A better one
  -- reaches up to 10 tiles further, and 64 is the most the game knows.
  maximum_wire_distance = 50,
  supply_area_distance = SUPPLY,
  pictures = graphics.pictures,
  connection_points = graphics.connection_points,
  water_reflection = graphics.water_reflection,
  light = graphics.light, -- a work lamp, lit every night
  active_picture = graphics.active_picture,
  stateless_visualisation = ring(graphics.stateless_visualisation), -- foam at its feet
  radius_visualisation_picture =
  {
    layers =
    {
      {
        filename = "__base__/graphics/entity/small-electric-pole/electric-pole-radius-visualization.png",
        width = 12, height = 12, priority = "extra-high-no-scale",
      },
      {filename = path .. "reach.png", size = 1024, scale = REACH * 12 / 1024, priority = "extra-high-no-scale"},
    },
  },
  open_sound = sounds.electric_network_open,
  close_sound = sounds.electric_network_close,
  working_sound =
  {
    sound = {filename = "__base__/sound/substation.ogg", volume = 0.4, audible_distance_modifier = 0.32},
    max_sounds_per_prototype = 3, fade_in_ticks = 30, fade_out_ticks = 40, use_doppler_shift = false,
  },
}
on_water(substation, 3, substation.corpse)

local wreck = table.deepcopy(data.raw["corpse"]["substation-remnants"])
wreck.name = substation.corpse
wreck.localised_name = {"entity-name." .. wreck.name}
wreck.icon, wreck.icon_size, wreck.icons = icon, 64, nil
wreck.selection_box = {{-3, -3}, {3, 3}}
wreck.tile_width, wreck.tile_height = 6, 6
wreck.animation = graphics.remnants
wreck.animation_overlay = nil

local item = table.deepcopy(data.raw["item"]["substation"])
item.name = SUBSTATION
item.icon, item.icon_size, item.icons = icon, 64, nil
item.subgroup, item.order = "energy", order
item.place_result = SUBSTATION
item.stack_size = 10

data:extend({
  substation, wreck, item,
  {
    type = "electric-pole",
    name = TURBINE .. "-cable",
    localised_name = {"entity-name." .. TURBINE},
    icon = "__solarpunk__/graphics/icons/offshore-wind-turbine.png",
    icon_size = 64,
    hidden = true,
    flags =
    {
      "not-on-map", "not-blueprintable", "not-deconstructable", "not-selectable-in-game", "not-upgradable",
      "not-in-kill-statistics", "placeable-off-grid", "hide-alt-info",
    },
    collision_box = {{-0.1, -0.1}, {0.1, 0.1}},
    collision_mask = {layers = {}},
    maximum_wire_distance = 0, -- the script lays its one cable, and no pole nearby joins it by itself
    auto_connect_up_to_n_wires = 0,
    supply_area_distance = 0.5, -- its own turbine, nothing else
    draw_copper_wires = false,
    draw_circuit_wires = false,
    connection_points = {{wire = {}, shadow = {}}},
  },
  {
    type = "recipe",
    name = SUBSTATION,
    enabled = false,
    energy_required = 10,
    ingredients =
    {
      {type = "item", name = "substation", amount = 4},
      {type = "item", name = "steel-plate", amount = 100},
      {type = "item", name = "processing-unit", amount = 5},
    },
    results = {{type = "item", name = SUBSTATION, amount = 1}},
  },
})
