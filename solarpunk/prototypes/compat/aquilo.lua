-- What the player makes on Aquilo of its ice (loaded only with Space Age): a floor and a lantern that shine without power, wires or heat, and the northern lights
-- that wake in the floor under every step. None of it needs a script.
--
-- Art: factorio-art, examples/ice-lantern and examples/ice-path.
local paved = require("prototypes.base.garden-paths")
local graphics = "__solarpunk__/graphics/"

local function item(name, amount) return {type = "item", name = name, amount = amount} end

-- Lit ice path ------------------------------------------------------------------------------------

-- One solid sheet, as if water had frozen there, with lights frozen in. As good underfoot as concrete, and lit by the game's own light layer for tiles, so there is no lamp in it.
-- It is ice: what melts the planet's ice melts it too, so machines, belts and pipes need concrete here as well. And it is cold already, so it has no
-- frozen twin: Aquilo never covers it with snow.
local concrete, ice = data.raw.tile["concrete"], data.raw.tile["ice-rough"]
paved({
  name = "solarpunk-ice-path",
  art = "ice-path",
  pieces = 8, -- a crack one knows again must not come back within sight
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
path.decorative_removal_probability = 1 -- the planet's stones may lie on ice, so they would stay on this one too: it is laid clean, as the ice platform is
for _, sound in ipairs{"walking_sound", "landing_steps_sound", "driving_sound"} do path[sound] = table.deepcopy(ice[sound]) end

-- Its answer to a footstep: a curtain of green light that opens from under the foot, and behind it a wider veil, turquoise into violet, that lives longer. So a trail
-- turns from green to violet as it fades, and is gone seven seconds later. The game drops a particle where a foot comes down (prototypes/final/ice-path-steps.lua tells
-- every character so), and where that lands the lights begin, each somewhere in its loop. By day they add to the floor; in the dark they light it too.
-- A step wakes none within half a tile of a young one: what lies there unseen for four seconds is in its way. Otherwise a crowd in one lane, or somebody who
-- walks to and fro, would add up to a white bar with the ice gone under it.
local function aurora(name, width, height, how)
  -- Drawn softly, or a crowd's steps add up to white. But a light must be plain "additive": with any other blend mode the game paints it by day as well.
  local function lay(light)
    return {
      filename = graphics .. "entity/solarpunk-ice-path-aurora/" .. name .. ".png", width = width, height = height, frame_count = 64, line_length = 8,
      animation_speed = 0.25, blend_mode = light and "additive" or "additive-soft", draw_as_light = light,
    }
  end
  local smoke = {
    type = "trivial-smoke", name = "solarpunk-ice-path-" .. name, animation = {layers = {lay(), lay(), lay(true), lay(true)}}, color = {1, 1, 1, 1},
    render_layer = "ground-layer-1", cyclic = true, affected_by_wind = false, movement_slow_down_factor = 0, show_when_smoke_off = true,
  }
  for key, value in pairs(how) do smoke[key] = value end
  return smoke
end
local CURTAIN = aurora("curtain", 144, 128, {duration = 270, fade_in_duration = 4, fade_away_duration = 245, start_scale = 0.75, end_scale = 1.05, spread_duration = 40})
local VEIL = aurora("veil", 176, 160, {duration = 420, fade_in_duration = 40, fade_away_duration = 350, start_scale = 0.7, end_scale = 1.15, spread_duration = 120})
data:extend({
  CURTAIN,
  VEIL,
  {type = "collision-layer", name = "solarpunk_step_light"},
  {
    type = "corpse", name = "solarpunk-ice-path-lit", localised_name = {"tile-name.solarpunk-ice-path"}, icon = graphics .. "icons/ice-path.png", hidden = true,
    flags = {"not-on-map", "placeable-off-grid"},
    collision_box = {{-0.29, -0.29}, {0.29, 0.29}}, collision_mask = {layers = {solarpunk_step_light = true}},
    time_before_removed = 240, -- a corpse only waits for its end: an explosion, updated every tick, cost 4 us for each person who walks
    created_effect = {type = "direct", action_delivery = {type = "instant", source_effects = {
      {type = "create-trivial-smoke", smoke_name = CURTAIN.name, starting_frame_deviation = 64},
      {type = "create-trivial-smoke", smoke_name = VEIL.name, starting_frame_deviation = 64},
    }}},
  },
  {
    type = "optimized-particle", name = "solarpunk-ice-path-step", life_time = 30, vertical_acceleration = -0.01,
    pictures = {{filename = "__core__/graphics/empty.png", size = 1}}, -- without one the game crashes at the first step
    ended_on_ground_trigger_effect = {type = "create-entity", entity_name = "solarpunk-ice-path-lit", check_buildability = true},
  },
})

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
lantern.light = {intensity = 0.6, size = 34, color = {0.78, 0.9, 1}}
lantern.light_when_colored = lantern.light
lantern.water_reflection = nil
lantern.surface_conditions = {{property = "pressure", min = 10}}
local look, broken = require(folder .. name .. "-graphics")(folder)
for key, value in pairs(look) do lantern[key] = value end
table.insert(lantern.stateless_visualisation, {count = 1, light = {intensity = 0.5, size = 14, color = {1, 0.6, 0.28}}})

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
