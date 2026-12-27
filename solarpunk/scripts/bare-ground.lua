-- What the mod knows about Nauvis's bare ground, and how it turns green, a step at a time: desert to soil,
-- soil to grass. For the restoration port, the soil sprayer and half-moons. Everything goes by name, so water,
-- floors, gardens and other planets' ground stay as they are.
local alien_ground = require("scripts.alien-ground")
local bare_ground = {}

local DESERT = {"sand-1", "sand-2", "sand-3", "red-desert-0", "red-desert-1", "red-desert-2", "red-desert-3"}
local SOIL = {"dry-dirt", "dirt-1", "dirt-2", "dirt-3", "dirt-4", "dirt-5", "dirt-6", "dirt-7"}
local GRASS = {["grass-1"] = true, ["grass-2"] = true, ["grass-3"] = true, ["grass-4"] = true}
-- Saves keep a tile's old ground as its place in MEMORY (scripts/restoration-port.lua): only ever add names at
-- its end. Up to 190 fit.
local STAGE, BARE, MEMORY = {}, {}, {}
for stage, names in pairs({DESERT, SOIL}) do
  for _, name in pairs(names) do STAGE[name] = stage; BARE[#BARE + 1] = name; MEMORY[#MEMORY + 1] = name end
end
-- What each kind of bare ground turns into: a pair of soils, or four grasses.
local VANILLA_SOILS, VANILLA_GRASSES = {"dirt-4", "dirt-6"}, {"grass-1", "grass-2", "grass-3", "grass-4"}
local SOILS, GRASSES = {}, {}

-- Vanilla's marks of sand and mud, cleared from ground that has turned to grass.
bare_ground.DESERT_DECALS = {"red-desert-decal", "sand-decal", "sand-dune-decal", "cracked-mud-decal", "light-mud-decal"}

-- What biter and spitter nests and worms leave on the ground for good. On Nauvis nothing else puts these there.
-- The mud, crotons and pitas round a nest also grow wild, so they stay.
bare_ground.SLIME = {}
for _, name in ipairs({"enemy-decal", "enemy-decal-transparent", "worms-decal", "shroom-decal", "lichen-decal", "muddy-stump"}) do
  if prototypes.decorative[name] then bare_ground.SLIME[#bare_ground.SLIME + 1] = name end
end

-- Alien Biomes: its sands turn to soil of their own colour, and all soil to green grass. Its settings can leave
-- any of it out, and vanilla's then stands in. Snow, ice and volcanic ground are no wasteland, and stay.
if script.active_mods["alien-biomes"] then
  local tiles, decals = prototypes.tile, prototypes.decorative
  local function known(name, other) return tiles[name] and name or other end
  local green = {}
  for i, other in ipairs(VANILLA_GRASSES) do green[i] = known("vegetation-green-grass-" .. i, other) end
  for _, colour in ipairs(alien_ground.MINERALS) do
    local dirt = "mineral-" .. colour .. "-dirt-"
    local soils = {known(dirt .. 3, VANILLA_SOILS[1]), known(dirt .. 5, VANILLA_SOILS[2])}
    for stage, kind in ipairs({"sand", "dirt"}) do
      for i = 1, stage * 3 do
        local name = "mineral-" .. colour .. "-" .. kind .. "-" .. i
        MEMORY[#MEMORY + 1] = name
        if tiles[name] then
          STAGE[name], SOILS[name], GRASSES[name] = stage, soils, green
          BARE[#BARE + 1] = name
          if stage == 1 then DESERT[#DESERT + 1] = name end
        end
      end
    end
    for _, decal in pairs({"sand-decal-", "sand-dune-decal-"}) do
      if decals[decal .. colour] then bare_ground.DESERT_DECALS[#bare_ground.DESERT_DECALS + 1] = decal .. colour end
    end
  end
  for name in pairs(tiles) do
    if alien_ground.kind(name) == "grass" then GRASS[name] = true end
  end
end
bare_ground.DESERT, bare_ground.STAGE, bare_ground.BARE = DESERT, STAGE, BARE
bare_ground.MEMORY, bare_ground.GRASS = MEMORY, GRASS

bare_ground.TUFTS = {"green-hairy-grass", "green-carpet-grass", "green-small-grass", "green-bush-mini", "brown-hairy-grass"}
bare_ground.TUFT_CHANCE = 0.12 -- for each tile that turns to grass

-- Smooth patches from -1 to 1, some 15 tiles wide, that need no storing and repeat only far away.
local function patches(x, y, seed)
  return (math.sin(x * 0.31 + seed) * math.sin(y * 0.27 - seed) + math.sin(x * 0.17 - y * 0.23 + seed * 2)) / 2
end
bare_ground.patches = patches

function bare_ground.next_tile(name, x, y)
  if STAGE[name] == 1 then
    local soils = SOILS[name] or VANILLA_SOILS
    return patches(x, y, 1) > 0.15 and soils[1] or soils[2]
  end
  -- Mostly green, with drier patches.
  local dry, grasses = patches(x, y, 2), GRASSES[name] or VANILLA_GRASSES
  return grasses[dry > 0.7 and 4 or dry > 0.5 and 3 or dry > -0.4 and 1 or 2]
end

-- What bare ground turns into in the end.
function bare_ground.grown(name, x, y)
  while STAGE[name] do name = bare_ground.next_tile(name, x, y) end
  return name
end

return bare_ground
