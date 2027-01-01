-- A seed bomb brings the dead trees around it back to life, then plants more on open ground, up to
-- 5 to 10 trees in all. Withered trees get their leaves back where they stand.
local dead_trees = require("scripts.dead-trees")
local fires = require("scripts.fires")
local hardy_plants = require("scripts.hardy-plants")

local RADIUS = 5

-- The game puts a fire right on the tree it burns.
local function burns(surface, tree)
  local names = fires()
  return names[1] and surface.count_entities_filtered{position = tree.position, radius = 0.5, name = names, limit = 1} > 0
end

-- Plants a living tree in an old one's place: another kind if `name` is given, else its twin in full leaf. Returns it.
local function replace(surface, tree, name)
  local spec = {name = name or tree.name, position = tree.position, force = tree.force}
  local colour, shape
  if not name then
    colour, shape = tree.tree_color_index, tree.graphics_variation
    if tree.type == "plant" then spec.tick_grown = tree.tick_grown end
  end
  local pass_on = hardy_plants.stand_in(tree)
  tree.destroy{raise_destroy = true}
  local new = surface.create_entity(spec)
  if not new then return end
  if not name then
    pass_on(new)
    new.tree_color_index, new.graphics_variation = colour, shape
    new.tree_stage_index, new.tree_gray_stage_index = 1, 0
  end
  script.raise_script_built{entity = new}
  return new
end

-- Returns how many dead trees live again, and adds those that are new to a list. Trees that had only begun to wither recover too, uncounted.
--
-- A tree that lost leaves is replaced, as a fire may have taken them. The game blackens a burnt tree for good, so
-- leaves given back to it are black, and no script can see that: a burnt tree reads like one that grew thin.
local function restore(surface, center, new)
  local count = 0
  for _, tree in pairs(surface.find_entities_filtered{position = center, radius = RADIUS, type = {"tree", "plant"}}) do
    -- Another mod may have removed it when it heard of the one before.
    if tree.valid and not tree.to_be_deconstructed() and (dead_trees.is_bare(tree) or dead_trees.withering(tree) > 0)
      and not burns(surface, tree) then
      if dead_trees.is_bare(tree) then
        local name = dead_trees.living_for(surface, tree.position)
        if name then
          count = count + 1
          new[#new + 1] = replace(surface, tree, name)
        end
      else
        if dead_trees.is_dead(tree) then count = count + 1 end
        if tree.tree_stage_index > 1 then replace(surface, tree) else tree.tree_gray_stage_index = 0 end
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

  local new = {}
  local remaining = math.random(5, 10) - restore(surface, center, new)
  -- Sample uniformly across the disk. Bound the work even on a fully occupied site.
  for attempt = 1, remaining > 0 and 40 or 0 do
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
      new[#new + 1] = planted
      remaining = remaining - 1
      if remaining == 0 then break end
    end
  end
  local thrower = event.cause_entity or event.source_entity
  if thrower and thrower.valid then hardy_plants.planted(new, thrower.force, thrower.type == "character" and thrower.player or nil, true) end
end

return {events = {[defines.events.on_script_trigger_effect] = plant}}
