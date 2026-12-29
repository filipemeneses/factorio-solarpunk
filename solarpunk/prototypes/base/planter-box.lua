-- Planter box: a raised bed that drinks water, cleans a little air and turns the ground round it into
-- garden grass: the way to start a garden. Without water, or where the air is too dirty for vanilla
-- trees, it dries out, and it recovers by itself.
-- scripts/planter-box.lua does all that, and picks the look (green, wilting or dry) from `pictures`.
-- The player picks what grows in it, in the window of scripts/planter-window.lua: it is only for show.
-- Art comes from factorio-art, examples/planter-box.
local plantings = require("prototypes.base.plantings")
local name = "solarpunk-planter-box"
local icon = "__solarpunk__/graphics/icons/planter-box.png"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local garden = require("prototypes.base.planter-garden")

local function look(stem, planting)
  local first = not planting or planting == plantings[1]
  local shadow = first and "shadow-" or planting .. "-shadow-"
  return {layers =
  {
    {filename = path .. shadow .. stem .. ".png", width = 256, height = 256, scale = 0.5, draw_as_shadow = true},
    first and {filename = path .. "planter-" .. stem .. ".png", width = 144, height = 144, scale = 0.5}
      or {filename = path .. planting .. "-" .. stem .. ".png", width = 144, height = 176, scale = 0.5, shift = {0, -0.25}},
  }}
end

local pictures, buttons = {}, {}
for _, planting in ipairs(plantings) do
  for _, stem in ipairs({"green", "wilting", "dry"}) do pictures[#pictures + 1] = look(stem, planting) end
  buttons[#buttons + 1] =
  {
    type = "sprite",
    name = "solarpunk-planting-" .. planting,
    filename = "__solarpunk__/graphics/gui/planting-" .. planting .. ".png",
    size = 64,
    flags = {"gui-icon"},
  }
end
data:extend(buttons)

-- The game has no window for this kind of entity, so the script listens to the game's own controls.
for action, control in pairs({open = "open-gui", copy = "copy-entity-settings", paste = "paste-entity-settings"}) do
  data:extend({{type = "custom-input", name = name .. "-" .. action, key_sequence = "", linked_game_control = control}})
end

data:extend({
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    rotated_sound = require("prototypes.quiet-turn"),
    minable = {mining_time = 0.3, result = name},
    max_health = 200,
    dying_explosion = "medium-explosion",
    collision_box = {{-0.85, -0.85}, {0.85, 0.85}},
    selection_box = {{-1, -1}, {1, 1}},
    render_layer = "object",
    random_variation_on_create = false,
    pictures = pictures,
    custom_tooltip_fields =
    {
      {name = {"solarpunk.absorbs-pollution"}, value = {"solarpunk.per-minute", tostring(garden.absorbs)}},
      {name = {"solarpunk.absorbs-together"}, value = {"solarpunk.per-minute", tostring(garden.chunk_absorbs)}},
      {name = {"solarpunk.drinks-water"}, value = {"solarpunk.per-second", tostring(garden.drinks)}},
      {name = {"solarpunk.garden-reach"}, value = {"solarpunk.tiles", tostring(garden.reach)}},
    },
    -- The circle its garden fills.
    radius_visualisation_specification =
    {
      sprite = {filename = path .. "survey-grid.png", size = garden.reach * 96},
      distance = garden.reach, draw_on_selection = false, -- the script colours the same cells on hover
    },
  },
  -- The game's fluids need a kind of entity that can't show plants or their choice, so each box has a
  -- hidden tank on the same spot, put there by scripts/planter-box.lua. Its connections sit where the
  -- rainwater collector's do, and only join a collector or another box right beside it: no pipe fits.
  {
    type = "storage-tank",
    name = name .. "-water",
    localised_name = {"entity-name." .. name},
    icon = icon,
    icon_size = 64,
    hidden = true,
    hidden_in_factoriopedia = true,
    flags = {"placeable-off-grid", "not-on-map", "not-blueprintable", "not-deconstructable", "not-repairable", "hide-alt-info"},
    selectable_in_game = false,
    max_health = 200,
    collision_box = {{-0.85, -0.85}, {0.85, 0.85}},
    collision_mask = {layers = {}},
    fluid_box =
    {
      volume = 100,
      filter = "water",
      pipe_connections = -- no arrows either
      {
        {direction = defines.direction.north, position = {-0.5, -0.5}, connection_category = garden.connection, hide_connection_info = true},
        {direction = defines.direction.east, position = {0.5, -0.5}, connection_category = garden.connection, hide_connection_info = true},
        {direction = defines.direction.south, position = {-0.5, 0.5}, connection_category = garden.connection, hide_connection_info = true},
        {direction = defines.direction.west, position = {-0.5, -0.5}, connection_category = garden.connection, hide_connection_info = true},
        -- Collectors can be turned, and then their pipes stand at the other half of a side.
        {direction = defines.direction.north, position = {0.5, -0.5}, connection_category = garden.turned.north, hide_connection_info = true},
        {direction = defines.direction.east, position = {0.5, 0.5}, connection_category = garden.turned.east, hide_connection_info = true},
        {direction = defines.direction.south, position = {0.5, 0.5}, connection_category = garden.turned.south, hide_connection_info = true},
        {direction = defines.direction.west, position = {-0.5, 0.5}, connection_category = garden.turned.west, hide_connection_info = true},
      },
    },
    window_bounding_box = {{0, 0}, {0, 0}},
    flow_length_in_ticks = 360,
  },
  -- Up to 0.0.8 the planter box was an irrigated assembling machine, and an entity can't change type.
  -- migrations/solarpunk-0.0.9.json gives those boxes this name, so that saves keep them, and
  -- scripts/planter-box.lua turns each into the box above as the save loads.
  {
    type = "assembling-machine",
    name = name .. "-irrigated",
    localised_name = {"entity-name." .. name},
    icon = icon,
    icon_size = 64,
    hidden = true,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.3, result = name},
    placeable_by = {item = name, count = 1},
    max_health = 200,
    collision_box = {{-0.85, -0.85}, {0.85, 0.85}},
    selection_box = {{-1, -1}, {1, 1}},
    crafting_categories = {"crafting"},
    crafting_speed = 1,
    energy_usage = "1W",
    energy_source = {type = "void"},
    graphics_set = {animation = look("green")},
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-t[solarpunk-planter-box]",
    place_result = name,
    stack_size = 50,
  },
  {
    type = "recipe",
    name = name,
    energy_required = 2,
    ingredients =
    {
      {type = "item", name = "wood", amount = 8},
      {type = "item", name = "stone-brick", amount = 4},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
