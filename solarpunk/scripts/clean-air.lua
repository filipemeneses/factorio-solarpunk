-- The one rule for how plants read the air: it is clean up to the chunk pollution at which vanilla
-- trees start to lose their leaves (60 by default). Planter boxes dry out above it, and gardens grow
-- up to it. It is the map's own setting, so a map that changes when trees suffer changes this too.
-- Reading map settings is slow, so the answer is kept for KEEP_TICKS. It is kept in storage, not in a
-- local: a player who joins later must have the same one.
local KEEP_TICKS = 600

return function()
  local kept, tick = storage.clean_air, game.tick
  if not kept or tick >= kept.till then
    kept = {limit = game.map_settings.pollution.min_pollution_to_damage_trees, till = tick + KEEP_TICKS}
    storage.clean_air = kept
  end
  return kept.limit
end
