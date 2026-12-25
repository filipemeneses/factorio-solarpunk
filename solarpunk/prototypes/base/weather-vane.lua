-- Weather vane: a log post that reads the weather and sends it to the circuit network. It is a constant combinator, so
-- wires, blueprints and Alt mode are the game's. scripts/weather-vane.lua sets its values, and turns its arrow and cups.
--
-- Art: factorio-art examples/weather-vane (build_vane.py, then pack.py, which also writes the -graphics.lua).

local NAME = "solarpunk-weather-vane"
local path = "__solarpunk__/graphics/entity/" .. NAME .. "/"
local gfx = require(path .. NAME .. "-graphics")
local icon = "__solarpunk__/graphics/icons/weather-vane.png"
local chest = data.raw["container"]["wooden-chest"]
local combinator = data.raw["constant-combinator"]["constant-combinator"]
local item = data.raw["item"]["constant-combinator"]

local function picture(key, more)
  local g = gfx[key]
  local layer =
  {
    filename = path .. key .. ".png", priority = "high", width = g.width, height = g.height, line_length = g.line_length,
    shift = g.shift, scale = 0.5, draw_as_shadow = key:find("shadow") ~= nil or nil,
  }
  for k, v in pairs(more or {}) do layer[k] = v end
  return layer
end

local vane = table.deepcopy(combinator)
vane.name = NAME
vane.icon, vane.icon_size, vane.icons = icon, 64, nil
vane.minable = {mining_time = 0.2, result = NAME}
vane.max_health = 100
vane.corpse = NAME .. "-remnants"
vane.dying_explosion = chest.dying_explosion
vane.damaged_trigger_effect = table.deepcopy(chest.damaged_trigger_effect)
vane.impact_category = "wood"
vane.fast_replaceable_group = nil
vane.next_upgrade = nil
vane.allow_copy_paste = false -- its script sets what it sends
vane.collision_box = {{-0.3, -0.3}, {0.3, 0.3}}
vane.selection_box = {{-0.5, -1.3}, {0.5, 0.4}}
vane.drawing_box_vertical_extension = 2.6
vane.sprites = {layers = {picture("post-shadow"), picture("post")}}
vane.activity_led_sprites = {filename = "__core__/graphics/empty.png", size = 1}
vane.activity_led_light = nil
vane.activity_led_light_offsets = {{0, 0}, {0, 0}, {0, 0}, {0, 0}}
vane.icon_draw_specification = {shift = {0, -0.55}, scale = 0.6}
vane.water_reflection = nil
vane.circuit_wire_connection_points = {}
for i = 1, 4 do -- the two terminals on the box, whichever way it was turned
  vane.circuit_wire_connection_points[i] =
  {
    wire = {red = {-0.06, -1.0}, green = {0.06, -1.0}},
    shadow = {red = {1.25, -0.03}, green = {1.37, -0.03}},
  }
end

local wreck = table.deepcopy(data.raw["corpse"]["wooden-chest-remnants"])
wreck.name = NAME .. "-remnants"
wreck.localised_name = nil
wreck.icon, wreck.icon_size, wreck.icons = icon, 64, nil
wreck.order = wreck.order .. "-v[" .. NAME .. "]"
wreck.animation = {}
for i = 1, 3 do -- the game picks one
  wreck.animation[i] = {layers = {}}
  for k, key in pairs({"wreck-shadow", "wreck"}) do
    wreck.animation[i].layers[k] = picture(key, {direction_count = 1, line_length = 1, x = (i - 1) * gfx[key].width})
  end
end

data:extend({
  vane,
  wreck,
  {
    type = "item",
    name = NAME,
    icon = icon,
    icon_size = 64,
    subgroup = item.subgroup,
    order = item.order .. "-v[" .. NAME .. "]",
    inventory_move_sound = item.inventory_move_sound,
    pick_sound = item.pick_sound,
    drop_sound = item.drop_sound,
    place_result = NAME,
    stack_size = 50,
  },
  {
    type = "recipe",
    name = NAME,
    enabled = false,
    energy_required = 1,
    ingredients =
    {
      {type = "item", name = "wood", amount = 4},
      {type = "item", name = "copper-plate", amount = 4},
      {type = "item", name = "iron-gear-wheel", amount = 2},
      {type = "item", name = "electronic-circuit", amount = 2},
    },
    results = {{type = "item", name = NAME, amount = 1}},
  },
})
require("prototypes.unlock")("circuit-network", NAME)

for _, end_ in pairs({"", "-shadow"}) do
  local cups, turning = picture("cups" .. end_, {frame_count = 12}), picture("vane" .. end_, {direction_count = 64, frame_count = 1})
  cups.type, cups.name = "animation", NAME .. "-cups" .. end_
  turning.type, turning.name = "rotated-animation", NAME .. "-vane" .. end_
  data:extend({cups, turning})
end

for i, signal in ipairs({"wind", "daylight", "pollution"}) do
  data:extend({{
    type = "virtual-signal",
    name = "solarpunk-signal-" .. signal,
    icon = "__solarpunk__/graphics/icons/signals/" .. signal .. ".png",
    icon_size = 64,
    subgroup = "virtual-signal",
    order = "z[solarpunk]-" .. i,
  }})
end
