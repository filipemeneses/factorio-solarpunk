-- Restoration port: a landing pad with its own small drones, which water and plant the desert within
-- 55 tiles (a roboport's construction area) until it is grassland. scripts/restoration-port.lua
-- picks the places and changes the ground.
--
-- Vanilla's roboport can't take a fluid, so the port is a crafting machine with one fixed recipe
-- that turns water into nothing: each craft is one drone taking off. That way the engine meters the
-- water, the power and the pace. The drones are projectiles, which the engine flies by itself; they
-- are not robots and never join a robot network.
--
-- The art is a placeholder: vanilla's roboport and construction robot, tinted green.
local name = "solarpunk-restoration-port"
local flight = "solarpunk-restoration-flight"
local drone = "solarpunk-restoration-drone"
local roboport = "__base__/graphics/entity/roboport/"
local robot = data.raw["construction-robot"]["construction-robot"]
local TINT = {0.66, 1, 0.6}
local RADIUS = 55 -- also in scripts/restoration-port.lua

local icons = {{icon = "__base__/graphics/icons/roboport.png", icon_size = 64, tint = TINT}}

-- A copy of a vanilla animation in our tint, layers and all.
local function tinted(animation)
  local copy = table.deepcopy(animation)
  for _, layer in pairs(copy.layers or {copy}) do layer.tint = TINT end
  return copy
end

-- One leg of a flight, out or home. Only the way out does something where it lands.
local function leg(suffix, animation, shadow, action)
  return {
    type = "projectile", name = drone .. suffix,
    localised_name = {"entity-name." .. drone},
    flags = {"not-on-map"}, hidden = true,
    acceleration = 0, height = 1.5,
    animation = tinted(animation), shadow = table.deepcopy(shadow),
    action = action,
  }
end

-- What a drone looks like while it hovers and waters: one direction of the vanilla robot, raised to
-- the height it flies at, over its shadow on the ground.
local function hovering(animation, shadow)
  local body, below = tinted(animation), table.deepcopy(shadow)
  local layers = {below}
  for _, layer in pairs(body.layers or {body}) do
    layer.shift = {(layer.shift and layer.shift[1] or 0), (layer.shift and layer.shift[2] or 0) - 1.5}
    layers[#layers + 1] = layer
  end
  for _, layer in pairs(layers) do layer.direction_count = nil end
  return {type = "animation", name = drone .. "-hovering", layers = layers}
end

data:extend({
  {type = "recipe-category", name = flight},
  {
    type = "recipe",
    name = flight,
    categories = {flight},
    icon = "__base__/graphics/icons/construction-robot.png",
    icon_size = 64,
    subgroup = "logistic-network",
    hidden = true,
    hide_from_player_crafting = true,
    allow_productivity = false,
    allow_quality = false,
    auto_recycle = false,
    energy_required = 3,
    ingredients = {{type = "fluid", name = "water", amount = 25}},
    results = {},
  },
  {
    type = "assembling-machine",
    name = name,
    icons = icons,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.3, result = name},
    max_health = 400,
    dying_explosion = "medium-explosion",
    collision_box = {{-1.7, -1.7}, {1.7, 1.7}},
    selection_box = {{-2, -2}, {2, 2}},
    crafting_categories = {flight},
    crafting_speed = 1,
    fixed_recipe = flight,
    effect_receiver = {uses_beacon_effects = false},
    energy_usage = "200kW",
    energy_source = {type = "electric", usage_priority = "secondary-input"},
    fluid_boxes =
    {
      {
        production_type = "input",
        filter = "water",
        volume = 200,
        pipe_covers = pipecoverspictures(),
        -- Water runs through to whatever is on the other sides.
        pipe_connections =
        {
          {flow_direction = "input-output", direction = defines.direction.north, position = {-0.5, -1.5}},
          {flow_direction = "input-output", direction = defines.direction.east, position = {1.5, -0.5}},
          {flow_direction = "input-output", direction = defines.direction.south, position = {-0.5, 1.5}},
          {flow_direction = "input-output", direction = defines.direction.west, position = {-1.5, -0.5}},
        },
      },
    },
    radius_visualisation_specification =
    {
      sprite =
      {
        filename = "__base__/graphics/entity/electric-mining-drill/electric-mining-drill-radius-visualization.png",
        size = 10,
        tint = {0.5, 1, 0.45},
      },
      distance = RADIUS,
    },
    graphics_set =
    {
      animation = {layers =
      {
        {filename = roboport .. "roboport-shadow.png", width = 294, height = 201, scale = 0.5, shift = util.by_pixel(28.5, 9.25), draw_as_shadow = true},
        {filename = roboport .. "roboport-base.png", width = 228, height = 277, scale = 0.5, shift = util.by_pixel(2, -2.25), tint = TINT},
        {filename = roboport .. "roboport-base-patch.png", width = 138, height = 100, scale = 0.5, shift = util.by_pixel(1.5, -5), tint = TINT},
        {filename = roboport .. "roboport-door-up.png", width = 97, height = 38, scale = 0.5, shift = util.by_pixel(-0.25, -39.5), tint = TINT},
        {filename = roboport .. "roboport-door-down.png", width = 97, height = 41, scale = 0.5, shift = util.by_pixel(-0.25, -19.75), tint = TINT},
      }},
    },
    impact_category = "metal",
    working_sound =
    {
      sound = {filename = "__base__/sound/roboport-working.ogg", volume = 0.4, audible_distance_modifier = 0.75},
      max_sounds_per_prototype = 3,
    },
  },
  leg("", robot.in_motion, robot.shadow_in_motion, {
    type = "direct",
    action_delivery = {type = "instant", target_effects = {{type = "script", effect_id = drone}}},
  }),
  leg("-home", robot.in_motion, robot.shadow_in_motion),
  hovering(robot.idle, robot.shadow_idle),
  -- The water it sprays: the seed bomb's pollen speck, in blue.
  {
    type = "optimized-particle", name = drone .. "-water",
    life_time = 40, fade_away_duration = 15, movement_modifier = 0.97,
    pictures = {{filename = "__solarpunk__/graphics/seed-bomb/pollen.png", size = 32, scale = 0.45, tint = {0.45, 0.75, 1, 0.9}}},
  },
  {
    type = "item",
    name = name,
    icons = icons,
    subgroup = "logistic-network",
    order = "c[signal]-s[" .. name .. "]", -- after the roboport
    place_result = name,
    stack_size = 10,
  },
  -- Placeholder recipe (DESIGN.md): the drones come with the port.
  {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = 5,
    ingredients =
    {
      {type = "item", name = "flying-robot-frame", amount = 10},
      {type = "item", name = "steel-plate", amount = 20},
      {type = "item", name = "pipe", amount = 10},
      {type = "item", name = "solarpunk-garden-grass", amount = 20},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
  {
    type = "technology",
    name = name,
    icons = {{icon = "__base__/graphics/technology/construction-robotics.png", icon_size = 256, tint = TINT}},
    effects = {{type = "unlock-recipe", recipe = name}},
    -- A prerequisite another mod removed is left out rather than breaking the load.
    prerequisites = data.raw["technology"]["robotics"] and {"robotics"} or nil,
    unit =
    {
      count = 150,
      ingredients =
      {
        {"automation-science-pack", 1},
        {"logistic-science-pack", 1},
        {"chemical-science-pack", 1},
      },
      time = 30,
    },
  },
})
