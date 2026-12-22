-- The soil sprayer waters the ground, and the ground turns green by itself. Every other tick, a drop that lands
-- waters the nearest bare tile: desert becomes damp soil at once, and grass comes up 10 to 30 seconds later, in
-- patches, with the tufts after it. The green stays for good: it is never the restoration port's to take back.
-- Where something burns, the water puts that out first: on the ground, on trees, and on whoever is alight.
local bare_ground = require("scripts.bare-ground")
local own_tiles = require("scripts.own-tiles")
local restoration_port = require("scripts.restoration-port")

local STREAM, STEAM = "solarpunk-soil-sprayer-stream", "solarpunk-soil-sprayer-steam"
local REACH = 2.6 -- how far from the drop, as in the prototype
local EVERY = 2 -- ticks from one step to the next, for each shooter
local FLAMES = 2 -- how many flames a step puts out
local SPROUT, SPREAD = 600, 1200 -- ticks until the first grass, and from the first to the last
local TUFT, TUFT_SPREAD = 300, 600 -- the same for the tufts, from when a tile's grass came up
local UPDATE = 15
local DAMP = "solarpunk-restoration-drone-damp" -- the ground darkens and dries, in 240 ticks

-- The tiles round a drop, nearest first.
local around = {}
for x = -3, 3 do
  for y = -3, 3 do
    local far = math.sqrt(x * x + y * y)
    if far <= REACH then around[#around + 1] = {x = x, y = y, far = far} end
  end
end
table.sort(around, function(a, b)
  if a.far ~= b.far then return a.far < b.far end
  if a.x ~= b.x then return a.x < b.x end
  return a.y < b.y
end)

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
local function douse(surface, center)
  if not burning()[1] then return false end
  local found = surface.find_entities_filtered{position = center, radius = REACH, name = fires}
  if not found[1] then return false end
  for _ = 1, math.min(FLAMES, #found) do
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

-- storage.soil_sprouts = {due = {[time slot] = {sprout}}, wet = {[surface index] = {[tile] = true}}}
-- A sprout is a watered tile waiting for its grass, or with `tuft` a tile of grass waiting for its tuft.
local function state()
  storage.soil_sprouts = storage.soil_sprouts or {due = {}, wet = {}}
  return storage.soil_sprouts
end

local function key(x, y) return (x + 1048576) * 2097152 + y + 1048576 end

local function plan(all, wait, sprout)
  local slot = math.floor((game.tick + wait) / UPDATE) + 1
  all.due[slot] = all.due[slot] or {}
  table.insert(all.due[slot], sprout)
end

-- Waters the nearest bare tile that isn't watered yet.
local function water(surface, center)
  local all, STAGE = state(), bare_ground.STAGE
  local wet = all.wet[surface.index] or {}
  local cx, cy = math.floor(center.x), math.floor(center.y)
  for _, offset in ipairs(around) do
    local x, y = cx + offset.x, cy + offset.y
    local tile = not wet[key(x, y)] and surface.get_tile(x, y)
    local stage = tile and tile.valid and STAGE[tile.name]
    if stage then
      if stage == 1 then
        own_tiles.set(surface, {{name = bare_ground.next_tile(tile.name, x, y), position = {x = x, y = y}}}, true)
      end
      wet[key(x, y)] = true
      all.wet[surface.index] = wet
      -- Patches a few tiles wide come up together, but no two tiles quite at once.
      local late = 0.35 * (1 + bare_ground.patches(x * 4, y * 4, 5)) + 0.3 * math.random()
      plan(all, SPROUT + SPREAD * late, {surface = surface.index, x = x, y = y})
      return
    end
  end
end

-- Grass comes up on a watered tile. If someone laid a floor there meanwhile, it does so under the floor.
local function sprout_grass(all, surface, x, y)
  local STAGE, tile = bare_ground.STAGE, surface.get_tile(x, y)
  if not tile.valid then return end
  local function grown(name)
    while STAGE[name] do name = bare_ground.next_tile(name, x, y) end
    return name
  end
  if STAGE[tile.name] then
    own_tiles.set(surface, {{name = grown(tile.name), position = {x = x, y = y}}}, true)
    surface.destroy_decoratives{position = {x, y}, name = bare_ground.DESERT_DECALS}
    if math.random() < bare_ground.TUFT_CHANCE then
      plan(all, TUFT + TUFT_SPREAD * math.random(), {surface = surface.index, x = x, y = y, tuft = true})
    end
  elseif tile.hidden_tile and STAGE[tile.hidden_tile] then
    surface.set_hidden_tile({x, y}, grown(tile.hidden_tile))
  end
end

local function sprout_tuft(surface, x, y)
  local tile = surface.get_tile(x, y)
  if not (tile.valid and bare_ground.GRASS[tile.name]) or restoration_port.under_port(surface, {x = x, y = y}) then return end
  surface.create_decoratives{check_collision = true, decoratives = {
    {name = bare_ground.TUFTS[math.random(#bare_ground.TUFTS)], position = {x, y}, amount = 1}}}
end

local function update(event)
  local all = storage.soil_sprouts
  local slot = event.tick / UPDATE
  local due = all and all.due[slot]
  if not due then return end
  all.due[slot] = nil
  for _, sprout in ipairs(due) do
    local surface, wet = game.surfaces[sprout.surface], all.wet[sprout.surface]
    if not surface then
      all.wet[sprout.surface] = nil
    elseif sprout.tuft then
      sprout_tuft(surface, sprout.x, sprout.y)
    else
      sprout_grass(all, surface, sprout.x, sprout.y)
      if wet then
        wet[key(sprout.x, sprout.y)] = nil
        if not next(wet) then all.wet[sprout.surface] = nil end
      end
    end
  end
end

-- The ground darkens where the water lands. One stain for a spot at a time, or they would add up to black.
local function stain(surface, center, shooter, tick)
  local stains = storage.soil_stains or {}
  storage.soil_stains = stains
  local id = shooter and shooter.valid and shooter.unit_number or 0
  local last = stains[id]
  if last and tick < last.tick + 80 and (center.x - last.x) ^ 2 + (center.y - last.y) ^ 2 < 6 then return end
  if not last then
    for other, one in pairs(stains) do if one.tick + 600 < tick then stains[other] = nil end end
  end
  stains[id] = {x = center.x, y = center.y, tick = tick}
  rendering.draw_animation{animation = DAMP, surface = surface, target = center, render_layer = "ground-patch",
    animation_frame = 1, time_to_live = 239}
end

-- A steady aim lands one drop every other tick, but the game starts another stream each time the aim moves, and
-- they all land. Without this, sweeping would water three times as much with the same tonic.
-- storage.soil_sprayer = {[unit_number of the shooter] = the tick of its last step}
local function too_soon(shooter, tick)
  storage.soil_sprayer = storage.soil_sprayer or {}
  local last, id = storage.soil_sprayer, shooter and shooter.valid and shooter.unit_number or 0
  if last[id] and tick < last[id] + EVERY then return true end
  if not last[id] then -- a new shooter: forget those who have stopped
    for other, at in pairs(last) do if at + 600 < tick then last[other] = nil end end
  end
  last[id] = tick
end

return {events = {[defines.events.on_script_trigger_effect] = function(event)
  if event.effect_id ~= STREAM then return end
  local surface = game.surfaces[event.surface_index]
  if not (surface and event.target_position) then return end
  local shooter = event.source_entity or event.cause_entity
  if too_soon(shooter, event.tick) then return end
  if douse(surface, event.target_position) then return end
  water(surface, event.target_position)
  stain(surface, event.target_position, shooter, event.tick)
end}, on_nth_tick = {[UPDATE] = update}}
