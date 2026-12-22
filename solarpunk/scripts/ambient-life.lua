-- Ambient life, only to look at: butterflies and bees over gardens in full bloom by day, fireflies over
-- gardens and round lamp-posts and planter boxes at night, and songbirds that perch on wind poles.
--
-- All of it is drawn with rendering: no entities, so nothing to select, shoot or blueprint. Nothing is ever
-- searched for in the whole world, only near where players look (VIEW). Butterflies, bees and fireflies
-- throw a few darts at the view and settle where one hits something they like, so the cost is the same for
-- a flower pot and for a base full of gardens. Their flight is baked into their pictures.
--
-- A flock of birds belongs to a wind pole. It flies off when a train or a car (the rover too) passes, at
-- dusk or with its pole, and returns when all is quiet. Only birds on the wing are moved by script.
--
-- It lives where Nauvis's own trees would: surfaces with Nauvis's air pressure. Other planets and space
-- platforms stay as they are.

local clean_air_limit = require("scripts.clean-air")

local SETTING = "solarpunk-ambient-life"
local POLE = "solarpunk-wind-pole"
local BLOOM = "solarpunk-flower-carpet"
local GARDEN = {
  ["solarpunk-garden-grass"] = true, ["solarpunk-flower-meadow"] = true, ["solarpunk-cottage-garden"] = true,
  ["solarpunk-flower-garden"] = true, [BLOOM] = true,
}
local LANTERNS = {"solarpunk-lamp-post-pole", "solarpunk-planter-box", "solarpunk-beeswax-lantern"}
local MOVERS = {"locomotive", "cargo-wagon", "fluid-wagon", "artillery-wagon", "car"}
-- The birds stay for these.
local QUIET = {["solarpunk-bicycle"] = true, ["solarpunk-bicycle-ridden"] = true, ["solarpunk-bicycle-fallen"] = true}

local PRESSURE = 1000     -- Nauvis's
local DAY, NIGHT = 0.3, 0.5 -- darkness: up to DAY butterflies come out, from NIGHT fireflies; between them neither
local LOOK_TICKS = 30
local VIEW = {x = 34, y = 20} -- tiles from a player: a 1080p screen at normal zoom, and a little over

-- Insects
local DARTS = 8           -- spots tried for each player each time
local BUTTERFLIES = {"solarpunk-butterfly-orange", "solarpunk-butterfly-white", "solarpunk-butterfly-blue"}
local BY_DAY = {most = 12, room = 6, loop = 480} -- at most this many in a view, one in each room x room tiles
local BY_NIGHT = {most = 44, room = 4, loop = 768} -- clips of three fireflies
local OVER_GARDENS = 34   -- of the 44, so that lawns leave some for the lanterns
local LANTERN_REACH = 3
local FADE_TICKS = 60

-- Birds
local FLOCK_VIEW = {x = 50, y = 34}
local FLOCKS = 6          -- at most, for a player
local FLOCK_CHANCE = 0.6  -- of a pole having birds
local SCARE_REACH = 7
local STEP = 2            -- ticks between two positions of a flying bird
local FLIGHT = 160        -- ticks from the pole to out of sight
local PERCH_HEIGHT, CLIMB = 3, 3.5 -- tiles on screen
local SHADOW = {x = 1.114, y = -0.1} -- where a shadow falls, for each tile of height, as the pole's own does

-- Where birds stand on the crossarms, by the pole's picture, in tiles from the pole.
local PERCHES = {}
for picture, spots in ipairs({
  {{57, 141}, {130, 142}, {44, 140}, {113, 143}},
  {{50, 114}, {66, 126}, {110, 157}, {80, 136}},
  {{127, 138}, {80, 164}, {109, 164}, {113, 138}},
  {{125, 132}, {140, 122}, {80, 164}, {110, 143}},
}) do
  PERCHES[picture] = {}
  for i, spot in ipairs(spots) do PERCHES[picture][i] = {x = (spot[1] - 94) / 64, y = (spot[2] - 324) / 64} end
