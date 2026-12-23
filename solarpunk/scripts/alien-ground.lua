-- The ground of the mod Alien Biomes, told apart by the names of its tiles. They are regular, so a rule does
-- for all of its 130 or so: mineral-tan-sand-1, vegetation-violet-grass-2, frozen-snow-3, volcanic-orange-heat-1.
-- Used while the game loads prototypes too, so nothing here may touch the running game.
local alien_ground = {}

-- Saves keep a tile's old ground by its place in a list made from these (scripts/bare-ground.lua): only ever
-- add colours at the end.
alien_ground.MINERALS = {"purple", "violet", "red", "brown", "tan", "aubergine", "dustyrose", "beige", "cream", "black", "grey", "white"}

-- "sand", "dirt" or "grass", and its colour. "snow" and "volcanic" where trees of their own grow, and "barren"
-- for ice and glowing ground. Nil for anything that isn't Alien Biomes' ground.
function alien_ground.kind(name)
  local colour, mineral = name:match("^mineral%-(%a+)%-(%a+)%-%d+$")
  if colour then return mineral, colour end
  colour = name:match("^vegetation%-(%a+)%-grass%-%d+$")
  if colour then return "grass", colour end
  if name:find("^frozen%-snow%-%d+$") then return name:find("%-[0-4]$") and "snow" or "barren" end
  if name:find("^volcanic%-%a+%-heat%-%d+$") then return name:find("%-1$") and "volcanic" or "barren" end
end

-- Where ordinary trees grow, and seedlings.
alien_ground.FERTILE = {sand = true, dirt = true, grass = true}

return alien_ground
