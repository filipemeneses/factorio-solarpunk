-- Remembers what a force built and where it went: its first garden, its first wind turbine, its first steps on every planet,
-- its first ship, and the first of them past the edge of the solar system. scripts/look-back.lua shows it.
--
-- All of it comes from events, and nothing here ever searches on a tick. Places can be gone later on: paved over, scrapped,
-- deleted. So the next few of each kind are kept too, and the oldest that still stands takes its place. Those lie apart, or all
-- of them would go together with one corner of the factory.
--
-- A game from before this only has what stands when the mod first looks, once, without the hours.

local built = require("scripts.built")

local BOX, DOME, SILO = "solarpunk-planter-box", "solarpunk-garden-dome", "rocket-silo"
local TURBINES = {"solarpunk-wind-turbine", "solarpunk-timber-wind-turbine", "solarpunk-wind-turbine-2"}
local GARDEN = {
  "solarpunk-garden-grass", "solarpunk-flower-meadow", "solarpunk-cottage-garden", "solarpunk-flower-garden", "solarpunk-flower-carpet",
}
local HOME = "nauvis" -- where the journey starts, so nobody lands there
local EDGE = {["solar-system-edge"] = true, ["shattered-planet"] = true}
local KEPT = {garden = 6, turbine = 6, landing = 16, ship = 6, edge = 3} -- places of each kind
local APART = 64 -- tiles between two of a kind
local NEAR = 16 -- tiles round a place in which what was built there may have moved
local HAS_SHIPS = script.active_mods["space-age"] ~= nil

