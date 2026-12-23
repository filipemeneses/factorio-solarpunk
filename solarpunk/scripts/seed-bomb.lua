-- A seed bomb brings the dead trees around it back to life, then plants more on open ground, up to
-- 5 to 10 trees in all. Withered trees get their leaves back where they stand.
local dead_trees = require("scripts.dead-trees")

local RADIUS = 5

-- Returns how many dead trees live again. Trees that had only begun to wither recover too, uncounted.
local function restore(surface, center)
  local count = 0
  for _, tree in pairs(surface.find_entities_filtered{position = center, radius = RADIUS, type = {"tree", "plant"}}) do
    if not tree.to_be_deconstructed() then
      if dead_trees.is_bare(tree) then
        local position = tree.position
        local name = dead_trees.living_for(surface, position)
        if name then
          count = count + 1
          tree.destroy{raise_destroy = true}
          surface.create_entity{name = name, position = position, force = "neutral"}
        end
      else
        if dead_trees.is_dead(tree) then count = count + 1 end
        if dead_trees.withering(tree) > 0 then tree.tree_stage_index, tree.tree_gray_stage_index = 1, 0 end
      end
    end
  end
  return count
end

local function plant(event)
  if event.effect_id ~= "solarpunk-seed-bomb" then return end
  local surface = game.surfaces[event.surface_index]
  local center = event.target_position
  if not center or surface.platform then return end
  local space_age = script.active_mods["space-age"]
  if space_age and surface.planet and surface.planet.name ~= "nauvis" then return end

  local remaining = math.random(5, 10) - restore(surface, center)
  if remaining <= 0 then return end
  -- Sample uniformly across the disk. Bound the work even on a fully occupied site.
  for attempt = 1, 40 do
    local angle = math.random() * 2 * math.pi
    local radius = RADIUS * math.sqrt(math.random())
    local position = {center.x + radius * math.cos(angle), center.y + radius * math.sin(angle)}
    local tree = {
      name = dead_trees.sprout_for(surface, position),
      position = position, force = "neutral",
    }
    local planted = tree.name and surface.can_place_entity(tree) and surface.create_entity(tree)
    if planted then
      if space_age then
        surface.create_entity{name = "solarpunk-seed-dust", position = planted.position}
      end
      remaining = remaining - 1
      if remaining == 0 then break end
    end
  end
end

return {events = {[defines.events.on_script_trigger_effect] = plant}}
