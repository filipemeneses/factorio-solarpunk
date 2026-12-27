-- Ambient life, only to look at: butterflies and bees over gardens in full bloom by day, fireflies over
-- gardens and round lamp-posts and planter boxes at night, songbirds that perch on wind poles
-- and on the timber bench, fence, wall and canopy and on retired machines, and a few that rise from healthy woods.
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
-- Birds of the woods are never seen until they rise: by day, when a player fells a tree by hand, or when a car or
-- a train passes. None live in woods that pollution has greyed or thinned, so silent woods are ill ones, and
-- birds tell that they have healed. Nothing is kept about the woods: one random spot in each view is tried
-- every LOOK_TICKS. After birds rise, the woods around stay still for a minute or two, and few are in the air at once. Trees felled
-- by robots, fire, guns or machines raise none, so clearing a forest costs nothing. They make no sound.
-- In a pocket forest (scripts/pocket-forest.lua) they also come and go by themselves, one to three at a time.
--
-- A roe deer crosses the green bridge now and then (scripts/roe-deer.lua).
--
-- Players take turns, and so do flocks: each is looked after every LOOK_TICKS, but not all in one tick.
--
-- It lives where Nauvis's own trees would: surfaces with Nauvis's air pressure. Other planets and space
-- platforms stay as they are.

local achievements = require("scripts.achievements")
local clean_air_limit = require("scripts.clean-air")
local dead_trees = require("scripts.dead-trees")
local perches = require("scripts.perches")
local pocket_forest = require("scripts.pocket-forest")
local roe_deer = require("scripts.roe-deer")

local SETTING = "solarpunk-ambient-life"
local BLOOM = "solarpunk-flower-carpet"
local GARDEN = {
  ["solarpunk-garden-grass"] = true, ["solarpunk-flower-meadow"] = true, ["solarpunk-cottage-garden"] = true,
  ["solarpunk-flower-garden"] = true, [BLOOM] = true,
}
local LANTERNS = {"solarpunk-lamp-post-pole", "solarpunk-planter-box", "solarpunk-beeswax-lantern"}
local DRIVEN = {"locomotive", "cargo-wagon", "fluid-wagon", "artillery-wagon", "car"}
local MOVERS = {"locomotive", "cargo-wagon", "fluid-wagon", "artillery-wagon", "car", "character"}
-- The birds stay for these.
local QUIET = {["solarpunk-bicycle"] = true, ["solarpunk-bicycle-ridden"] = true, ["solarpunk-bicycle-fallen"] = true}

local PRESSURE = 1000     -- Nauvis's
local DAY, NIGHT = 0.3, 0.5 -- darkness: up to DAY butterflies come out, from NIGHT fireflies; between them neither
local LOOK_TICKS = 30     -- between two looks at the same view, or at the same flock
local TURN_TICKS = 3      -- between two turns
local TURNS = LOOK_TICKS / TURN_TICKS
local LIMIT_TICKS = 600   -- how long the clean air limit is kept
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
local FURNITURE = {"bench", "canopy", "retired", "fence", "signpost"}
local ON_FURNITURE = 4    -- flocks at most, for a player
local APART = 12          -- tiles between two of these
local FLOCK_CHANCE = 0.6  -- of a pole having birds
local SCARE_REACH = 7
local WALK_REACH = 5      -- the same for someone on foot, moving or not
local STEP = 2            -- ticks between two positions of a flying bird
local TEND_TICKS = 10     -- for insects to fade, and flocks to watch over their perches: a fifth of them each step
local PARTS = TEND_TICKS / STEP
local FLIGHT = 160        -- ticks from the pole to out of sight
local CLIMB = 3.5         -- tiles on screen
local WOODS =
{
  types = {"tree", "plant"}, -- Space Age's planted trees are plants
  reach = 5, read = 12,     -- tiles round a spot, and trees read there at most
  least = 6, well = 0.75,   -- so many trees make a wood, and this share of them must be well
  withering = 2,            -- a tree is well up to this much (scripts/dead-trees.lua): full of leaves, hardly greyed
  startle = 9,              -- tiles from a passing car or train
  birds = {3, 5}, in_air = 12, -- in a flock, and from all woods at once
  rest = {3600, 7200}, apart = 40, -- ticks that woods this many tiles around stay still after a flock
  pause = {600, 1200},      -- ticks until something driving by can startle others, anywhere
  height = 2,               -- of the crowns
  calm = {900, 2700}, floor = 3, -- ticks between two visits to a pocket forest, and tiles from a spot to its floor
}
local SHADOW = {x = 1.114, y = -0.1} -- where a shadow falls, for each tile of height, as the pole's own does

