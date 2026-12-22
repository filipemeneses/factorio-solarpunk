-- Beeswax lantern: a candle under a tin hood. It lights itself at dusk like a small lamp, needs no power or
-- wires, and never burns out. Its light is warmer than a small lamp's and reaches less far.
-- Art: factorio-art examples/beehive. The recipe is a placeholder.

local name = "solarpunk-beeswax-lantern"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local icon = "__solarpunk__/graphics/icons/beeswax-lantern.png"
local candlelight = {1, 0.62, 0.28}

local lantern = table.deepcopy(data.raw["lamp"]["small-lamp"])
lantern.name = name
lantern.icon, lantern.icon_size, lantern.icons = icon, 64, nil
lantern.minable = {mining_time = 0.1, result = name}
lantern.next_upgrade = nil
lantern.max_health = 60
lantern.corpse = "small-remnants"
lantern.dying_explosion = "wooden-chest-explosion"
lantern.impact_category = "wood"
lantern.collision_box = {{-0.25, -0.25}, {0.25, 0.25}}
lantern.drawing_box_vertical_extension = 0.6
lantern.energy_source = {type = "void"}
lantern.heating_energy = nil -- a flame doesn't freeze
lantern.circuit_connector, lantern.circuit_wire_max_distance = nil, 0 -- nothing to wire
lantern.light = {intensity = 0.65, size = 22, color = candlelight}
lantern.light_when_colored = lantern.light
lantern.water_reflection = nil
lantern.picture_off =
{
  layers =
  {
    {filename = path .. "lantern.png", priority = "high", width = 64, height = 104, scale = 0.5, shift = util.by_pixel(0, -10)},
    {filename = path .. "shadow.png", priority = "high", width = 128, height = 72, scale = 0.5, shift = util.by_pixel(16, -2), draw_as_shadow = true},
  },
}
lantern.picture_on = -- the flame, and its light on the wax and the posts
{
  filename = path .. "glow.png", priority = "high", width = 64, height = 104, scale = 0.5, shift = util.by_pixel(0, -10),
  draw_as_glow = true, blend_mode = "additive",
}

local item = table.deepcopy(data.raw["item"]["small-lamp"])
item.name = name
item.icon, item.icon_size, item.icons = icon, 64, nil
item.order = "a[light]-b[" .. name .. "]"
item.place_result = name

data:extend({
  lantern,
  item,
  {
    type = "recipe",
    name = name,
    energy_required = 2,
    ingredients =
    {
      {type = "item", name = "solarpunk-beeswax", amount = 1},
      {type = "item", name = "wood", amount = 4},
      {type = "item", name = "iron-plate", amount = 2},
    },
    results = {{type = "item", name = name, amount = 4}},
  },
})
