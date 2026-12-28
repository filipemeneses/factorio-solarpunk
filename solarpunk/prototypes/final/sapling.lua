-- The sapling's ground and its pictures, once every mod has added its tiles and trees.

local sapling = data.raw["simple-entity-with-owner"]["solarpunk-sapling"]
local alien_ground = require("scripts.alien-ground")
local seedling = (data.raw["plant"] or {})["tree-plant"] -- Space Age's; another mod may have removed it

-- Ground: where Space Age's tree seeds grow, gardens included (data-final-fixes.lua adds them first), and
-- the same ground without Space Age. A tile that takes saplings carries a collision layer of its own that
-- nothing collides with; the sapling asks for it, so the game refuses its ghosts anywhere else too.
local LAYER = "solarpunk-takes-saplings"
local ground = seedling and seedling.autoplace and seedling.autoplace.tile_restriction or
{
  "grass-1", "grass-2", "grass-3", "grass-4",
  "dry-dirt", "dirt-1", "dirt-2", "dirt-3", "dirt-4", "dirt-5", "dirt-6", "dirt-7",
  "red-desert-0", "red-desert-1", "red-desert-2", "red-desert-3",
  "sand-1", "sand-2", "sand-3",
  "solarpunk-garden-grass", "solarpunk-flower-meadow", "solarpunk-cottage-garden", "solarpunk-flower-garden",
  "solarpunk-flower-carpet",
}
-- Alien Biomes: wherever its own trees grow. With Space Age the seedling's ground has its tiles by now
-- (prototypes/compat/alien-biomes.lua).
if mods["alien-biomes"] and not seedling then
  for name in pairs(data.raw["tile"]) do
    local kind = alien_ground.kind(name)
    if kind and kind ~= "barren" then ground[#ground + 1] = name end
  end
end
data:extend({{type = "collision-layer", name = LAYER}})
for _, name in pairs(ground) do
  local tile = type(name) == "string" and data.raw["tile"][name] -- a pair of names is a border between two tiles
  if tile then
    tile.collision_mask = table.deepcopy(tile.collision_mask) -- tiles may share one
    tile.collision_mask.layers[LAYER] = true
  end
end
sapling.tile_buildability_rules =
{
  {area = sapling.collision_box, required_tiles = {layers = {[LAYER] = true}}, remove_on_collision = true},
}
if seedling then sapling.surface_conditions = table.deepcopy(seedling.surface_conditions) end

-- Pictures: each kind of tree as it stands, trunk and tinted leaves, from its own sheets. The first is what
-- a sapling without a tag shows. Scripts read the kinds, and which picture is whose, from the mod-data.
local function still(sheet, extra)
  local file = sheet and (sheet.filename or sheet.filenames and sheet.filenames[1])
  if not file then return end
  local sprite = {filename = file}
  for _, key in pairs({"size", "width", "height", "x", "y", "position", "shift", "scale", "flags"}) do sprite[key] = sheet[key] end
  for key, value in pairs(extra) do sprite[key] = value end
  return sprite
end
local function portrait(tree)
  local look = tree.variations and tree.variations[1]
  if not look then -- the dead ones, all in one piece
    local bare = tree.pictures
    return bare and still(bare.filename and bare or bare[1], {})
  end
  local colors = tree.colors
  local layers = {}
  layers[#layers + 1] = still(look.shadow, {draw_as_shadow = true})
  layers[#layers + 1] = still(look.trunk, {})
  layers[#layers + 1] = still(look.leaves, {tint = colors and colors[1]})
  return layers[1] and {layers = layers}
end

-- Kinds: forest trees that give nothing but wood, from any mod. A blueprint's tag is free text, and some of
-- Gleba's and Vulcanus's trees give stone, spoilage or carbon.
local function in_forests(tree)
  local control = tree.autoplace and tree.autoplace.control
  if control and control ~= "trees" then return false end
  if (tree.order or ""):find("[gleba]", 1, true) then return false end -- Alien Biomes takes water cane's control away
  local minable = tree.minable
  for _, product in pairs(minable and (minable.results or {{name = minable.result}}) or {}) do
    if product.name ~= "wood" then return false end
  end
  return true
end

local trees = {}
for name, tree in pairs(data.raw["tree"]) do
  if in_forests(tree) then trees[#trees + 1] = {name = name, tree = tree} end
end
if seedling then trees[#trees + 1] = {name = "tree-plant", tree = seedling} end
local first = seedling and "tree-plant" or "tree-04"
table.sort(trees, function(a, b)
  if (a.name == first) ~= (b.name == first) then return a.name == first end
  return a.name < b.name
end)
local pictures, variations = {}, {}
for _, kind in ipairs(trees) do
  local picture = #pictures < 255 and portrait(kind.tree) -- a variation is a byte
  if picture then
    pictures[#pictures + 1] = picture
    variations[kind.name] = #pictures
  end
end
if pictures[1] then sapling.picture, sapling.pictures = nil, pictures end
data:extend({{type = "mod-data", name = "solarpunk-sapling-variations", data = variations}})

-- The tool that copies trees, and the switch that leaves them out of blueprints (scripts/tree-blueprints.lua).
-- They come with the technology that unlocks saplings: before it nobody can plant what they copy.
local unlock
for _, name in ipairs({"solarpunk-gardening", "tree-seeding"}) do
  for _, effect in pairs((data.raw["technology"][name] or {}).effects or {}) do
    if effect.recipe == "solarpunk-sapling" or effect.recipe == "solarpunk-sapling-from-wood" then unlock = unlock or name end
  end
end
local icons = "__solarpunk__/graphics/icons/shortcuts/"
local COPIER, green = "solarpunk-tree-copier", {0.3, 0.9, 0.3}
local selects = {border_color = green, cursor_box_type = "copy", mode = {"trees"}}
local function shortcut(name, order, icon, extra)
  local s =
  {
    type = "shortcut", name = name, order = "b[blueprints]-" .. order,
    icon = icons .. icon .. "-x56.png", icon_size = 56, small_icon = icons .. icon .. "-x24.png", small_icon_size = 24,
    technology_to_unlock = unlock, unavailable_until_unlocked = unlock and true,
  }
  for key, value in pairs(extra) do s[key] = value end
  return s
end
data:extend({
  {
    type = "selection-tool", name = COPIER, icon = icons .. "copy-trees-tool.png", icon_size = 64,
    flags = {"only-in-cursor", "not-stackable", "spawnable"}, hidden = true, stack_size = 1,
    select = selects, alt_select = table.deepcopy(selects),
  },
  shortcut(COPIER, "c[copy]-t[trees]", "copy-trees", {action = "spawn-item", item_to_spawn = COPIER}),
  shortcut("solarpunk-leave-trees-out", "c[copy]-u[leave-trees-out]", "leave-trees-out", {action = "lua", toggleable = true}),
})