end

-- storage.ambient_life =
--   insects: a list of {object, surface, x, y, cell, born, ends}, and cells[cell] = true for the room each takes
--   flocks[pole's unit number] = {pole, surface, position, picture, birds, due, quiet, seen}, for poles near a view
--     birds: the drawn birds while they sit there; due: the tick they come back; quiet: this pole has none;
--     seen: the last tick someone was near
--   flights: a list of birds on the wing
--   watch: {surface, position} to treat as one more player's view (see the remote interface)
local function reset()
  local old = storage.ambient_life
  if old then
    for _, insect in pairs(old.insects) do insect.object.destroy() end
    for _, flock in pairs(old.flocks) do
      for _, bird in pairs(flock.birds or {}) do bird.destroy() end
    end
    for _, flight in pairs(old.flights) do
      flight.object.destroy()
      flight.shadow.destroy()
    end
  end
  storage.ambient_life = {insects = {}, cells = {}, flocks = {}, flights = {}, watch = old and old.watch}
end

local random = math.random

local function fade(object, alpha) object.color = {alpha, alpha, alpha, alpha} end

-- Everyone's view now, on surfaces where ambient life belongs: {surface, position, darkness}.
local function views()
  if not settings.global[SETTING].value then return {} end
  local found = {}
  local function add(surface, position)
    if surface.valid and not surface.platform and surface.get_property("pressure") == PRESSURE then
      found[#found + 1] = {surface = surface, position = position, darkness = surface.darkness}
    end
  end
  for _, player in pairs(game.connected_players) do
    if player.render_mode ~= defines.render_mode.chart then add(player.surface, player.position) end
  end
  local watch = storage.ambient_life.watch
  if watch then add(watch.surface, watch.position) end
  return found
end

-- Insects ----------------------------------------------------------------------------------------

local function add_insect(life, view, kind, x, y, animation)
  local cell = view.surface.index .. ":" .. math.floor(x / kind.room) .. ":" .. math.floor(y / kind.room)
  if life.cells[cell] then return false end
  life.cells[cell] = true
  local lasts = random(kind.loop * 2, kind.loop * 4)
  local object = rendering.draw_animation{
    animation = animation, surface = view.surface, target = {x, y}, render_layer = "object",
    animation_offset = random(0, 239), time_to_live = lasts, tint = {0, 0, 0, 0},
    light_mode = kind == BY_NIGHT and "glow" or nil,
  }
  life.insects[#life.insects + 1] = {object = object, surface = view.surface.index, x = x, y = y, cell = cell, born = game.tick, ends = game.tick + lasts}
  return true
end

local function look_for_insects()
  local life = storage.ambient_life
  if not life then return end
  local seen_by = views()
  if not seen_by[1] then return end
  local limit
  for _, view in pairs(seen_by) do
    local day = view.darkness <= DAY
    local kind = day and BY_DAY or view.darkness >= NIGHT and BY_NIGHT
    local count, index, at = 0, view.surface.index, view.position
    for _, insect in pairs(life.insects) do -- whoever they came for: players side by side share them
      if insect.surface == index and math.abs(insect.x - at.x) <= VIEW.x and math.abs(insect.y - at.y) <= VIEW.y then
        count = count + 1
      end
    end
    if kind and count < kind.most then
      local surface = view.surface
      for _ = 1, DARTS do
        local x = view.position.x + (random() * 2 - 1) * VIEW.x
        local y = view.position.y + (random() * 2 - 1) * VIEW.y
        local tile = surface.get_tile(x, y)
        local name = tile.valid and tile.name
        local added = false
        if day then
          if name == BLOOM then
            limit = limit or clean_air_limit()
            if surface.get_pollution{x, y} <= limit then
              added = add_insect(life, view, kind, x, y, random(3) == 1 and "solarpunk-bee" or BUTTERFLIES[random(3)])
            end
          end
        elseif name and (GARDEN[name] and count < OVER_GARDENS or surface.count_entities_filtered{
          position = {x, y}, radius = LANTERN_REACH, name = LANTERNS, limit = 1,
        } > 0) then
          added = add_insect(life, view, kind, x, y, "solarpunk-fireflies-" .. random(2))
        end
        if added then
          count = count + 1
          if count >= kind.most then break end
        end
      end
    end
  end
end

-- Insects come and go softly.
local function tend_insects(tick)
  local life = storage.ambient_life
  local insects = life.insects
  for i = #insects, 1, -1 do
    local insect = insects[i]
    if tick >= insect.ends then
      life.cells[insect.cell] = nil
      insects[i] = insects[#insects]
      insects[#insects] = nil
    else
      local since, left = tick - insect.born, insect.ends - tick
      if (since <= FADE_TICKS + 10 or left <= FADE_TICKS + 10) and insect.object.valid then
        fade(insect.object, math.max(0, math.min(1, since / FADE_TICKS, (left - 10) / FADE_TICKS)))
      end
    end
  end
end

-- Birds ------------------------------------------------------------------------------------------

-- Which of its four pictures the game draws a pole with. Scripts can't ask, but it follows from the wires:
-- each votes for the picture nearest its own line, and against the others by how far they are turned from
-- it, an eighth or a quarter of a turn. The first of the best wins. (Worked out in 2.1.25 from 152 poles
-- with one to three wires, copper and red. It matched them all.)
local AGAINST = {[0] = 0, 1, 3, 1}
local function picture_of(pole)
  local costs, from = {0, 0, 0, 0}, pole.position
  for _, connector in pairs(pole.get_wire_connectors(false)) do
    for _, connection in pairs(connector.real_connections) do
      local to = connection.target.owner.position
      local line = math.floor(math.atan2(to.x - from.x, from.y - to.y) / math.pi * 4 + 0.5)
      for picture = 1, 4 do costs[picture] = costs[picture] + AGAINST[(line - picture + 1) % 4] end
    end
  end
  local best = 1
  for picture = 2, 4 do if costs[picture] < costs[best] then best = picture end end
  return best
end

local function perch(flock, spot, facing)
  local at = PERCHES[flock.picture][spot]
  return rendering.draw_animation{
    animation = "solarpunk-bird-perched-" .. facing, surface = flock.surface, render_layer = "higher-object-above",
    target = {flock.position.x + at.x, flock.position.y + at.y}, animation_offset = random(0, 254),
  }
end

-- Where a bird is, u of the way (0 to 1) from its perch to out of sight.
local function along(flight, u)
  local far = flight.far * u * (0.35 + 0.65 * u) -- slow at the pole
  local side = flight.bend * math.sin(math.pi * u)
  local climb = CLIMB * (1 - (1 - u) ^ 2)
  local x = flight.x + flight.dx * far - flight.dy * side
  local ground = flight.y + flight.dy * far + flight.dx * side
  return x, ground - climb, climb
end

local function move(flight, tick)
  local u = (tick - flight.start) / FLIGHT
  if u < 0 then return end -- still to come
  if flight.home then u = 1 - u end
  local x, y, climb = along(flight, u)
  local alpha = math.max(0, math.min(1, (1 - u) * 5))
  local height = PERCH_HEIGHT + climb
  local object, shadow = flight.object, flight.shadow
  -- The way it faces, as the crow flies: on the ground, so without the climb.
  local ax, ay, ac = along(flight, u + (flight.home and -0.02 or 0.02))
  local orientation = math.atan2(ax - x, (y + climb) - (ay + ac)) / (2 * math.pi) % 1
  object.target, shadow.target = {x, y}, {x + SHADOW.x * height, y + height + SHADOW.y * height}
  object.orientation, shadow.orientation = orientation, orientation
  fade(object, alpha)
  fade(shadow, alpha * math.min(1, climb)) -- at the pole it is lost in the pole's own
end

local function take_wing(life, flock, spot, home, delay, angle)
  local at = PERCHES[flock.picture][spot]
  local flight = {
    x = flock.position.x + at.x, y = flock.position.y + at.y, dx = math.cos(angle), dy = math.sin(angle),
    far = 24 + random() * 8, bend = (random() * 2 - 1) * 4, start = game.tick + delay, home = home,
    flock = flock.id, spot = spot, facing = random(3),
  }
  local function draw(animation, layer)
    return rendering.draw_animation{
      animation = animation, surface = flock.surface, target = {flight.x, flight.y}, render_layer = layer,
      tint = {0, 0, 0, 0}, animation_offset = random(0, 31),
    }
  end
  flight.object, flight.shadow = draw("solarpunk-bird-flying", "air-object"), draw("solarpunk-bird-flying-shadow", "air-object")
  move(flight, game.tick)
  life.flights[#life.flights + 1] = flight
end

-- The birds on a pole fly off, each its own way but away from `from` if that is given.
local function scatter(life, flock, tick, from)
  local away = random() * 2 * math.pi
  if from then away = math.atan2(flock.position.y - from.y, flock.position.x - from.x) end
  for spot, bird in pairs(flock.birds) do
    if bird.valid and flock.surface.valid then
      take_wing(life, flock, spot, false, 0, away + (random() * 2 - 1) * (from and 1 or 0.5))
    end
    bird.destroy()
  end
  for _, flight in pairs(life.flights) do -- those still on their way turn back
    if flight.flock == flock.id and flight.home then
      flight.home = false
      flight.start = 2 * tick - flight.start - FLIGHT
    end
  end
  flock.birds = nil
  flock.due = tick + random(2400, 5400)
end

local function passing(flock)
  for _, mover in pairs(flock.surface.find_entities_filtered{position = flock.position, radius = SCARE_REACH, type = MOVERS}) do
    if mover.speed ~= 0 and not QUIET[mover.name] then return mover.position end
  end
end

local function in_view(view, flock, margin)
  local p, at = view.position, flock.position
  return view.surface == flock.surface and math.abs(p.x - at.x) <= FLOCK_VIEW.x + margin
    and math.abs(p.y - at.y) <= FLOCK_VIEW.y + margin
end

-- A flock comes to its pole: it flies in where someone may see it, and is just there where nobody can.
local function come(life, flock, seen)
  flock.picture = picture_of(flock.pole)
  flock.birds = {}
  local angle, order = random() * 2 * math.pi, random(0, 3)
  for i = 1, random(2, 4) do
    local spot = (i + order) % 4 + 1
    if seen then
      take_wing(life, flock, spot, true, (i - 1) * 24 + random(0, 12), angle + (random() - 0.5) * 0.7)
    else
      flock.birds[spot] = perch(flock, spot, random(3))
    end
  end
end

-- Finds the wind poles near each view, a third of it at a time, and gives some of them a flock.
local function look_for_poles(life, seen_by, tick)
  local third = tick / LOOK_TICKS % 3
  for _, view in pairs(seen_by) do
    if view.darkness <= DAY then
      local flocks = 0
      for _, flock in pairs(life.flocks) do
        if not flock.quiet and in_view(view, flock, 0) then flocks = flocks + 1 end
      end
      local p, width = view.position, FLOCK_VIEW.x * 2 / 3
      local left = p.x - FLOCK_VIEW.x + width * third
      for _, pole in pairs(view.surface.find_entities_filtered{
        name = POLE, area = {{left, p.y - FLOCK_VIEW.y}, {left + width, p.y + FLOCK_VIEW.y}},
      }) do
        local id = pole.unit_number
        if not life.flocks[id] then
          local quiet = flocks >= FLOCKS or random() >= FLOCK_CHANCE
          life.flocks[id] = {
            id = id, pole = pole, surface = view.surface, position = pole.position, picture = 1, due = tick, seen = tick,
            quiet = quiet, new = true,
          }
          if not quiet then flocks = flocks + 1 end
        end
      end
    end
  end
end

local function look_for_birds(event)
  local life, tick = storage.ambient_life, event.tick
  if not life then return end
  local seen_by = views()
  look_for_poles(life, seen_by, tick)
  for id, flock in pairs(life.flocks) do
    local day, on_screen
    for _, view in pairs(seen_by) do
      if in_view(view, flock, 4) then
        flock.seen, day = tick, view.darkness <= DAY
        on_screen = on_screen or math.abs(view.position.x - flock.position.x) < VIEW.x + 4
          and math.abs(view.position.y - flock.position.y) < VIEW.y + 8
      end
    end
    if tick - flock.seen > 1800 and tick >= flock.due then -- long out of sight
      for _, bird in pairs(flock.birds or {}) do bird.destroy() end
      life.flocks[id] = nil
    elseif day and not flock.quiet and flock.pole.valid then
      if flock.birds then
        if picture_of(flock.pole) ~= flock.picture then scatter(life, flock, tick) end -- rewired, it turned
      elseif tick >= flock.due and not passing(flock) then
        come(life, flock, on_screen or not flock.new)
      end
    end
    flock.new = nil
  end
end

-- Each flock keeps watch every second time, 20 ticks apart: a train is longer than what that misses.
local function tend_birds(tick)
  local life = storage.ambient_life
  local turn = tick / 10 % 2
  for id, flock in pairs(life.flocks) do
    if not flock.surface.valid then
      life.flocks[id] = nil
    elseif not flock.pole.valid then
      if flock.birds then scatter(life, flock, tick) end
      life.flocks[id] = nil
    elseif flock.birds and id % 2 == turn then
      local from = passing(flock)
      if from or flock.surface.darkness > NIGHT then scatter(life, flock, tick, from) end
    end
  end
end

local function move_birds(event)
  local life = storage.ambient_life
  local flights = life and life.flights
  if not (flights and flights[1]) then return end
  for i = #flights, 1, -1 do
    local flight = flights[i]
    local valid = flight.object.valid and flight.shadow.valid
    if valid and event.tick < flight.start + FLIGHT then
      move(flight, event.tick)
    else
      flight.object.destroy()
      flight.shadow.destroy()
      local flock = flight.home and life.flocks[flight.flock]
      if valid and flock and flock.birds and flock.pole.valid then
        flock.birds[flight.spot] = perch(flock, flight.spot, flight.facing)
      end
      flights[i] = flights[#flights]
      flights[#flights] = nil
    end
  end
end

return {
  -- For scenarios, trailers and tests: life comes to this place as if a player were looking at it, until
  -- the next call. Call it with nothing to end that.
  add_remote_interface = function()
    remote.add_interface("solarpunk-ambient-life", {
      watch = function(surface, position)
        if not storage.ambient_life then reset() end
        storage.ambient_life.watch = surface
          and {surface = game.surfaces[surface], position = {x = position.x or position[1], y = position.y or position[2]}}
      end,
      -- The map setting, which other mods can't change themselves.
      switch = function(on) settings.global[SETTING] = {value = on} end,
    })
  end,
  on_init = reset,
  on_configuration_changed = reset,
  events = {
    [defines.events.on_runtime_mod_setting_changed] = function(event)
      if event.setting == SETTING then reset() end
    end,
  },
  on_nth_tick = {
    [STEP] = move_birds,
    [10] = function(event)
      if not storage.ambient_life then return end
      tend_insects(event.tick)
      tend_birds(event.tick)
    end,
    [LOOK_TICKS] = function(event)
      look_for_insects()
      look_for_birds(event)
    end,
  },
}
