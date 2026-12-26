-- Lamp-post pole: a timber pole with an LED floodlight in a sheet-metal hood. It wires like a medium
-- electric pole and lights the ground around it at night, as brightly as a vanilla small lamp.
--
-- The floodlight is the pole's own light (ElectricPolePrototype.light and active_picture), which the
-- game draws while the pole is wired to any network. So there is no hidden lamp, no script, and it
-- draws no power. The light on the ground and the pole goes into the light map only, which shows nothing
-- by day. The LED face is a glow, as a light only shows the dark LEDs under it. A glow shows by day too,
-- and a pole has no way to switch it off then.
--
-- Art: factorio-art examples/lamp-post-pole (wire points from its wire_points.json, tiles, y down;
-- finish.py there prints where the LED face lies in the glow sheet).


local name = "solarpunk-lamp-post-pole"
local gfx = "__solarpunk__/graphics/entity/" .. name .. "/" .. name
local icon = "__solarpunk__/graphics/icons/lamp-post-pole.png"
local led_white = {1.0, 0.95, 0.88} -- neutral LED white, a touch warmer than the small lamp's

local function sheet(suffix, extra)
  extra = extra or {}
  extra.priority = extra.priority or "extra-high"
  extra.scale = 0.5
  return util.sprite_load(gfx .. suffix, extra)
end

local pole = table.deepcopy(data.raw["electric-pole"]["medium-electric-pole"])
pole.name = name
pole.icon = icon
pole.icon_size = 64
pole.icons = nil
pole.minable = {mining_time = 0.1, result = name}
pole.next_upgrade = nil
pole.corpse = name .. "-remnants"
pole.dying_explosion = "small-electric-pole-explosion" -- it is timber too, and splinters
pole.impact_category = "wood"
pole.water_reflection = -- from art/reflection.py
{
  pictures = {filename = gfx .. "-reflection.png", priority = "extra-high", variation_count = 1, width = 12, height = 28, shift = {-0.156, 1.875}, scale = 5},
  rotate = false,
  orientation_to_variation = false,
}
pole.drawing_box_vertical_extension = 2.6
pole.pictures =
{
  layers =
  {
    sheet("-base", {direction_count = 1}),
    sheet("-shadow", {direction_count = 1, draw_as_shadow = true}),
  },
}
pole.connection_points =
{
  {
    wire = {copper = {0.0, -3.057}, red = {0.28, -2.965}, green = {-0.28, -2.965}},
    shadow = {copper = {3.796, 0.006}, red = {3.967, 0.010}, green = {3.407, 0.010}},
  },
}
pole.active_picture =
{
  layers =
  {
    sheet("-glow", {draw_as_light = true, blend_mode = "additive"}),
    { -- the LED face, cut out of the same sheet
      filename = gfx .. "-glow.png", priority = "extra-high", x = 3, y = 2, width = 19, height = 6, scale = 0.5,
      shift = util.by_pixel(-9.75, -78), draw_as_glow = true, blend_mode = "additive",
    },
  },
}
-- The small lamp's intensity and size; the shift puts the light on the ground under the floodlight.
pole.light = {type = "basic", intensity = 0.9, size = 40, color = led_white, shift = {-0.30, 0.167}}

local remnants = table.deepcopy(data.raw["corpse"]["medium-electric-pole-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"remnant-name", {"entity-name." .. name}} -- the game's own words
remnants.icon = icon
remnants.icon_size = 64
remnants.icons = nil
remnants.animation = sheet("-remnants", {direction_count = 1})
remnants.animation_overlay = nil

local item = table.deepcopy(data.raw["item"]["medium-electric-pole"])
item.name = name
item.icon = icon
item.icon_size = 64
item.icons = nil
item.place_result = name
item.order = "a[energy]-b[medium-electric-pole]-s[" .. name .. "]"

-- Recipe confirmed by the user (DESIGN.md): timber, a lamp, some cable, and the medium pole's two steel plates.
local recipe =
{
  type = "recipe",
  name = name,
  enabled = false,
  energy_required = 0.5,
  ingredients =
  {
    {type = "item", name = "wood", amount = 4},
    {type = "item", name = "steel-plate", amount = 2},
    {type = "item", name = "small-lamp", amount = 1},
    {type = "item", name = "copper-cable", amount = 2},
  },
  results = {{type = "item", name = name, amount = 1}},
}

data:extend({pole, remnants, item, recipe})
