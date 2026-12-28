-- The steam thrusters of saves from before 0.25.0 keep the push they had (prototypes/compat/steam-propulsion.lua). One that an asteroid
-- tears off is rebuilt as it was, so no ship gets faster by itself. Everything planned anew becomes today's engine: a ghost of an early
-- one that comes from a blueprint or a copied ship is swapped as it is set down.
local built = require("scripts.built")

local EARLY, NEW = "solarpunk-steam-thruster-early", "solarpunk-steam-thruster"

local function renew(ghost)
  local surface, by = ghost.surface, ghost.last_user
  local plan =
  {
    name = "entity-ghost", inner_name = NEW, position = ghost.position, direction = ghost.direction, force = ghost.force,
    quality = ghost.quality, tags = ghost.tags, raise_built = true,
  }
  ghost.destroy()
  local new = surface.create_entity(plan)
  if new and by then new.last_user = by end
end

local lib = {}

lib.events = built.events({}, function(ghost, event)
  if event.name ~= defines.events.on_entity_cloned then renew(ghost) end -- a surface that is copied stays what it was
end, EARLY)

-- A ship that was only planned when the save was updated has no early engine yet, and gets none.
function lib.on_configuration_changed(event)
  local ours = event.mod_changes[script.mod_name]
  local old = ours and ours.old_version
  if not old or helpers.compare_versions(old, "0.25.0") >= 0 or not prototypes.entity[EARLY] then return end
  for _, surface in pairs(game.surfaces) do
    if surface.platform and surface.count_entities_filtered{name = EARLY, limit = 1} == 0 then
      for _, ghost in pairs(surface.find_entities_filtered{ghost_name = EARLY}) do renew(ghost) end
    end
  end
end

return lib
