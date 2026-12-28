-- What the player makes on Vulcanus of what lies about there (loaded only with Space Age): a floor and a lantern cast in the
-- foundry, and a hollow with the first plant. All three are of the planet's own basalt, and none needs a script.
--
-- Art: factorio-art, examples/basalt-and-ember and examples/hollow-and-moon.
local paved = require("prototypes.base.garden-paths")
local graphics = "__solarpunk__/graphics/"

local function item(name, amount) return {type = "item", name = name, amount = amount} end
local function lava(amount) return {type = "fluid", name = "lava", amount = amount} end

-- Basalt paving -----------------------------------------------------------------------------------

-- Lava and the stone that every load of molten metal leaves over, cast in slabs that keep the folds the lava set in. As good
-- underfoot as concrete, which takes water: that is dear on Vulcanus.
local concrete = data.raw.tile["concrete"]
paved({
  name = "solarpunk-basalt-paving",
  art = "basalt-paving",
  mask = "garden-floor-edge-mask",
  layer = 38,
  map_color = {62, 60, 62},
  order = "g[basalt-paving]",
  walking_speed = concrete.walking_speed_modifier,
  vehicle_friction = concrete.vehicle_friction_modifier,
  recipe = {energy = 10, count = 10, enabled = false, categories = {"metallurgy"}, ingredients = {lava(100), item("stone", 10)}},
})

-- Ember lantern -----------------------------------------------------------------------------------

-- A stone cast from lava that split as it cooled, its heart still glowing: always_on is the game's own switch. It needs no power, no air and no heat,
-- so it stands on space platforms and on Aquilo too. The ember breathes by itself: the game plays that without a script.
local name = "solarpunk-ember-lantern"
local path = graphics .. "entity/" .. name .. "/"
local gfx = require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-graphics")
local icon = graphics .. "icons/ember-lantern.png"

local lantern = table.deepcopy(data.raw["lamp"]["small-lamp"])
lantern.name = name
lantern.icon, lantern.icon_size, lantern.icons = icon, 64, nil
lantern.minable = {mining_time = 0.1, result = name}
lantern.next_upgrade = nil
lantern.corpse = "small-remnants"
lantern.impact_category = "stone"
lantern.resistances = {{type = "fire", percent = 100}}
lantern.energy_source = {type = "void"}
lantern.heating_energy = nil -- it is warm enough
lantern.always_on = true
lantern.circuit_connector, lantern.circuit_wire_max_distance = nil, 0 -- nothing to wire
lantern.light = {intensity = 0.7, size = 26, color = {1, 0.68, 0.38}} -- amber like its heart
lantern.light_when_colored = lantern.light
lantern.water_reflection = nil
for key, value in pairs(gfx(path)) do lantern[key] = value end

local lamp_item = table.deepcopy(data.raw["item"]["small-lamp"])
lamp_item.name = name
lamp_item.icon, lamp_item.icon_size, lamp_item.icons = icon, 64, nil
lamp_item.order = "a[light]-c[" .. name .. "]"
lamp_item.place_result = name

data:extend({
  lantern,
  lamp_item,
  {
    type = "recipe",
    name = name,
    categories = {"metallurgy"},
    enabled = false, -- prototypes/steps.lua opens it
    energy_required = 8,
    ingredients = {lava(100), item("calcite", 1), item("copper-plate", 4)}, -- calcite makes a melt run
    results = {item(name, 8)},
  },
})

-- Ash hollow --------------------------------------------------------------------------------------

-- One plant in a pit dug through the ash behind a half-ring of stones, after the vine pits of La Geria on Lanzarote. Only to look at.
-- Which plant it is comes by chance as it is placed; the game keeps that in the graphics variation, and so do blueprints.
name = "solarpunk-ash-hollow"
path = graphics .. "entity/" .. name .. "/"
gfx = require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-graphics")
icon = graphics .. "icons/ash-hollow.png"
local rock, stone = data.raw["simple-entity"]["big-volcanic-rock"], data.raw["item"]["stone"]

local hollow =
{
  type = "simple-entity-with-owner",
  name = name,
  icon = icon,
  icon_size = 64,
  flags = {"placeable-neutral", "player-creation"},
  rotated_sound = require("prototypes.quiet-turn"),
  minable = {mining_time = 0.3, result = name},
  max_health = 100,
  damaged_trigger_effect = table.deepcopy(rock.damaged_trigger_effect),
  dying_trigger_effect = table.deepcopy(rock.dying_trigger_effect),
  impact_category = "stone",
  resistances = {{type = "fire", percent = 100}},
  collision_box = {{-1.2, -1.2}, {1.2, 1.2}},
  selection_box = {{-1.5, -1.5}, {1.5, 1.5}},
  remove_decoratives = "true", -- as every building does
  render_layer = "object",
  random_variation_on_create = true,
  surface_conditions = {{property = "pressure", min = 4000, max = 4000}},
}
for key, value in pairs(gfx(path)) do hollow[key] = value end

data:extend({
  hollow,
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-t[solarpunk-planter-box]-c[" .. name .. "]", -- after the half-moon
    inventory_move_sound = stone.inventory_move_sound,
    pick_sound = stone.pick_sound,
    drop_sound = stone.drop_sound,
    place_result = name,
    stack_size = 50,
  },
  {
    type = "recipe",
    name = name,
    enabled = false, -- prototypes/steps.lua opens it
    energy_required = 2,
    ingredients = {item("solarpunk-garden-grass", 1), item("stone", 10), item("calcite", 1)}, -- lime for the planet's sour ground
    results = {item(name, 1)},
  },
})
