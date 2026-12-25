-- A solar locomotive placed over a locomotive takes its place in the train, and the other way round. The two share a fast
-- replaceable group (data-final-fixes.lua), so the game swaps them by itself. Robots with an upgrade planner need no script.
--
-- The game's swap by hand is a rough one, even between two of its own locomotives (measured in 2.1.28): the new one has another
-- name, the train is left in manual mode at the start of its schedule, a locomotive without wagons has no schedule at all, and
-- one that stands close to another train is coupled to it. A robot's swap does none of that. So a click makes a robot's swap,
-- just before the game would build. The game then finds the right locomotive in place, and builds nothing.

local SOLAR = "solarpunk-solar-locomotive"
-- The game goes by the point of the nearest track that is nearest to the mouse. Up to a tile from the middle of a locomotive it
-- swaps it. Two tiles and more, it places another one in front or behind. In between it does nothing.
local REACH = 1.5
local SLACK = 0.5 -- tiles that a bend is off the straight line between its ends, and some more

local GROUP = prototypes.entity[SOLAR].fast_replaceable_group
local kin = {} -- the locomotives that can take each other's place: ours, the game's and any that another mod adds to the group
for name, prototype in pairs(prototypes.get_entity_filtered{{filter = "type", type = "locomotive"}}) do
  if name == SOLAR or GROUP and prototype.fast_replaceable_group == GROUP then kin[name] = true end
end
local locomotives, rails = {}, {}
for name in pairs(kin) do locomotives[#locomotives + 1] = name end
for name in pairs(prototypes.get_entity_filtered{{filter = "rail"}}) do rails[#rails + 1] = name end

local function nearest_track(surface, at)
  local spot, distance = nil, math.huge
  for _, rail in pairs(surface.find_entities_filtered{name = rails, position = at, radius = 6}) do
    local a = rail.get_rail_end(defines.rail_direction.front).location.position
    local b = rail.get_rail_end(defines.rail_direction.back).location.position
    local x, y = b.x - a.x, b.y - a.y
    local part = math.max(0, math.min(1, ((at.x - a.x) * x + (at.y - a.y) * y) / (x * x + y * y)))
    local point = {x = a.x + part * x, y = a.y + part * y}
    local away = math.sqrt((point.x - at.x) ^ 2 + (point.y - at.y) ^ 2)
    if away < distance then spot, distance = point, away end
  end
  return spot, distance
end

-- The locomotive that a click there would swap, or nil.
local function pointed_at(surface, force, at)
  local spot, distance = nearest_track(surface, at)
  if not spot then return end
  for _, entity in pairs(surface.find_entities_filtered{name = locomotives, force = force, position = spot, radius = REACH}) do
    local place, angle = entity.position, entity.orientation * 2 * math.pi
    -- One that is farther from the mouse than the track stands on another one, under or over it.
    local sideways = math.abs((at.x - place.x) * math.cos(angle) + (at.y - place.y) * math.sin(angle))
    if (spot.x - place.x) ^ 2 + (spot.y - place.y) ^ 2 < REACH ^ 2 and sideways < distance + SLACK then return entity end
  end
end

local function take_one(player, stack)
  if stack.count > 1 then
    stack.count = stack.count - 1
    return
  end
  local more = player.get_main_inventory().find_item_stack{name = stack.name, quality = stack.quality}
  stack.clear()
  if more then stack.swap_stack(more) end
end

local function give_back(player, items, position)
  for i = 1, #items do
    local item = items[i]
    if item.valid_for_read then item.count = item.count - player.insert(item) end
    if item.valid_for_read then
      player.surface.spill_item_stack{position = position, stack = item, enable_looted = true, force = player.force, allow_belts = false}
    end
  end
end

local lib = {}

lib.events =
{
  [defines.events.on_pre_build] = function(event)
    local player = game.get_player(event.player_index)
    if event.build_mode ~= defines.build_mode.normal or player.controller_type == defines.controllers.remote then return end -- ghosts
    local stack = player.cursor_stack
    local place = stack and stack.valid_for_read and stack.prototype.place_result
    if not (place and kin[place.name]) then return end
    local old = pointed_at(player.surface, player.force, event.position)
    if not old or old.name ~= SOLAR and place.name ~= SOLAR then return end
    if old.name == place.name and old.quality == stack.quality then return end
    if stack.grid and stack.grid.count() > 0 then return end -- from another mod: only the game can build what is in it

    local position, stop, manual = old.position, old.train.get_schedule().current, old.train.manual_mode
    local ordered = old.order_upgrade{target = {name = place.name, quality = stack.quality}, force = player.force, player = player}
    if not (ordered and old.valid) then return end -- the map editor makes the swap at once
    local items = game.create_inventory(100)
    local new = old.apply_upgrade(nil, items)
    if new then
      take_one(player, stack)
      give_back(player, items, position)
      if manual and new.valid then -- an upgrade sends it back to its first stop
        local schedule = new.train.get_schedule()
        if schedule.current ~= stop then schedule.go_to_station(stop) end -- turns manual mode off
        new.train.manual_mode = true
      end
      local sound = "entity-build/" .. place.name
      if helpers.is_valid_sound_path(sound) then player.surface.play_sound{path = sound, position = position} end
    elseif old.valid then
      old.cancel_upgrade(player.force, player)
    end
    items.destroy()
  end,
}

return lib
