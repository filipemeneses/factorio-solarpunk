-- Now and then a roe deer crosses a green bridge: by day, in clean air, alone, where grass grows at both ends, and only where a player sees it. It comes out
-- of the grass at one foot of the bridge, stops on the top to look about, and goes into the grass at the other. If someone comes near it hurries off. It is drawn and no
-- entity, and only moved while it walks.
--
-- Called by scripts/ambient-life.lua, whose setting switches it off too: look() for each view every LOOK ticks, move() every other tick.
local garden_air = require("scripts.garden-air")
local shape = require("prototypes.base.green-bridge-shape")

local BRIDGE = "solarpunk-green-bridge"
local CLIP = "solarpunk-roe-deer-"
local SHY = {"character", "car", "locomotive", "cargo-wagon", "fluid-wagon", "artillery-wagon", "unit"}
local ONE_IN = 8 -- looks: about every four seconds
local REST = {5400, 14400} -- ticks until the next one crosses the same bridge
local RUN_OUT = 2.5 -- tiles of grass it walks through beyond each foot
local FADE = 1.2 -- and over so many of them it comes and goes
local QUIET = 10 -- tiles round the bridge with nobody about, or none comes
local NEAR = 6 -- it hurries if someone is so near
local PACE, HURRY = 0.035, 0.085 -- tiles a tick
local TURN = 14 -- ticks it takes to turn its side to us, and back
local WATCH = 20 -- ticks between two looks round itself
local AIR = 0.5 -- the least share of full speed that gardens have there
local HALF = shape.LONG / 2 + RUN_OUT