-- storage.ambient_life =
--   insects: a list of {object, surface, x, y, cell, born, ends}, and cells[cell] = true for the room each takes
--   flocks[its perch's unit number] = {kind, perch, surface, index = the surface's, position, spots, look, birds, due, seen}, near a view
--     kind, spots, look: see scripts/perches.lua; birds: the drawn birds while they sit there;
--     due: the tick they come back to a pole, or furniture round here may have birds again;
--     seen: the last tick someone was near
--   silent[turn][unit number] = {perch, index, x, y, seen} for the poles near a view that got no flock. There are many more of
--     these than of flocks, so they are kept apart, each with the others of its turn
--   perched: the numbers of the flocks that had birds at their perches a moment ago
--   flights: a list of birds on the wing
--   rests: a list of {surface = its index, x, y, ends}, where birds of the woods rose a while ago
--   woods_after: the tick from which something driving by may startle birds again
--   limit, limit_until: the clean air limit, and when to read it again
--   views[turn]: what the players of that turn saw at their last one: a list of {surface, index, position, darkness}
--   deer, crossed: see scripts/roe-deer.lua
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
    for _, deer in pairs(old.deer or {}) do deer.object.destroy() end
  end
  storage.ambient_life = {insects = {}, cells = {}, flocks = {}, flights = {}, silent = {}, views = {}, watch = old and old.watch}
end

local random = math.random

local function fade(object, alpha) object.color = {alpha, alpha, alpha, alpha} end

local function lives_on(surface) return not surface.platform and surface.get_property("pressure") == PRESSURE end

