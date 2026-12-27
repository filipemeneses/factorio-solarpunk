-- The one rule for clean air: up to the chunk pollution at which vanilla trees start to lose their leaves
-- (60 by default). Gardens grow at full speed up to it, and slower above it (scripts/garden-air.lua). It is
-- the map's own setting, so a map that changes when trees suffer changes this too.
-- Reading map settings is slow, so the answer is kept for KEEP_TICKS. It is kept in storage, not in a
-- local: a player who joins later must have the same one. storage.clean_air.enabled is false if the map
-- has no pollution at all.
local KEEP_TICKS = 600

return function()
  local kept, tick = storage.clean_air, game.tick
  if not kept or tick >= kept.till then
    local pollution = game.map_settings.pollution
    kept = {limit = pollution.min_pollution_to_damage_trees, enabled = pollution.enabled, till = tick + KEEP_TICKS}
    storage.clean_air = kept
  end
  return kept.limit
end
