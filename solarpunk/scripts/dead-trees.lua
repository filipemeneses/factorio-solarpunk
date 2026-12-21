-- Which trees are dead, for the seed bomb and the restoration port.
--
-- Vanilla's dry and dead trees never had leaves. A living tree in dirty air loses leaves (its stage,
-- from 1) and colour (its gray stage, 0 to 15), a step at a time, and each stops somewhere else: some
-- keep a few grey leaves for good. Counting a lost stage as four steps of grey, every tree in a chunk
-- that has had its share ends at 11 or more (measured in 2.1.25 on 100 trees at 70, 150 and 400
-- pollution, after half an hour to three hours), so a tree at 11 is as good as dead.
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

function dead_trees.random_living() return LIVING[math.random(#LIVING)] end

return dead_trees
