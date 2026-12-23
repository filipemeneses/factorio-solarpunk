-- Alien Biomes, once it has had its last word on tiles and trees (it changes both in its data-final-fixes).
local alien_ground = require("scripts.alien-ground")
local tiles = data.raw["tile"]

-- Its ground lies above vanilla's, and so above our gardens and gravel paths: its edges would grow over them,
-- until a path one tile wide could no longer be seen. Ours go on top again, in the same order.
local top, ours = 0, {}
for name, tile in pairs(tiles) do
  if alien_ground.kind(name) then
    top = math.max(top, tile.layer or 0)
  elseif name:find("^solarpunk%-") and (tile.layer_group or "ground-natural") == "ground-natural" then
    ours[#ours + 1] = tile
  end
end
table.sort(ours, function(a, b)
  if a.layer ~= b.layer then return a.layer < b.layer end
  return a.name < b.name
end)
for i, tile in ipairs(ours) do tile.layer = math.min(255, math.max(tile.layer, top + i)) end

-- It lets Space Age's tree seeds grow only on the 16 of its tiles that stand for vanilla's. Ours are planted on
-- all restored and natural land, so they take to all its sand, soil and grass, and to vanilla's, which maps
-- from before Alien Biomes still have.
local seedling = (data.raw["plant"] or {})["tree-plant"]
local ground = seedling and seedling.autoplace and seedling.autoplace.tile_restriction
if ground then
  ground = table.deepcopy(ground) -- plants may share one list
  local listed = {}
  for _, name in pairs(ground) do
    if type(name) == "string" then listed[name] = true end
  end
  local names = {
    "grass-1", "grass-2", "grass-3", "grass-4", "dry-dirt", "dirt-1", "dirt-2", "dirt-3", "dirt-4", "dirt-5", "dirt-6", "dirt-7",
    "red-desert-0", "red-desert-1", "red-desert-2", "red-desert-3", "sand-1", "sand-2", "sand-3",
  }
  for name in pairs(tiles) do
    if alien_ground.FERTILE[alien_ground.kind(name)] then names[#names + 1] = name end
  end
  for _, name in ipairs(names) do
    if tiles[name] and not listed[name] then ground[#ground + 1] = name end
  end
  seedling.autoplace.tile_restriction = ground
end

-- Players should hear that snow and volcanic ground stay as they are.
local note = {"solarpunk.alien-biomes-stays"}
data.raw["assembling-machine"]["solarpunk-restoration-port"].localised_description =
  {"", {"entity-description.solarpunk-restoration-port"}, " ", note}
data.raw["gun"]["solarpunk-soil-sprayer"].localised_description =
  {"", {"item-description.solarpunk-soil-sprayer"}, " ", note}
