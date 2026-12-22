-- Ambient life, only to look at: butterflies and bees over gardens in full bloom by day, fireflies over
-- gardens and round lamp-posts and planter boxes at night, and songbirds that perch on wind poles
-- and on the timber bench, fence and canopy.
--
-- All of it is drawn with rendering: no entities, so nothing to select, shoot or blueprint. Nothing is ever
-- searched for in the whole world, only near where players look (VIEW). Butterflies, bees and fireflies
-- throw a few darts at the view and settle where one hits something they like, so the cost is the same for
-- a flower pot and for a base full of gardens. Their flight is baked into their pictures.
--
-- A flock of birds belongs to its perch (scripts/perches.lua). It flies off when someone on foot comes close,
-- when a train or a car (the rover too) passes, at dusk, or with its perch. Birds return to the same pole when all
-- is quiet, while on furniture each flock picks a place of its own: random spots are tried, as for the
-- insects, so a long fence gets no more birds than a short one. A bench someone sits
-- on always gets some. Only birds on the wing are moved by script.
--
-- It lives where Nauvis's own trees would: surfaces with Nauvis's air pressure. Other planets and space
-- platforms stay as they are.

local clean_air_limit = require("scripts.clean-air")
local perches = require("scripts.perches")

local SETTING = "solarpunk-ambient-life"
local BLOOM = "solarpunk-flower-carpet"
local GARDEN = {
  ["solarpunk-garden-grass"] = true, ["solarpunk-flower-meadow"] = true, ["solarpunk-cottage-garden"] = true,
  ["solarpunk-flower-garden"] = true, [BLOOM] = true,
}
local LANTERNS = {"solarpunk-lamp-post-pole", "solarpunk-planter-box", "solarpunk-beeswax-lantern"}
local MOVERS = {"locomotive", "cargo-wagon", "fluid-wagon", "artillery-wagon", "car", "character"}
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
local FLOCKS = 6          -- on poles, at most, for a player
local FURNITURE = {"bench", "canopy", "fence", "signpost"}
local ON_FURNITURE = 4    -- flocks at most, for a player
local APART = 12          -- tiles between two of these
local FLOCK_CHANCE = 0.6  -- of a pole having birds
local SCARE_REACH = 7
local WALK_REACH = 5      -- the same for someone on foot, moving or not
local STEP = 2            -- ticks between two positions of a flying bird
local FLIGHT = 160        -- ticks from the pole to out of sight
local CLIMB = 3.5         -- tiles on screen
local SHADOW = {x = 1.114, y = -0.1} -- where a shadow falls, for each tile of height, as the pole's own does