-- What the players of a turn see now, on surfaces where ambient life belongs.
local function views(turn)
  local players, watch = game.connected_players, turn == 0 and storage.ambient_life.watch
  if not (players[turn + 1] or watch) or not settings.global[SETTING].value then return {} end
  local found = {}
  local function add(surface, position)
    if surface.valid and lives_on(surface) then
      found[#found + 1] = {surface = surface, index = surface.index, position = position, darkness = surface.darkness}
    end
  end
  for i = turn + 1, #players, TURNS do
    local player = players[i]
    if player.render_mode ~= defines.render_mode.chart then add(player.surface, player.position) end
  end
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

local function look_for_insects(life, seen_by)
  for _, view in pairs(seen_by) do
    local day = view.darkness <= DAY
    local kind = day and BY_DAY or view.darkness >= NIGHT and BY_NIGHT
    local count, index, at = 0, view.index, view.position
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
            local tick = game.tick
            if tick >= (life.limit_until or 0) then -- it is slow to read
              life.limit, life.limit_until = clean_air_limit(), tick + LIMIT_TICKS
            end
            if surface.get_pollution{x, y} <= life.limit then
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
local function tend_insects(life, tick)
  local insects = life.insects
  for i = #insects - tick / STEP % PARTS, 1, -PARTS do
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
    animation = animation, surface = flock.surface, render_layer = kind.layer, tall = kind.tall,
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
  local alpha = math.max(0, math.min(1, (1 - u) * 5, flight.woods and u * 20 or 1)) -- out from among the leaves
  local shade = alpha * math.min(1, climb) -- at the perch it is lost in the perch's own
  local height = flight.height + climb
  local object, shadow = flight.object, flight.shadow
  -- The way it faces, as the crow flies: on the ground, so without the climb.
  local ax, ay, ac = along(flight, u + (flight.home and -0.02 or 0.02))
  local orientation = math.atan2(ax - x, (y + climb) - (ay + ac)) / (2 * math.pi) % 1
  object.target, shadow.target = {x, y}, {x + SHADOW.x * height, y + height + SHADOW.y * height}
  object.orientation, shadow.orientation = orientation, orientation
  -- For most of the way both are in full colour, and stay so.
  if flight.alpha ~= alpha then fade(object, alpha) flight.alpha = alpha end
  if flight.shade ~= shade then fade(shadow, shade) flight.shade = shade end
end

local function launch(life, surface, x, y, height, delay, angle)
  local flight = {
    x = x, y = y, dx = math.cos(angle), dy = math.sin(angle),
    far = 24 + random() * 8, bend = (random() * 2 - 1) * 4, start = game.tick + delay, height = height,
  }
  local function draw(animation, layer)
    return rendering.draw_animation{
      animation = animation, surface = surface, target = {flight.x, flight.y}, render_layer = layer,
      tint = {0, 0, 0, 0}, animation_offset = random(0, 31),
    }
  end
  flight.object, flight.shadow = draw("solarpunk-bird-flying", "air-object"), draw("solarpunk-bird-flying-shadow", "air-object")
  life.flights[#life.flights + 1] = flight
  return flight
end

local function take_wing(life, flock, spot, home, delay, angle)
  local at = flock.spots[spot]
  local flight = launch(life, flock.surface, flock.position.x + at.x, flock.position.y + at.y, at.height or perches.kinds[flock.kind].height, delay, angle)
  flight.home, flight.flock, flight.spot, flight.facing = home, flock.id, spot, random(3)
  move(flight, game.tick)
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

local function passing(flock, reach, movers)
  for _, mover in pairs(flock.surface.find_entities_filtered{
    position = flock.position, radius = reach or SCARE_REACH, type = movers or MOVERS,
  }) do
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
  local dx, dy = p.x - at.x, p.y - at.y
  local wide, high = FLOCK_VIEW.x + margin, FLOCK_VIEW.y + margin
  return dx <= wide and dx >= -wide and dy <= high and dy >= -high
    and view.index == flock.index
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
  local seat = storage.bench_seats and storage.bench_seats[flock.id]
  for _, sitter in pairs(seat and seat.sitters or {}) do
    local who = sitter.who
    if who.valid and who.object_name == "LuaPlayer" then achievements.player("solarpunk-good-company", who) end
  end
end

local function add_flock(life, kind, entity, tick)
  local flock = {
    id = entity.unit_number, kind = kind, perch = entity, surface = entity.surface, index = entity.surface_index, position = entity.position,
    due = tick, seen = tick, new = true,
  }
  life.flocks[flock.id] = flock
  return flock
end

-- How many flocks a view has, on poles and on furniture. With many players there are many flocks and many views, so this goes
-- through them once for each view.
local function count_flocks(life, view)
  local index, x, y = view.index, view.position.x, view.position.y
  local wide, high, on_poles, on_furniture = FLOCK_VIEW.x, FLOCK_VIEW.y, 0, 0
  for _, flock in pairs(life.flocks) do
    local at = flock.position
    local dx, dy = x - at.x, y - at.y
    if dx <= wide and dx >= -wide and dy <= high and dy >= -high and flock.index == index then
      if flock.kind == "pole" then on_poles = on_poles + 1 else on_furniture = on_furniture + 1 end
    end
  end
  return on_poles, on_furniture
end

-- Finds the wind poles near each view, a third of it at a time, and gives some of them a flock. Returns how many flocks each
-- view has on furniture.
local function look_for_poles(life, seen_by, tick)
  local third, on_furniture = math.floor(tick / LOOK_TICKS) % 3, {}
  for i, view in ipairs(seen_by) do
    if view.darkness <= DAY then
      local flocks
      flocks, on_furniture[i] = count_flocks(life, view)
      local p, width = view.position, FLOCK_VIEW.x * 2 / 3
      local left = p.x - FLOCK_VIEW.x + width * third
      for _, pole in pairs(view.surface.find_entities_filtered{
        name = perches.kinds.pole.names, area = {{left, p.y - FLOCK_VIEW.y}, {left + width, p.y + FLOCK_VIEW.y}},
      }) do
        local id = pole.unit_number
        local turn = id % TURNS
        local silent = life.silent[turn]
        if life.flocks[id] or silent and silent[id] then -- it has had its chance
        elseif flocks >= FLOCKS or random() >= FLOCK_CHANCE then
          if not silent then
            silent = {}
            life.silent[turn] = silent
          end
          local at = pole.position
          silent[id] = {perch = pole, index = view.index, x = at.x, y = at.y, seen = tick}
        else
          add_flock(life, "pole", pole, tick)
          flocks = flocks + 1
        end
      end
    end
  end
  return on_furniture
end

-- Tries one spot in each view for each kind of furniture. Furniture near another flock, or near one that just left, stays empty.
local function look_for_furniture(life, seen_by, on_furniture, tick)
  for i, view in ipairs(seen_by) do
    if view.darkness <= DAY then
      for _, name in pairs(FURNITURE) do
        if on_furniture[i] >= ON_FURNITURE then break end
        local kind, p = perches.kinds[name], view.position
        local found = view.surface.find_entities_filtered{
          position = {p.x + (random() * 2 - 1) * FLOCK_VIEW.x, p.y + (random() * 2 - 1) * FLOCK_VIEW.y},
          radius = kind.reach, name = kind.names, type = kind.type,
        }
        if kind.type then -- not all of them are ours, nor good to stand on
          local good = {}
          for _, one in pairs(found) do if kind.spots(one) then good[#good + 1] = one end end
          found = good
        end
        local entity = found[1] and found[random(#found)]
        if entity and kind.spots(entity) then
          local at, free = entity.position, true
          for _, flock in pairs(life.flocks) do
            if flock.kind ~= "pole" and flock.index == view.index
              and (flock.position.x - at.x) ^ 2 + (flock.position.y - at.y) ^ 2 < APART ^ 2 then free = false end
          end
          if free and not passing{surface = view.surface, position = at} then
            local flock = add_flock(life, name, entity, tick)
            for j, other in ipairs(seen_by) do
              if on_furniture[j] and in_view(other, flock, 0) then on_furniture[j] = on_furniture[j] + 1 end
            end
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
        if view.darkness <= DAY and in_view(view, {position = bench.position, index = bench.surface_index}, 0) then
          add_flock(life, "bench", bench, tick).due = tick + random(2400, 4200)
          break
        end
      end
    end
  end
end

-- One flock's turn, with all views. xs and ys: the places of these.
local function look_after(life, id, flock, seen_by, xs, ys, tick)
  if not flock.birds and not flock.perch.valid then -- tend_birds sees to those with birds
    life.flocks[id] = nil
    return
  end
  local day, on_screen
  local index, x, y = flock.index, flock.position.x, flock.position.y
  local wide, high = FLOCK_VIEW.x + 4, FLOCK_VIEW.y + 4
  for i = 1, #xs do
    local dx, dy = xs[i] - x, ys[i] - y
    if dx <= wide and dx >= -wide and dy <= high and dy >= -high and seen_by[i].index == index then
      flock.seen, day = tick, seen_by[i].darkness <= DAY
      on_screen = on_screen or math.abs(dx) < VIEW.x + 4 and math.abs(dy) < VIEW.y + 8
    end
  end
  if tick - flock.seen > 1800 and tick >= flock.due then -- long out of sight
    for _, bird in pairs(flock.birds or {}) do bird.destroy() end
    life.flocks[id] = nil
  elseif flock.kind ~= "pole" and not flock.birds and not flock.new and tick >= flock.due
    and not (storage.bench_seats and storage.bench_seats[id]) then
    life.flocks[id] = nil -- the next birds may choose another place
  elseif day and flock.perch.valid then
    if flock.birds then
      local _, look = perches.kinds[flock.kind].spots(flock.perch)
      if look ~= flock.look then scatter(life, flock, tick) end -- a pole rewired, a bench turned, a rail gone
    elseif tick >= flock.due and not passing(flock) then
      come(life, flock, on_screen or not flock.new)
    end
  end
  flock.new = nil
end

-- Poles without birds get another chance once nobody has seen them for a while.
local function look_after_silent(silent, seen_by, xs, ys, tick)
  local wide, high = FLOCK_VIEW.x + 4, FLOCK_VIEW.y + 4
  for id, pole in pairs(silent) do
    local index, x, y, seen = pole.index, pole.x, pole.y, false
    for i = 1, #xs do
      local dx, dy = xs[i] - x, ys[i] - y
      if dx <= wide and dx >= -wide and dy <= high and dy >= -high and seen_by[i].index == index then
        seen = true
        break
      end
    end
    if not pole.perch.valid then silent[id] = nil
    elseif seen then pole.seen = tick
    elseif tick - pole.seen > 1800 then silent[id] = nil end
  end
end

-- Birds of the woods ------------------------------------------------------------------------------

local function resting(life, index, x, y, tick)
  local rests = life.rests
  if not rests then return false end
  local found, far = false, WOODS.apart
  for i = #rests, 1, -1 do
    local rest = rests[i]
    if tick >= rest.ends then
      rests[i] = rests[#rests]
      rests[#rests] = nil
    elseif rest.surface == index and math.abs(rest.x - x) < far and math.abs(rest.y - y) < far then
      found = true
    end
  end
  return found
end

-- The healthy trees of a wood round this spot, or nothing if there is no wood or it is ill.
local function healthy_wood(surface, x, y)
  local trees = surface.find_entities_filtered{position = {x, y}, radius = WOODS.reach, type = WOODS.types, limit = WOODS.read}
  local count, well = #trees, {}
  if count < WOODS.least then return end
  for _, tree in pairs(trees) do
    if not dead_trees.is_bare(tree) and dead_trees.withering(tree) <= WOODS.withering then well[#well + 1] = tree end
  end
  if #well >= count * WOODS.well then return well end
end

-- A few birds rise from the crowns, away from what startled them.
local function rise(life, surface, x, y, trees, from, tick)
  life.rests = life.rests or {}
  life.rests[#life.rests + 1] = {surface = surface.index, x = x, y = y, ends = tick + random(WOODS.rest[1], WOODS.rest[2])}
  local away, first = math.atan2(y - from.y, x - from.x) + random() - 0.5, random(#trees)
  for i = 1, random(WOODS.birds[1], WOODS.birds[2]) do
    local at = trees[(first + i) % #trees + 1].position
    launch(life, surface, at.x + random() - 0.5, at.y - WOODS.height, WOODS.height, random(0, 24), away + random() - 0.5).woods = true
  end
end

-- One to three birds come to these crowns, or leave them, for no reason but their own.
local function wander(life, surface, x, y, trees, tick)
  life.rests = life.rests or {}
  life.rests[#life.rests + 1] = {surface = surface.index, x = x, y = y, ends = tick + random(WOODS.calm[1], WOODS.calm[2])}
  local home, angle, first = random(2) == 1, random() * 2 * math.pi, random(#trees)
  for i = 1, random(3) do
    local at = trees[(first + i) % #trees + 1].position
    local flight = launch(life, surface, at.x + random() - 0.5, at.y - WOODS.height, WOODS.height, i * random(10, 40), angle + (random() - 0.5) * 0.6)
    flight.woods, flight.home = true, home
  end
end

local function room_in_air(life)
  local flying = 0
  for _, flight in pairs(life.flights) do if flight.woods then flying = flying + 1 end end
  return flying + WOODS.birds[2] <= WOODS.in_air
end

-- Tries one spot in each view: is it in healthy woods, and does something drive by? Or is it a pocket forest?
local function look_for_woods(life, seen_by, tick)
  if tick < (life.woods_after or 0) then return end
  for _, view in pairs(seen_by) do
    if view.darkness <= DAY then
      local at = view.position
      local x, y = at.x + (random() * 2 - 1) * VIEW.x, at.y + (random() * 2 - 1) * VIEW.y
      if not resting(life, view.index, x, y, tick) then
        local trees = healthy_wood(view.surface, x, y)
        local from = trees and passing({surface = view.surface, position = {x = x, y = y}}, WOODS.startle, DRIVEN)
        if from and room_in_air(life) then
          life.woods_after = tick + random(WOODS.pause[1], WOODS.pause[2])
          return rise(life, view.surface, x, y, trees, from, tick)
        end
        if trees and view.surface.find_decoratives_filtered{area = {{x - WOODS.floor, y - WOODS.floor}, {x + WOODS.floor, y + WOODS.floor}},
          name = pocket_forest.floor, limit = 1}[1] and room_in_air(life) then
          wander(life, view.surface, x, y, trees, tick)
        end
      end
    end
  end
end

-- A player felled a tree by hand.
local function on_mined(event)
  local tree, life = event.entity, storage.ambient_life
  local kind = tree.type
  if kind ~= "tree" and kind ~= "plant" or not life then return end
  local surface, at, tick = tree.surface, tree.position, event.tick
  if resting(life, surface.index, at.x, at.y, tick) or surface.darkness > DAY or not settings.global[SETTING].value
    or not lives_on(surface) or not room_in_air(life) then return end
  local trees = healthy_wood(surface, at.x, at.y)
  for i, one in pairs(trees or {}) do -- it still stands
    if one == tree then trees[i] = trees[#trees] trees[#trees] = nil break end
  end
  if trees then rise(life, surface, at.x, at.y, trees, game.get_player(event.player_index).position, tick) end
end

local function look(event)
  local life, tick = storage.ambient_life, event.tick
  if not life then return end
  local turn = tick / TURN_TICKS % TURNS
  local seen_by = views(turn)
  life.views = life.views or {}
  life.views[turn] = seen_by[1] and seen_by or nil
  if seen_by[1] then
    look_for_insects(life, seen_by)
    local on_furniture = look_for_poles(life, seen_by, tick)
    look_for_furniture(life, seen_by, on_furniture, tick)
    look_for_sitters(life, seen_by, tick)
    look_for_woods(life, seen_by, tick)
    for _, view in pairs(seen_by) do
      if view.darkness <= DAY then roe_deer.look(life, view, VIEW, tick) end
    end
  end
  local silent = life.silent[turn]
  if not next(life.flocks) and not (silent and next(silent)) then return end
  local all, xs, ys = {}, {}, {}
  for _, some in pairs(life.views) do
    for _, view in pairs(some) do
      local n, at = #all + 1, view.position
      all[n], xs[n], ys[n] = view, at.x, at.y
    end
  end
  for id, flock in pairs(life.flocks) do
    if id % TURNS == turn then look_after(life, id, flock, all, xs, ys, tick) end
  end
  if silent then look_after_silent(silent, all, xs, ys, tick) end
end

-- Each flock keeps watch every second time, 20 ticks apart: a train is longer than what that misses.
local function tend_birds(life, tick)
  if not next(life.flocks) then return end
  local part, turn = tick / STEP % PARTS, math.floor(tick / TEND_TICKS) % 2
  if part == 0 or not life.perched then
    life.perched = {}
    for id, flock in pairs(life.flocks) do
      if flock.birds then life.perched[#life.perched + 1] = id end
    end
  end
  for i = part + 1, #life.perched, PARTS do
    local id = life.perched[i]
    local flock = life.flocks[id]
    if not (flock and flock.birds) then -- they left since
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

local function move_birds(life, event)
  local flights = life.flights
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
      -- A deer crosses this green bridge now, for scenarios, trailers and tests: to the north (1), east (2), south (3) or west (4).
      deer = function(bridge, way)
        if not storage.ambient_life then reset() end
        roe_deer.start(storage.ambient_life, bridge, way)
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
    [defines.events.on_player_mined_entity] = on_mined,
  },
  wants = {[defines.events.on_player_mined_entity] = {{filter = "type", type = "tree"}, {filter = "type", type = "plant"}}},
  on_nth_tick = {
    [STEP] = function(event)
      local life = storage.ambient_life
      if not life then return end
      move_birds(life, event)
      roe_deer.move(life, event.tick, STEP)
      tend_insects(life, event.tick)
      tend_birds(life, event.tick)
    end,
    [TURN_TICKS] = look,
  },
}
