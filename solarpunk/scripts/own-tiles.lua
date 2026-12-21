-- Changes ground the mod itself looks after (bare ground, gardens), and tells other mods. The event
-- reaches our own handlers too, before set() returns: `changing` lets those that have nothing to do
-- there skip it. It is only ever true inside set(), so it needs no saving.
local own_tiles = {changing = false}

-- Nothing standing or lying on the ground moves.
function own_tiles.set(surface, tiles, correct)
  own_tiles.changing = true
  surface.set_tiles(tiles, correct, false, false, true)
  own_tiles.changing = false
end

return own_tiles
