-- Which trees are dead, for the seed bomb and the restoration port.
--
-- Vanilla's dry and dead trees never had leaves. A living tree in dirty air loses leaves (its stage,
-- from 1) and colour (its gray stage, 0 to 15), a step at a time, and each stops somewhere else: some
-- keep a few grey leaves for good. Counting a lost stage as four steps of grey, every tree in a chunk
-- that has had its share ends at 11 or more (measured in 2.1.25 on 100 trees at 70, 150 and 400
-- pollution, after half an hour to three hours), so a tree at 11 is as good as dead.
local alien_ground = require("scripts.alien-ground")
local dead_trees = {}

local DEAD = {["dry-tree"] = true, ["dry-hairy-tree"] = true, ["dead-tree-desert"] = true,
  ["dead-grey-trunk"] = true, ["dead-dry-hairy-tree"] = true}
local LIVING = {"tree-01", "tree-02", "tree-04", "tree-05"}
local WITHERED = 11

function dead_trees.withering(tree)
  return (tree.tree_stage_index - 1) * 4 + tree.tree_gray_stage_index
end

function dead_trees.is_dead(tree)
  return DEAD[tree.name] or dead_trees.withering(tree) >= WITHERED
end

-- A tree of the kinds that never had leaves.
function dead_trees.is_bare(tree)
  return DEAD[tree.name] or false
end

-- Alien Biomes: its trees by the ground they grow wild on, as lists and as sets, or nil without it. Its names are
-- tree-<where>-<letter>.
local WILD, IS_WILD
if script.active_mods["alien-biomes"] then
  local where = {grass = {"grassland", "wetland"}, dirt = {"dryland"}, sand = {"desert", "palm"}, snow = {"snow"}, volcanic = {"volcanic"}}
  WILD, IS_WILD = {}, {}
  for ground, places in pairs(where) do
    WILD[ground], IS_WILD[ground] = {}, {}
    for name in pairs(prototypes.get_entity_filtered{{filter = "type", type = "tree"}}) do
      for _, place in pairs(places) do
        if name:find("^tree%-" .. place .. "%-%w+$") then WILD[ground][#WILD[ground] + 1] = name; IS_WILD[ground][name] = true end
      end
    end
  end
end

-- Anything that isn't Alien Biomes' own ground, such as a garden, is as good as grass.
local function ground_at(surface, position)
  local tile = surface.get_tile(position)
  return tile.valid and alien_ground.kind(tile.name) or "grass"
end

-- Whether a tree can live there. Nothing grows on Alien Biomes' ice and glowing ground, and Space Age's seedling
-- not on its snow and volcanic ground either.
function dead_trees.can_live(surface, position, seedling)
  if not WILD then return true end
  local ground = ground_at(surface, position)
  return (alien_ground.FERTILE[ground] or not seedling and WILD[ground] and WILD[ground][1]) and true or false
end

-- A living, grown tree for a place, or nil if none can live there. On Alien Biomes' ground it is a kind that
-- grows wild on it: mostly one that already stands near, so that new trees fit in with the old.
function dead_trees.living_for(surface, position)
  local wild = WILD and WILD[ground_at(surface, position)]
  if not WILD or wild and not wild[1] then return LIVING[math.random(#LIVING)] end
  if not wild then return end
  if math.random() < 0.75 then
    local is_wild, near = IS_WILD[ground_at(surface, position)], {}
    for _, tree in pairs(surface.find_entities_filtered{position = position, radius = 20, type = "tree", limit = 12}) do
      if is_wild[tree.name] then near[#near + 1] = tree.name end
    end
    if near[1] then return near[math.random(#near)] end
  end
  return wild[math.random(#wild)]
end

-- What to plant on open ground: Space Age's seedling, or without it a grown tree. Nil where none can live.
function dead_trees.sprout_for(surface, position)
  if script.active_mods["space-age"] then return dead_trees.can_live(surface, position, true) and "tree-plant" or nil end
  return dead_trees.living_for(surface, position)
end

return dead_trees
