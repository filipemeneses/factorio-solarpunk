-- Retired machines: the game's own machines, no longer working and planted, in a crafting tab of their own. Only for show.
-- Each is made of the machine itself and some wood, once such a machine has been made (prototypes/steps.lua), and has its size,
-- health and wreck.
-- The machine is the game's own picture at its own size, darkened; only the soot, rust, moss and plants are ours.
-- Art: factorio-art, examples/retired-machines-* (each export.py writes one of the layers-*.lua).
local rows = require("prototypes.base.retired-list")
local wall = data.raw["wall"]["stone-wall"]
local GROUP, WOOD, DARK = "solarpunk-retired-machines", 5, {0.8, 0.75, 0.7}
local DESCRIPTION = {"solarpunk.retired-machine-description"}

local layers = {}
for _, file in ipairs({"2x2", "3x3", "other-sizes", "more-looks", "six-more", "space-base"}) do
  for name, some in pairs(require("__solarpunk__/graphics/entity/retired-machines/layers-" .. file)) do layers[name] = some end
end

local function find(kinds, name)
  for kind in pairs(kinds) do
    local found = data.raw[kind] and data.raw[kind][name]
    if found then return found end
  end
end

-- The machine's own icon, darkened like the machine, with a few flowers at its foot: larger ones would hide which machine it is.
local function icons_of(item)
  local icons = item.icons and table.deepcopy(item.icons) or {{icon = item.icon, icon_size = item.icon_size}}
  for _, layer in ipairs(icons) do
    local t = layer.tint or {1, 1, 1}
    layer.tint = {(t.r or t[1] or 0) * DARK[1], (t.g or t[2] or 0) * DARK[2], (t.b or t[3] or 0) * DARK[3], t.a or t[4] or 1}
  end
  icons[#icons + 1] = {icon = "__solarpunk__/graphics/icons/retired-machine.png", icon_size = 64, scale = 0.34, shift = {0, 9}}
  return icons
end

-- As deep as it is wide: such a machine may be turned with one picture, as nothing shows (prototypes/quiet-turn.lua).
local function square(entity)
  local box = entity.collision_box
  local from, to = box.left_top or box[1], box.right_bottom or box[2]
  local width, depth = (to.x or to[1]) - (from.x or from[1]), (to.y or to[2]) - (from.y or from[2])
  return math.abs(width - depth) < 0.01
end

-- One picture, or one for each way the machine faces.
local function picture_of(name)
  local some = layers[name]
  if some[1] then return {layers = some}, false end
  local picture = {}
  for side, list in pairs(some) do picture[side] = {layers = list} end
  return picture, true
end

data:extend({
  {
    type = "item-group",
    name = GROUP,
    order = "e-b", -- after the game's own tabs for things to build
    icons = -- the planted stone furnace
    {
      {icon = "__core__/graphics/empty.png", icon_size = 1, scale = 64},
      {icon = "__base__/graphics/entity/stone-furnace/stone-furnace.png", icon_size = 146, scale = 0.45, shift = {-0.45, 2.7}, tint = DARK},
      {icon = "__solarpunk__/graphics/icons/retired-machines-tab.png", icon_size = 160, scale = 0.45},
    },
  },
})

for i, row in ipairs(rows) do
  local subgroup = GROUP .. "-" .. row.row
  data:extend({{type = "item-subgroup", name = subgroup, group = GROUP, order = "" .. i}})

  for place, machine in ipairs(row) do
    local item, recipe = find(defines.prototypes.item, machine), data.raw["recipe"][machine]
    local entity = item and find(defines.prototypes.entity, machine)
    if entity and recipe then
      local name = "solarpunk-retired-" .. machine
      local title = {"solarpunk.retired-machine", entity.localised_name or {"entity-name." .. machine}}
      local order = string.format("%02d", place)
      local icons = icons_of(item)
      local picture, turns = picture_of(machine)

      data:extend({
        {
          type = "simple-entity-with-owner",
          name = name,
          localised_name = title,
          localised_description = DESCRIPTION,
          icons = icons,
          subgroup = subgroup,
          order = order,
          flags = (turns or square(entity)) and {"placeable-neutral", "player-creation"} or {"placeable-neutral", "player-creation", "not-rotatable"},
          rotated_sound = not turns and require("prototypes.quiet-turn") or nil,
          minable = {mining_time = 0.3, result = name},
          max_health = entity.max_health,
          corpse = entity.corpse,
          dying_explosion = entity.dying_explosion,
          impact_category = "metal",
          mined_sound = table.deepcopy(wall.mined_sound),
          collision_box = table.deepcopy(entity.collision_box),
          selection_box = table.deepcopy(entity.selection_box),
          drawing_box_vertical_extension = entity.drawing_box_vertical_extension,
          tile_width = entity.tile_width,
          tile_height = entity.tile_height,
          render_layer = "object",
          picture = picture,
        },
        {
          type = "item",
          name = name,
          localised_name = title,
          localised_description = DESCRIPTION,
          icons = icons,
          subgroup = subgroup,
          order = order,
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
          enabled = false,
          energy_required = 1,
          ingredients = {{type = "item", name = machine, amount = 1}, {type = "item", name = "wood", amount = WOOD}},
          results = {{type = "item", name = name, amount = 1}},
        },
      })
    end
  end
end
