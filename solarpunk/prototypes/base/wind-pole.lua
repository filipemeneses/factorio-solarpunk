-- Wind pole: a big electric pole with a small wind rotor on top. It carries power as far as a big
-- pole and adds a little of its own whenever the wind blows.
--
-- The pole is an ordinary electric pole (four directions, like vanilla's big pole). The rotor is a
-- hidden electric-energy-interface that scripts/wind-pole.lua places at the pole's position: it
-- sits inside the pole's own supply area, so it feeds the pole's network, and it draws the rotor
-- animation over the pole. The script sets its output from a shared, slowly changing wind.
--
-- Art: factorio-art examples/wind-pole (graphics.lua there is copied as is).

-- Every planet's share of the wind, for all that follows it (scripts/wind.lua).
data:extend({{type = "mod-data", name = "solarpunk-winds", data = table.deepcopy(require("scripts.wind").PLANETS)}})

local graphics = require("__solarpunk__/graphics/entity/solarpunk-wind-pole/solarpunk-wind-pole-graphics")

local name = "solarpunk-wind-pole"
local icon = "__solarpunk__/graphics/icons/wind-pole.png"

-- Most a rotor gives in full wind. Placeholder, balanced in DESIGN.md later.
local max_power = "30kW"

local pole = table.deepcopy(data.raw["electric-pole"]["big-electric-pole"])
pole.name = name
pole.icon = icon
pole.icon_size = 64
pole.icons = nil
pole.minable = {mining_time = 0.1, result = name}
pole.next_upgrade = nil
pole.corpse = name .. "-remnants"
pole.pictures = graphics.pictures
pole.connection_points = graphics.connection_points
pole.water_reflection = graphics.water_reflection
pole.drawing_box_vertical_extension = 4.2

local remnants = table.deepcopy(data.raw["corpse"]["big-electric-pole-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"entity-name." .. remnants.name} -- the copy carries the vanilla pole's
remnants.icon = icon
remnants.icon_size = 64
remnants.icons = nil
remnants.animation = graphics.remnants -- the shadow
remnants.animation_overlay = graphics.remnants_overlay -- the tower that still stands, before or behind what is near it

local rotor =
{
  type = "electric-energy-interface",
  name = name .. "-rotor",
  icon = icon,
  icon_size = 64,
  hidden = true,
  flags =
  {
    "not-on-map", "not-blueprintable", "not-deconstructable", "not-selectable-in-game",
    "not-upgradable", "placeable-off-grid", "not-flammable", "hide-alt-info",
  },
  max_health = 100,
  collision_box = {{-0.1, -0.1}, {0.1, 0.1}},
  collision_mask = {layers = {}},
  gui_mode = "none",
  allow_copy_paste = false,
  energy_source =
  {
    type = "electric",
    usage_priority = "primary-output",
    -- Room for the better poles, whose rotors make more: the rotor itself is always of normal quality.
    buffer_capacity = "10kJ",
    output_flow_limit = "10MW",
    render_no_power_icon = false,
    render_no_network_icon = false,
  },
  energy_production = max_power,
  energy_usage = "0kW",
  animation = graphics.rotor,
  continuous_animation = true,
  render_layer = "higher-object-under", -- over the pole body: the frames already hold the pole out
}

local item = table.deepcopy(data.raw["item"]["big-electric-pole"])
item.name = name
item.icon = icon
item.icon_size = 64
item.icons = nil
item.place_result = name
item.order = "a[energy]-c[big-electric-pole]-s[" .. name .. "]"

-- Recipe confirmed by the user (DESIGN.md): a big pole, gears for the hub and copper for the generator.
local recipe =
{
  type = "recipe",
  name = name,
  enabled = false,
  energy_required = 1,
  ingredients =
  {
    {type = "item", name = "big-electric-pole", amount = 1},
    {type = "item", name = "iron-gear-wheel", amount = 5},
    {type = "item", name = "copper-cable", amount = 10},
  },
  results = {{type = "item", name = name, amount = 1}},
}

data:extend({pole, remnants, rotor, item, recipe})
