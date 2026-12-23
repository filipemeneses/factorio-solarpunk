-- The frogs of gardens by the water. A tile can't tell what lies beside it, so scripts/frogs.lua picks
-- the moment and the spot. The sound is set as the gardens' other night voices are (garden-tiles.lua).
-- Calls from art/sound/make_nightsong.py.
local calls = {}
for i = 1, 6 do
  calls[i] = {
    filename = "__solarpunk__/sound/garden-night-frog-" .. i .. ".ogg",
    min_volume = 0.16,
    max_volume = 0.28,
    min_speed = 0.92,
    max_speed = 1.06,
  }
end

data:extend({
  {
    type = "sound",
    name = "solarpunk-garden-frog",
    category = "world-ambient",
    variations = calls,
    advanced_volume_control = {
      fades = {fade_in = {curve_type = "S-curve", from = {0.5, 0}, to = {1.5, 100}}},
      darkness_threshold = 0.5,
    },
  },
})
