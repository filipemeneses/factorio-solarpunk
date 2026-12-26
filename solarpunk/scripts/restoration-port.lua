-- The restoration port turns the desert around it into grassland. Its recipe uses up water, and each
-- finished craft sends out one drone (prototypes/base/restoration-port.lua). The drone waters and
-- plants one spot, and every tile it reaches moves one step on: desert to soil, soil to grass.
--
-- The port goes over its area from the middle outwards: first the desert, then the soil. Spots overlap
-- a little, so the first grass shows near the port within a minute, long before the second round. When
-- nothing is left it rests, uses no water, and looks round now and then for new bare ground (land
-- just explored, or a floor just lifted). Only bare Nauvis ground is ever changed, by name, so
-- water, floors, gardens, ore, cliffs and buildings stay as they are. The green stays for good, unless
-- the map setting "Restored land needs its port" is on: then the desert slowly returns to land that no
-- port stands over.
--
-- The water also washes away the slime of old nests, wherever it falls, and on the second round the drones go
-- to slime on green land too. Slime near a nest or worm that still stands stays.
--
-- When no bare ground is left, the drones replace dead trees (scripts/dead-trees.lua) with new ones, up to
-- CARRY on a flight. In the base game that costs only water, and the old tree is used up. With Space Age
-- each new tree takes a tree seed, and the old tree's wood goes into the port. The port then runs on a
-- second recipe that takes seeds, so running out of them never stops the work on bare ground. While
-- seeds or room for wood are missing the dead trees stay, and the port raises an alert.
--
-- Fertilizer is a bonus. With a bag in the port, a drone sent to desert turns it into grass in one visit,
-- without the round for soil. A bag lasts FEEDS such flights. Soil, dead trees and a port at rest use none.
-- The slot is there because both recipes ask for a bag, and the script lends the machine one for each
-- craft: see "The lent bag" below.
--
-- While it works the port says how much of its land is restored: see land_progress.
--
-- The rest is for the eye. A drone comes up out of the hatch, or sets off from a charging arm when the
-- hatch is in use. Over its spot it rises, lowers its sprinkler head and waters. Back at the port it
-- refills at the tube, charges at an arm and goes down the hatch. In the pool lies the game's own
-- water, under a picture of the empty basin that fades as the port fills.

local achievements = require("scripts.achievements")
local bare_ground = require("scripts.bare-ground")
local built = require("scripts.built")
local dead_trees = require("scripts.dead-trees")
local in_view = require("scripts.in-view")
local own_tiles = require("scripts.own-tiles")
local upgrade = require("scripts.upgrade")

local NAME = "solarpunk-restoration-port"
local DRONE = "solarpunk-restoration-drone"
local HOME = DRONE .. "-home"
local POOL = NAME .. "-pool"
local NEEDS_PORT = "solarpunk-restored-land-needs-port"

local DESERT, STAGE, BARE = bare_ground.DESERT, bare_ground.STAGE, bare_ground.BARE
local DESERT_DECALS, TUFTS, TUFT_CHANCE = bare_ground.DESERT_DECALS, bare_ground.TUFTS, bare_ground.TUFT_CHANCE
local patches, next_tile = bare_ground.patches, bare_ground.next_tile
local GRASS, SLIME = bare_ground.GRASS, bare_ground.SLIME

local FLIGHT, REPLANTING = "solarpunk-restoration-flight", "solarpunk-replanting-flight"
local SEED, WOOD, BAG = "tree-seed", "wood", require("scripts.bag")
local TREE_TYPES = {"tree", "plant"}
local UPDATE_TICKS = 10
local DRONE_TICKS = 5 -- drones are looked at more often: a clip must hand over to a flight in time
local SPOT = 5 -- the area is a grid of spots this many tiles apart
local SPOTS = 22 -- a side: 110 tiles, a radius of 55 as in the prototype
local RADIUS = SPOT * SPOTS / 2
local NEED = 3 -- how far from its middle a spot is checked for bare ground: just its own square
-- How far a drone always reaches: past every tile the check above sees. It counts a tile that only touches
-- its circle, up to 3 by 2 tiles away (3.606); missing one there would keep the port flying for ever.
local REACH = 3.7
local NEST_REACH = 15 -- slime lies up to 14.6 tiles from its nest (measured)
local RAGGED = 1.2 -- how much further a drone reaches in places, so the edges look natural
local SPEED = 0.15 -- tiles per tick
local WATER_TICKS = 90
local HEIGHT, RISE, HEAD = 1.5, 0.5, 0.24 -- flying height, how far it rises to water, how far its head comes down
-- The clips' timings, from the sequences in prototypes/base/restoration-port.lua (2 ticks a frame).
local LEAVE_TICKS, ENTER_TICKS, HATCH_TICKS = 44, 44, 60
local RISE_TICKS, WATERING_TICKS = 24, 144
local TUBE_TICKS, CHARGE_TICKS = 90, 150
-- Where a drone's shadow lies, from the port's middle, when it is over the hatch, at the refill tube
-- and between the arms; and the way it faces there, in sixteenths of a turn from north.
local HATCH = {x = 0, y = 0.6875}
local TUBE = {x = 0, y = -0.6875, direction = 8}
local ARMS =
{
  {x = 1.4375, y = -0.5625, direction = 10}, {x = -1.4375, y = -0.5625, direction = 6},
  {x = -1.4375, y = 1.0625, direction = 2}, {x = 1.4375, y = 1.0625, direction = 14},
}
local HOP_SPEED = 0.08 -- tiles per tick, from place to place at the port
local DRY_TICKS = 300 -- a port this long without water shows an empty pool
local LOOKS = 4 -- spots a port may look at per update while it is choosing the next one
local REST_TICKS = 60 -- a resting port looks at one spot this often
local LOST_TICKS = 3600 -- a drone not heard of for this long (its chunk was deleted) is forgotten
local GROVE_CHANCE, LONE_CHANCE = 0.45, 0.02 -- that a visit plants a tree, in a grove and in the open

local FLIGHT_WATER = 25 -- as in the recipe
local GREENED = 75 -- percent: a port that restores all its land earns the achievement if no more than this was restored at first
local FEEDS = 5 -- flights to desert from one bag of fertilizer
local CARRY = 5 -- dead trees one flight replaces
local MOST_WOOD = 4 * CARRY -- that a flight brings home
local ALERT_AFTER = 600 -- a port alerts once it has waited this long for seeds or for room
local ALERT_TICKS = 300 -- and again this often, or the alert would fade

-- How the desert returns. A full area takes a port 50 minutes, and is lost in 11 hours.
local LEFT_TICKS = 60 * 60 * 60 -- nothing changes for this long after a port is gone
local FADE_TICKS = 70 * 60 -- how long one spot takes to dry out; one starts when the last is done
local FADE_LAG = 40 -- a spot dries to soil this many spots before it is desert again
local FADE_UPDATE = 300

local COUNT_TICKS = 30 * 60 -- a port at work counts its land this often; a full desert takes about this long for each 1%

local STATUS =
{
  restored = {diode = defines.entity_status_diode.green, label = {"solarpunk.land-restored"}},
  working = {diode = defines.entity_status_diode.green, label = {"entity-status.working"}},
  fertilized = {diode = defines.entity_status_diode.green, label = {"solarpunk.port-fertilized"}},
  -- With how much of the land is restored, in percent, after the label's name.
  restoring = {diode = defines.entity_status_diode.green, label = {"solarpunk.port-restoring"}},
  restoring_fertilized = {diode = defines.entity_status_diode.green, label = {"solarpunk.port-restoring-fertilized"}},
  no_water = {diode = defines.entity_status_diode.red, label = {"solarpunk.port-out-of-water"}},
  no_seeds = {diode = defines.entity_status_diode.yellow, label = {"solarpunk.port-out-of-seeds"}},
  full = {diode = defines.entity_status_diode.yellow, label = {"solarpunk.port-full-of-wood"}},
}

-- Whether new trees take seeds: only with Space Age, whose layer adds the second recipe.
local NEEDS_SEEDS = prototypes.recipe[REPLANTING] ~= nil

