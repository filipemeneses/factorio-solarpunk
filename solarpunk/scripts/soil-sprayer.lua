-- The soil sprayer waters the ground, and the ground turns green by itself. Every other tick, a drop that lands
-- waters the nearest bare tile: desert becomes damp soil at once, and grass comes up 10 to 30 seconds later, in
-- patches, with the tufts after it. The green stays for good: it is never the restoration port's to take back.
-- Where something burns, the water puts that out first: on the ground, on trees, and on whoever is alight.
-- Planter boxes it lands on are soaked as well (scripts/planter-box.lua), without taking water from the ground.
-- The solar rover's sprayer does the same with a wider jet.
local bare_ground = require("scripts.bare-ground")
local own_tiles = require("scripts.own-tiles")
local planter_box = require("scripts.planter-box")
local restoration_port = require("scripts.restoration-port")

local STEAM = "solarpunk-soil-sprayer-steam"
local EVERY = 2 -- ticks from one step to the next, for each shooter
-- What a step of each jet does, by the effect its stream raises: how far from the drop it reaches, how many bare tiles
-- it waters, how many flames it puts out, how many drops a planter box gets, and the size of the stain.
-- At full speed (20 tiles/s) the rover's leaves a strip 8 tiles wide, and soaks the boxes it passes for the full 5 minutes.
local JETS =
{
  ["solarpunk-soil-sprayer-stream"] = {reach = 2.6, tiles = 1, flames = 2, drops = 1, stain = 1},
  ["solarpunk-solar-rover-sprayer-stream"] = {reach = 4.5, tiles = 6, flames = 6, drops = 5, stain = 1.7},
}
local SPROUT, SPREAD = 600, 1200 -- ticks until the first grass, and from the first to the last
local TUFT, TUFT_SPREAD = 300, 600 -- the same for the tufts, from when a tile's grass came up
local UPDATE = 15
local DAMP = "solarpunk-restoration-drone-damp" -- the ground darkens and dries, in 240 ticks

