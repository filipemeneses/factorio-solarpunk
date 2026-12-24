-- The bicycle. A player getting on turns the parked bicycle into the ridden one, with a rider in its
-- picture, and an empty ridden one turns back (prototypes/base/bicycle.lua). If it was moving, it falls
-- on its side instead, skids to a stop and lies there until someone gets on. All three are cars with
-- the same basket, so the swap carries everything over.
--
-- The game's own effect of floors on vehicles is weak: gravel is 11% faster than grass. So ridden
-- bicycles have twice the drag on rough ground, and gravel path is 57% faster. Any floor a player can
-- lay counts, vanilla's and other mods' too, if vehicles roll better on it than on dirt.
--
-- Quality is a joke here: the better the bicycle, the more absurd its rider's legs. The game gives a better
-- vehicle no more power, so the script does, and a legendary one keeps up with a car on solid fuel on any
-- floor (measured on concrete: 147 km/h against 148).
--
-- A crash hurts the bicycle and not what it hits. The prototype makes the game's own damage, the same
-- for both sides, too small to change any health. Its event still tells how hard the crash was.

local BENCHES = require("scripts.bench-look").entities
local built = require("scripts.built")

local PARKED = "solarpunk-bicycle"
local RIDDEN = "solarpunk-bicycle-ridden"
local FALLEN = "solarpunk-bicycle-fallen"
local BICYCLES = {[PARKED] = true, [RIDDEN] = true, [FALLEN] = true}
local SOUNDS = {[PARKED] = "solarpunk-bicycle-getting-off", [RIDDEN] = "solarpunk-bicycle-getting-on", [FALLEN] = "solarpunk-bicycle-falling"}
local FALL_SPEED = 0.05 -- tiles a tick, 11 km/h: any quicker and it falls when its rider leaves
local UPDATE_TICKS = 6
local ROUGH_DRAG = 2
local CRASH_SCALE = 1e8 -- the prototype's energy_per_hit_point
local CRASH_LEAST = 0.5 -- energy: about 15 km/h, so leaning on a wall is no crash
local CRASH_HARD = 10 -- about 70 km/h
local CRASH_DAMAGE = 1.5 -- of 100 health: 5 at grass speed, 20 on concrete
local LEGS = 0.58 -- of quality's usual multiplier goes to top speed: legendary has 2.5, so 1.87 times as fast
local FLOOR_FRICTION = 1.35 -- dirt has 1.4, gravel path 1.3, stone path 1.1, concrete 0.8

local floors = {} -- by tile name, worked out from the prototypes as they come up
local function is_floor(tile)
  local name = tile.name
  if floors[name] == nil then
    local prototype = tile.prototype
    floors[name] = prototype.mineable_properties.minable and prototype.vehicle_friction_modifier < FLOOR_FRICTION
  end
  return floors[name]
end

local function set_drag(bicycle)
  local drag = is_floor(bicycle.surface.get_tile(bicycle.position)) and 1 or ROUGH_DRAG
  if bicycle.friction_modifier ~= drag then bicycle.friction_modifier = drag end
end

-- storage.bicycles[unit_number] = a ridden bicycle
local function track(bicycle)
  storage.bicycles = storage.bicycles or {}
  storage.bicycles[bicycle.unit_number] = bicycle
  local speed = 1 + LEGS * (bicycle.quality.default_multiplier - 1)
  bicycle.effectivity_modifier = speed * speed -- top speed goes by the square root of power
end

local function move_basket(from, to)
  if from.supports_filters() and from.is_filtered() then
    for i = 1, #from do to.set_filter(i, from.get_filter(i)) end
  end
  if from.supports_bar() then to.set_bar(from.get_bar()) end
  for i = 1, #from do
    if from[i].valid_for_read then to[i].swap_stack(from[i]) end
  end
end

-- The game paints a vehicle in its driver's colour, and it stays that way when parked. A new one has
-- no colour, which reads as all zeros: it gets its builder's.
local function is_painted(bicycle)
  return bicycle.color and bicycle.color.a > 0
end

local function paint(bicycle, player)
  if player then bicycle.color = player.color end
end

