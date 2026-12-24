-- Topiary: a hedge that starts as a shaggy bush, and that the player clips into one of the game's own shapes in a window
-- (scripts/topiary-window.lua), at once. Polluted air withers it, and clean air brings it back (scripts/topiary.lua). Its
-- shape and its health are both held in the entity's graphics variation, so saves and blueprints keep them. It is only for show.
--
-- Its leaves are baked in and stand still: only `tree` prototypes get leaf tints and sway, and a tree can't be in a blueprint.
--
-- Art: factorio-art, examples/topiary-shapes (build_topiary.py, then pack.py, which writes the -graphics.lua).
local topiaries = require("prototypes.base.topiaries")
local unlock = require("prototypes.unlock")

local name = "solarpunk-topiary"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local sizes = require(path .. name .. "-graphics")
local icon = "__solarpunk__/graphics/icons/topiary.png"
local wood, chest = data.raw["item"]["wood"], data.raw["container"]["wooden-chest"]

local function picture(file, extra)
  local size = sizes[file]
  local sprite = {filename = path .. file .. ".png", width = size.width, height = size.height, shift = size.shift, scale = 0.5}
  for key, value in pairs(extra or {}) do sprite[key] = value end
  return sprite
end

local function look(piece)
  return {layers = {picture(piece .. "-shadow", {draw_as_shadow = true}), picture(piece)}}
end

local pictures, buttons = {}, {}
for _, shape in ipairs(topiaries.shapes) do
  for stage = 1, topiaries.stages do pictures[#pictures + 1] = look(shape .. "-" .. stage) end
  buttons[#buttons + 1] =
  {
    type = "sprite", name = "solarpunk-topiary-" .. shape,
    filename = "__solarpunk__/graphics/gui/topiary-" .. shape .. ".png", size = 64, flags = {"gui-icon"},
  }
end
data:extend(buttons)

-- The game has no window for this kind of entity, so the script listens to the game's own controls.
for action, control in pairs({open = "open-gui", copy = "copy-entity-settings", paste = "paste-entity-settings"}) do
  data:extend({{type = "custom-input", name = name .. "-" .. action, key_sequence = "", linked_game_control = control}})
end

local remnants = table.deepcopy(data.raw["corpse"]["medium-electric-pole-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"entity-name." .. remnants.name} -- the copy carries the vanilla pole's
remnants.icon = icon
remnants.icon_size = 64
remnants.icons = nil
remnants.order = remnants.order .. "-v[" .. name .. "]"
remnants.selection_box = {{-1, -1}, {1, 1}}
remnants.tile_width, remnants.tile_height = 2, 2
remnants.animation = {layers = {picture("wreck-shadow", {draw_as_shadow = true, direction_count = 1}), picture("wreck", {direction_count = 1})}}
remnants.animation_overlay = nil

data:extend({
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.3, result = name},
    max_health = 100,
    corpse = name .. "-remnants",
    dying_explosion = chest.dying_explosion,
    damaged_trigger_effect = table.deepcopy(chest.damaged_trigger_effect),
    impact_category = "tree",
    build_sound = {filename = "__core__/sound/build-organic.ogg", volume = 0.7, aggregation = {max_count = 3, remove = true}},
    collision_box = {{-0.85, -0.85}, {0.85, 0.85}},
    selection_box = {{-1, -1}, {1, 1}},
    drawing_box_vertical_extension = 1.6,
    render_layer = "object",
    random_variation_on_create = false,
    pictures = pictures,
  },
  remnants,
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-t[" .. name .. "]",
    inventory_move_sound = wood.inventory_move_sound,
    pick_sound = wood.pick_sound,
    drop_sound = wood.drop_sound,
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
      {type = "item", name = "wood", amount = 10},
      {type = "item", name = "solarpunk-garden-grass", amount = 2},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
unlock("solarpunk-gardening", name)