-- The tiles round a drop, nearest first.
local function tiles_around(reach)
  local around, edge = {}, math.ceil(reach)
  for x = -edge, edge do
    for y = -edge, edge do
      local far = math.sqrt(x * x + y * y)
      if far <= reach then around[#around + 1] = {x = x, y = y, far = far} end
    end
  end
  table.sort(around, function(a, b)
    if a.far ~= b.far then return a.far < b.far end
    if a.x ~= b.x then return a.x < b.x end
    return a.y < b.y
  end)
  return around
end
for _, jet in pairs(JETS) do jet.around = tiles_around(jet.reach) end

-- The game's own fires and other mods', by what they do: biters' acid puddles are of the type "fire" too.
local fires
local function burning()
  if fires then return fires end
  fires = {}
  for name, prototype in pairs(prototypes.get_entity_filtered{{filter = "type", type = "fire"}}) do
    local damage = prototype.damage_per_tick
    if damage and damage.type == "fire" then fires[#fires + 1] = name end
  end
  if prototypes.entity["fire-sticker"] then fires[#fires + 1] = "fire-sticker" end
  return fires
end

-- Puts out a few flames near a drop, the nearest first. False when nothing burns there.
local function douse(surface, center, jet)
  if not burning()[1] then return false end
  local found = surface.find_entities_filtered{position = center, radius = jet.reach, name = fires}
  if not found[1] then return false end
  for _ = 1, math.min(jet.flames, #found) do
    local flame = surface.get_closest(center, found)
    for i, other in ipairs(found) do
      if other == flame then table.remove(found, i) break end
    end
    local at = flame.position
    for _ = 1, 6 do -- each puff is faint: together they make a small cloud
      surface.create_trivial_smoke{name = STEAM, position = {at.x + math.random() * 1.2 - 0.6, at.y - math.random() * 1.2}}
    end
    flame.destroy()
  end
  return true
end

-- storage.soil_growth = {due = {[time slot] = {[surface index] = {grass = {x, y, x, y, ...}, tufts = {x, y, ...}}}},
--   wet = {[surface index] = {[tile] = true}}}
-- `grass` are watered tiles that turn green in that slot, `tufts` green ones that get a tuft; `wet` are all of `grass`.
local function state()
  storage.soil_growth = storage.soil_growth or {due = {}, wet = {}}
  return storage.soil_growth
end

local function key(x, y) return (x + 1048576) * 2097152 + y + 1048576 end

local function plan(all, tick, index, kind, x, y)
  local slot = math.floor(tick / UPDATE) + 1
  local due = all.due[slot] or {}
  all.due[slot] = due
  due[index] = due[index] or {grass = {}, tufts = {}}
  local list = due[index][kind]
  list[#list + 1] = x
  list[#list + 1] = y
end

-- Waters the bare tiles nearest to the middle of tile (cx, cy) that aren't watered yet, as many as the jet can. False
-- when none is left.
local function water(surface, index, cx, cy, tick, jet)
  local all, STAGE = state(), bare_ground.STAGE
  local wet = all.wet[index] or {}
  local left, soil = jet.tiles, {}
  for _, offset in ipairs(jet.around) do
    local x, y = cx + offset.x, cy + offset.y
    local id = key(x, y)
    local tile = not wet[id] and surface.get_tile(x, y)
    local name = tile and tile.valid and tile.name
    if STAGE[name] then
      if STAGE[name] == 1 then soil[#soil + 1] = {name = bare_ground.next_tile(name, x, y), position = {x, y}} end
      wet[id] = true
      -- Patches a few tiles wide come up together, but no two tiles quite at once.
      local late = 0.35 * (1 + bare_ground.patches(x * 4, y * 4, 5)) + 0.3 * math.random()
      plan(all, tick + SPROUT + SPREAD * late, index, "grass", x, y)
      left = left - 1
      if left == 0 then break end
    end
  end
  if left == jet.tiles then return false end
  all.wet[index] = wet
  if soil[1] then own_tiles.set(surface, soil, true) end
  return true
end

local function grown(name, x, y)
  while bare_ground.STAGE[name] do name = bare_ground.next_tile(name, x, y) end
  return name
end

-- Grass comes up on watered tiles. If someone laid a floor there meanwhile, it does so under the floor.
local function sprout_grass(all, surface, index, list, tick)
  local STAGE, wet, green = bare_ground.STAGE, all.wet[index], {}
  for i = 1, #list, 2 do
    local x, y = list[i], list[i + 1]
    wet[key(x, y)] = nil
    local tile = surface.get_tile(x, y)
    local name = tile.valid and tile.name
    if STAGE[name] then
      green[#green + 1] = {name = grown(name, x, y), position = {x, y}}
      surface.destroy_decoratives{position = {x, y}, name = bare_ground.DESERT_DECALS}
      if math.random() < bare_ground.TUFT_CHANCE then
        plan(all, tick + TUFT + TUFT_SPREAD * math.random(), index, "tufts", x, y)
      end
    elseif name and STAGE[tile.hidden_tile] then
      surface.set_hidden_tile({x, y}, grown(tile.hidden_tile, x, y))
    end
  end
  if not next(wet) then all.wet[index] = nil end
  if green[1] then own_tiles.set(surface, green, true) end -- all at once: one by one costs twice as much
end

local function sprout_tufts(surface, list)
  local tufts = {}
  for i = 1, #list, 2 do
    local x, y = list[i], list[i + 1]
    local tile = surface.get_tile(x, y)
    if tile.valid and bare_ground.GRASS[tile.name] and not restoration_port.under_port(surface, {x = x, y = y}) then
      tufts[#tufts + 1] = {name = bare_ground.TUFTS[math.random(#bare_ground.TUFTS)], position = {x, y}, amount = 1}
    end
  end
  if tufts[1] then surface.create_decoratives{check_collision = true, decoratives = tufts} end
end

local function update(event)
  local all = storage.soil_growth
  local slot = event.tick / UPDATE
  local due = all and all.due[slot]
  if not due then return end
  all.due[slot] = nil
  for index, lists in pairs(due) do
    local surface = game.surfaces[index]
    if surface then
      if lists.grass[1] then sprout_grass(all, surface, index, lists.grass, event.tick) end
      if lists.tufts[1] then sprout_tufts(surface, lists.tufts) end
    else
      all.wet[index] = nil
    end
  end
end

-- What each shooter did last: when a step was taken, where and when the ground was stained, and the tile round which
-- there was nothing left to water.
-- storage.soil_shooters = {[unit_number] = {tick, stain = {x, y, tick}, done = {x, y, index, tick}}}
local function remember(shooter, tick)
  storage.soil_shooters = storage.soil_shooters or {}
  local all, id = storage.soil_shooters, shooter and shooter.valid and shooter.unit_number or 0
  local last = all[id]
  if not last then -- a new shooter: forget those who have stopped
    for other, one in pairs(all) do if one.tick + 600 < tick then all[other] = nil end end
    last = {tick = -EVERY}
    all[id] = last
  end
  return last
end

-- The ground darkens where the water lands. One stain for a spot at a time, or they would add up to black.
local function stain(surface, center, last, tick, size)
  local old = last.stain
  if old and tick < old.tick + 80 and (center.x - old.x) ^ 2 + (center.y - old.y) ^ 2 < 6 * size * size then return end
  last.stain = {x = center.x, y = center.y, tick = tick}
  rendering.draw_animation{animation = DAMP, surface = surface, target = center, render_layer = "ground-patch",
    x_scale = size, y_scale = size, animation_frame = 1, time_to_live = 239}
end

return {events = {[defines.events.on_script_trigger_effect] = function(event)
  local jet = JETS[event.effect_id]
  if not jet then return end
  local tick, center = event.tick, event.target_position
  -- A steady aim lands one drop every other tick, but the game starts another stream each time the aim moves, and
  -- they all land. Without this, sweeping would water three times as much with the same tonic.
  local last = remember(event.source_entity or event.cause_entity, tick)
  if tick < last.tick + EVERY or not center then return end
  last.tick = tick
  local index = event.surface_index
  local surface = game.surfaces[index]
  if not surface or douse(surface, center, jet) then return end
  planter_box.soak(surface, center, jet.reach, jet.drops)
  local x, y, done = math.floor(center.x), math.floor(center.y), last.done
  if not (done and done.x == x and done.y == y and done.index == index and tick < done.tick + 60)
    and not water(surface, index, x, y, tick, jet) then
    last.done = {x = x, y = y, index = index, tick = tick}
  end
  stain(surface, center, last, tick, jet.stain)
end}, on_nth_tick = {[UPDATE] = update}}
