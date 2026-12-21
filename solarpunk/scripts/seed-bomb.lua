local trees = {"tree-01", "tree-02", "tree-04", "tree-05"}

local function plant(event)
  if event.effect_id ~= "solarpunk-seed-bomb" then return end
  local surface = game.surfaces[event.surface_index]
  local center = event.target_position
  if not center or surface.platform then return end
  local space_age = script.active_mods["space-age"]
  if space_age and surface.planet and surface.planet.name ~= "nauvis" then return end

  local remaining = math.random(5, 10)
  -- Sample uniformly across the disk. Bound the work even on a fully occupied site.
  for attempt = 1, 40 do
    local angle = math.random() * 2 * math.pi
    local radius = 5 * math.sqrt(math.random())
    local position = {center.x + radius * math.cos(angle), center.y + radius * math.sin(angle)}
    local tree = {
      name = space_age and "tree-plant" or trees[math.random(#trees)],
      position = position, force = "neutral",
    }
    local planted = surface.can_place_entity(tree) and surface.create_entity(tree)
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
