-- What the player makes on Aquilo of its ice (loaded only with Space Age): a floor and a lantern that shine without power, wires or heat. Neither needs a script.
--
-- Art: factorio-art, examples/ice-lantern and examples/ice-path.
local paved = require("prototypes.base.garden-paths")
local graphics = "__solarpunk__/graphics/"

local function item(name, amount) return {type = "item", name = name, amount = amount} end

-- Lit ice path ------------------------------------------------------------------------------------

-- Blocks sawn from ice with a light frozen in. As good underfoot as concrete, and lit by the game's own light layer for tiles, so there is no lamp in it.
-- It is ice: what melts the planet's ice melts it too, so machines, belts and pipes need concrete here as well. And it is cold already, so it has no
-- frozen twin: the one floor that Aquilo doesn't cover with snow.
local concrete, ice = data.raw.tile["concrete"], data.raw.tile["ice-rough"]
paved({
  name = "solarpunk-ice-path",
  art = "ice-path",
  mask = "garden-floor-edge-mask",
  layer = 29,
  map_color = {128, 160, 190},
  order = "i[ice-path]",
  walking_speed = concrete.walking_speed_modifier,
  vehicle_friction = concrete.vehicle_friction_modifier,
  glows = true,
  freezes = false,
  recipe = {energy = 1, count = 10, enabled = false, ingredients = {item("ice", 10), item("small-lamp", 1)}},
})
local path = data.raw.tile["solarpunk-ice-path"]
path.collision_mask = table.deepcopy(ice.collision_mask)
for _, sound in ipairs{"walking_sound", "landing_steps_sound", "driving_sound"} do path[sound] = table.deepcopy(ice[sound]) end

-- Ice lantern -------------------------------------------------------------------------------------

-- A candle in a shell of ice, as Finns freeze them in a bucket. It burns day and night (always_on is the game's own switch) and needs no heat: ice is
-- what keeps the wind off it. The flame wants air, as the beeswax lantern's does.
local name = "solarpunk-ice-lantern"
local folder = graphics .. "entity/" .. name .. "/"
local icon = graphics .. "icons/ice-lantern.png"
local small = data.raw["lamp"]["small-lamp"]

local lantern = table.deepcopy(small)
lantern.name = name
lantern.icon, lantern.icon_size, lantern.icons = icon, 64, nil
lantern.minable = {mining_time = 0.1, result = name}
lantern.next_upgrade = nil
lantern.max_health = 60
lantern.corpse = "small-remnants"
lantern.energy_source = {type = "void"}
lantern.heating_energy = nil
lantern.always_on = true
lantern.circuit_connector, lantern.circuit_wire_max_distance = nil, 0 -- nothing to wire
lantern.light = {{intensity = 0.6, size = 16, color = {1, 0.66, 0.34}}, {intensity = 0.5, size = 34, color = {0.62, 0.8, 1}}}
lantern.light_when_colored = lantern.light
lantern.water_reflection = nil
lantern.surface_conditions = {{property = "pressure", min = 10}}
for key, value in pairs(require(folder .. name .. "-graphics")(folder)) do lantern[key] = value end

local held = table.deepcopy(data.raw["item"]["small-lamp"])
held.name = name
held.icon, held.icon_size, held.icons = icon, 64, nil
held.order = "a[light]-e[" .. name .. "]"
held.place_result = name

data:extend({
  lantern,
  held,
  {
    type = "recipe",
    name = name,
    enabled = false, -- opened by a step: prototypes/steps.lua
    energy_required = 4,
    ingredients = {item("ice", 8), item("solarpunk-beeswax", 1)},
    results = {item(name, 8)},
  },
})
