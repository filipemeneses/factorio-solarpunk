-- Stand-in until the solar foundry's own pictures are there: the game's foundry in a paler colour, without its smoke.
local foundry = table.deepcopy(require("__space-age__.prototypes.entity.foundry-pictures"))
local set = foundry.graphics_set
for _, layer in pairs(set.animation.layers) do if not layer.draw_as_shadow then layer.tint = {0.75, 0.9, 1} end end
set.working_visualisations = {set.working_visualisations[1], set.working_visualisations[2]}
set.remnants = table.deepcopy(data.raw["corpse"]["foundry-remnants"].animation)
set.pipes_frozen = foundry.pipe_picture_frozen
return set
