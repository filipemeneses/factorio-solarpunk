-- An entity has one collision box, so whatever people and trains go through or under stops nobody by itself. Its solid ends are hidden
-- entities of their own: this puts them there and takes them away with the building, however it comes and goes. For the hedge arch, the
-- root arch and the green bridge.
local built = require("scripts.built")
local orders = require("scripts.orders")

-- key: the place in storage. names: the buildings. parts: all names their hidden parts have.
-- places(entity): where its parts stand, a list of {name of the part, x, y}
-- A building falls when one of its parts is destroyed.
-- storage[key] = {sets = {[a building's unit number] = {of = it, parts = {{entity, unit}, ...}}}, owners = {[a part's unit number] = its building's}}
return function(key, names, parts, places)
  local lib, ours = {}, {}
  for _, name in pairs(names) do ours[name] = true end

  local function forget(unit)
    local all = storage[key]
    local set = all.sets[unit]
    if not set then return end
    all.sets[unit] = nil
    for _, part in pairs(set.parts) do
      if part.unit then all.owners[part.unit] = nil end
      if part.entity.valid then part.entity.destroy() end
    end
  end

  function lib.stand(entity)
    local all, unit, surface = storage[key], entity.unit_number, entity.surface
    forget(unit)
    local set = {of = entity, parts = {}}
    all.sets[unit] = set
    script.register_on_object_destroyed(entity)
    for _, place in pairs(places(entity)) do
      -- The parts of a building that this one has just replaced still stand, and would keep the new ones out.
      for _, old in pairs(surface.find_entities_filtered{name = parts, position = {place[2], place[3]}}) do old.destroy() end
      -- As good as the building, which falls with them. Whoever stands there is moved aside.
      local part = surface.create_entity{
        name = place[1], position = {place[2], place[3]}, force = entity.force, quality = entity.quality,
        create_build_effect_smoke = false, move_stuck_players = true,
      }
      if part then
        set.parts[#set.parts + 1] = {entity = part, unit = part.unit_number}
        all.owners[part.unit_number] = unit
        script.register_on_object_destroyed(part)
      end
    end
  end

  -- Gives every building its parts afresh: after a mod update, or when added to a save.
  function lib.rebuild()
    storage[key] = {sets = {}, owners = {}}
    for _, surface in pairs(game.surfaces) do
      for _, part in pairs(surface.find_entities_filtered{name = parts}) do part.destroy() end
      for _, entity in pairs(surface.find_entities_filtered{name = names}) do lib.stand(entity) end
    end
  end

  -- Puts another of the buildings in the place of one, or of a ghost of one, with all that the old one had. Returns the new one.
  function lib.swap(entity, name)
    local surface, user = entity.surface, entity.last_user
    local spec =
    {
      name = name, position = entity.position, direction = entity.direction, force = entity.force, quality = entity.quality,
      create_build_effect_smoke = false,
    }
    local share, ordered
    if entity.type == "entity-ghost" then
      spec.name, spec.inner_name, spec.tags = "entity-ghost", name, entity.tags
    else
      share, ordered = entity.get_health_ratio(), orders.of(entity)
      forget(entity.unit_number)
    end
    entity.destroy()
    local new = surface.create_entity(spec)
    if not new then return end
    if user then new.last_user = user end
    if not share then return new end
    new.health = share * new.max_health
    lib.stand(new)
    orders.give(new, ordered)
    return new
  end

  local wanted = {}
  for _, list in pairs({names, parts}) do for _, name in pairs(list) do wanted[#wanted + 1] = name end end
  lib.events = built.events(wanted, function(entity, event)
    if not storage[key] then lib.rebuild() end
    if ours[entity.name] then lib.stand(entity)
    elseif event.name == defines.events.on_entity_cloned then entity.destroy() end -- the cloned building gets parts of its own
  end)

  local function again(event)
    local entity = event.entity
    if entity.valid and ours[entity.name] and storage[key] then lib.stand(entity) end
  end
  lib.events[defines.events.on_player_rotated_entity] = again
  lib.events[defines.events.on_player_flipped_entity] = again
  lib.events[defines.events.script_raised_teleported] = again -- another mod moved it

  -- The building is gone, and so are its parts. Or a part was destroyed: the building falls.
  lib.events[defines.events.on_object_destroyed] = function(event)
    local all = storage[key]
    if not all or event.type ~= defines.target_type.entity then return end
    local unit = event.useful_id
    if all.sets[unit] then return forget(unit) end
    local owner = all.owners[unit]
    if not owner then return end
    local entity = all.sets[owner].of
    forget(owner)
    if entity.valid then entity.die() end
  end
  lib.on_init, lib.on_configuration_changed = lib.rebuild, lib.rebuild
  return lib
end
