-- Living wall: a stone wall grown through with ivy and moss, whose plants hold it together and close its cracks, so that it is whole
-- again some minutes after an attack (scripts/living-wall.lua). In all else it is the game's stone wall: as strong, joined to it and to
-- gates, and either can be placed over the other.
--
-- Art: factorio-art, examples/living-wall. The stone is the game's own wall, by its file names; ours is only what grows on it.
local name = "solarpunk-living-wall"
local icon = "__solarpunk__/graphics/icons/living-wall.png"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local plants = require(path .. name .. "-graphics")
local stone = data.raw["wall"]["stone-wall"]

-- Picture i of what grows on a piece of the wall.
local function grown(kind, i)
  local at = plants[kind]
  return {
    filename = path .. kind:gsub("_", "-") .. ".png", priority = "extra-high", width = at.width, height = at.height, scale = 0.5, shift = at.shift,
    x = (i - 1) % at.line_length * at.width, y = math.floor((i - 1) / at.line_length) * at.height,
  }
end

-- One picture out of a sheet of variations, as a sprite that can stand in a layer.
local function cut(sheet, i)
  local out = table.deepcopy(sheet)
  local count = out.variation_count or 1
  local k = (i - 1) % count
  out.variation_count, out.repeat_count, out.line_length = nil, nil, nil
  if count > 1 then
    local columns = sheet.line_length or count
    out.x, out.y = (sheet.x or 0) + k % columns * sheet.width, (sheet.y or 0) + math.floor(k / columns) * sheet.height
  end
  return out
end

-- Whether a piece of the game's wall is still drawn as the game does: one sheet, or a sheet and its shadow. If another mod has made something else of it, that stays.
local function sheets_of(piece)
  if not piece then return nil end
  local sheets = piece.layers or {piece}
  for _, sheet in pairs(sheets) do
    if not (sheet.filename and sheet.width and sheet.height) then return nil end
  end
  return next(sheets) and sheets
end

local wall = table.deepcopy(stone)
wall.name = name
wall.icon, wall.icon_size, wall.icons = icon, 64, nil
wall.minable.result = name
wall.next_upgrade = nil
-- The game picks a variation at random. There are more pictures of plants than of stone, so each stone comes with several of them.
for kind in pairs(plants) do
  local sheets = sheets_of(stone.pictures[kind])
  if sheets then
    local all = {}
    for i = 1, plants[kind].count do
      local layers = {}
      for _, sheet in pairs(sheets) do layers[#layers + 1] = cut(sheet, i) end
      layers[#layers + 1] = grown(kind, i)
      all[i] = {layers = layers}
    end
    wall.pictures[kind] = all
  end
end
wall.custom_tooltip_fields = {{name = {"solarpunk.mends"}, value = {"solarpunk.in-clean-air", "10"}}}

local item = table.deepcopy(data.raw["item"]["stone-wall"])
item.name = name
item.icon, item.icon_size, item.icons = icon, 64, nil
item.order = "a[stone-wall]-a[stone-wall]-b[" .. name .. "]"
item.place_result = name

-- The stones the game's wall leaves, with the torn plants on them: four heaps, each seen from two sides.
local heaps, wreck = type(stone.corpse) == "string" and data.raw["corpse"][stone.corpse], plants.wreck
if heaps and heaps.animation and #heaps.animation * 2 == wreck.count and heaps.animation[1].direction_count == 2 then
  local remnants = table.deepcopy(heaps)
  remnants.name = name .. "-remnants"
  remnants.localised_name = {"remnant-name", {"entity-name." .. name}}
  remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
  for i, heap in ipairs(remnants.animation) do
    remnants.animation[i] = {layers = {heap, {
      filename = path .. "wreck.png", width = wreck.width, height = wreck.height, scale = 0.5, shift = wreck.shift, line_length = 1,
      direction_count = 2, y = (i - 1) * 2 * wreck.height,
    }}}
  end
  wall.corpse = remnants.name
  data:extend({remnants})
end

data:extend({
  wall,
  item,
  {
    type = "recipe",
    name = name,
    enabled = false, -- opened by a step: prototypes/steps.lua
    energy_required = 0.5,
    ingredients =
    {
      {type = "item", name = "stone-wall", amount = 1},
      {type = "item", name = "solarpunk-garden-grass", amount = 1},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
