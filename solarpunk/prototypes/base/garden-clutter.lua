-- Garden clutter: things left standing about, on one tile. It is only for show. The player picks one of nineteen looks in a
-- window (scripts/clutter-window.lua), and R turns it a quarter (scripts/garden-clutter.lua). Look and side are both held in
-- the graphics variation, so saves and blueprints keep them.
--
-- Art: factorio-art, examples/garden-clutter-looks (build_looks.py, then pack.py, which writes the -graphics.lua).
local looks = require("prototypes.base.clutter-looks")

local name = "solarpunk-garden-clutter"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local sizes = require(path .. name .. "-graphics")
local icon = "__solarpunk__/graphics/icons/garden-clutter.png"
local wood, chest = data.raw["item"]["wood"], data.raw["container"]["wooden-chest"]

-- One side of a look. All sides of one are on a single sheet, side by side.
local function picture(file, side, extra)
  local size = sizes[file]
  local sprite =
  {
    filename = path .. file .. ".png", width = size.width, height = size.height, x = (side - 1) * size.width,
    shift = size.shift, scale = 0.5,
  }
  for key, value in pairs(extra or {}) do sprite[key] = value end
  return sprite
end

local pictures, buttons = {}, {}
for _, look in ipairs(looks.names) do
  for side = 1, looks.sides do
    pictures[#pictures + 1] = {layers = {picture(look .. "-shadow", side, {draw_as_shadow = true}), picture(look, side)}}
  end
  buttons[#buttons + 1] =
  {
    type = "sprite", name = "solarpunk-clutter-" .. look,
    filename = "__solarpunk__/graphics/gui/clutter-" .. look .. ".png", size = 64, flags = {"gui-icon"},
  }
end
data:extend(buttons)

-- The game has no window for this kind of entity and can't turn it, so the script listens to the game's own controls.
for action, control in pairs({
  open = "open-gui", copy = "copy-entity-settings", paste = "paste-entity-settings",
  turn = "rotate", ["turn-back"] = "reverse-rotate",
}) do
  data:extend({{type = "custom-input", name = name .. "-" .. action, key_sequence = "", linked_game_control = control}})
end

local remnants = table.deepcopy(data.raw["corpse"]["wooden-chest-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"entity-name." .. remnants.name} -- the copy carries the vanilla chest's
remnants.icon = icon
remnants.icon_size = 64
remnants.icons = nil
remnants.order = remnants.order .. "-w[" .. name .. "]"
remnants.selection_box = {{-0.5, -0.5}, {0.5, 0.5}}
remnants.tile_width, remnants.tile_height = 1, 1
remnants.animation =
{
  layers = {picture("wreck-shadow", 1, {draw_as_shadow = true, direction_count = 1}), picture("wreck", 1, {direction_count = 1})},
}

data:extend({
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    rotated_sound = require("prototypes.quiet-turn"),
    minable = {mining_time = 0.2, result = name},
    max_health = 50,
    corpse = remnants.name,
    dying_explosion = chest.dying_explosion,
    damaged_trigger_effect = table.deepcopy(chest.damaged_trigger_effect),
    impact_category = chest.impact_category,
    collision_box = {{-0.35, -0.35}, {0.35, 0.35}},
    selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
    drawing_box_vertical_extension = 0.7, -- for the flamingo
    render_layer = "object",
    random_variation_on_create = false, -- a new one is the watering can
    pictures = pictures,
  },
  remnants,
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-w[" .. name .. "]", -- after the timber bench
    inventory_move_sound = wood.inventory_move_sound,
    pick_sound = wood.pick_sound,
    drop_sound = wood.drop_sound,
    place_result = name,
    stack_size = 50,
  },
  {
    type = "recipe",
    name = name,
    enabled = false, -- prototypes/steps.lua opens it
    energy_required = 1,
    ingredients =
    {
      {type = "item", name = "wood", amount = 4},
      {type = "item", name = "iron-plate", amount = 1},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
