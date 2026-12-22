-- A sapling becomes its tree in the tick it is planted, by hand, by a robot or by another mod.
-- See prototypes/base/sapling.lua for why it is there at all.
--
-- The kind comes from the ghost's tag. A sapling planted from the hand has none, and grows into what a
-- seed bomb plants: a seedling with Space Age, one of the living trees without.
--
-- This library has to be the last in control.lua: the others would be handed a sapling that is gone.
local built = require("scripts.built")
local dead_trees = require("scripts.dead-trees")

local NAME, TAG, SEEDLING = "solarpunk-sapling", "solarpunk_tree", "tree-plant"

-- The tag is free text: only the kinds in prototypes/final/sapling.lua count, which are Nauvis's.
local function kind_of(tags)
  local kind, kinds = tags and tags[TAG], prototypes.mod_data["solarpunk-sapling-variations"].data
  if type(kind) == "string" and kinds[kind] and prototypes.entity[kind] then return kind end
  return prototypes.entity[SEEDLING] and SEEDLING or dead_trees.random_living()
end

return {events = built.events(function(sapling, event)
  if sapling.name ~= NAME then return end
  local surface, position = sapling.surface, sapling.position
  sapling.destroy()
  surface.create_entity{name = kind_of(event.tags), position = position, force = "neutral", raise_built = true}
end)}
