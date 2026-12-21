-- The one rule for how plants read the air: it is clean up to the chunk pollution at which vanilla
-- trees start to lose their leaves (60 by default). Planter boxes dry out above it, and gardens grow
-- up to it. It is the map's own setting, so a map that changes when trees suffer changes this too.
-- Reading map settings is slow: ask once per update, not once per plant.
return function() return game.map_settings.pollution.min_pollution_to_damage_trees end