-- What it may come out of: the tiles that have grass in their name, the meadow and the mossy ones of the garden, and the green ones of Alien Biomes.
local green
local function meadow()
  if not green then
    green = {}
    for name in pairs(prototypes.tile) do
      if name:find("grass") or name:find("meadow") or name:find("moss") or name:find("forest%-floor") then green[#green + 1] = name end
    end
  end
  return green
end

local lib = {}
local random = math.random

-- storage.ambient_life.deer: a list of {object, surface, bridge, x, y = the middle of the bridge, way = 1 to 4 (north, east, south, west), lane = how far
-- beside the trail it walks, along = how far it is, from -HALF to HALF, stop = where it stops, since, wait = from when until when, side = 2 or 4, the way it stands there
-- if that is another, turning = to or from it, gone = tiles walked, at = its place on the ground, clip, hurry}; crossed[a bridge's unit number] = when the next one may come

local function anyone(surface, position, reach) return surface.count_entities_filtered{position = position, radius = reach, type = SHY, limit = 1} > 0 end

local function show(deer)
  local along, forward = deer.along, (deer.way == 2 or deer.way == 3) and 1 or -1
  local across = deer.way == 2 or deer.way == 4
  local height, slope = shape.ground(along)
  local u = along * forward
  local side = shape.trail(u) + deer.lane
  local x, y = across and deer.x + u or deer.x - side, across and deer.y + side or deer.y + u
  deer.at = {x = x, y = y} -- on the ground, under it
  deer.object.target = {x, y - height}
  local alpha = math.max(0, math.min(1, (HALF - math.abs(along)) / FADE))
  if alpha < 1 or deer.faded then
    deer.object.color = {alpha, alpha, alpha, alpha}
    deer.faded = alpha < 1
  end
  local data = lib.data or prototypes.mod_data["solarpunk-roe-deer"].data
  lib.data = data
  local clip = deer.wait and (deer.turning and "turn-" or "stand-") or height == 0 and "ground-" or slope == 0 and "flat-" or along < 0 and "up-" or "down-"
  if clip ~= deer.clip then
    if clip == "ground-" or not deer.clip or deer.clip == "ground-" then
      deer.object.render_layer = clip == "ground-" and "higher-object-under" or "wires" -- the bridge's own meadow is drawn over the trains, on "above-inserters"
    end
    deer.clip = clip
    local heading = deer.wait and deer.side or deer.way
    if clip == "turn-" then heading = heading == 2 and (deer.way == 1 and 1 or 2) or deer.way == 1 and 4 or 3 end
    deer.object.animation = CLIP .. clip .. heading
    deer.object.animation_speed = deer.wait and 1 or 0
  end
  if not deer.wait then deer.object.animation_offset = deer.gone / data.stride * data.steps % data.steps end
end

function lib.start(life, bridge, way)
  local surface, at = bridge.surface, bridge.position
  -- Seen from behind or in front it is a brown stroke, and so is the trail: there it walks beside it, and shows its side when it stops.
  local along_us = way == 1 or way == 3
  local lane = along_us and (random() * 0.2 + 0.5) * (random(2) * 2 - 3) or random() * 0.6 - 0.3
  local deer =
  {
    surface = surface, bridge = bridge, way = way, along = -HALF, gone = 0, stop = random() * 5 - 2.5,
    x = at.x, y = at.y, lane = lane, side = along_us and random(2) * 2 or nil,
  }
  deer.object = rendering.draw_animation{
    animation = CLIP .. "ground-" .. way, animation_speed = 0, surface = surface, target = at, render_layer = "higher-object-under", tint = {0, 0, 0, 0},
  }
  show(deer)
  life.deer = life.deer or {}
  life.deer[#life.deer + 1] = deer
  return deer
end

-- Is there one bridge in this view that a deer may cross now?
function lib.look(life, view, reach, tick)
  local all = storage.green_bridges
  if not all or not next(all.sets) or random(ONE_IN) > 1 then return end
  local surface, at = view.surface, view.position
  local bridges = surface.find_entities_filtered{name = BRIDGE, area = {{at.x - reach.x, at.y - reach.y}, {at.x + reach.x, at.y + reach.y}}, limit = 20}
  local bridge = bridges[1] and bridges[random(#bridges)]
  if not bridge then return end
  local crossed, id = life.crossed or {}, bridge.unit_number
  life.crossed = crossed
  if (crossed[id] or 0) > tick then return end
  for old, ends in pairs(crossed) do if ends <= tick then crossed[old] = nil end end
  crossed[id] = tick + 300 -- if nothing comes of it, look again soon
  if garden_air(surface, bridge.position, true) < AIR or anyone(surface, bridge.position, QUIET) then return end
  -- The grass at both feet has to be free, and grass.
  local across = bridge.direction == defines.direction.north or bridge.direction == defines.direction.south
  local x, y = bridge.position.x, bridge.position.y
  local middle, w, h = shape.LONG / 2 + RUN_OUT / 2, across and RUN_OUT / 2 or 1.5, across and 1.5 or RUN_OUT / 2
  for side = -1, 1, 2 do
    local cx, cy = x + (across and side * middle or 0), y + (across and 0 or side * middle)
    local foot = {{cx - w, cy - h}, {cx + w, cy + h}}
    if surface.count_entities_filtered{area = foot, collision_mask = "player", limit = 1} > 0
      or surface.count_tiles_filtered{area = foot, collision_mask = "water_tile", limit = 1} > 0
      or surface.count_tiles_filtered{area = foot, name = meadow(), limit = 4} < 4 then return end
  end
  crossed[id] = tick + random(REST[1], REST[2])
  return lib.start(life, bridge, (across and 2 or 1) + (random(2) - 1) * 2)
end

function lib.move(life, tick, ticks)
  local all = life.deer
  if not all then return end
  for i = #all, 1, -1 do
    local deer = all[i]
    if not (deer.object.valid and deer.bridge.valid) then
      deer.object.destroy()
      table.remove(all, i)
    else
      if not deer.hurry and tick % WATCH < ticks then deer.hurry = anyone(deer.surface, deer.at, NEAR) end
      if deer.wait then
        if deer.hurry then deer.wait = deer.side and math.min(deer.wait, tick + TURN) or tick end
        if tick >= deer.wait then
          deer.wait, deer.stop, deer.turning = nil, nil, nil
        elseif deer.side then
          local turning = tick < deer.since + TURN or tick >= deer.wait - TURN
          if turning ~= deer.turning then
            deer.turning = turning
            show(deer)
          end
        end
      end
      if not deer.wait then
        local step = (deer.hurry and HURRY or PACE) * ticks
        deer.along, deer.gone = deer.along + step, deer.gone + step
        if deer.stop and not deer.hurry and deer.along >= deer.stop then
          deer.wait, deer.since, deer.turning = tick + random(240, 600), tick, deer.side ~= nil
        end
        show(deer)
      end
      if deer.along >= HALF then
        deer.object.destroy()
        table.remove(all, i)
      end
    end
  end
  if not all[1] then life.deer = nil end
end

return lib
