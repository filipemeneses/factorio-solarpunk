-- The figures of every planet (loaded only with Space Age): see prototypes/compat/figure-sets.lua, which has a row for each set.
--
-- Look and side are both held in the graphics variation, so saves and blueprints keep them. The window is in scripts/choice-window.lua, and R in scripts/turned-looks.lua.
--
-- Art: factorio-art, examples/lava-figures.
local graphics = "__solarpunk__/graphics/"
local copy = table.deepcopy

for i, set in ipairs(require("prototypes.compat.figure-sets")) do
  local name = set.name
  local path = graphics .. "entity/" .. name .. "/"
  local sizes = require(path .. name .. "-graphics")
  local icon = graphics .. "icons/" .. name:sub(#"solarpunk-" + 1) .. ".png"
  local building, held = data.raw[set.like[1]][set.like[2]], data.raw["item"][set.item_like]

  -- One side of a figure. All sides of one are on a single sheet, side by side, with a row for each stage if it grows.
  local function side_of(file, side, extra, row)
    local size = sizes[file]
    local sprite =
    {
      filename = path .. file .. ".png", width = size.width, height = size.height, x = (side - 1) * size.width, y = ((row or 1) - 1) * size.height,
      shift = size.shift, scale = 0.5,
    }
    for key, value in pairs(extra or {}) do sprite[key] = value end
    return sprite
  end

  local pictures = {}
  for stage = 1, set.stages and #set.stages or 1 do
    for _, look in ipairs(set.looks) do
      for side = 1, set.sides do
        local layers = {side_of(look .. "-shadow", side, {draw_as_shadow = true}), side_of(look, side, nil, stage)}
        local row = set.glows and stage + 1 - (sizes[look .. "-light"].from or 1)
        if row and row > 0 then layers[3] = side_of(look .. "-light", side, {draw_as_light = true, blend_mode = "additive"}, row) end
        pictures[#pictures + 1] = {layers = layers}
      end
    end
  end
  for _, look in ipairs(set.looks) do
    data:extend({{
      type = "sprite", name = "solarpunk-figure-" .. look, filename = graphics .. "gui/figure-" .. look .. ".png", size = 64, flags = {"gui-icon"},
    }})
  end

  -- The game has no window for this kind of entity and can't turn it, so the scripts listen to the game's own controls.
  for action, control in pairs({
    open = "open-gui", copy = "copy-entity-settings", paste = "paste-entity-settings",
    turn = "rotate", ["turn-back"] = "reverse-rotate",
  }) do
    data:extend({{type = "custom-input", name = name .. "-" .. action, key_sequence = "", linked_game_control = control}})
  end

  local remnants = copy(data.raw["corpse"]["steel-chest-remnants"])
  remnants.name = name .. "-remnants"
  remnants.localised_name = {"remnant-name", {"entity-name." .. name}} -- the game's own words
  remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
  remnants.order = remnants.order .. "-w[" .. name .. "]"
  remnants.selection_box = {{-0.5, -0.5}, {0.5, 0.5}}
  remnants.tile_width, remnants.tile_height = 1, 1
  remnants.animation = {layers = {side_of("wreck", 1, {direction_count = 1})}}

  local figure =
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    rotated_sound = require("prototypes.quiet-turn"),
    minable = {mining_time = 0.2, result = name},
    max_health = 100,
    corpse = remnants.name,
    dying_explosion = building.dying_explosion,
    damaged_trigger_effect = copy(building.damaged_trigger_effect),
    impact_category = building.impact_category,
    collision_box = {{-0.35, -0.35}, {0.35, 0.35}},
    selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
    drawing_box_vertical_extension = 1,
    render_layer = "object",
    random_variation_on_create = false, -- a new one is the first look
    pictures = pictures,
  }
  for key, value in pairs(set.entity or {}) do figure[key] = value end

  local recipe = {type = "recipe", name = name, enabled = false, results = {{type = "item", name = name, amount = 1}}} -- prototypes/steps.lua opens it
  for key, value in pairs(set.recipe) do recipe[key] = value end

  data:extend({
    figure,
    remnants,
    {
      type = "item",
      name = name,
      icon = icon,
      icon_size = 64,
      subgroup = "terrain",
      order = "c[landfill]-y[figures]-" .. string.char(96 + i) .. "[" .. name .. "]", -- side by side, after garden clutter
      inventory_move_sound = held.inventory_move_sound,
      pick_sound = held.pick_sound,
      drop_sound = held.drop_sound,
      place_result = name,
      stack_size = 50,
      default_import_location = set.planet,
    },
    recipe,
  })
end