-- Puts a bicycle of the other kind in this one's place, with its riders, and returns it.
local function swap(old, name, player)
  local driver, passenger = old.get_driver(), old.get_passenger()
  local new = old.surface.create_entity{
    name = name, position = old.position, force = old.force, quality = old.quality, raise_built = false,
    create_build_effect_smoke = false,
  }
  if not new then return end
  new.orientation = old.orientation
  new.speed = old.speed
  new.health = old.health
  if is_painted(old) then new.color = old.color end
  paint(new, player)
  if old.last_user then new.last_user = old.last_user end
  move_basket(old.get_inventory(defines.inventory.car_trunk), new.get_inventory(defines.inventory.car_trunk))
  if name == RIDDEN then
    track(new)
    set_drag(new)
  end
  old.destroy() -- first: someone still sitting in one vehicle can't be put in another
  if driver and driver.valid then new.set_driver(driver) end
  if passenger and passenger.valid then new.set_passenger(passenger) end
  new.surface.play_sound{path = SOUNDS[name], position = new.position}
  return new
end

-- What becomes of a bicycle when its rider is gone.
local function leave(bicycle)
  return swap(bicycle, math.abs(bicycle.speed) > FALL_SPEED and FALLEN or PARKED)
end

local function is_empty(bicycle)
  return not (bicycle.get_driver() or bicycle.get_passenger())
end

local function rebuild()
  storage.bicycles = {}
  for _, surface in pairs(game.surfaces) do
    for _, bicycle in pairs(surface.find_entities_filtered{name = RIDDEN}) do track(bicycle) end
  end
end

-- Parks bicycles that lost their rider some way other than getting off, such as dying.
local function update()
  local bicycles = storage.bicycles
  if not (bicycles and next(bicycles)) then return end
  for unit, bicycle in pairs(bicycles) do
    if not bicycle.valid then
      bicycles[unit] = nil
    elseif is_empty(bicycle) then
      if leave(bicycle) then bicycles[unit] = nil end
    else
      set_drag(bicycle)
    end
  end
end

local lib = {}

lib.on_configuration_changed = rebuild

lib.events = built.events({RIDDEN, PARKED}, function(entity, event)
  if entity.name == RIDDEN then
    track(entity) -- cloned or built from a blueprint
  elseif entity.name == PARKED and event.player_index and not is_painted(entity) then
    paint(entity, game.get_player(event.player_index))
  end
end)

lib.events[defines.events.on_entity_damaged] = function(event)
  local bicycle = event.entity
  if not (bicycle.valid and BICYCLES[bicycle.name]) then return end
  if event.damage_type.name ~= "impact" or event.original_damage_amount > 1e-4 then return end -- hit by a car
  local energy = event.original_damage_amount * CRASH_SCALE
  if energy < CRASH_LEAST then return end
  bicycle.surface.play_sound{
    path = "solarpunk-bicycle-crash", position = bicycle.position,
    volume_modifier = math.min(1, 0.3 + 0.7 * energy / CRASH_HARD),
  }
  bicycle.damage(energy * CRASH_DAMAGE, bicycle.force, "impact")
end

-- Everything in the world raises on_entity_damaged, and the mod has one filter for it. The other script here that uses
-- the event is scripts/timber-bench.lua: one more must add its entities too.
local function only_ours()
  local filters = {{filter = "name", name = "solarpunk-timber-bench-seat"}}
  for _, name in pairs(BENCHES) do filters[#filters + 1] = {filter = "name", name = name} end
  for name in pairs(BICYCLES) do filters[#filters + 1] = {filter = "name", name = name} end
  script.set_event_filter(defines.events.on_entity_damaged, filters)
end

lib.on_load = only_ours

lib.events[defines.events.on_player_driving_changed_state] = function(event)
  local player = game.get_player(event.player_index)
  local vehicle = player.vehicle
  if vehicle and (vehicle.name == PARKED or vehicle.name == FALLEN) then
    swap(vehicle, RIDDEN, player)
  elseif not vehicle then
    local left = event.entity
    if left and left.valid and left.name == RIDDEN and is_empty(left) then leave(left) end
  end
end

lib.on_init = function()
  rebuild()
  only_ours()
end

lib.on_nth_tick = {[UPDATE_TICKS] = update}

return lib