local use_recipe, set_resting -- below

-- The surface a drone is on, or false if it is gone. Every look at a drone asks for it, and the game makes a new table for each
-- answer, so the answer is kept for the rest of the tick.
local surfaces, surfaces_at = {}, -1
local function surface_of(drone, tick)
  if surfaces_at ~= tick then surfaces, surfaces_at = {}, tick end
  local index = drone.surface
  local surface = surfaces[index]
  if surface == nil then
    surface = game.surfaces[index] or false
    surfaces[index] = surface
  end
  return surface
end

-- What keeps its slime: nests and worms, and nests a player has captured.
local NESTS = {}
for name in pairs(prototypes.get_entity_filtered{{filter = "type", type = "unit-spawner"}, {filter = "type", type = "turret"},
  {filter = "name", name = "captive-biter-spawner"}}) do NESTS[#NESTS + 1] = name end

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

-- Whether a port stands over this place: |dx| and |dy| up to `radius` tiles from one.
local function is_covered(ports, surface_index, x, y, radius)
  for _, port in pairs(ports) do
    if port.surface == surface_index and math.abs(x - port.position.x) <= radius
      and math.abs(y - port.position.y) <= radius then return true end
  end
  return false
end

-- The ports whose middle is up to `far` tiles from a place each way. Whoever has many tiles to ask about asks for these
-- first: a base may have a hundred ports.
local function ports_near(ports, surface_index, x, y, far)
  local near = {}
  for _, port in pairs(ports) do
    local at = port.position
    if port.surface == surface_index and math.abs(x - at.x) <= far and math.abs(y - at.y) <= far then near[#near + 1] = port end
  end
  return near
end

local function sixteenth(at) return math.floor(at * 16 + 0.5) end

local function key(surface_index, position)
  return surface_index .. ":" .. sixteenth(position.x) .. ":" .. sixteenth(position.y)
end

-- The way from one place to another, in sixteenths of a turn clockwise from north.
local function heading(from, to)
  return math.floor(math.atan2(to.x - from.x, from.y - to.y) / (2 * math.pi) * 16 + 0.5) % 16
end

-- storage.restoration = {ports = {[unit_number] = port}, flights = {[key] = flight}, guests = {guest},
--   was = {[surface_index] = {[cell] = string}}, fades = {[unit_number of the port that left] = fade}}
-- A flight is a drone on its way out or watering, a guest one on its way home or at a port. Each is looked at every
-- DRONE_TICKS, in a tick of its own: `phase`, 0 to 9, keeps the drones of many ports from all falling in the same one.
-- Those in saves up to 0.0.25 have none.
local function state()
  storage.restoration = storage.restoration or {ports = {}, flights = {}}
  local all = storage.restoration
  all.guests, all.was, all.fades = all.guests or {}, all.was or {}, all.fades or {}
  return all
end

-- What restored land was before. One string for each 8x8 cell of the map, with a letter for each tile:
-- this takes far less room in a save than a table of tiles.
local CELL, EMPTY = 8, ("."):rep(64)
local LETTER, MEMORY = {}, bare_ground.MEMORY
for i, name in ipairs(MEMORY) do LETTER[name] = string.char(64 + i) end

local function in_cell(x, y)
  local cx, cy = math.floor(x / CELL), math.floor(y / CELL)
  return (cx + 131072) * 262144 + cy + 131072, (y - cy * CELL) * CELL + x - cx * CELL + 1
end

local function old_ground(surface_index, x, y)
  local cells = storage.restoration.was[surface_index]
  if not cells then return end
  local cell, at = in_cell(x, y)
  local name = cells[cell] and MEMORY[cells[cell]:byte(at) - 64]
  return STAGE[name] and name or nil -- not the ground of a mod that is gone
end

-- Whether anything at all is remembered of these tiles. Quick, as it reads whole rows of letters: a row of a cell is eight.
local function any_old_ground(cells, left, top, right, bottom)
  for cy = math.floor(top / CELL), math.floor(bottom / CELL) do
    for cx = math.floor(left / CELL), math.floor(right / CELL) do
      local letters = cells[(cx + 131072) * 262144 + cy + 131072]
      if letters then
        local from, to = math.max(left - cx * CELL, 0) + 1, math.min(right - cx * CELL, CELL - 1) + 1
        for y = math.max(top - cy * CELL, 0), math.min(bottom - cy * CELL, CELL - 1) do
          local at = letters:find("[^.]", y * CELL + from)
          if not at then break end -- nor in the rows below
          if at <= y * CELL + to then return true end
        end
      end
    end
  end
  return false
end

-- `name` nil forgets the tile.
local function set_old_ground(surface_index, x, y, name)
  local was = storage.restoration.was
  was[surface_index] = was[surface_index] or {}
  local cells, cell, at = was[surface_index], in_cell(x, y)
  local letters = cells[cell] or EMPTY
  letters = letters:sub(1, at - 1) .. (LETTER[name] or ".") .. letters:sub(at + 1)
  cells[cell] = letters ~= EMPTY and letters or nil
end

-- Called before each step of a tile towards grass. Soil may be our own first step, so it never replaces
-- an answer; desert is never ours. `below` is what the tile hides: grass that dirty air wore to soil
-- (scripts/land-health.lua) was never bare.
local function remember(surface_index, x, y, name, below)
  if GRASS[below] then return end
  if STAGE[name] == 1 or not old_ground(surface_index, x, y) then set_old_ground(surface_index, x, y, name) end
end

-- Lays the pool's water under a port, and remembers the ground that was there. A port cloned with its ground stands on
-- a pool already: what lay below that, only the port it was cloned from knows.
local function lay_pool(entity, source)
  local surface, center = entity.surface, entity.position
  local ground, tiles, below = {}, {}, {}
  for _, tile in pairs(source and source.ground or {}) do
    below[tile.position.x - math.floor(source.position.x) .. ":" .. tile.position.y - math.floor(source.position.y)] = tile
  end
  for y = -2, -1 do
    for x = -2, 1 do
      local position = {x = math.floor(center.x) + x, y = math.floor(center.y) + y}
      local tile = surface.get_tile(position)
      -- The two back corners would stick out from under the round port: water is painted there.
      if (y == -1 or x == -1 or x == 0) and tile.valid and tile.name ~= POOL then
        ground[#ground + 1] = {name = tile.name, position = position, hidden = tile.hidden_tile, below = tile.double_hidden_tile}
        tiles[#tiles + 1] = {name = POOL, position = position}
      elseif tile.valid and tile.name == POOL and below[x .. ":" .. y] then
        local old = below[x .. ":" .. y]
        ground[#ground + 1] = {name = old.name, position = position, hidden = old.hidden, below = old.below}
      end
    end
  end
  surface.set_tiles(tiles, false, false, false)
  surface.destroy_decoratives{area = {{center.x - 3, center.y - 3}, {center.x + 3, center.y + 4}}}
  return ground
end

local function has_worked(port) return port.worked or port.launched > port.first end

-- Bare ground comes back as grass where the port has been at work.
local function lift_pool(port)
  local worked = has_worked(port)
  local surface = game.surfaces[port.surface]
  if not surface then return end
  local tiles = {}
  for _, tile in pairs(port.ground) do
    local p = tile.position
    local now = surface.get_tile(p)
    if now.valid and now.name == POOL then -- the port may have gone with its whole chunk
      local function restored_tile(name, below)
        if name and STAGE[name] and worked then remember(port.surface, p.x, p.y, name, below) end
        while name and STAGE[name] and worked do name = next_tile(name, p.x, p.y) end
        return name
      end
      local below = tile.hidden
      tile.hidden = restored_tile(below, tile.below)
      tiles[#tiles + 1] = {name = restored_tile(tile.name, below), position = p}
    end
  end
  surface.set_tiles(tiles, true, false, false)
  for _, tile in pairs(port.ground) do
    local now = tile.hidden and surface.get_tile(tile.position)
    if now and now.valid and now.name == tile.name then
      surface.set_hidden_tile(tile.position, tile.hidden)
      if tile.below then surface.set_double_hidden_tile(tile.position, tile.below) end
    end
  end
end

-- How far the water over `center` must have spread to get to a tile: up to 1, or it never does.
local function share_of(center, x, y)
  local distance = math.sqrt((x + 0.5 - center.x) ^ 2 + (y + 0.5 - center.y) ^ 2)
  return distance / (REACH + RAGGED * math.max(0, patches(x * 4, y * 4, 3)))
end

-- The tiles a drone over `center` reaches, nearest first: each with `share`, how far the water must
-- have spread, up to 1, to get there.
local function tiles_reached(center)
  local tiles, far = {}, REACH + RAGGED
  for x = math.floor(center.x - far), math.floor(center.x + far) do
    for y = math.floor(center.y - far), math.floor(center.y + far) do
      local share = share_of(center, x, y)
      if share <= 1 then tiles[#tiles + 1] = {x = x, y = y, share = share} end
    end
  end
  table.sort(tiles, function(a, b)
    if a.share ~= b.share then return a.share < b.share end
    if a.x ~= b.x then return a.x < b.x end
    return a.y < b.y
  end)
  return tiles
end

local function slots(port) return port.entity.get_inventory(defines.inventory.crafter_input) end

-- Whether a circuit or the logistic network has switched the port off.
local function switched_off(entity)
  local behavior = entity.get_control_behavior()
  return behavior and behavior.disabled or false
end

-- What the port's window says: a key of STATUS, or nil for the game's own words. `percent` goes with those that show it.
local function tell(port, status, percent)
  local told = status or false
  if port.told == told and port.told_percent == percent then return end
  local shown = STATUS[status]
  if percent then shown = {diode = shown.diode, label = {shown.label[1], tostring(percent)}} end
  port.told, port.told_percent, port.entity.custom_status = told, percent, shown
end

-- The lent bag. Every craft eats a bag from the slot, so the script puts one there just before, and the
-- player's bags stay. port.lent is 1 while a lent bag is in the slot or in the craft, else 0. The game
-- raises an event when a craft ends, before the next one takes its bag, so the count in the slot stays still.
local function will_craft(port)
  local entity = port.entity
  if entity.disabled_by_script or switched_off(entity) or entity.is_crafting() or entity.frozen or entity.energy == 0
    or entity.get_fluid_count("water") < FLIGHT_WATER then return false end
  local recipe = entity.get_recipe()
  if not recipe or recipe.name == REPLANTING and slots(port).get_item_count(SEED) == 0 then return false end
  return not NEEDS_SEEDS or entity.get_output_inventory().can_insert(WOOD)
end

local function lend(port, tick)
  if port.lent == 0 and will_craft(port) then
    port.lent, port.lent_at = slots(port).insert{name = BAG, count = 1}, tick
  end
end

local function settle(port, tick)
  local crafting = port.entity.is_crafting()
  if not port.lent then port.lent = crafting and 1 or 0 end -- a port from before fertilizer
  if crafting and port.lent == 0 then
    -- It started by itself, on a bag of the player's.
    port.lent = slots(port).insert{name = BAG, count = 1}
  elseif not crafting and port.lent == 1 and tick - port.lent_at > 1 then
    slots(port).remove{name = BAG, count = 1} -- something kept it from starting
    port.lent = 0
  end
end

-- The player's own bags in the slot.
local function bags_in(port)
  local lent = port.lent == 1 and not port.entity.is_crafting() and 1 or 0
  return math.max(0, slots(port).get_item_count(BAG) - lent)
end

local function on_crafted(event)
  local all = storage.restoration
  local port = all and all.ports[event.entity.unit_number]
  if not port then return end
  port.lent = 0
  lend(port, event.tick)
end

-- Puts seeds back into the port. What doesn't fit, or can't go in with the other recipe, is kept in
-- port.stash, and comes out when the port is mined.
local function return_seeds(port, count)
  port.stash = (port.stash or 0) + count
  if port.stash == 0 or port.entity.get_recipe().name ~= REPLANTING then return end
  port.stash = port.stash - slots(port).insert{name = SEED, count = port.stash}
end

-- Crafts that are done but not flown yet have used up their seed.
local function paid_flights(port) return math.max(0, port.entity.products_finished - port.launched) end

-- Water alone for bare ground, water and seeds for dead trees. The game has one recipe for both without
-- Space Age. Changing it empties the machine, so what comes out goes back in.
function use_recipe(port, name)
  if not NEEDS_SEEDS then return end
  local entity = port.entity
  local old = entity.get_recipe()
  entity.recipe_locked = true
  if old and old.name == name then return end
  -- A craft that is cut short pays its seed back.
  local seeds = old and old.name == REPLANTING and paid_flights(port) + (entity.is_crafting() and 1 or 0) or 0
  local bags = old and bags_in(port) or 0
  local items = entity.set_recipe(name)
  port.launched, port.lent = entity.products_finished, 0
  entity.disabled_by_script = false
  tell(port, nil)
  local left = slots(port).get_item_count(BAG)
  if left > bags then slots(port).remove{name = BAG, count = left - bags}
  elseif left < bags then slots(port).insert{name = BAG, count = bags - left} end
  for _, item in pairs(items) do
    if item.name == WOOD then entity.get_output_inventory().insert(item)
    elseif item.name == SEED then seeds = seeds + item.count end
  end
  return_seeds(port, seeds)
end

-- Land no port stands over any more. Its spots are listed from the outside inwards, only those with
-- land that was restored. The list is made whether or not the setting is on, and waits until it is.
-- It covers 17,000 tiles in one tick, so spots without any remembered ground, or all under one other port, are passed over whole.
local function leave_land(all, unit_number, port)
  if not game.surfaces[port.surface] then return end
  local coming = {} -- drones still on their way plant their spot after the port is gone
  for _, flight in pairs(all.flights) do
    if flight.home == unit_number and flight.surface == port.surface then coming[#coming + 1] = flight.position end
  end
  local todo, cells, others = {}, all.was[port.surface] or {}, ports_near(all.ports, port.surface, port.position.x, port.position.y, 2 * RADIUS + SPOT)
  if not coming[1] and not next(cells) then return end
  for i = #spots, 1, -1 do
    local center = {x = port.position.x + spots[i].x, y = port.position.y + spots[i].y}
    local found = false
    for _, at in pairs(coming) do -- a few at most: making a key for every spot would take longer than all the rest
      found = found or math.abs(at.x - center.x) < 0.1 and math.abs(at.y - center.y) < 0.1
    end
    local left, right = math.floor(center.x - SPOT / 2), math.floor(center.x + SPOT / 2)
    local top, bottom = math.floor(center.y - SPOT / 2), math.floor(center.y + SPOT / 2)
    if not found and any_old_ground(cells, left, top, right, bottom)
      and not is_covered(others, port.surface, center.x, center.y, RADIUS - SPOT / 2 - 1) then
      for x = left, right do
        for y = top, bottom do
          if old_ground(port.surface, x, y) and not is_covered(others, port.surface, x + 0.5, y + 0.5, RADIUS) then
            found = true
            break
          end
        end
        if found then break end
      end
    end
    if found then todo[#todo + 1] = i end
  end
  if todo[1] then
    all.fades[unit_number] = {surface = port.surface, position = port.position, todo = todo, at = 1, ticks = 0, wait = LEFT_TICKS}
  end
end

-- A new port takes over the land within its reach: if it leaves too, the wait starts again. Land left far away is none of its
-- business, and there may be a lot of it: with the setting off it is kept for ever.
local function keep_land(all, port)
  local ports, radius = {port}, RADIUS - SPOT / 2
  for id, fade in pairs(all.fades) do
    if fade.surface == port.surface and math.abs(fade.position.x - port.position.x) <= 2 * RADIUS
      and math.abs(fade.position.y - port.position.y) <= 2 * RADIUS then
      local todo = {}
      -- Spots that are done stay counted, so the rest keeps its place.
      for n, i in ipairs(fade.todo) do
        todo[n] = i ~= 0 and is_covered(ports, fade.surface, fade.position.x + spots[i].x, fade.position.y + spots[i].y, radius) and 0 or i
      end
      fade.todo = todo
      local left = false
      for n = math.max(1, fade.at - FADE_LAG), #todo do left = left or todo[n] ~= 0 end
      if not left then all.fades[id] = nil end
    end
  end
end

-- One step back towards the desert for a tile: from grass to soil when `drying`, else to what it was.
-- Returns nil if there is nothing to do.
local function faded(name, old, drying, x, y)
  if drying then return GRASS[name] and (STAGE[old] == 2 and old or next_tile(old, x, y)) or nil end
  return (GRASS[name] or STAGE[name] == 2) and old or nil
end

-- Fades the tiles of one spot between two shares of its reach. Floors, gardens and trees stay, and the
-- ground under floors fades with the rest.
local function fade_spot(all, fade, n, from, to, drying)
  local spot = spots[fade.todo[n] or 0]
  if not spot then return end
  local surface, tiles = game.surfaces[fade.surface], {}
  local center = {x = fade.position.x + spot.x, y = fade.position.y + spot.y}
  local ports = ports_near(all.ports, fade.surface, center.x, center.y, RADIUS + REACH + RAGGED + 1)
  for _, place in ipairs(tiles_reached(center)) do
    local x, y = place.x, place.y
    if place.share > to then break end
    local old = place.share > from and old_ground(fade.surface, x, y)
    if old and not is_covered(ports, fade.surface, x + 0.5, y + 0.5, RADIUS) then
      local tile = surface.get_tile(x, y)
      if tile.valid then
        local name, hidden = faded(tile.name, old, drying, x, y), tile.hidden_tile
        if name then
          tiles[#tiles + 1] = {name = name, position = {x = x, y = y}}
        elseif hidden and faded(hidden, old, drying, x, y) then
          surface.set_hidden_tile({x, y}, faded(hidden, old, drying, x, y))
        end
      end
      if not drying then set_old_ground(fade.surface, x, y, nil) end
    end
  end
  if not tiles[1] then return end
  own_tiles.set(surface, tiles, true)
  for _, tile in pairs(tiles) do surface.destroy_decoratives{position = tile.position, name = TUFTS} end
end

-- Returns whether there is more to come.
local function update_fade(all, fade)
  if not game.surfaces[fade.surface] then return false end
  if fade.wait > 0 then
    fade.wait = fade.wait - FADE_UPDATE
    return true
  end
  -- Spots another port has taken over cost no time.
  while fade.ticks == 0 and fade.todo[fade.at] == 0 and (fade.todo[fade.at - FADE_LAG] or 0) == 0 do fade.at = fade.at + 1 end
  if fade.at > #fade.todo + FADE_LAG then return false end
  local from = fade.ticks == 0 and -1 or fade.ticks / FADE_TICKS
  fade.ticks = fade.ticks + FADE_UPDATE
  local to = fade.ticks / FADE_TICKS
  fade_spot(all, fade, fade.at, from, to, true)
  fade_spot(all, fade, fade.at - FADE_LAG, from, to, false)
  if fade.ticks >= FADE_TICKS then fade.at, fade.ticks = fade.at + 1, 0 end
  return true
end

-- The seeds of crafts that are done but not flown yet. The game itself hands on the craft in progress in an upgrade.
local function owed_seeds(port)
  local recipe = port.entity.get_recipe()
  return NEEDS_SEEDS and recipe and recipe.name == REPLANTING and paid_flights(port) or 0
end

local function add(entity, source)
  local all = state()
  local ports = all.ports
  if ports[entity.unit_number] then return end
  script.register_on_object_destroyed(entity)
  ports[entity.unit_number] =
  {
    entity = entity,
    surface = entity.surface.index,
    position = entity.position,
    first = entity.products_finished,
    launched = entity.products_finished,
    stage = 1, -- 1: looking for desert; 2: for any bare ground, and old slime; 3: for dead trees
    at = 0, -- the last spot looked at
    found = false, -- whether this round has found any work
    lent = entity.is_crafting() and 1 or 0, -- see "The lent bag"; a cloned port may be at work already
    target = nil, -- where the next drone goes
    hatch = 0, tube = 0, -- the tick from which each is free again
    arms = {}, -- [arm] = true while a drone has it
    ground = lay_pool(entity, source and ports[source.unit_number]),
    dry = 1, wet = -DRY_TICKS, -- how empty the pool looks, 1 to 0; when the port last had water
  }
  local old = upgrade.taken(entity)
  if old then -- the pool stays, so the new port must know the ground below it, and the old one no longer lift it
    local port = ports[entity.unit_number]
    port.ground, port.worked, port.began = old.ground, has_worked(old), old.began
    old.ground = {}
    port.feed, port.stash, port.seeded = old.feed, (old.stash or 0) + (old.owed or 0), old.seeded
    -- The drones that are out come home to the new port, with their wood and the seeds they had left.
    port.hatch, port.tube, port.arms = old.hatch, old.tube, old.arms
    for _, flight in pairs(all.flights) do
      if flight.home == old.unit then flight.home = entity.unit_number end
    end
    for _, guest in pairs(all.guests) do
      if guest.port == old.unit then guest.port = entity.unit_number end
    end
  end
  keep_land(state(), ports[entity.unit_number])
  use_recipe(ports[entity.unit_number], FLIGHT)
end

upgrade.remember(NAME, function(entity)
  local port = state().ports[entity.unit_number]
  if port then port.unit, port.owed = entity.unit_number, owed_seeds(port) end -- the entity is gone when the new one stands
  return port
end)

local function remove(event)
  local all = storage.restoration
  local port = all and all.ports[event.useful_id]
  if not port or port.entity.valid then return end
  all.ports[event.useful_id] = nil
  state() -- a save from before land was remembered
  lift_pool(port)
  leave_land(all, event.useful_id, port)
end

-- A port about to be mined by robots takes back the seeds only the script knows of, as a robot loses
-- what a script adds to its load. The robots then empty the port as they do any machine.
local function on_marked(event)
  local entity = event.entity
  if entity.name ~= NAME then return end
  local port = state().ports[entity.unit_number]
  if not port then return end
  if port.resting then set_resting(port, false) end
  settle(port, event.tick + 2) -- takes back a lent bag that waits in the slot
  if NEEDS_SEEDS then
    port.target, port.short = nil, nil
    use_recipe(port, REPLANTING)
    local paid = paid_flights(port)
    port.launched = entity.products_finished
    -- The craft in progress is lost with the port, so its seed is paid back now, and taken again if the port stays.
    if entity.is_crafting() and not port.refund then port.refund, paid = 1, paid + 1 end
    return_seeds(port, paid)
  end
  entity.disabled_by_script, port.leaving = true, true
end

-- A player who mines a port gets them straight away.
local function on_mined(event)
  local entity = event.entity
  if entity.name ~= NAME then return end
  local port = state().ports[entity.unit_number]
  if not port then return end
  if port.lent == 1 and not entity.is_crafting() then event.buffer.remove{name = BAG, count = 1} end
  if not NEEDS_SEEDS then return end
  local recipe = entity.get_recipe()
  local seeds = (port.stash or 0) + owed_seeds(port)
  if recipe and recipe.name == REPLANTING and entity.is_crafting() and not port.refund then seeds = seeds + 1 end
  port.stash, port.owed = nil, nil -- or an upgrade would hand them on as well
  if seeds > 0 then event.buffer.insert{name = SEED, count = seeds} end
end

local function draw(name, surface, target, ticks, layer)
  return rendering.draw_animation{
    animation = name, surface = surface, target = target, time_to_live = ticks, animation_frame = 1,
    render_layer = layer or "air-object",
  }
end

-- A drone doing something in one place, until `clear`.
local function show(drone, clip, position, ticks)
  drone.clip = draw(DRONE .. "-" .. clip .. "-" .. drone.direction, drone.surface, position, ticks)
end

local function clear(drone)
  if drone.clip then drone.clip.destroy() end
  drone.clip = nil
end

local function at_port(port, place)
  return {x = port.position.x + place.x, y = port.position.y + place.y}
end

-- One flight: a projectile that calls `arrive` or `come_home` where it lands.
local function fly(name, surface, from, to, speed, force)
  surface.create_entity{name = name, position = from, target = to, speed = speed, force = game.forces[force] or "neutral"}
end

local function open_hatch(port, tick)
  port.hatch = tick + HATCH_TICKS
  draw(NAME .. "-hatch", port.surface, port.entity, HATCH_TICKS, "object")
  game.surfaces[port.surface].play_sound{path = NAME .. "-hatch", position = port.position}
end

-- The land is counted again from the start (see land_progress), and nothing of the old count shows until that is done.
local function count_afresh(port) port.count, port.count_at, port.progress = nil, nil, nil end

function set_resting(port, resting)
  port.resting = resting or nil
  count_afresh(port)
  port.entity.disabled_by_script = resting
  tell(port, resting and "restored" or nil)
end

-- Another drone is on its way to this spot, or one of a neighbouring port's overlapping spots.
local function is_taken(flights, surface_index, position)
  local x, y = position.x, position.y
  for _, flight in pairs(flights) do
    local at = flight.position
    if math.abs(at.x - x) < SPOT and math.abs(at.y - y) < SPOT and flight.surface == surface_index then return true end
  end
  return false
end

-- The dead trees of a spot that may be replaced, up to CARRY. A tree marked for removal is left to the
-- robots. A seedling takes more room than a trunk, so one that would press against a building stays.
local function trees_to_replace(surface, position)
  local found, seedling = {}, NEEDS_SEEDS
  local area = {{position.x - SPOT / 2, position.y - SPOT / 2}, {position.x + SPOT / 2, position.y + SPOT / 2}}
  for _, tree in pairs(surface.find_entities_filtered{area = area, type = TREE_TYPES}) do
    if dead_trees.is_dead(tree) and not tree.to_be_deconstructed() then
      local p = tree.position
      if dead_trees.can_live(surface, p, seedling) and surface.count_entities_filtered{area = {{p.x - 0.8, p.y - 0.8}, {p.x + 0.8, p.y + 0.8}},
        force = "neutral", invert = true, limit = 1} == 0 then
        found[#found + 1] = tree
        if #found == CARRY then break end
      end
    end
  end
  return found
end

-- With Space Age the port replaces trees once its force can make seeds.
local function can_replant(port)
  if not NEEDS_SEEDS then return true end
  local recipe = port.entity.force.recipes[SEED]
  return recipe and recipe.enabled
end

local function spot_of(port, at)
  local center, spot = port.position, spots[at]
  return {x = center.x + spot.x, y = center.y + spot.y}
end

local function is_bare_ground(surface, position, names)
  return surface.count_tiles_filtered{position = position, radius = NEED, name = names, limit = 1} > 0
end

-- Where slime lies whose nest is gone, up to `far` tiles from `center` each way: a list of tiles, or with
-- `first` only the first. A patch counts by its middle tile. The game also finds those that only reach into the area.
local function old_slime(surface, center, far, first)
  local found, area = {}, {{center.x - far, center.y - far}, {center.x + far, center.y + far}}
  for _, patch in pairs(surface.find_decoratives_filtered{area = area, name = SLIME}) do
    local at = patch.position
    if math.abs(at.x + 0.5 - center.x) <= far and math.abs(at.y + 0.5 - center.y) <= far
      and surface.count_entities_filtered{position = {at.x + 0.5, at.y + 0.5}, radius = NEST_REACH, name = NESTS, limit = 1} == 0 then
      found[#found + 1] = at
      if first then break end
    end
  end
  return found
end

-- Whether a spot has work for water alone: bare ground, or old slime on any ground.
local function needs_water(surface, position)
  return is_bare_ground(surface, position, BARE) or old_slime(surface, position, SPOT / 2, true)[1] ~= nil
end

local function set_target(port, position, trees)
  if port.resting then set_resting(port, false) end
  port.target, port.trees, port.short = position, trees or nil, nil
  use_recipe(port, trees and REPLANTING or FLIGHT)
end

-- Goes on to the next round when one is over: desert, then all bare ground and old slime until none is found,
-- then dead trees, then back to the ground. A round of trees that finds none lets the port rest.
local function next_round(port)
  port.at = 0
  if port.stage == 1 then
    port.stage = 2
  elseif port.stage == 2 then
    if not port.found then
      if port.began and port.began <= GREENED then achievements.force("solarpunk-greener-pastures", port.entity.force) end
      port.began = nil
      if can_replant(port) then port.stage = 3 elseif not port.resting then set_resting(port, true) end
    end
  else
    port.stage = 2
    if not port.found and not port.resting then set_resting(port, true) end
  end
  port.found = false
end

-- Looks at the next spot of the round, and makes it the target if it needs a drone.
local function look(port, flights, tick)
  local surface = surface_of(port, tick)
  port.at = port.at + 1
  if not spots[port.at] then return next_round(port) end
  local position = spot_of(port, port.at)
  local trees = port.stage == 3
  if trees then
    if #trees_to_replace(surface, position) == 0 then return end
  elseif port.stage == 1 then
    if not is_bare_ground(surface, position, DESERT) then return end
  elseif not needs_water(surface, position) then
    return
  end
  port.found = true
  if is_taken(flights, port.surface, position) then return end
  set_target(port, position, trees)
end

-- A drone that has charged and waits between the arms, for when the hatch is in use.
local function charged_guest(guests, port, tick)
  local unit = port.entity.unit_number
  for id, guest in pairs(guests) do
    if guest.port == unit and guest.step == "charge" and tick >= guest.ready then return id, guest end
  end
end

local function launch(port, all, tick)
  local entity, target = port.entity, port.target
  local surface = entity.surface
  -- Another port may have been there since.
  if is_taken(all.flights, surface.index, target) then
    port.target = nil
    if not port.trees then port.launched = port.launched + 1 end
    return
  end
  local count = port.trees and #trees_to_replace(surface, target)
  if count == 0 then -- gone since: the craft is kept for the next
    port.target = nil
    return
  end
  local flight = {surface = surface.index, position = target, home = entity.unit_number, force = entity.force_index, tick = tick,
    phase = (entity.unit_number + port.at) % UPDATE_TICKS}
  if port.hatch <= tick then
    flight.from = at_port(port, HATCH)
    flight.direction = heading(flight.from, target)
    flight.leaves = tick + LEAVE_TICKS
    open_hatch(port, tick)
    show(flight, "leaving", port.position, LEAVE_TICKS + 14)
  else
    local id, guest = charged_guest(all.guests, port, tick)
    if not guest then return end -- soon
    flight.from, flight.leaves = guest.position, tick
    clear(guest)
    port.arms[guest.arm] = nil
    all.guests[id] = nil
  end
  port.target, port.launched, port.feeding = nil, port.launched + 1, nil
  if not count and is_bare_ground(surface, target, DESERT) then
    if (port.feed or 0) == 0 and bags_in(port) > 0 then
      port.feed = FEEDS * slots(port).remove{name = BAG, count = 1}
      entity.force.get_item_production_statistics(surface).on_flow(BAG, -1)
    end
    if (port.feed or 0) > 0 then
      port.feed, port.feeding, flight.fed = port.feed - 1, true, true
    end
  end
  if count and NEEDS_SEEDS then
    -- The craft paid for the first tree. The drone takes the seeds for the others along.
    local more = count > 1 and slots(port).remove{name = SEED, count = count - 1} or 0
    if more > 0 then entity.force.get_item_production_statistics(surface).on_flow(SEED, -more) end
    count = 1 + more
  end
  flight.trees = count
  all.flights[key(surface.index, target)] = flight
end

-- The pool shows its water while the port has some, and its floor when it has stayed dry.
local function update_pool(port, tick)
  local entity = port.entity
  if entity.get_fluid_count("water") >= 25 or entity.is_crafting() then port.wet = tick end
  local goal = (tick - port.wet >= DRY_TICKS) and 1 or 0
  if port.dry ~= goal then port.dry = goal == 1 and math.min(1, port.dry + 0.08) or math.max(0, port.dry - 0.08) end
  local shown = port.dry > 0 and not entity.frozen
  if port.floor and not port.floor.valid then port.floor = nil end
  if shown and not port.floor then
    port.floor = rendering.draw_sprite{sprite = NAME .. "-drained", surface = entity.surface, target = entity, render_layer = "object"}
  elseif not shown and port.floor then
    port.floor.destroy()
    port.floor = nil
  end
  if port.floor and port.shade ~= port.dry then port.floor.color = {port.dry, port.dry, port.dry, port.dry} end
  port.shade = port.floor and port.dry or nil
end

-- How many drones each port has out for dead trees, by its unit number. Every such port asks, so the drones are counted once
-- in a tick for all of them. What other ports do later in the tick changes nothing for this one.
local carriers, carriers_at = {}, -1
local function carriers_of(unit, flights, tick)
  if carriers_at ~= tick then
    carriers, carriers_at = {}, tick
    for _, flight in pairs(flights) do
      if flight.trees and flight.home then carriers[flight.home] = (carriers[flight.home] or 0) + 1 end
    end
  end
  return carriers[unit] or 0
end

-- Whether there is room for all the wood that one more flight could bring, besides those on their way.
local WOOD_STACK = prototypes.item[WOOD].stack_size
local function has_room(port, flights, tick)
  local entity = port.entity
  local wood = entity.get_output_inventory().get_item_count(WOOD) + MOST_WOOD * (1 + carriers_of(entity.unit_number, flights, tick))
  return wood < WOOD_STACK -- a full stack would stop every craft, for bare ground too
end

local ALERTS = {
  seeds = {icon = {type = "virtual", name = "solarpunk-no-tree-seeds"}, message = {"solarpunk.port-needs-seeds"}},
  wood = {icon = {type = "virtual", name = "solarpunk-no-room-for-wood"}, message = {"solarpunk.port-full-of-wood-alert"}},
}
local function alert(port, tick)
  if tick - port.short_since < ALERT_AFTER or (tick - port.short_since) % ALERT_TICKS >= UPDATE_TICKS then return end
  local about = ALERTS[port.short]
  for _, player in pairs(port.entity.force.connected_players) do
    player.add_custom_alert(port.entity, about.icon, about.message, true)
  end
end

-- How much of the port's land is restored, in whole percent, or nil when no bare ground is left. Desert that has become
-- soil counts as half done, as it needs one more visit. Only ground that is bare or grass counts, not water, floors or
-- gardens. The work of every port and player shows, as this looks at the land itself.
--
-- All of it in one tick would take over a millisecond, so each visit counts one strip: port.count holds the sum so far.
-- The last percentage shows until the new one is done, two seconds later.
local GREEN = {}
for name in pairs(GRASS) do GREEN[#GREEN + 1] = name end
local STRIPS = 11
local STRIP = 2 * RADIUS / STRIPS -- rows of tiles

local function land_progress(port, tick)
  local count = port.count
  if not count then
    if port.count_at and tick < port.count_at then return port.progress end
    count = {strips = 0, bare = 0, desert = 0, green = 0}
    port.count, port.count_at = count, tick + COUNT_TICKS
  end
  local surface, center = port.entity.surface, port.position
  local top = center.y - RADIUS + count.strips * STRIP
  local area = {{center.x - RADIUS, top}, {center.x + RADIUS, top + STRIP}}
  local bare = surface.count_tiles_filtered{area = area, name = BARE}
  if bare > 0 then
    count.bare = count.bare + bare
    count.desert = count.desert + surface.count_tiles_filtered{area = area, name = DESERT}
  end
  count.green = count.green + surface.count_tiles_filtered{area = area, name = GREEN}
  count.strips = count.strips + 1
  if count.strips < STRIPS then return port.progress end
  port.count, port.progress = nil, nil
  if count.bare > 0 then
    port.progress = math.floor((count.green + (count.bare - count.desert) / 2) / (count.green + count.bare) * 100)
    port.began = port.began or port.progress
  end
  return port.progress
end

-- What to say while the port is neither resting nor waiting, and the percentage that goes with it. Without water the
-- game would name the fertilizer as missing too.
local STALLED = {[defines.entity_status.fluid_ingredient_shortage] = true, [defines.entity_status.item_ingredient_shortage] = true}
local function running(port, tick)
  if switched_off(port.entity) then return end -- the game says so itself
  local status = port.entity.status
  if status == defines.entity_status.working then
    local percent = land_progress(port, tick)
    if percent then return port.feeding and "restoring_fertilized" or "restoring", percent end
    return port.feeding and "fertilized" or nil
  end
  return STALLED[status] and port.entity.get_fluid_count("water") < FLIGHT_WATER and "no_water" or nil
end

-- With Space Age, a port on its round of trees: stops the crafts it has no use for, which would use up
-- seeds, and tells what it is short of. Returns whether a drone may leave.
local function mind_seeds(port, all, tick)
  local entity = port.entity
  local recipe = entity.get_recipe()
  if not recipe or recipe.name ~= REPLANTING then
    tell(port, running(port, tick))
    return true
  end
  if port.stash and port.stash > 0 then return_seeds(port, 0) end
  local paid, seeds = paid_flights(port) > 0, slots(port).get_item_count(SEED)
  if seeds > 0 then port.seeded = true end
  local room = not port.trees or has_room(port, all.flights, tick)
  -- Inserters bring no seeds while more than a little wood lies inside: then that is what is in the way.
  local short = port.target and port.trees and (not room and "wood"
    or not paid and seeds == 0 and not entity.is_crafting()
      and (entity.status == defines.entity_status.full_output and "wood" or "seeds")) or nil
  if short ~= port.short then port.short, port.short_since = short, tick end
  local hold = paid or not port.target or not room
  if entity.disabled_by_script ~= hold then entity.disabled_by_script = hold end
  -- The game itself would call a port with wood inside and no seeds "Output full".
  local off = switched_off(entity)
  if short and not off then tell(port, short == "wood" and "full" or "no_seeds")
  elseif hold and not off then tell(port, "working")
  else tell(port, running(port, tick)) end
  if not short then return true end
  -- Ports that never had a seed keep quiet: not everyone wants their dead trees replaced.
  if not off and (short == "wood" or port.seeded) then alert(port, tick) end
  -- Bare ground goes first, also while the port waits.
  if tick % REST_TICKS < UPDATE_TICKS then
    port.ground_at = (port.ground_at or 0) % #spots + 1
    local position, surface = spot_of(port, port.ground_at), entity.surface
    if needs_water(surface, position) and not is_taken(all.flights, surface.index, position) then
      port.stage, port.at, port.found = 1, 0, false
      set_target(port, position)
    elseif #trees_to_replace(surface, port.target) == 0 then
      port.target = nil
    end
  end
  return false
end

local function update_port(port, all, tick)
  local flights = all.flights
  update_pool(port, tick)
  settle(port, tick)
  if port.entity.to_be_deconstructed() then
    -- It starts no more flights, and spends nothing on them.
    if not port.entity.disabled_by_script then port.entity.disabled_by_script = true end
    port.leaving = true
    return
  elseif port.leaving then
    port.leaving, port.entity.disabled_by_script = nil, false
    if port.refund then
      if port.entity.is_crafting() then slots(port).remove{name = SEED, count = port.refund} end
      port.refund = nil
    end
    if port.resting then set_resting(port, true) end
  end
  if port.resting then
    if tick % REST_TICKS < UPDATE_TICKS then look(port, flights, tick) end
    return
  end
  for _ = 1, LOOKS do
    if port.target or port.resting then break end
    look(port, flights, tick)
  end
  if port.resting then return end
  if NEEDS_SEEDS then
    local ready = mind_seeds(port, all, tick)
    lend(port, tick)
    if not ready then return end
  else
    tell(port, running(port, tick))
    lend(port, tick)
  end
  if port.target and port.entity.products_finished > port.launched then launch(port, all, tick) end
end

-- Whether a port stands there: nothing may grow through its pool. `ports` are those that may, or all.
local function under_port(surface, position, ports)
  local index = surface.index
  for _, port in pairs(ports or storage.restoration and storage.restoration.ports or {}) do
    local x, y = position.x + 0.5 - port.position.x, position.y + 0.5 - port.position.y
    if port.surface == index and math.abs(x) < 3 and y > -3 and y < 4 then return true end
  end
  return false
end

-- Plants a little of what grew: tufts of vanilla's grasses, and here and there a tree in the open.
local function plant(surface, position, grass)
  local tufts, ports = {}, ports_near(storage.restoration.ports, surface.index, position.x, position.y, REACH + RAGGED + 5)
  for _, tile in pairs(grass) do
    if math.random() < TUFT_CHANCE and not (ports[1] and under_port(surface, tile.position, ports)) then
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
    name = dead_trees.sprout_for(surface, spot),
    position = spot, force = "neutral",
  }
  if tree.name and surface.can_place_entity(tree) then surface.create_entity(tree) end
end

-- Washes away the old slime the water has newly reached, patch by patch. Listed once a flight, as the tiles are.
local function wash(flight, share, surface)
  local center = flight.position
  flight.slime = flight.slime or old_slime(surface, center, REACH + RAGGED)
  for i, at in pairs(flight.slime) do
    if share_of(center, at.x, at.y) <= share then
      surface.destroy_decoratives{position = at, name = SLIME}
      flight.slime[i] = nil
    end
  end
end

-- Moves the bare tiles the water has newly reached one step on, ground under floors included.
-- `share` is how far it has spread, up to 1. The list is made once a flight and each tile is looked
-- at once, when its turn comes, so it moves one step a visit.
local function restore(flight, share, surface)
  local center = flight.position
  flight.reach = flight.reach or tiles_reached(center)
  local reach, at = flight.reach, flight.at or 1
  state() -- a save from before land was remembered
  local tiles, grass = {}, {}
  while reach[at] and reach[at].share <= share do
    local x, y = reach[at].x, reach[at].y
    local tile = surface.get_tile(x, y)
    if tile.valid then
      local name = tile.name
      if STAGE[name] then
        remember(flight.surface, x, y, name, tile.hidden_tile)
        local next_name = next_tile(name, x, y)
        if flight.fed and STAGE[next_name] then next_name = next_tile(next_name, x, y) end
        local change = {name = next_name, position = {x = x, y = y}}
        tiles[#tiles + 1] = change
        if GRASS[next_name] then grass[#grass + 1] = change end
      else
        local hidden = tile.hidden_tile
        if STAGE[hidden] then
          remember(flight.surface, x, y, hidden, tile.double_hidden_tile)
          -- All the way at once: no drone comes back for ground nobody sees.
          while STAGE[hidden] do hidden = next_tile(hidden, x, y) end
          surface.set_hidden_tile({x, y}, hidden)
        end
      end
    end
    at = at + 1
  end
  flight.at = at
  if not tiles[1] then return end
  own_tiles.set(surface, tiles, true)
  if grass[1] then
    for _, tile in pairs(grass) do
      surface.destroy_decoratives{position = tile.position, name = DESERT_DECALS}
    end
    plant(surface, center, grass)
  end
end

-- Replaces one dead tree of a flight's spot: they come one after another, which looks better and spreads
-- the work. Without Space Age the same kind of tree grows back, fully grown, and the old one is used up.
-- With it a seedling is planted, the wood goes into the port, and seeds that found no dead tree go back.
local function replant(flight, all, surface)
  local port = all.ports[flight.home]
  port = port and port.entity.valid and port or nil
  local seeds, tree = NEEDS_SEEDS, trees_to_replace(surface, flight.position)[1]
  if not tree then
    if seeds and port then return_seeds(port, flight.trees) end
    flight.trees = nil
    return
  end
  local position, wood = tree.position, 0
  local name = seeds and "tree-plant" or dead_trees.is_bare(tree) and dead_trees.living_for(surface, position) or tree.name
  for _, product in pairs(tree.prototype.mineable_properties.products or {}) do
    if product.name == WOOD then wood = wood + (product.amount or product.amount_min or 0) end
  end
  tree.destroy{raise_destroy = true}
  surface.create_entity{name = name, position = position, force = "neutral", raise_built = true}
  if seeds then surface.create_entity{name = "solarpunk-seed-dust", position = position} end
  if seeds and port and wood >= 1 then
    wood = port.entity.get_output_inventory().insert{name = WOOD, count = math.floor(wood)}
    if wood > 0 then port.entity.force.get_item_production_statistics(surface).on_flow(WOOD, wood) end
  end
  flight.trees = flight.trees > 1 and flight.trees - 1 or nil
end

-- Drops thrown from the head in three slowly turning jets, ever further out as the ground changes.
-- `ticks` is how long it has watered. Each starts a little along its way, so they don't come in bursts.
-- The tables are filled anew for each drop, as making new ones takes longer.
local AT, WAY = {0, 0}, {0, 0}
local DROP = {name = DRONE .. "-drop", position = AT, movement = WAY, frame_speed = 0}
local function spray(flight, ticks, surface)
  local center = flight.position
  local share = math.min(1, (ticks + DRONE_TICKS) / WATER_TICKS)
  local create_particle = surface.create_particle
  for i = 1, 8 + math.floor(14 * share) do
    local far, along = (0.2 + share * (REACH - 0.2)) * math.sqrt(math.random()), math.random() * DRONE_TICKS
    local angle = i % 4 == 0 and math.random() * 2 * math.pi
      or (i % 3) * 2.094 + (ticks - along) * 0.045 + (math.random() - 0.5) * 0.35
    local x, y = math.cos(angle) * 0.16, math.sin(angle) * 0.11 -- the head's rim
    local up, height = 0.004 + math.random() * 0.018, HEIGHT + RISE - HEAD
    local time = (up + math.sqrt(up * up + 0.02 * height)) / 0.01 -- until it lands, falling at 0.01 (the prototype's)
    local dx, dy = (math.cos(angle) * far - x) / time, (math.sin(angle) * far - y) / time
    AT[1], AT[2], WAY[1], WAY[2] = center.x + x + dx * along, center.y + y + dy * along, dx, dy
    DROP.height, DROP.vertical_speed = height + up * along - 0.005 * along * along, up - 0.01 * along
    create_particle(DROP)
  end
end

-- A drone has reached its spot: it rises there and waters.
local function arrive(event)
  local flight = state().flights[key(event.surface_index, event.target_position)]
  if not flight or flight.arrived then return end
  flight.arrived = event.tick
  show(flight, "watering", flight.position, WATERING_TICKS + 8)
end

-- Sends a drone at a port, or on its way to one, to a place there. `step` is what it does next.
local function send(guest, port, place, step, speed, tick)
  local target = at_port(port, place)
  clear(guest)
  guest.step, guest.to, guest.sent = step, target, tick
  guest.direction = heading(guest.position, target)
  guest.due = tick + math.sqrt((target.x - guest.position.x) ^ 2 + (target.y - guest.position.y) ^ 2) / speed
  fly(HOME, surface_of(guest, tick), guest.position, target, speed, guest.force)
end

local function update_flight(flight, all, tick)
  local ground_turn = (tick + (flight.phase or 0)) % UPDATE_TICKS == 0 -- every second visit
  local surface = surface_of(flight, tick)
  if not surface then return false end
  if flight.leaves then
    if tick < flight.leaves then return true end
    clear(flight)
    flight.leaves, flight.direction = nil, heading(flight.from, flight.position)
    fly(DRONE, surface, flight.from, flight.position, SPEED, flight.force)
    return true
  end
  if not flight.arrived then return tick - flight.tick < LOST_TICKS end
  local ticks = tick - flight.arrived - RISE_TICKS
  if ticks > -16 and not flight.heard then
    flight.heard = true
    surface.play_sound{path = DRONE .. "-spray", position = flight.position}
  end
  if ticks >= 0 and not flight.damp then
    flight.damp = true
    draw(DRONE .. "-damp", surface, flight.position, 239, "ground-patch")
    draw(DRONE .. "-mist", surface, flight.position, 99, "smoke")
  end
  if ticks >= 0 and ticks < WATER_TICKS and in_view(tick, flight.surface, flight.position) then spray(flight, ticks, surface) end
  if flight.trees and ticks >= WATER_TICKS / 2 and ground_turn then replant(flight, all, surface) end
  if ticks >= 0 and not flight.restored and (ground_turn or ticks >= WATER_TICKS) then
    local share = math.min(1, ticks / WATER_TICKS)
    wash(flight, share, surface)
    restore(flight, share, surface)
    flight.restored = share == 1
  end
  if ticks + RISE_TICKS < WATERING_TICKS then return true end
  local port = all.ports[flight.home]
  local guest = {port = flight.home, surface = flight.surface, position = flight.position, force = flight.force, clip = flight.clip,
    phase = flight.phase}
  if port then
    send(guest, port, TUBE, "tube", SPEED, tick)
    all.guests[#all.guests + 1] = guest
  else
    clear(flight)
  end
  return false
end

-- What a drone at the port does next: refill, charge, go down the hatch. It waits where it is for
-- whatever is in use. Returns whether it is still there.
local function next_step(guest, port, tick)
  local surface = surface_of(guest, tick)
  if guest.step == "tube" then
    guest.step = "refill"
    if port.tube <= tick and port.dry == 0 then
      port.tube, guest.ready = tick + TUBE_TICKS, tick + TUBE_TICKS
      guest.direction = TUBE.direction
      draw(NAME .. "-tube", surface, port.entity, TUBE_TICKS, "object")
    else
      guest.ready = tick
    end
  elseif guest.step == "arm" then
    guest.step, guest.ready = "charge", tick + CHARGE_TICKS
    guest.direction = ARMS[guest.arm].direction
    draw(DRONE .. "-charging", surface, guest.position, CHARGE_TICKS)
    surface.play_sound{path = DRONE .. "-charge", position = guest.position}
  elseif guest.step == "hatch" then
    guest.step, guest.ready = "enter", tick + ENTER_TICKS
    open_hatch(port, tick)
    clear(guest)
    show(guest, "entering", port.position, ENTER_TICKS)
    return true
  end
  if tick >= guest.ready then
    if guest.step == "enter" then return false end
    if guest.step == "refill" then
      for arm = 1, #ARMS do
        if not port.arms[arm] then
          port.arms[arm], guest.arm = true, arm
          send(guest, port, ARMS[arm], "arm", HOP_SPEED, tick)
          return true
        end
      end
    end
    if port.hatch <= tick then
      if guest.arm then port.arms[guest.arm] = nil end
      port.hatch = tick + 2 * HATCH_TICKS -- kept for it until it gets there
      send(guest, port, HATCH, "hatch", HOP_SPEED, tick)
      return true
    end
  end
  if not (guest.clip and guest.clip.valid) then show(guest, "hovering", guest.position) end
  return true
end

local function update_guest(guest, all, tick)
  local port = all.ports[guest.port]
  if not surface_of(guest, tick) then return false end
  if guest.to then return tick - guest.sent < LOST_TICKS end -- in the air
  if not port or not port.entity.valid then
    clear(guest)
    return false
  end
  return next_step(guest, port, tick)
end

-- A drone has come home, or to the next place at its port. The one due first, if several head there.
local function come_home(event)
  local all, found = state(), nil
  local surface, at = event.surface_index, event.target_position
  local left, x, y = at.x - 0.1, sixteenth(at.x), sixteenth(at.y)
  for id, guest in pairs(all.guests) do
    local to = guest.to
    -- The first two turn nearly all away, and are quick.
    if to and to.x > left and to.x < left + 0.2 and guest.surface == surface and sixteenth(to.x) == x and sixteenth(to.y) == y
      and (not found or guest.due < all.guests[found].due) then found = id end
  end
  local guest = found and all.guests[found]
  if not guest then return end
  guest.position, guest.to = guest.to, nil
  if not update_guest(guest, all, event.tick) then all.guests[found] = nil end
end

local function on_effect(event)
  if not event.target_position then return end
  if event.effect_id == DRONE then arrive(event) elseif event.effect_id == HOME then come_home(event) end
end

local function find_ports()
  local ports = state().ports
  for _, surface in pairs(game.surfaces) do
    for _, entity in pairs(surface.find_entities_filtered{name = NAME}) do
      if not ports[entity.unit_number] then add(entity) end
    end
  end
  -- Ports from before they replaced trees, or from before Space Age was added.
  for _, port in pairs(ports) do
    if port.entity.valid and not port.entity.get_recipe() then use_recipe(port, FLIGHT) end
  end
end

local events = built.events(NAME, function(entity, event)
  local source = event.source -- of a clone
  add(entity, source and source.valid and source.name == NAME and source or nil)
end)
events[defines.events.on_script_trigger_effect] = on_effect
events[defines.events.on_object_destroyed] = remove
events[defines.events.on_player_mined_entity] = on_mined
events[defines.events.on_marked_for_deconstruction] = on_marked
for _, name in pairs{FLIGHT, REPLANTING} do
  local recipe = prototypes.recipe[name]
  if recipe then events[recipe.on_crafted_event] = on_crafted end
end
-- Another mod moved a port: its pool comes along, and it starts on the land round its new place.
events[defines.events.script_raised_teleported] = function(event)
  local entity, all = event.entity, storage.restoration
  local port = entity.name == NAME and all and all.ports[entity.unit_number]
  if not port then return end
  state() -- a save from before land was remembered
  lift_pool(port)
  local old = {surface = port.surface, position = port.position}
  port.position, port.ground = entity.position, lay_pool(entity)
  leave_land(all, entity.unit_number .. ":" .. event.tick, old) -- a key of its own: the port may leave land again
  keep_land(all, port)
  if port.resting then set_resting(port, false) end
  port.stage, port.at, port.found, port.target, port.trees = 1, 0, false, nil, nil
  count_afresh(port)
  port.began = nil -- what it restored elsewhere doesn't count for the achievement here
end
events[defines.events.on_surface_deleted] = function(event)
  if storage.restoration then state().was[event.surface_index] = nil end
end

return {
  on_init = find_ports,
  under_port = under_port, -- for scripts/soil-sprayer.lua
  on_configuration_changed = find_ports,
  events = events,
  wants =
  {
    [defines.events.on_player_mined_entity] = {{filter = "name", name = NAME}},
    [defines.events.on_marked_for_deconstruction] = {{filter = "name", name = NAME}},
  },
  -- For scenarios and other mods, which can't change our setting themselves.
  add_remote_interface = function()
    remote.add_interface("solarpunk-restoration", {
      set_land_needs_port = function(on) settings.global[NEEDS_PORT] = {value = on} end,
    })
  end,
  on_nth_tick =
  {
    [1] = function(event)
      local all, tick = storage.restoration, event.tick
      if not all then return end
      local turn = -tick % DRONE_TICKS
      for id, flight in pairs(all.flights) do
        if (flight.phase or 0) % DRONE_TICKS == turn and not update_flight(flight, all, tick) then all.flights[id] = nil end
      end
      for id, guest in pairs(all.guests) do
        if (guest.phase or 0) % DRONE_TICKS == turn and not update_guest(guest, all, tick) then all.guests[id] = nil end
      end
      -- Every port once in UPDATE_TICKS, each in a tick of its own.
      turn = tick % UPDATE_TICKS
      for unit, port in pairs(all.ports) do
        if unit % UPDATE_TICKS == turn and port.entity.valid then update_port(port, all, tick) end
      end
    end,
    [FADE_UPDATE] = function()
      local all = storage.restoration
      if not (all and all.fades and next(all.fades) and settings.global[NEEDS_PORT].value) then return end
      for id, fade in pairs(all.fades) do
        if not update_fade(all, fade) then all.fades[id] = nil end
      end
    end,
  },
}