-- storage.ambient_life =
--   insects: a list of {object, surface, x, y, cell, born, ends}, and cells[cell] = true for the room each takes
--   flocks[its perch's unit number] = {kind, perch, surface, position, spots, look, birds, due, quiet, seen}, near a view
--     kind, spots, look: see scripts/perches.lua; birds: the drawn birds while they sit there; quiet: this pole has none;
--     due: the tick they come back to a pole, or furniture round here may have birds again;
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

local function perch(flock, spot, facing)
  local at, kind = flock.spots[spot], perches.kinds[flock.kind]
  local animation, lift = perches.picture(kind, at, facing)
  return rendering.draw_animation{
    animation = animation, surface = flock.surface, render_layer = kind.layer,
    target = {flock.position.x + at.x, flock.position.y + at.y + lift}, animation_offset = random(0, 254),
  }
end

-- Where a bird is, u of the way (0 to 1) from its perch to out of sight.
local function along(flight, u)
  local far = flight.far * u * (0.35 + 0.65 * u) -- slow at the perch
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
  local height = flight.height + climb
  local object, shadow = flight.object, flight.shadow
  -- The way it faces, as the crow flies: on the ground, so without the climb.
  local ax, ay, ac = along(flight, u + (flight.home and -0.02 or 0.02))
  local orientation = math.atan2(ax - x, (y + climb) - (ay + ac)) / (2 * math.pi) % 1
  object.target, shadow.target = {x, y}, {x + SHADOW.x * height, y + height + SHADOW.y * height}
  object.orientation, shadow.orientation = orientation, orientation
  fade(object, alpha)
  fade(shadow, alpha * math.min(1, climb)) -- at the perch it is lost in the perch's own
end

local function take_wing(life, flock, spot, home, delay, angle)
  local at = flock.spots[spot]
  local flight = {
    x = flock.position.x + at.x, y = flock.position.y + at.y, dx = math.cos(angle), dy = math.sin(angle),
    far = 24 + random() * 8, bend = (random() * 2 - 1) * 4, start = game.tick + delay, home = home,
    flock = flock.id, spot = spot, facing = random(3), height = perches.kinds[flock.kind].height,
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

-- A flock flies off, each its own way but away from `from` if that is given.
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
    if mover.type == "character" then
      local at = mover.position
      if (at.x - flock.position.x) ^ 2 + (at.y - flock.position.y) ^ 2 <= WALK_REACH ^ 2 and not mover.vehicle then return at end
    elseif mover.speed ~= 0 and not QUIET[mover.name] then
      return mover.position
    end
  end
end

local function in_view(view, flock, margin)
  local p, at = view.position, flock.position
  return math.abs(p.x - at.x) <= FLOCK_VIEW.x + margin and math.abs(p.y - at.y) <= FLOCK_VIEW.y + margin
    and view.surface == flock.surface -- last, as it costs the most
end

-- A flock comes to its perch: it flies in where someone may see it, and is just there where nobody can.
local function come(life, flock, seen)
  local most = perches.kinds[flock.kind].most
  flock.spots, flock.look = perches.kinds[flock.kind].spots(flock.perch)
  if not flock.spots then return end
  flock.birds = {}
  local angle, order = random() * 2 * math.pi, random(0, #flock.spots - 1)
  for i = 1, math.min(random(math.ceil(most / 2), most), #flock.spots) do
    local spot = (i + order) % #flock.spots + 1
    if seen then
      take_wing(life, flock, spot, true, (i - 1) * 24 + random(0, 12), angle + (random() - 0.5) * 0.7)
    else
      flock.birds[spot] = perch(flock, spot, random(3))
    end
  end
end

local function add_flock(life, kind, entity, tick)
  local flock = {
    id = entity.unit_number, kind = kind, perch = entity, surface = entity.surface, position = entity.position,
    due = tick, seen = tick, new = true,
  }
  life.flocks[flock.id] = flock
  return flock
end

-- Finds the wind poles near each view, a third of it at a time, and gives some of them a flock.
local function look_for_poles(life, seen_by, tick)
  local third = tick / LOOK_TICKS % 3
  for _, view in pairs(seen_by) do
    if view.darkness <= DAY then
      local flocks = 0
      for _, flock in pairs(life.flocks) do
        if flock.kind == "pole" and not flock.quiet and in_view(view, flock, 0) then flocks = flocks + 1 end
      end
      local p, width = view.position, FLOCK_VIEW.x * 2 / 3
      local left = p.x - FLOCK_VIEW.x + width * third
      for _, pole in pairs(view.surface.find_entities_filtered{
        name = perches.kinds.pole.names, area = {{left, p.y - FLOCK_VIEW.y}, {left + width, p.y + FLOCK_VIEW.y}},
      }) do
        local id = pole.unit_number
        if not life.flocks[id] then
          local quiet = flocks >= FLOCKS or random() >= FLOCK_CHANCE
          add_flock(life, "pole", pole, tick).quiet = quiet
          if not quiet then flocks = flocks + 1 end
        end
      end
    end
  end
end

-- Tries one spot in each view for each kind of furniture. Furniture near another flock, or near one that just left, stays empty.
local function look_for_furniture(life, seen_by, tick)
  for _, view in pairs(seen_by) do
    if view.darkness <= DAY then
      local flocks = 0
      for _, flock in pairs(life.flocks) do
        if flock.kind ~= "pole" and in_view(view, flock, 0) then flocks = flocks + 1 end
      end
      for _, name in pairs(FURNITURE) do
        if flocks >= ON_FURNITURE then break end
        local kind, p = perches.kinds[name], view.position
        local found = view.surface.find_entities_filtered{
          position = {p.x + (random() * 2 - 1) * FLOCK_VIEW.x, p.y + (random() * 2 - 1) * FLOCK_VIEW.y},
          radius = kind.reach, name = kind.names,
        }
        local entity = found[1] and found[random(#found)]
        if entity and kind.spots(entity) then
          local at, free = entity.position, true
          for _, flock in pairs(life.flocks) do
            if flock.kind ~= "pole" and flock.surface == view.surface
              and (flock.position.x - at.x) ^ 2 + (flock.position.y - at.y) ^ 2 < APART ^ 2 then free = false end
          end
          if free and not passing{surface = view.surface, position = at} then
            add_flock(life, name, entity, tick)
            flocks = flocks + 1
          end
        end
      end
    end
  end
end

-- A bench someone sits on (scripts/timber-bench.lua) gets birds once they have sat for a while, whatever birds are near.
local function look_for_sitters(life, seen_by, tick)
  for id, seat in pairs(storage.bench_seats or {}) do
    local bench = seat.bench
    if not life.flocks[id] and bench.valid then
      for _, view in pairs(seen_by) do
        if view.darkness <= DAY and in_view(view, {position = bench.position, surface = bench.surface}, 0) then
          add_flock(life, "bench", bench, tick).due = tick + random(2400, 4200)
          break
        end
      end
    end
  end
end

local function look_for_birds(event)
  local life, tick = storage.ambient_life, event.tick
  if not life then return end
  for id, flock in pairs(life.flocks) do -- tend_birds sees to those with birds
    if not flock.birds and not flock.perch.valid then life.flocks[id] = nil end
  end
  local seen_by = views()
  look_for_poles(life, seen_by, tick)
  look_for_furniture(life, seen_by, tick)
  look_for_sitters(life, seen_by, tick)
  local taken = storage.bench_seats or {}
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
    elseif flock.kind ~= "pole" and not flock.birds and not flock.new and tick >= flock.due and not taken[id] then
      life.flocks[id] = nil -- the next birds may choose another place
    elseif day and not flock.quiet and flock.perch.valid then
      if flock.birds then
        local _, look = perches.kinds[flock.kind].spots(flock.perch)
        if look ~= flock.look then scatter(life, flock, tick) end -- a pole rewired, a bench turned, a rail gone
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
    if not flock.birds then -- most poles: nothing to watch over
    elseif not flock.surface.valid then
      life.flocks[id] = nil
    elseif not flock.perch.valid then
      scatter(life, flock, tick)
      life.flocks[id] = nil
    elseif flock.perch.type == "gate" and not flock.perch.is_closed() then
      scatter(life, flock, tick)
    elseif id % 2 == turn then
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
      if valid and flock and flock.birds and flock.perch.valid then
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
