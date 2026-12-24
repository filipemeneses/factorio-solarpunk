-- Retired machines: see retired-looks.lua. Only for show: they make nothing, need nothing and guard nothing.
-- The machine is the game's own picture at its own size, a little dulled; only the soot, rust, moss and plants are ours. The
-- look is the entity's graphics variation, so saves, blueprints and ghosts keep it. A new one starts with a random look, and the
-- player picks another in a window (scripts/retired-machines.lua).
-- Art: factorio-art, examples/retired-machines-2x2 and -3x3 (export.py writes the looks-graphics.lua).
local unlock = require("prototypes.unlock")
local sizes = require("prototypes.base.retired-looks")
local wall, item = data.raw["wall"]["stone-wall"], data.raw["item"]["stone-furnace"]

for _, size in ipairs(sizes) do
  local name = size.name
  local layers = require("__solarpunk__/graphics/entity/" .. name .. "/looks-graphics")
  local across, down = size.tiles[1] / 2, size.tiles[2] / 2
  local title = {"solarpunk.retired-machine", size.tiles[1] .. "×" .. size.tiles[2]}

  local pictures = {}
  for i, look in ipairs(size.looks) do pictures[i] = {layers = layers[look]} end

  -- The game has no window for this kind of entity, so the script listens to the game's own controls.
  for action, control in pairs({open = "open-gui", copy = "copy-entity-settings", paste = "paste-entity-settings"}) do
    data:extend({{type = "custom-input", name = name .. "-" .. action, key_sequence = "", linked_game_control = control}})
  end

  data:extend({
    {
      type = "simple-entity-with-owner",
      name = name,
      localised_name = title,
      localised_description = {"solarpunk.retired-machine-description"},
      icons = size.icons,
      flags = {"placeable-neutral", "player-creation", "not-rotatable"},
      minable = {mining_time = 0.3, result = name},
      max_health = 200,
      corpse = "medium-remnants",
      dying_explosion = "medium-explosion",
      impact_category = "metal",
      mined_sound = table.deepcopy(wall.mined_sound),
      collision_box = {{-size.box[1], -size.box[2]}, {size.box[1], size.box[2]}},
      selection_box = {{-across, -down}, {across, down}},
      tile_width = size.tiles[1],
      tile_height = size.tiles[2],
      render_layer = "object",
      random_variation_on_create = true,
      pictures = pictures,
    },
    {
      type = "item",
      name = name,
      localised_name = title,
      localised_description = {"solarpunk.retired-machine-description"},
      icons = size.icons,
      subgroup = "terrain",
      order = "c[landfill]-w[" .. name .. "]", -- after the timber fence and signpost
      inventory_move_sound = item.inventory_move_sound,
      pick_sound = item.pick_sound,
      drop_sound = item.drop_sound,
      place_result = name,
      stack_size = 50,
    },
    {
      type = "recipe",
      name = name,
      localised_name = title,
      enabled = not size.technology, -- with what it is made of
      energy_required = 1,
      ingredients = size.cost,
      results = {{type = "item", name = name, amount = 1}},
    },
  })
  if size.technology then unlock(size.technology, name) end
end
