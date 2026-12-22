-- Planter box: a raised bed that cleans a little air and needs nothing: no water, no power.
-- Where the air is too dirty for vanilla trees it dries out, and it recovers when the air clears.
-- scripts/planter-box.lua does both, and picks the look (green, wilting or dry) from `pictures`.
-- The player picks what grows in it, in the window of scripts/planter-window.lua: it is only for show.
-- Art comes from factorio-art, examples/planter-box.
local unlock = require("prototypes.unlock")
local plantings = require("prototypes.base.plantings")
local name = "solarpunk-planter-box"
local icon = "__solarpunk__/graphics/icons/planter-box.png"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"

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
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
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
      {name = {"solarpunk.absorbs-pollution"}, value = {"solarpunk.per-minute", "0.5"}},
    },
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
    enabled = false,
    energy_required = 2,
    ingredients =
    {
      {type = "item", name = "wood", amount = 8},
      {type = "item", name = "stone-brick", amount = 4},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
unlock("automation-2", name)
