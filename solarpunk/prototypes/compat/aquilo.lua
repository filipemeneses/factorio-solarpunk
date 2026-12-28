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
lantern.corpse = name .. "-remnants"
lantern.energy_source = {type = "void"}
lantern.heating_energy = nil
lantern.always_on = true
lantern.circuit_connector, lantern.circuit_wire_max_distance = nil, 0 -- nothing to wire
-- Clear ice lets its light run far: wider than the other two lanterns', weaker than a small lamp's. Amber close by, cold farther out. The game gives every light of
-- one lamp the colour of the first, so the amber one goes with the flame below. The wide one is nearly white, or Aquilo's night colours make a rainbow of it.
lantern.light = {intensity = 0.7, size = 34, color = {0.75, 0.88, 1}}
lantern.light_when_colored = lantern.light
lantern.water_reflection = nil
lantern.surface_conditions = {{property = "pressure", min = 10}}
local look, broken = require(folder .. name .. "-graphics")(folder)
for key, value in pairs(look) do lantern[key] = value end
table.insert(lantern.stateless_visualisation, {count = 1, light = {intensity = 0.45, size = 9, color = {1, 0.5, 0.15}}})

local remains = table.deepcopy(data.raw["corpse"]["small-remnants"])
remains.name = name .. "-remnants"
remains.localised_name = {"remnant-name", {"entity-name." .. name}} -- the game's own words
remains.icon, remains.icon_size, remains.icons = icon, 64, nil
remains.order = remains.order .. "-i[" .. name .. "]"
remains.animation = broken

local burst = table.deepcopy(data.raw["explosion"]["lamp-explosion"]) -- a lamp's, without the metal: what flies is clear
burst.name = name .. "-explosion"
burst.localised_name = {"dying-explosion-name", {"entity-name." .. name}}
burst.icon, burst.icon_size, burst.icons = icon, 64, nil
table.remove(burst.created_effect.action_delivery.target_effects, 1)
lantern.dying_explosion = burst.name

local held = table.deepcopy(data.raw["item"]["small-lamp"])
held.name = name
held.icon, held.icon_size, held.icons = icon, 64, nil
held.order = "a[light]-e[" .. name .. "]"
held.place_result = name

data:extend({
  lantern,
  remains,
  burst,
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
