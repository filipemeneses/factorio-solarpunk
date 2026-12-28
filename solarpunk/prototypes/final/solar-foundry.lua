-- The solar foundry is as fast as the foundry, makes what it makes and joins the same pipes, also after another mod has changed the foundry. Without
-- that a player who lays one over the other would lose the recipe.
local ours, foundry = data.raw["assembling-machine"]["solarpunk-solar-foundry"], data.raw["assembling-machine"]["foundry"]

ours.crafting_speed = foundry.crafting_speed
ours.crafting_categories = table.deepcopy(foundry.crafting_categories)
ours.fast_replaceable_group = foundry.fast_replaceable_group
local base = (foundry.effect_receiver or {}).base_effect
ours.effect_receiver.base_effect = {productivity = base and base.productivity or 0}

-- Its pipes only fit a machine of the same size.
if serpent.line(ours.collision_box) == serpent.line(foundry.collision_box) then
  for i, box in pairs(foundry.fluid_boxes or {}) do
    local own = ours.fluid_boxes[i]
    if type(box) == "table" and own then
      own.pipe_connections, own.production_type, own.volume = table.deepcopy(box.pipe_connections), box.production_type, box.volume
    elseif type(box) == "table" then
      ours.fluid_boxes[i] = table.deepcopy(box)
    end
  end
end
