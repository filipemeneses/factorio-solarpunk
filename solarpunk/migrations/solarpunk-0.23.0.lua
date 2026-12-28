-- Before 0.23.0 gardens grew without tile correction, so the game drew no borders between the tiers and only the smallest of their pictures.
-- Laying them once more over themselves mends that. It changes no tile and tells nobody. 10,000 tiles take some 10 ms.
local TIERS = {"solarpunk-garden-grass", "solarpunk-flower-meadow", "solarpunk-cottage-garden", "solarpunk-flower-garden", "solarpunk-flower-carpet"}
for _, surface in pairs(game.surfaces) do
  local tiles = {}
  for i, tile in pairs(surface.find_tiles_filtered{name = TIERS}) do tiles[i] = {name = tile.name, position = tile.position} end
  if tiles[1] then surface.set_tiles(tiles, true, false, false, false) end
end