-- storage.journeys[a force's index][kind] = its places, the oldest first. A place:
--   {surface, x, y, tick, first}, or for ships {platform, tick, first}
--   tick: nothing if it is from before the mod looked; first: it is the first of its kind, or on its planet, and not one that takes its place

local lib = {}

local function same(a, b)
  if a.platform then return a.platform == b.platform end
  return a.surface == b.surface and (a.whole or (a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 < APART ^ 2)
end

local function remember(kind, force, place, tick)
  storage.journeys = storage.journeys or {}
  local journey = storage.journeys[force.index]
  if not journey then
    journey = {}
    storage.journeys[force.index] = journey
  end
  local places = journey[kind]
  if not places then
    places = {}
    journey[kind], place.first = places, true
  end
  if #places >= KEPT[kind] then return end
  for _, other in pairs(places) do if same(place, other) then return end end
  place.tick = tick
  places[#places + 1] = place
end

local function spot(entity)
  local at = entity.position
  return {surface = entity.surface, x = at.x, y = at.y}
end

local function land(player_or_pod, force, tick)
  local surface = player_or_pod.surface
  if not surface.planet or surface.name == HOME then return end
  local place = spot(player_or_pod)
  place.whole, place.first = true, true -- one landing for each planet, and it is the first there
  remember("landing", force, place, tick)
end

-- What still stands ------------------------------------------------------------------------------

local function first_of(surface, x, y, names)
  local found = surface.find_entities_filtered{name = names, position = {x, y}, radius = NEAR}
  return surface.get_closest({x, y}, found)
end

-- Each gives the middle of what stands there, or nothing if it is gone. The edge also tells whether that is a garden dome.
local STANDS = {}

function STANDS.garden(place)
  local x, y = place.x, place.y
  local box = first_of(place.surface, x, y, BOX)
  if box then return box.position end
  local tiles = place.surface.find_tiles_filtered{name = GARDEN, position = {x, y}, radius = NEAR}
  if #tiles < 12 then return end -- a few forgotten ones are no garden
  local left, top = 0, 0
  for _, tile in pairs(tiles) do left, top = left + tile.position.x, top + tile.position.y end
  return {x = left / #tiles, y = top / #tiles}
end

function STANDS.turbine(place)
  local turbine = first_of(place.surface, place.x, place.y, TURBINES)
  return turbine and turbine.position
end

function STANDS.landing(place)
  return place.surface.is_chunk_generated({math.floor(place.x / 32), math.floor(place.y / 32)}) and {x = place.x, y = place.y} or nil
end

function STANDS.ship(place)
  if not place.platform then
    local silo = first_of(place.surface, place.x, place.y, SILO)
    return silo and silo.position
  end
  local hub = place.platform.hub
  return hub and hub.valid and hub.position
end

function STANDS.edge(place)
  local at = STANDS.ship(place)
  if at and prototypes.entity[DOME] then -- where the tree grew
    local dome = place.platform.surface.find_entities_filtered{name = DOME, limit = 1}[1]
    if dome then return dome.position, true end
  end
  return at
end

local function is_there(place)
  if place.platform then return place.platform.valid and place.platform.surface ~= nil and place.platform.scheduled_for_deletion == 0 end
  return place.surface.valid
end

local ORDER = {garden = 1, turbine = 2, ship = 3, landing = 3, edge = 4} -- of those whose hour nobody knows

-- The places that still stand, in the order in which they came:
--   {kind, surface, x, y, first, tick, name = the ship's, dome = this is where the garden dome stands}
function lib.of(force)
  local journey, found = storage.journeys and storage.journeys[force.index], {}
  for kind, places in pairs(journey or {}) do
    for i = 1, #places do
      local place = table.remove(places, 1)
      local at, dome
      if is_there(place) then at, dome = STANDS[kind](place) end
      if at then
        local platform = place.platform
        found[#found + 1] = {
          kind = kind, surface = platform and platform.surface or place.surface, x = at.x, y = at.y, first = place.first, tick = place.tick,
          name = platform and platform.name, rocket = kind == "ship" and not platform or nil, dome = dome,
        }
        if kind ~= "landing" then
          table.insert(places, 1, place)
          break
        end
      end
      if at then places[#places + 1] = place end -- all landings, each at its old number. What is gone is forgotten, which makes room
    end
  end
  -- Whatever has no hour is from before the mod looked, so it comes first. Planets and ships are numbered in the order of the first visit.
  table.sort(found, function(a, b)
    if a.tick ~= b.tick then return (a.tick or -1) < (b.tick or -1) end
    if ORDER[a.kind] ~= ORDER[b.kind] then return ORDER[a.kind] < ORDER[b.kind] end
    return a.surface.index < b.surface.index
  end)
  return found
end

-- A game from before -----------------------------------------------------------------------------

local function add_all(kind, names)
  local found = {}
  for _, surface in pairs(game.surfaces) do
    if not surface.platform then
      for _, entity in pairs(surface.find_entities_filtered{name = names}) do found[#found + 1] = entity end
    end
  end
  table.sort(found, function(a, b) return a.unit_number < b.unit_number end) -- as they were built
  for _, entity in ipairs(found) do
    if kind ~= "ship" or entity.force.rockets_launched > 0 then remember(kind, entity.force, spot(entity)) end
  end
end

-- Where a force most likely came down: its landing pad, else its silo, else anything it built.
local function add_planet(surface, force)
  for _, filter in ipairs({{type = "cargo-landing-pad"}, {type = "rocket-silo"}, {type = {"roboport", "electric-pole", "container"}}}) do
    filter.force, filter.limit = force, 1
    local thing = surface.find_entities_filtered(filter)[1]
    if thing then return land(thing, force) end
  end
end

local function look_once()
  if storage.journeys then return end
  storage.journeys = {}
  add_all("garden", BOX)
  add_all("turbine", TURBINES)
  if not HAS_SHIPS then add_all("ship", SILO) end
  for _, force in pairs(game.forces) do
    if #force.players > 0 then
      for _, planet in pairs(game.planets) do
        if planet.surface then add_planet(planet.surface, force) end
      end
      local platforms = {}
      for _, platform in pairs(force.platforms) do platforms[#platforms + 1] = platform end
      table.sort(platforms, function(a, b) return a.index < b.index end)
      for _, platform in ipairs(platforms) do
        remember("ship", force, {platform = platform})
        local last = platform.last_visited_space_location
        if last and EDGE[last.name] then remember("edge", force, {platform = platform}) end
      end
    end
  end
end

-- For tests: as if this were the first time.
function lib.look_anew()
  storage.journeys = nil
  look_once()
end

lib.on_init = look_once
lib.on_configuration_changed = look_once

-- Events -----------------------------------------------------------------------------------------

lib.events = built.events({BOX, table.unpack(TURBINES)}, function(entity, event)
  if entity.surface.platform then return end
  remember(entity.name == BOX and "garden" or "turbine", entity.force, spot(entity), event.tick)
end)

-- The game tells of it when a pod with a player is down, so the place is where they step out.
lib.events[defines.events.on_cargo_pod_finished_descending] = function(event)
  local player = event.player_index and game.get_player(event.player_index)
  if player and event.cargo_pod.valid then land(event.cargo_pod, player.force, event.tick) end
end

-- However else they came: another mod's portal, or a new game that starts on another planet.
lib.events[defines.events.on_player_changed_surface] = function(event)
  local player = game.get_player(event.player_index)
  local body = player.controller_type == defines.controllers.character and player.character
  if body and not body.cargo_pod then land(body, player.force, event.tick) end
end

lib.events[defines.events.on_surface_created] = function(event)
  local platform = HAS_SHIPS and game.get_surface(event.surface_index).platform
  if platform then remember("ship", platform.force, {platform = platform}, event.tick) end
end

-- A ship changes its state wherever it stops, turns or sets off, so this hears of the edge at the latest when it turns for home.
lib.events[defines.events.on_space_platform_changed_state] = function(event)
  local last = event.platform.last_visited_space_location
  if last and EDGE[last.name] then remember("edge", event.platform.force, {platform = event.platform}, event.tick) end
end

if not HAS_SHIPS then -- the first rocket stands for the ship
  lib.events[defines.events.on_rocket_launched] = function(event)
    local silo = event.rocket_silo
    if silo and silo.valid then remember("ship", silo.force, spot(silo), event.tick) end
  end
end

-- The first of two forces that become one is the older of both.
lib.events[defines.events.on_forces_merged] = function(event)
  local journeys = storage.journeys or {}
  local old, new = journeys[event.source_index], journeys[event.destination.index]
  journeys[event.source_index] = nil
  if not (old and new) then
    journeys[event.destination.index] = old or new
    return
  end
  for kind, places in pairs(old) do
    local all = new[kind] or {}
    for _, place in pairs(places) do
      local known = false
      for _, other in pairs(all) do known = known or same(place, other) end
      if not known then all[#all + 1] = place end
    end
    table.sort(all, function(a, b) return (a.tick or -1) < (b.tick or -1) end)
    for i, place in ipairs(all) do place.first = (i == 1 or place.whole) and place.first or nil end
    while #all > KEPT[kind] do table.remove(all) end
    new[kind] = all
  end
end

-- For tests.
lib.add_remote_interface = function()
  remote.add_interface("solarpunk-journey", {of = function(force) return lib.of(game.forces[force]) end, look_anew = lib.look_anew})
end

return lib
