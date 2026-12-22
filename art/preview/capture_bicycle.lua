-- The bicycle for README.md: a rider comes along a gravel path past a parked bicycle, jumps off, and the
-- bicycle falls and skids to a stop. The rider picks it up and rides away. The film starts and ends on
-- the empty path, so it loops.
local SP = "solarpunk-"
local SPEED = 0.2                  -- tiles a tick
local EDGE = 9                     -- just out of the picture
local JUMP, LIE, MOUNT = -2.2, 40, 24 -- where the rider jumps off, then ticks before walking and before riding
local COLOUR = {0.95, 0.42, 0.04, 1}

local function put(name, x, y, direction)
  return assert(game.surfaces[1].create_entity{name = name, position = {x, y}, direction = direction, force = "player",
    raise_built = true, create_build_effect_smoke = false}, name)
end

local function build(s)
  local player = game.connected_players[1]
  if player then player.set_controller{type = defines.controllers.spectator} end
  s.request_to_generate_chunks({0, 0}, 3)
  s.force_generate_chunk_requests()
  for _, e in pairs(s.find_entities_filtered{area = {{-60, -60}, {60, 60}}}) do e.destroy() end
  s.daytime, s.freeze_daytime, s.show_clouds = 0, true, false
  local natural, laid = {}, {}
  for x = -30, 29 do
    for y = -20, 19 do
      local off = y + 0.5 - math.sin(x * 0.5) * 0.45
      local tile = off < -3 and "flower-garden" or off < -1.3 and "garden-grass" or off < 1.6 and "gravel-path"
        or off < 2.6 and "garden-grass" or "flower-meadow"
      natural[#natural + 1] = {name = "grass-1", position = {x, y}}
      laid[#laid + 1] = {name = SP .. tile, position = {x, y}}
    end
  end
  s.set_tiles(natural)
  s.destroy_decoratives{area = {{-30, -20}, {30, 20}}}
  s.set_tiles(laid)
  for x = -7, -3, 2 do put(SP .. "planter-box", x, -2.8) end
  local parked = put(SP .. "bicycle", 4.6, -2.1)
  parked.orientation, parked.color = 0.36, {0.20, 0.55, 0.34, 1}
end

local function ride(x, y, rider)
  local bicycle = put(SP .. "bicycle-ridden", x, y, defines.direction.east)
  bicycle.color = COLOUR
  bicycle.set_driver(rider)
  storage.bicycle = bicycle
end

local steps = {}

function steps.arrive()
  storage.bicycle.orientation, storage.bicycle.speed = 0.25, SPEED
  if storage.bicycle.position.x < JUMP then return end
  storage.bicycle.set_driver(nil) -- the mod lays it down
  return "lie"
end

function steps.lie(age)
  if age < LIE then return end
  storage.bicycle = assert(game.surfaces[1].find_entities_filtered{name = SP .. "bicycle-fallen"}[1], "It never fell")
  return "walk"
end

function steps.walk()
  local from, to = storage.rider.position, storage.bicycle.position
  local east, south = to.x - from.x > 0.3, to.y - from.y > 0.9
  local direction = east and south and defines.direction.southeast or south and defines.direction.south or defines.direction.east
  storage.rider.walking_state = {walking = east or south, direction = direction}
  return not (east or south) and "mount" or nil
end

function steps.mount(age)
  if age < MOUNT then return end
  local at = storage.bicycle.position
  storage.bicycle.destroy()
  ride(at.x, at.y, storage.rider)
  return "leave"
end

function steps.leave(age)
  local bicycle = storage.bicycle
  bicycle.speed = math.min(SPEED, 0.03 + age * 0.006)
  bicycle.orientation = 0.25
  return bicycle.position.x > EDGE and "done" or nil
end

script.on_event(defines.events.on_tick, function(event)
  local s, t = game.surfaces[1], event.tick
  if t == 5 then
    build(s)
    storage.frame = 0
  elseif t == 300 then
    storage.rider = put("character", -EDGE - 2, 4)
    storage.rider.color = COLOUR
    ride(-EDGE, 0.2, storage.rider)
    storage.step, storage.since = "arrive", t
  end
  if not storage.step or storage.step == "done" then return end
  local next_step = steps[storage.step](t - storage.since)
  if next_step then
    log("Step " .. next_step .. " at " .. t .. ", bicycle at " .. serpent.line(storage.bicycle.valid and storage.bicycle.position))
    storage.step, storage.since = next_step, t
  end
  if storage.step == "done" then
    log("Capture complete, " .. storage.frame .. " frames")
  elseif t % 3 == 0 then
    game.take_screenshot{surface = s, position = {0, -0.4}, resolution = {704, 352}, zoom = 1.5, anti_alias = true,
      daytime = 0, show_gui = false, path = string.format("bicycle%03d.png", storage.frame)}
    storage.frame = storage.frame + 1
  end
  assert(t < 2000, "The ride never ended")
end)
