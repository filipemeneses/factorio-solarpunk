-- A sapling becomes its tree in the tick it is planted, by hand, by a robot or by another mod.
-- See prototypes/base/sapling.lua for why it is there at all.
--
-- The kind comes from the ghost's tag. A sapling planted from the hand has none, and grows into what a
-- seed bomb plants: a seedling with Space Age, one of the living trees without.
--
-- This library has to be the last in control.lua: the others would be handed a sapling that is gone.
local built = require("scripts.built")
local dead_trees = require("scripts.dead-trees")
local hardy_plants = require("scripts.hardy-plants")
local pocket_forest = require("scripts.pocket-forest")

local NAME, TAG, SEEDLING = "solarpunk-sapling", "solarpunk_tree", "tree-plant"

-- The tag is free text: only the kinds in prototypes/final/sapling.lua count, which are Nauvis's.
local function kind_of(tags, surface, position)
  local kind, kinds = tags and tags[TAG], prototypes.mod_data["solarpunk-sapling-variations"].data
  if type(kind) == "string" and kinds[kind] and prototypes.entity[kind] then return kind end
  return prototypes.entity[SEEDLING] and SEEDLING or dead_trees.living_for(surface, position) or "tree-04"
end

-- A forced paste over trees that already stand marks them to be felled, to plant the same again. A tree of the
-- ghost's own kind on its very spot stays instead; the game drops the ghost once the tree is let be.
local function keep_standing(ghost)
  local tags = ghost.tags
  local kind = tags and tags[TAG]
  if not kind then return end
  local force, spot = ghost.force, {position = ghost.position, radius = 0.1, type = {"tree", "plant"}}
  for _, tree in pairs(ghost.surface.find_entities_filtered(spot)) do
    if tree.name == kind and tree.to_be_deconstructed(force) then
      tree.cancel_deconstruction(force)
      if ghost.valid then ghost.destroy() end
      return
    end
  end
end

return {events = built.events(NAME, function(sapling, event)
  if sapling.name == "entity-ghost" then return keep_standing(sapling) end
  if sapling.name ~= NAME then return end
  local surface, position, force = sapling.surface, sapling.position, sapling.force
  sapling.destroy()
  local tree = surface.create_entity{name = kind_of(event.tags, surface, position), position = position, force = "neutral", raise_built = true}
  if tree then hardy_plants.planted({tree}, force, event.player_index and game.get_player(event.player_index)) end
  if surface.valid then pocket_forest.planted(surface, position) end
end, NAME)}
