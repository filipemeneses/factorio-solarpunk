-- What the mod knows about Nauvis's bare ground, and how it turns green, a step at a time: desert to soil,
-- soil to grass. For the restoration port and the soil sprayer. Everything goes by name, so water,
-- floors, gardens and other planets' ground stay as they are.
local bare_ground = {}

local DESERT = {"sand-1", "sand-2", "sand-3", "red-desert-0", "red-desert-1", "red-desert-2", "red-desert-3"}
local SOIL = {"dry-dirt", "dirt-1", "dirt-2", "dirt-3", "dirt-4", "dirt-5", "dirt-6", "dirt-7"}
-- Saves keep a tile's old ground as its place in BARE (scripts/restoration-port.lua): only ever add names at the
-- end of SOIL.
local STAGE, BARE = {}, {}
for stage, names in pairs({DESERT, SOIL}) do
  for _, name in pairs(names) do STAGE[name] = stage; BARE[#BARE + 1] = name end
end
bare_ground.DESERT, bare_ground.STAGE, bare_ground.BARE = DESERT, STAGE, BARE
bare_ground.GRASS = {["grass-1"] = true, ["grass-2"] = true, ["grass-3"] = true, ["grass-4"] = true}

-- Vanilla's marks of sand and mud, cleared from ground that has turned to grass.
bare_ground.DESERT_DECALS = {"red-desert-decal", "sand-decal", "sand-dune-decal", "cracked-mud-decal", "light-mud-decal"}
bare_ground.TUFTS = {"green-hairy-grass", "green-carpet-grass", "green-small-grass", "green-bush-mini", "brown-hairy-grass"}
bare_ground.TUFT_CHANCE = 0.12 -- for each tile that turns to grass

-- Smooth patches from -1 to 1, some 15 tiles wide, that need no storing and repeat only far away.
local function patches(x, y, seed)
  return (math.sin(x * 0.31 + seed) * math.sin(y * 0.27 - seed) + math.sin(x * 0.17 - y * 0.23 + seed * 2)) / 2
end
bare_ground.patches = patches

function bare_ground.next_tile(name, x, y)
  if STAGE[name] == 1 then return patches(x, y, 1) > 0.15 and "dirt-4" or "dirt-6" end
  -- Mostly green, with drier patches.
  local dry = patches(x, y, 2)
  return dry > 0.7 and "grass-4" or dry > 0.5 and "grass-3" or dry > -0.4 and "grass-1" or "grass-2"
end

return bare_ground
