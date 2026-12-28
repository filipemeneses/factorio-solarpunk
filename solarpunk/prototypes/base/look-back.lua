-- Looking back under the journey tree (scripts/look-back.lua): the key that starts the film and ends it, the letters
-- under its scenes, the dark between them and the daylight on them. The key is the one with which the game's own films are skipped.

local NAME = "solarpunk-look-back"
data:extend({{type = "custom-input", name = NAME, key_sequence = "", linked_game_control = "confirm-message", enabled_while_in_cutscene = true}})

-- The game's largest heading is for windows, and too small to read in passing.
data:extend({
  {type = "font", name = NAME .. "-title", from = "default-bold", size = 26},
  {type = "font", name = NAME .. "-hour", from = "default", size = 18},
})

data:extend({{type = "sprite", name = NAME .. "-day", filename = "__core__/graphics/white-square.png", size = 10, flags = {"light"}}})

local SHADES = 12 -- as in the script
for step = 1, SHADES do
  data:extend({{
    type = "sprite", name = NAME .. "-shade-" .. step, filename = "__core__/graphics/white-square.png", size = 10,
    tint = {0, 0, 0, step / SHADES}, flags = {"gui"},
  }})
end
