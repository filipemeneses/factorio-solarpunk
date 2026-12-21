-- The restoration port turns the desert around it into grassland. Its recipe uses up water, and each
-- finished craft sends out one drone (prototypes/base/restoration-port.lua). The drone waters and
-- plants one spot, and every tile it reaches moves one step on: desert to soil, soil to grass.
--
-- The port goes over its area from the middle outwards: first the desert, then the soil. Spots overlap
-- a little, so the first grass shows near the port within a minute, long before the second round. When
-- nothing is left it rests, uses no water, and looks round now and then for new bare ground (land
-- just explored, or a floor just lifted). Only bare Nauvis ground is ever changed, by name, so
-- water, floors, gardens, ore, cliffs and buildings stay as they are. The green stays for good.

local built = require("scripts.built")

local NAME = "solarpunk-restoration-port"
local DRONE = "solarpunk-restoration-drone"

local DESERT = {"sand-1", "sand-2", "sand-3", "red-desert-0", "red-desert-1", "red-desert-2", "red-desert-3"}
local SOIL = {"dry-dirt", "dirt-1", "dirt-2", "dirt-3", "dirt-4", "dirt-5", "dirt-6", "dirt-7"}
local STAGE, BARE = {}, {}
for stage, names in pairs({DESERT, SOIL}) do
  for _, name in pairs(names) do STAGE[name] = stage; BARE[#BARE + 1] = name end
end
-- Vanilla's marks of sand and mud, cleared from ground that has turned to grass.
local DESERT_DECALS = {"red-desert-decal", "sand-decal", "sand-dune-decal", "cracked-mud-decal", "light-mud-decal"}
local TUFTS = {"green-hairy-grass", "green-carpet-grass", "green-small-grass", "green-bush-mini", "brown-hairy-grass"}
local TREES = {"tree-01", "tree-02", "tree-04", "tree-05"}

local UPDATE_TICKS = 10
local SPOT = 5 -- the area is a grid of spots this many tiles apart
local SPOTS = 22 -- a side: 110 tiles, a radius of 55 as in the prototype
local NEED = 3 -- how far from its middle a spot is checked for bare ground: just its own square
local REACH = 3.6 -- how far a drone always reaches: past NEED, so no spot is flown to twice for nothing
local RAGGED = 1.2 -- how much further a drone reaches in places, so the edges look natural
local SPEED = 0.15 -- tiles per tick
local HOVER_TICKS = 90
local LOOKS = 4 -- spots a port may look at per update while it is choosing the next one
local REST_TICKS = 60 -- a resting port looks at one spot this often
local LOST_TICKS = 3600 -- a drone not heard of for this long (its chunk was deleted) is forgotten
local TUFT_CHANCE = 0.12
local GROVE_CHANCE, LONE_CHANCE = 0.45, 0.02 -- that a visit plants a tree, in a grove and in the open

local restored = {diode = defines.entity_status_diode.green, label = {"solarpunk.land-restored"}}

-- The spots from the middle outwards, a little out of order so the green doesn't grow as a square.
-- The same for every port, and never stored: the order is fixed, not random.
local spots = {}
for i = 0, SPOTS * SPOTS - 1 do
  local x = (i % SPOTS - (SPOTS - 1) / 2) * SPOT
  local y = (math.floor(i / SPOTS) - (SPOTS - 1) / 2) * SPOT
  spots[i + 1] = {x = x, y = y, order = math.sqrt(x * x + y * y) + (i * 7919 % 97) / 97 * 9, i = i}
end
table.sort(spots, function(a, b)
  if a.order ~= b.order then return a.order < b.order end
  return a.i < b.i
end)

-- Smooth patches from -1 to 1, some 15 tiles wide, that need no storing and repeat only far away.
local function patches(x, y, seed)
  return (math.sin(x * 0.31 + seed) * math.sin(y * 0.27 - seed) + math.sin(x * 0.17 - y * 0.23 + seed * 2)) / 2
end

local function next_tile(name, x, y)
  if STAGE[name] == 1 then return patches(x, y, 1) > 0.15 and "dirt-4" or "dirt-6" end
  -- Mostly green, with drier patches.
  local dry = patches(x, y, 2)
  return dry > 0.7 and "grass-4" or dry > 0.5 and "grass-3" or dry > -0.4 and "grass-1" or "grass-2"
end

local function key(surface_index, position)
  return surface_index .. ":" .. math.floor(position.x * 2 + 0.5) .. ":" .. math.floor(position.y * 2 + 0.5)
end

-- storage.restoration = {ports = {[unit_number] = port}, flights = {[key] = flight}}
local function state()
  storage.restoration = storage.restoration or {ports = {}, flights = {}}
  return storage.restoration
end

local function add(entity)
  state().ports[entity.unit_number] =
  {
    entity = entity,
    launched = entity.products_finished,
    stage = 1, -- 1: looking for desert; 2: for any bare ground
    at = 0, -- the last spot looked at
    found = false, -- whether this round has found any work
    target = nil, -- where the next drone goes
  }
end

local function set_resting(port, resting)
  port.resting = resting or nil
  port.entity.disabled_by_script = resting
  port.entity.custom_status = resting and restored or nil
end

-- Another drone is on its way to this spot, or one of a neighbouring port's overlapping spots.
local function is_taken(flights, surface_index, position)
  for _, flight in pairs(flights) do
    if flight.surface == surface_index and math.abs(flight.position.x - position.x) < SPOT
      and math.abs(flight.position.y - position.y) < SPOT then return true end
  end
  return false
end

-- Looks at the next spot of the round, and makes it the target if it needs a drone.
local function look(port, flights)
  local surface = port.entity.surface
  port.at = port.at + 1
  local spot = spots[port.at]
  if not spot then
    port.at = 0
    if port.stage == 1 then
      port.stage, port.found = 2, false
    elseif port.found then
      port.found = false
    elseif not port.resting then
      set_resting(port, true)
    end
    return
  end
  local center = port.entity.position
  local position = {x = center.x + spot.x, y = center.y + spot.y}
  local names = port.stage == 1 and DESERT or BARE
  if surface.count_tiles_filtered{position = position, radius = NEED, name = names, limit = 1} == 0 then return end
  port.found = true
  if is_taken(flights, surface.index, position) then return end
  port.target = position
  if port.resting then set_resting(port, false) end
end

local function launch(port, flights)
  local entity, target = port.entity, port.target
  port.target = nil
  port.launched = port.launched + 1
  -- Another port may have been there since.
  local surface = entity.surface
  if is_taken(flights, surface.index, target) then return end
  flights[key(surface.index, target)] =
  {
    surface = surface.index, position = target, home = entity.position, force = entity.force_index, tick = game.tick,
  }
  surface.create_entity{
    name = DRONE, position = entity.position, source = entity, target = target, speed = SPEED, force = entity.force,
  }
end

local function update_port(port, flights, tick)
  if port.resting then
    if tick % REST_TICKS == 0 then look(port, flights) end
    return
  end
  for _ = 1, LOOKS do
    if port.target or port.resting then break end
    look(port, flights)
  end
  if port.target and port.entity.products_finished > port.launched then launch(port, flights) end
end

-- Plants a little of what grew: tufts of vanilla's grasses, and here and there a tree in the open.
local function plant(surface, position, grass)
  local tufts = {}
  for _, tile in pairs(grass) do
    if math.random() < TUFT_CHANCE then
      tufts[#tufts + 1] = {name = TUFTS[math.random(#TUFTS)], position = tile.position, amount = 1}
    end
  end
  if tufts[1] then surface.create_decoratives{check_collision = true, decoratives = tufts} end
  -- Small groves with open meadow between them, easy to build in.
  local grove = patches(position.x * 0.6, position.y * 0.6, 4) > 0.35
  if math.random() >= (grove and GROVE_CHANCE or LONE_CHANCE) then return end
  local spot = grass[math.random(#grass)].position
  spot = {x = spot.x + 0.5, y = spot.y + 0.5}
  -- In the open: no ore to cover and no tree to crowd within three tiles, and no building within six,
  -- as trees are tall enough to hide one.
  if surface.count_entities_filtered{position = spot, radius = 3, limit = 1} > 0 then return end
  if surface.count_entities_filtered{position = spot, radius = 6, force = "neutral", invert = true, limit = 1} > 0 then return end
  local tree =
  {
    name = script.active_mods["space-age"] and "tree-plant" or TREES[math.random(#TREES)],
    position = spot, force = "neutral",
  }
  if surface.can_place_entity(tree) then surface.create_entity(tree) end
end

-- Moves the bare tiles within the drone's reach one step on, ground under floors included.
-- `share` is how far the water has spread, up to 1.
local function restore(flight, share)
  local surface, center = game.surfaces[flight.surface], flight.position
  local done = flight.done
  local tiles, grass = {}, {}
  -- Each tile moves one step a visit, however many times the spreading water passes it.
  local function reached(position)
    local x, y = position.x, position.y
    local distance = math.sqrt((x + 0.5 - center.x) ^ 2 + (y + 0.5 - center.y) ^ 2)
    local id = x .. ":" .. y
    if done[id] or distance > (REACH + RAGGED * math.max(0, patches(x * 4, y * 4, 3))) * share then return false end
    done[id] = true
    return true
  end
  local search = {position = center, radius = REACH + RAGGED, name = BARE}
  for _, tile in pairs(surface.find_tiles_filtered(search)) do
    local p = tile.position
    if reached(p) then
      local change = {name = next_tile(tile.name, p.x, p.y), position = p}
      tiles[#tiles + 1] = change
      if STAGE[tile.name] == 2 then grass[#grass + 1] = change end
    end
  end
  for _, tile in pairs(surface.find_tiles_filtered{position = center, radius = REACH, has_hidden_tile = true}) do
    local p, hidden = tile.position, tile.hidden_tile
    if STAGE[hidden] and reached(p) then surface.set_hidden_tile(p, next_tile(hidden, p.x, p.y)) end
  end
  if not tiles[1] then return end
  -- Nothing standing or lying on the ground moves.
  surface.set_tiles(tiles, true, false, false, true)
  if grass[1] then
    for _, tile in pairs(grass) do
      surface.destroy_decoratives{position = tile.position, name = DESERT_DECALS}
    end
    plant(surface, center, grass)
  end
end

local function spray(flight)
  local surface, center = game.surfaces[flight.surface], flight.position
  for _ = 1, 10 do
    local angle, speed = math.random() * 2 * math.pi, math.random() * 0.09
    surface.create_particle{
      name = DRONE .. "-water", position = {center.x, center.y - 0.3}, height = 1.2,
      movement = {math.cos(angle) * speed, math.sin(angle) * speed}, vertical_speed = 0.02, frame_speed = 1,
    }
  end
end

-- A drone has reached its spot: it hovers there and waters.
local function arrive(event)
  if event.effect_id ~= DRONE or not event.target_position then return end
  local flight = state().flights[key(event.surface_index, event.target_position)]
  if not flight then return end
  flight.arrived, flight.done = event.tick, {}
  rendering.draw_animation{
    animation = DRONE .. "-hovering", surface = flight.surface, render_layer = "air-object",
    target = flight.position, time_to_live = HOVER_TICKS + UPDATE_TICKS,
  }
end

local function update_flight(flight, tick)
  local surface = game.surfaces[flight.surface]
  if not surface then return false end
  if not flight.arrived then return tick - flight.tick < LOST_TICKS end
  local share = math.min(1, (tick - flight.arrived) / HOVER_TICKS)
  spray(flight)
  restore(flight, share)
  if share < 1 then return true end
  surface.create_entity{
    name = DRONE .. "-home", position = flight.position, target = flight.home, speed = SPEED,
    force = game.forces[flight.force] or "neutral",
  }
  return false
end

local function find_ports()
  local ports = state().ports
  for _, surface in pairs(game.surfaces) do
    for _, entity in pairs(surface.find_entities_filtered{name = NAME}) do
      if not ports[entity.unit_number] then add(entity) end
    end
  end
end

local events = built.events(function(entity)
  if entity.name == NAME then add(entity) end
end)
events[defines.events.on_script_trigger_effect] = arrive

return {
  on_init = find_ports,
  on_configuration_changed = find_ports,
  events = events,
  on_nth_tick = {
    [UPDATE_TICKS] = function(event)
      local all = storage.restoration
      if not all then return end
      for id, flight in pairs(all.flights) do
        if not update_flight(flight, event.tick) then all.flights[id] = nil end
      end
      for unit, port in pairs(all.ports) do
        if port.entity.valid then update_port(port, all.flights, event.tick) else all.ports[unit] = nil end
      end
    end,
  },
}
