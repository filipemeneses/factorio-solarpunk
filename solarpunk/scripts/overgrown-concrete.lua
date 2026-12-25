-- Overgrown concrete's decals. The tiles bind them (prototypes/base/garden-paths.lua), so the game
-- scatters them over a tile as it is built. They lie on the floor as decoratives, though, and a floor
-- laid over the tile, or the tile mined, would leave them behind (only water clears them): this
-- clears them wherever the tile they belong to has gone.

local own_tiles = require("scripts.own-tiles")

local DECALS = {
  ["solarpunk-overgrown-concrete"] = "solarpunk-overgrown-concrete-decal",
  ["solarpunk-overgrown-refined-concrete"] = "solarpunk-overgrown-refined-concrete-decal",
}

local ALL = {}
for _, decal in pairs(DECALS) do ALL[#ALL + 1] = decal end

-- Clears our decals whose centres lie on these tile positions, but those of the tile now there.
local function clear(surface, positions)
  for _, p in pairs(positions) do
    local tile = surface.get_tile(p.x, p.y)
    local keep = tile.valid and DECALS[tile.name] -- another mod may name tiles where the map isn't generated yet
    for _, decal in pairs(DECALS) do
      if decal ~= keep then
        surface.destroy_decoratives{area = {{p.x, p.y}, {p.x + 1, p.y + 1}}, name = decal}
      end
    end
  end
end

-- For the built and mined events: the positions where one of our tiles was.
local function where_ours_was(event)
  local surface = game.surfaces[event.surface_index]
  if not surface then return end
  local positions = {}
  for _, t in pairs(event.tiles) do
    if DECALS[t.old_tile.name] then positions[#positions + 1] = t.position end
  end
  if positions[1] then clear(surface, positions) end
end

-- Another mod's set_tiles: the old tiles are not known, so every position is checked, but only in chunks that have any
-- of our decals: 10,000 tiles, each checked, take 75 ms. Our own changes are only ever to ground without our decals.
local function set_by_script(event)
  if own_tiles.changing then return end
  local surface = game.surfaces[event.surface_index]
  if not surface then return end
  local positions, chunks = {}, {} -- chunks[key]: whether the chunk has any
  for _, t in pairs(event.tiles) do
    local p = t.position
    local left, top = p.x - p.x % 32, p.y - p.y % 32
    local key = left * 65536 + top
    if chunks[key] == nil then
      local area = {{left, top}, {left + 32, top + 32}}
      chunks[key] = surface.find_decoratives_filtered{area = area, name = ALL, limit = 1}[1] ~= nil
    end
    if chunks[key] then positions[#positions + 1] = p end
  end
  if positions[1] then clear(surface, positions) end
end

return {
  events = {
    [defines.events.on_player_built_tile] = where_ours_was,
    [defines.events.on_robot_built_tile] = where_ours_was,
    [defines.events.on_player_mined_tile] = where_ours_was,
    [defines.events.on_robot_mined_tile] = where_ours_was,
    [defines.events.script_raised_set_tiles] = set_by_script,
  },
}
