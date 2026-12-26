-- A pet cat or dog for each player. It comes as a stray to a garden near the player and naps there. A click makes it theirs
-- (scripts/pet-window.lua), and it follows them or wanders round a place it calls home.
--
-- A pet is only drawn: nothing to hurt, bump into, shoot at or copy into a blueprint, and the birds don't mind it. A player who
-- turned pets off (a per-player setting) has none and sees none.
--
-- Following: the pet goes straight to its owner if the ground between is clear, or else the way they walked, so it needs no
-- search for a path. The game's path finder is asked only when it wanders, or when that trail is broken: the owner flew over
-- water, or rode away. Then the pet waits, and once its owner stops somewhere it can walk to, it comes from outside their view.
-- On the bicycle, the rover and the car it rides along: it runs after them, hops on if it can catch up, and hops off when its owner does.
-- It never leaves the surface its garden is on, unless the owner stands on another one like Nauvis.
--
-- When its owner dies, a pet that follows them walks to the body, if it can, and waits there until they come back. It doesn't
-- mind enemies: they take no notice of it, and it was beside its owner in the fight anyway.
--
-- Only pets that move cost anything each tick. The rest are thought about six times a second, each in a tick of its own, and
-- not at all when nobody is near. A pet beside an owner who stands still looks for nothing.

local looks = require("scripts.pet-looks")
local sheets = require("__solarpunk__/graphics/pets/sheets")

local SETTING = "solarpunk-pets"
local SHORTCUT = "solarpunk-pet"
local GARDEN = {
  "solarpunk-garden-grass", "solarpunk-flower-meadow", "solarpunk-cottage-garden", "solarpunk-flower-garden", "solarpunk-flower-carpet",
}
local GARDEN_TILES = 25     -- near a player before a stray comes
local GARDEN_REACH = 24
local achievements = require("scripts.achievements")
local bench_look = require("scripts.bench-look")
-- Where it is warm. Krastorio 2 makes assembling machines of furnaces, so there it is whatever smelts.
local WARM = {type = {"furnace", "boiler"}}
if script.active_mods["Krastorio2"] then
  WARM = {name = {}}
  for name in pairs(prototypes.get_entity_filtered{{filter = "crafting-category", crafting_category = "smelting"}, {filter = "type", type = "boiler"}}) do
    table.insert(WARM.name, name)
  end
end
local RETIRED = {} -- the retired machines there are, as Space Age's need that mod
for _, row in ipairs(require("prototypes.base.retired-list")) do
  for _, machine in ipairs(row) do
    local name = "solarpunk-retired-" .. machine
    if prototypes.entity[name] then RETIRED[#RETIRED + 1] = name end
  end
end
local PRESSURE = 1000       -- Nauvis's

local THINK_TICKS = 10
local VISIT_TICKS = 300
local VIEW = {x = 36, y = 24} -- tiles from a player: outside this nobody sees a pet come
local NEAR = 70             -- a pet farther than this from every player rests its head

-- Speeds in tiles a tick
local STROLL = {cat = 0.017, dog = 0.021}
local WALK_MOST = 0.04      -- faster than this it runs
local TROT, FASTEST = 0.07, 0.26

local FOLLOW_AT, STOP_AT = 4, 1.9 -- tiles from the owner
local CRUMB = 0.6           -- tiles between two points of the owner's trail
local STRAIGHT = 8          -- tiles it looks ahead for clear ground
local ROAM = 14             -- tiles from home
local FRAME_TICKS = 5       -- for sitting down, lying down and getting up
local TURN_TICKS = 4
local HOP_TICKS = 22
local BOARD_REACH, BOARD_MOST = 12, 18 -- tiles from a vehicle at which it runs after its owner, and gives up
local BOARD_TICKS = 360
local WALKS_TO = 45         -- tiles to its owner, or to their body, that it walks; from farther off it comes from outside their view
local LONG_WAY = 90         -- tiles: a longer way round, such as a lake's, is no way
local WAIT_MOST = 15 * 60 * 60 -- ticks after a death that it waits by the body
local GREETS_AT = 12        -- tiles from its owner, come back to it: before they can reach the body
local WALKER = {layers = {player = true}}
local BOX = {{-0.2, -0.15}, {0.2, 0.15}}

local random = math.random
local floor, abs, min, max = math.floor, math.abs, math.min, math.max

-- storage.pets[player index, or a name for a pet of a test or a scene] =
--   animal, coat, name: its looks; claimed: clicked by its owner; follows: them, or stays round `home`
--   surface, x, y: where it stands; way: 1 to 8, north and on clockwise
--   doing: go, down, sit, up, turn, lie, nap, rise, hop, board, mount, ride; since: the tick it began; till: when a rest ends
--   route, step: points still to walk to, and which is next; left: tiles still to go; pace; hurry; travel: tiles walked, for the legs
--   plan: what it does on arrival: sit, nap or bench; bench, half, seat: the bench it is on or going to
--   vigil: {corpse, since, tries, there}: it waits by its owner's body; since: when they died; there: on its way to it, or beside it
--   nap_way, turn_into: which way it turns round to, and what it does then: down, or else lie
--   ride: {car, seat} it rides on, or is running to; drawn, x, y: the picture tied to it, and where
--   lost: since when its owner is out of reach; crumb: the last point of their trail; tries: paths that weren't there
--   asked: the path it waits for; body, coating: what is drawn; clip, frame: what they show
--   asleep: nobody is near; absent: its owner isn't playing, or turned pets off
--   leader: a character to follow instead of a player (tests and scenes)
-- storage.pet_asks[path id] = {key, why, from, to, plan, bench, half}
-- storage.pet_visits[player index] = when their stray sets out
-- storage.pet_seats[bench's unit number] = the key of the pet on it, or on its way to it
-- storage.pet_viewers = players who see pets, nil for everybody, false for nobody

local lib = {}

local function pets()
  storage.pets = storage.pets or {}
  return storage.pets
end

local function is_on(player) return settings.get_player_settings(player)[SETTING].value end
lib.is_on = is_on

-- Drawing ----------------------------------------------------------------------------------------

local function undraw(pet)
  if pet.body and pet.body.valid then pet.body.destroy() end -- they go with a vehicle they are tied to
  if pet.coating and pet.coating.valid then pet.coating.destroy() end
  pet.body, pet.coating, pet.clip = nil, nil, nil
end

-- Shows a clip of the pet: a loop the game runs by itself, or one frame of a sheet if `frame` is given.
local function show(pet, clip, frame)
  if storage.pet_viewers == false or pet.absent or not pet.surface.valid then return undraw(pet) end
  local body, coating = pet.body, pet.coating
  if not (body and body.valid and coating.valid) then
    undraw(pet)
    local name = "solarpunk-pet-" .. pet.animal .. "-" .. clip
    local function draw(animation, tint)
      return rendering.draw_animation{
        animation = animation, surface = pet.surface, target = {pet.x, pet.y}, render_layer = "object", tint = tint,
        players = storage.pet_viewers or nil,
      }
    end
    body, coating = draw(name), draw(name .. "-coat", looks.tints[pet.coat])
    pet.body, pet.coating = body, coating
    pet.frame = nil
  elseif pet.clip ~= clip then
    local name = "solarpunk-pet-" .. pet.animal .. "-" .. clip
    body.animation, coating.animation = name, name .. "-coat"
    pet.frame = nil
  end
  if pet.clip ~= clip or pet.frame ~= (frame or -1) then
    if frame then
      body.animation_speed, coating.animation_speed = 0, 0
      body.animation_offset, coating.animation_offset = frame, frame
    else
      local offset = random(0, 999)
      body.animation_speed, coating.animation_speed = 1, 1
      body.animation_offset, coating.animation_offset = offset, offset
    end
    pet.clip, pet.frame = clip, frame or -1
  end
end

local AT = {0, 0} -- used again every time
local function place(pet)
  local body = pet.body
  if not (body and body.valid) then return end
  AT[1], AT[2] = pet.x, pet.y
  body.target, pet.coating.target = AT, AT
end

local function layer(pet, name)
  if pet.body and pet.body.valid then pet.body.render_layer, pet.coating.render_layer = name, name end
end

-- What a pet at rest shows. On a bench, a picture that is drawn higher than the ground it stands for.
local function rest_clip(pet, kind)
  return kind .. "-" .. pet.way .. (pet.seat and pet.seat.lift and "-up-" .. pet.seat.lift or "")
end

local function redraw(pet)
  undraw(pet)
  if not pet.surface.valid then return end
  if pet.doing == "sit" or pet.doing == "nap" then show(pet, rest_clip(pet, pet.doing)) else show(pet, "down-" .. pet.way, 0) end
end

-- Players who see pets: those who play and didn't turn them off.
local function find_viewers()
  local viewers, all = {}, true
  for _, player in pairs(game.connected_players) do
    if is_on(player) then viewers[#viewers + 1] = player.index else all = false end
  end
  if all then viewers = nil elseif not viewers[1] then viewers = false end
  storage.pet_viewers = viewers
  for _, pet in pairs(storage.pets or {}) do
    if viewers == false or pet.absent or not (pet.body and pet.body.valid) then redraw(pet)
    else pet.body.players, pet.coating.players = viewers or {}, viewers or {} end -- {}: everybody. The game refuses nil here, whatever its documentation says
  end
end

-- The ground -------------------------------------------------------------------------------------

local WIDE, HIGH = 0.18, 0.15 -- half of the ground it needs
local GIVES_WAY = {["character"] = true, ["gate"] = true, ["car"] = true, ["spider-leg"] = true, ["unit"] = true}

local function bad_tile(surface, x, y)
  local tile = surface.get_tile(x, y)
  return not tile.valid or tile.collides_with("player")
end

-- What stands in its way in an area.
local function obstacles(surface, left, top, right, bottom)
  local found = surface.find_entities_filtered{area = {{left, top}, {right, bottom}}, collision_mask = "player"}
  local solid = {}
  for _, thing in pairs(found) do
    if not GIVES_WAY[thing.type] then solid[#solid + 1] = thing end
  end
  return solid
end

local function blocked(surface, x, y)
  return bad_tile(surface, x, y) or obstacles(surface, x - WIDE, y - HIGH, x + WIDE, y + HIGH)[1] ~= nil
end

-- Moving belts and rails are no place to sit.
local function busy(surface, x, y)
  return surface.count_entities_filtered{
    position = {x, y}, radius = 0.5, limit = 1,
    type = {"transport-belt", "underground-belt", "splitter", "straight-rail", "half-diagonal-rail", "curved-rail-a", "curved-rail-b"},
  } > 0
end

-- The same as asking blocked() at each step between two places, but with one search for all of them.
local function clear_line(surface, ax, ay, bx, by)
  local dx, dy = bx - ax, by - ay
  local steps = math.ceil(math.sqrt(dx * dx + dy * dy) / 0.4)
  if steps < 2 then return true end
  local column, row
  for i = 1, steps - 1 do
    local x, y = ax + dx * i / steps, ay + dy * i / steps
    if floor(x) ~= column or floor(y) ~= row then
      column, row = floor(x), floor(y)
      if bad_tile(surface, x, y) then return false end
    end
  end
  local solid = obstacles(surface, min(ax, bx) - WIDE, min(ay, by) - HIGH, max(ax, bx) + WIDE, max(ay, by) + HIGH)
  for _, thing in pairs(solid) do
    local box = thing.bounding_box
    local from, to, turned = box.left_top, box.right_bottom, box.orientation
    for i = 1, steps - 1 do
      local x, y = ax + dx * i / steps, ay + dy * i / steps
      if turned and turned ~= 0 then -- the game knows best where a turned box is
        if obstacles(surface, x - WIDE, y - HIGH, x + WIDE, y + HIGH)[1] then return false end
      elseif x + WIDE > from.x and x - WIDE < to.x and y + HIGH > from.y and y - HIGH < to.y then
        return false
      end
    end
  end
  return true
end

local function distance(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end

-- Where it sets out from: from a bench, the ground before it.
local function foot(pet) return pet.seat and pet.seat.from or pet end

local function is_home_ground(surface)
  return surface.valid and not surface.platform and surface.get_property("pressure") == PRESSURE
end

local function seen(surface, x, y)
  for _, player in pairs(game.connected_players) do
    local at = player.position
    if abs(at.x - x) < VIEW.x and abs(at.y - y) < VIEW.y and player.surface == surface then return true end
  end
  return false
end

-- What it does -----------------------------------------------------------------------------------

local function begin(pet, doing, till)
  pet.doing, pet.since, pet.till = doing, game.tick, till
end

local function sit(pet)
  begin(pet, "sit", game.tick + random(480, 1500))
  show(pet, rest_clip(pet, "sit"))
end

local function nap(pet)
  begin(pet, "nap", game.tick + random(2400, 7200))
  show(pet, rest_clip(pet, "nap"))
end

-- An animal turns round on the spot before it lies down.
local function lie_down(pet)
  pet.nap_way, pet.turn_into = looks.naps[random(#looks.naps)], nil
  begin(pet, "turn")
end

-- The way from 1 to 8 that is nearest to this direction.
local function way_to(dx, dy)
  return floor(math.atan2(dx, -dy) / (2 * math.pi) % 1 * 8 + 0.5) % 8 + 1
end

-- Turns to its owner's body and sits down.
local function sit_by_body(pet)
  local corpse = pet.vigil.corpse
  if not corpse.valid then return begin(pet, "down") end
  pet.nap_way, pet.turn_into = way_to(corpse.position.x - pet.x, corpse.position.y - pet.y), "down"
  begin(pet, "turn")
end

local function leave_bench(pet)
  if pet.bench_id and storage.pet_seats then storage.pet_seats[pet.bench_id] = nil end
  pet.bench, pet.bench_id, pet.half = nil, nil, nil
end

-- Up to a seat or down from it: x, y as drawn now, `to` as drawn then. seat: the one it gets.
local function start_hop(pet, x, y, to, seat)
  pet.way = way_to(to.x - x, to.y - y)
  pet.hop = {x = x, y = y, to = to, seat = seat}
  pet.seat = nil
  begin(pet, "hop")
end

local function measure(pet)
  local left, x, y = 0, pet.x, pet.y
  for i = pet.step, #pet.route do
    local point = pet.route[i]
    left = left + distance(x, y, point.x, point.y)
    x, y = point.x, point.y
  end
  pet.left = left
end

-- hurry: true to run, "trot" to trot, or nothing to stroll
local function set_out(pet, route, plan, hurry)
  if plan ~= "bench" and not pet.seat and pet.doing ~= "hop" then leave_bench(pet) end
  pet.route, pet.step, pet.plan, pet.hurry = route, 1, plan, hurry
  measure(pet)
  if pet.doing == "go" then return end
  pet.pace = 0
  if pet.seat then -- off the bench first
    start_hop(pet, pet.x, pet.y + pet.seat.dy, pet.seat.from)
  elseif pet.doing == "sit" then begin(pet, "up")
  elseif pet.doing == "nap" then begin(pet, "rise")
  elseif pet.doing ~= "up" and pet.doing ~= "rise" and pet.doing ~= "hop" then begin(pet, "go") end
end

-- The middle of a pet curled up on half 1 or 2 of a bench, in tiles from the bench's own, as it is drawn. from: the ground before it.
-- Not on a bench that faces north: its back would hide the pet.
local SEATS =
{
  [defines.direction.east] = {{x = 0.10, y = -0.78}, {x = 0.10, y = -0.10}, from = {x = 1.1, y = 0}},
  [defines.direction.south] = {{x = 0.42, y = -0.38}, {x = -0.42, y = -0.38}, from = {x = 0, y = 1.0}},
  [defines.direction.west] = {{x = -0.12, y = -0.10}, {x = -0.12, y = -0.78}, from = {x = -1.1, y = 0}},
}

local function seat_of(pet, bench, half)
  local spots, at = SEATS[bench.direction], bench.position
  local spot, from = spots[half], spots.from
  local lie = random(#looks.naps)
  local middle = sheets[pet.animal .. "-middles"][lie]
  local x, y, lift = spot.x - middle.x, spot.y - middle.y, 1
  while y + looks.lifts[lift] < 0.03 and looks.lifts[lift + 1] do lift = lift + 1 end
  return
  {
    x = at.x + x, y = at.y + y + looks.lifts[lift], dy = -looks.lifts[lift], lift = lift, way = looks.naps[lie], direction = bench.direction,
    from = {x = at.x + (from.x == 0 and spot.x or from.x), y = at.y + (from.y == 0 and spot.y + 0.44 or from.y)},
  }
end

local function is_taken(bench, half)
  local seat = storage.bench_seats and storage.bench_seats[bench.unit_number]
  return seat and seat.sitters[half] ~= nil
end

local function claim_bench(pet, key, bench, half)
  leave_bench(pet)
  storage.pet_seats = storage.pet_seats or {}
  storage.pet_seats[bench.unit_number] = key
  pet.bench, pet.bench_id, pet.half = bench, bench.unit_number, half
end

-- Another look is another bench in the same place: a pet on it, or on its way, keeps its seat.
bench_look.moved[#bench_look.moved + 1] = function(id, bench)
  local key = storage.pet_seats and storage.pet_seats[id]
  if not key then return end
  storage.pet_seats[id], storage.pet_seats[bench.unit_number] = nil, key
  local pet = storage.pets and storage.pets[key]
  if pet then pet.bench, pet.bench_id = bench, bench.unit_number end
end

local function hop_on(pet)
  local seat = seat_of(pet, pet.bench, pet.half)
  start_hop(pet, pet.x, pet.y, {x = seat.x, y = seat.y + seat.dy}, seat)
end

local function arrive(pet)
  pet.route, pet.pace = nil, 0
  local plan = pet.plan
  pet.plan = nil
  if plan == "bench" then
    if pet.bench and pet.bench.valid and SEATS[pet.bench.direction] and not is_taken(pet.bench, pet.half) then return hop_on(pet) end
    leave_bench(pet)
  end
  if pet.vigil then return sit_by_body(pet) end
  if plan == "nap" then return lie_down(pet) end
  begin(pet, "down")
end

-- Every tick while it moves -----------------------------------------------------------------------

local WAY_OF = {}
for i = 1, 8 do WAY_OF[i] = (i - 1) / 8 end

local function face(pet, dx, dy, tick)
  local turn = math.atan2(dx, -dy) / (2 * math.pi) % 1
  local off = (turn - WAY_OF[pet.way] + 0.5) % 1 - 0.5
  if abs(off) > 0.08 and tick >= (pet.turned or 0) + TURN_TICKS then -- a little over half an eighth, so that it doesn't dither
    pet.way = (pet.way - 1 + (off > 0 and 1 or -1)) % 8 + 1
    pet.turned = tick
  end
end

-- The clips of a pet on its way, by gait and way. Putting a number into a text takes a while, and these are needed every tick.
local ON_ITS_WAY = {walk = {}, run = {}}
for gait, clips in pairs(ON_ITS_WAY) do
  for way = 1, 8 do clips[way] = gait .. "-" .. way end
end
local ON_A_RIDE = {} -- the same by vehicle
for _, kind in pairs(looks.rides) do
  ON_A_RIDE[kind.clip] = {}
  for way = 1, 8 do ON_A_RIDE[kind.clip][way] = "ride-" .. kind.clip .. "-" .. way end
end

local function go(pet, tick)
  local point = pet.route and pet.route[pet.step]
  local stop = pet.plan == "heel" and STOP_AT or 0.02
  if not point or pet.left <= stop then return arrive(pet) end
  local left = pet.left - stop
  local want = pet.hurry == "trot" and TROT or pet.hurry and max(left < 0.8 and WALK_MOST * 0.8 or TROT, min(FASTEST, left * 0.055)) or STROLL[pet.animal]
  pet.pace = pet.pace < want and min(want, pet.pace + 0.008) or max(want, pet.pace - 0.012)
  local move = min(pet.pace, left)
  pet.left, pet.travel = pet.left - move, (pet.travel or 0) + move
  local dx, dy
  while true do
    dx, dy = point.x - pet.x, point.y - pet.y
    local far = math.sqrt(dx * dx + dy * dy)
    if far > move then
      pet.x, pet.y = pet.x + dx / far * move, pet.y + dy / far * move
      break
    end
    pet.x, pet.y, move = point.x, point.y, move - far
    pet.step = pet.step + 1
    point = pet.route[pet.step]
    if not point then
      pet.left = 0
      break
    end
  end
  if dx * dx + dy * dy > 1e-4 then face(pet, dx, dy, tick) end
  local gait = pet.pace > WALK_MOST and "run" or "walk"
  show(pet, ON_ITS_WAY[gait][pet.way], floor(pet.travel / looks.strides[pet.animal][gait] * looks.steps[gait]) % looks.steps[gait])
  place(pet)
end

local MOVES =
{
  go = go,
  down = function(pet, age)
    if age >= 3 * FRAME_TICKS then return sit(pet) end
    show(pet, "down-" .. pet.way, floor(age / FRAME_TICKS))
  end,
  up = function(pet, age)
    if age >= 3 * FRAME_TICKS then return begin(pet, "go") end
    show(pet, "down-" .. pet.way, 2 - floor(age / FRAME_TICKS))
  end,
  turn = function(pet, age)
    if age % (2 * TURN_TICKS) == 0 then
      if pet.way == pet.nap_way then return begin(pet, pet.turn_into or "lie") end
      local off = (pet.nap_way - pet.way) % 8
      pet.way = (pet.way - 1 + (off <= 4 and 1 or -1)) % 8 + 1
    end
    show(pet, "walk-" .. pet.way, floor(age / 2) % looks.steps.walk)
  end,
  lie = function(pet, age)
    if age >= 3 * FRAME_TICKS then return nap(pet) end
    show(pet, "lie-" .. pet.way, floor(age / FRAME_TICKS))
  end,
  rise = function(pet, age)
    if age >= 3 * FRAME_TICKS then return begin(pet, "go") end
    show(pet, "lie-" .. pet.way, 2 - floor(age / FRAME_TICKS))
  end,
  -- In an arc over everything on the ground.
  hop = function(pet, age)
    local hop = pet.hop
    if age >= HOP_TICKS then
      layer(pet, "object")
      pet.hop = nil
      if not hop.seat then
        pet.x, pet.y = hop.to.x, hop.to.y
        place(pet)
        leave_bench(pet)
        if pet.route then measure(pet) end
        return begin(pet, "go")
      end
      pet.seat = hop.seat
      pet.x, pet.y, pet.way = hop.seat.x, hop.seat.y, hop.seat.way
      nap(pet)
      return place(pet)
    end
    local u = age / HOP_TICKS
    show(pet, "run-" .. pet.way, u < 0.3 and 2 or u < 0.7 and 3 or 5)
    layer(pet, "higher-object-under")
    pet.x, pet.y = hop.x + (hop.to.x - hop.x) * u, hop.y + (hop.to.y - hop.y) * u - math.sin(math.pi * u) * 0.45
    place(pet)
  end,
}

-- Riding along ------------------------------------------------------------------------------------

-- Where its seat is now, from the vehicle's middle: x, y to sort by, which is as high above it as the picture is lifted.
local function seat_on(ride)
  local kind = looks.rides[ride.car.name]
  local turn = ride.car.orientation * 2 * math.pi
  local side, sin, cos = kind.seats[ride.seat], math.sin(turn), math.cos(turn)
  return kind.side - kind.back * sin + side * cos, (kind.back * cos + side * sin) * 0.7 + 0.04 + kind.front, kind
end

local function face_ahead(pet, orientation)
  local off = (orientation * 8 - (pet.way - 1) + 4) % 8 - 4
  if abs(off) > 0.6 then pet.way = floor(orientation * 8 + 0.5) % 8 + 1 end -- a little over half, so that it doesn't dither
end

local function get_off(pet)
  local ride = pet.ride
  pet.ride = nil
  local lift = 0
  if ride.car.valid then lift = looks.rides[ride.car.name].lift end
  undraw(pet)
  local to = pet.surface.find_non_colliding_position("character", {pet.x, pet.y - lift + 0.5}, 5, 0.25) or {x = pet.x, y = pet.y}
  pet.route, pet.plan, pet.left, pet.pace, pet.crumb, pet.trail = nil, nil, 0, 0, nil, nil
  start_hop(pet, pet.x, pet.y - lift, to)
end

local function stop_boarding(pet)
  pet.ride, pet.route, pet.plan, pet.left = nil, nil, nil, 0
  begin(pet, "go")
end

-- After the vehicle, straight at the seat.
function MOVES.board(pet)
  local ride = pet.ride
  if not ride.car.valid then return stop_boarding(pet) end
  local x, y, kind = seat_on(ride)
  local at = ride.car.position
  local dx, dy = at.x + x - pet.x, at.y + y - kind.front - pet.y
  local far = math.sqrt(dx * dx + dy * dy)
  if far < 1.3 then
    pet.hop = {x = pet.x, y = pet.y}
    return begin(pet, "mount")
  end
  pet.pace = min(pet.pace + 0.012, FASTEST)
  local move = min(pet.pace, far)
  pet.x, pet.y, pet.travel = pet.x + dx / far * move, pet.y + dy / far * move, (pet.travel or 0) + move
  face(pet, dx, dy, game.tick)
  show(pet, "run-" .. pet.way, floor(pet.travel / looks.strides[pet.animal].run * 8) % 8)
  place(pet)
end

-- Up in an arc, to a seat that may be moving.
function MOVES.mount(pet, age)
  local ride, hop = pet.ride, pet.hop
  if not ride.car.valid or ride.car.surface ~= pet.surface then
    layer(pet, "object")
    pet.hop = nil
    return get_off(pet)
  end
  local x, y, kind = seat_on(ride)
  local at = ride.car.position
  if age >= HOP_TICKS then
    pet.hop = nil
    undraw(pet)
    begin(pet, "ride")
    return MOVES.ride(pet)
  end
  local u = age / HOP_TICKS
  face_ahead(pet, ride.car.orientation)
  show(pet, "run-" .. pet.way, u < 0.3 and 2 or u < 0.7 and 3 or 5)
  layer(pet, "higher-object-under")
  pet.x = hop.x + (at.x + x - hop.x) * u
  pet.y = hop.y + (at.y + y - kind.lift - hop.y) * u - math.sin(math.pi * u) * 0.45
  place(pet)
end

-- Its picture is tied to the vehicle, so it moves with it exactly. Only turns need the script.
function MOVES.ride(pet)
  local ride = pet.ride
  local car = ride.car
  if not car.valid or car.surface ~= pet.surface then return get_off(pet) end -- it never leaves its surface
  local at, orientation, body = car.position, car.orientation, pet.body
  if ride.orientation == orientation and body and body.valid and ride.drawn == body.id then -- it goes straight on, or stands
    pet.x, pet.y = at.x + ride.x, at.y + ride.y
    return
  end
  ride.orientation = orientation
  local x, y, kind = seat_on(ride)
  pet.x, pet.y = at.x + x, at.y + y
  face_ahead(pet, orientation)
  show(pet, ON_A_RIDE[kind.clip][pet.way])
  body = pet.body
  if body and (ride.drawn ~= body.id or ride.x ~= x or ride.y ~= y) then
    local target = {entity = car, offset = {x, y}}
    body.target, pet.coating.target = target, target
    ride.drawn, ride.x, ride.y = body.id, x, y
  end
end

-- The character it follows, on foot or not.
local function owner_of(key, pet)
  local who = pet.leader
  if not who then
    local player = game.get_player(key)
    who = player and player.connected and player.character
  end
  return who and who.valid and who or nil
end

-- The vehicle its owner is in, if a pet can ride on it.
local function carrier(key, pet)
  if not pet.follows then return end
  local who = owner_of(key, pet)
  local car = who and who.vehicle
  if car and looks.rides[car.name] then return car end
end

local function free_seat(pet, car)
  for seat = 1, #looks.rides[car.name].seats do
    local free = true
    for _, other in pairs(storage.pets) do
      if other ~= pet and other.ride and other.ride.car == car and other.ride.seat == seat then free = false end
    end
    if free then return seat end
  end
end

-- Whether riding is all it has to think about now.
local function think_of_riding(key, pet, tick)
  local car, ride = carrier(key, pet), pet.ride
  if ride then
    if pet.doing == "board" then
      local at = ride.car.valid and ride.car.position
      if car ~= ride.car or car.surface ~= pet.surface or tick - pet.since > BOARD_TICKS or distance(pet.x, pet.y, at.x, at.y) > BOARD_MOST
        or not clear_line(pet.surface, pet.x, pet.y, at.x, at.y) then
        stop_boarding(pet)
      end
    elseif pet.doing == "ride" and car ~= ride.car then
      get_off(pet)
    end
    return true
  end
  if not car or car.surface ~= pet.surface or pet.doing == "hop" then return false end
  local from, at = foot(pet), car.position
  if distance(from.x, from.y, at.x, at.y) > BOARD_REACH or not clear_line(pet.surface, from.x, from.y, at.x, at.y) then return false end
  local seat = free_seat(pet, car)
  if not seat then return false end
  pet.asked, pet.route, pet.plan, pet.left, pet.crumb, pet.trail, pet.lost, pet.tries = nil, nil, nil, 0, nil, nil, nil, 0
  if pet.seat then -- off the bench first
    start_hop(pet, pet.x, pet.y + pet.seat.dy, pet.seat.from)
    return true
  end
  leave_bench(pet)
  pet.asleep, pet.pace, pet.ride = nil, pet.pace or 0, {car = car, seat = seat}
  begin(pet, "board")
  return true
end

local think -- below

-- Each pet has a tick of its own to think in, so that the pets of many players don't all do it at once.
local function turn_of(key) return type(key) == "number" and key % THINK_TICKS or 0 end

local function move_all(event)
  local all = storage.pets
  if not all then return end
  local tick = event.tick
  local turn = tick % THINK_TICKS
  for key, pet in pairs(all) do
    if turn_of(key) == turn then think(key, pet, tick) end
    local doing = pet.doing
    if doing ~= "sit" and doing ~= "nap" and not pet.asleep then
      if not pet.surface.valid then -- think() finds it a new place
      elseif doing == "go" then go(pet, tick)
      else MOVES[doing](pet, tick - pet.since) end
    end
  end
end

-- Paths ------------------------------------------------------------------------------------------

local function ask(key, pet, why, from, to, radius, extra)
  local id = pet.surface.request_path{
    bounding_box = BOX, collision_mask = WALKER, start = from, goal = to, force = "player", radius = radius, can_open_gates = true,
    path_resolution_modifier = 0, pathfind_flags = {cache = false, low_priority = true},
  }
  local record = extra or {}
  record.key, record.why, record.from, record.to = key, why, from, to
  storage.pet_asks = storage.pet_asks or {}
  storage.pet_asks[id] = record
  pet.asked = id
end

local function on_foot(player)
  local vehicle = player.physical_vehicle
  return not vehicle or vehicle.name == "solarpunk-timber-bench-seat", vehicle
end

-- Where the one it follows is, if they can be followed at all, and the bench they sit on.
local function leader_of(key, pet)
  if not pet.follows then return end
  if pet.leader then
    if pet.leader.valid then return pet.leader.position, pet.leader.surface, false, pet.leader_bench end
    return
  end
  local player = game.get_player(key)
  if not (player and player.connected and player.character) then return end
  local walks, seat = on_foot(player)
  if not walks then return nil, nil, true end
  local bench
  if seat then bench = seat.surface.find_entities_filtered{name = bench_look.entities, position = seat.position, radius = 0.5, limit = 1}[1] end
  return player.physical_position, player.physical_surface, false, bench
end

local function try_bench(key, pet, bench, hurry)
  if not SEATS[bench.direction] or storage.pet_seats and storage.pet_seats[bench.unit_number] then return false end
  local life = storage.ambient_life
  local flock = life and life.flocks[bench.unit_number]
  if flock and flock.birds and not hurry then return false end -- the birds were first
  local first = random(2)
  for _, half in pairs{first, 3 - first} do
    if not is_taken(bench, half) then
      local seat = seat_of(pet, bench, half)
      if not blocked(bench.surface, seat.from.x, seat.from.y) then
        ask(key, pet, "bench", {x = pet.x, y = pet.y}, seat.from, 0.5, {bench = bench, half = half, hurry = hurry})
        return true
      end
    end
  end
  return false
end

-- Somewhere outside every view from which the pet can come to `goal`, or nil. It tries the pet's own side first.
local function wings(surface, goal, toward, try)
  local angle = toward + (random() * 2 - 1) * (0.4 + try * 0.6)
  local reach = 1 / max(abs(math.cos(angle)) / (VIEW.x + 2), abs(math.sin(angle)) / (VIEW.y + 2))
  local spot = {x = goal.x + math.cos(angle) * reach, y = goal.y + math.sin(angle) * reach}
  if not surface.is_chunk_generated{floor(spot.x / 32), floor(spot.y / 32)} then return end
  spot = surface.find_non_colliding_position("character", spot, 5, 0.5)
  if spot and not seen(surface, spot.x, spot.y) then return spot end
end

local function appear(pet, surface, spot)
  leave_bench(pet)
  undraw(pet)
  pet.surface, pet.x, pet.y, pet.seat, pet.hop, pet.route = surface, spot.x, spot.y, nil, nil, nil
  begin(pet, "go")
end

local function speak(pet, player)
  local voice = pet.animal == "cat" and pet.doing == "nap" and "purr" or pet.animal
  player.play_sound{path = "solarpunk-pet-" .. voice, position = {pet.x, pet.y}}
end

local function route_of(path, goal)
  local route = {}
  for i, point in ipairs(path) do route[i] = {x = point.position.x, y = point.position.y} end
  if goal then route[#route + 1] = {x = goal.x, y = goal.y} end
  return route
end

-- The same, or nil if there is no way, or only a long way round.
local function short_route(path, goal)
  if not path then return end
  local route, long = route_of(path, goal), 0
  for i = 2, #route do long = long + distance(route[i - 1].x, route[i - 1].y, route[i].x, route[i].y) end
  return long <= LONG_WAY and route or nil
end

local ANSWERS =
{
  -- Back on its owner's heels.
  follow = function(_, pet, record, path)
    local route = short_route(path, record.to)
    if not route then
      pet.tries = (pet.tries or 0) + 1
      return
    end
    pet.tries, pet.lost, pet.crumb = 0, nil, record.to
    set_out(pet, route, "heel", true)
  end,
  -- From outside the view.
  rejoin = function(_, pet, record, path)
    local route = short_route(path, record.to)
    if not route then
      pet.tries = (pet.tries or 0) + 1
      return
    end
    appear(pet, record.surface, record.from)
    pet.tries, pet.lost, pet.crumb = 0, nil, record.to
    set_out(pet, route, "heel", true)
  end,
  -- To its owner's body.
  body = function(_, pet, record, path)
    local vigil, route = pet.vigil, short_route(path, record.to)
    if route then
      vigil.there = true
      set_out(pet, route, "sit", true)
    else
      vigil.tries = vigil.tries + 1
    end
  end,
  stroll = function(_, pet, record, path)
    if path and pet.doing ~= "hop" then set_out(pet, route_of(path), record.plan, record.hurry) end
  end,
  bench = function(key, pet, record, path)
    if not path or not record.bench.valid or storage.pet_seats and storage.pet_seats[record.bench.unit_number] then return end
    set_out(pet, route_of(path, record.to), "bench", record.hurry)
    if not pet.seat then claim_bench(pet, key, record.bench, record.half) else pet.plan = "sit" end
  end,
  -- A stray sets out for a garden.
  visit = function(key, _, record, path)
    if not path or pets()[key] or not record.surface.valid then return end
    if type(key) == "number" and not game.get_player(key) then return end -- removed from the game in the meantime
    local pet = record.pet
    pet.asked, pet.surface = nil, record.surface
    pets()[key] = pet
    appear(pet, record.surface, record.from)
    set_out(pet, route_of(path, record.to), "nap", "trot")
  end,
}

local function on_path(event)
  local record = storage.pet_asks and storage.pet_asks[event.id]
  if not record then return end
  storage.pet_asks[event.id] = nil
  local pet = pets()[record.key]
  if record.why ~= "visit" then
    if not pet or pet.asked ~= event.id then return end -- it has other plans by now
    pet.asked = nil
    if event.try_again_later or not pet.surface.valid then return end
  end
  ANSWERS[record.why](record.key, pet, record, event.path and #event.path > 0 and event.path)
end

-- Thinking ---------------------------------------------------------------------------------------

-- Its owner is out of reach: it walks to them if it can, or comes from outside their view once they stand still enough.
local function find_leader(key, pet, at, surface, tick)
  pet.lost = pet.lost or tick
  local before = pet.watched
  if not before or tick - before.tick >= 60 then
    pet.settled = before and distance(before.x, before.y, at.x, at.y) < 14
    pet.watched = {x = at.x, y = at.y, tick = tick}
  end
  if pet.asked or tick < (pet.ask_at or 0) or blocked(surface, at.x, at.y) then return end
  pet.ask_at = tick + 60
  local same = surface == pet.surface
  local from = foot(pet)
  local far = same and distance(from.x, from.y, at.x, at.y) or 1e9
  local tries = pet.tries or 0
  -- To a place beside them: over more than a few tiles the game finds no path to where somebody stands.
  local goal = surface.find_non_colliding_position("character", at, 3, 0.25) or {x = at.x, y = at.y}
  if far < WALKS_TO and tries < 2 then return ask(key, pet, "follow", {x = from.x, y = from.y}, goal, 1.5) end
  if not pet.settled or tick - pet.lost < 180 or not is_home_ground(surface) then return end
  if same and far < WALKS_TO and seen(surface, pet.x, pet.y) and tries < 6 then -- it waits in full view: give it time
    pet.tries = tries + 1
    return
  end
  if tries < 10 then
    local toward = same and math.atan2(pet.y - at.y, pet.x - at.x) or random() * 2 * math.pi
    local spot = wings(surface, at, toward, tries % 5)
    if not spot then
      pet.tries = tries + 1
      return
    end
    local home = pet.surface
    pet.surface = surface -- where the path is asked for
    ask(key, pet, "rejoin", spot, goal, 1.5, {surface = surface})
    pet.surface = home
  else -- an island: it is simply there
    local spot = surface.find_non_colliding_position("character", {at.x + random(-4, 4), at.y + random(-3, 3)}, 8, 0.5)
    if not spot then return end
    appear(pet, surface, spot)
    pet.tries, pet.lost, pet.crumb = 0, nil, {x = at.x, y = at.y}
    pet.left, pet.plan, pet.pace = 0, "sit", 0
  end
end

local function follow(key, pet, at, surface, bench, tick)
  local from = foot(pet)
  local far = surface == pet.surface and distance(from.x, from.y, at.x, at.y) or 1e9
  local resting = pet.doing == "sit" or pet.doing == "nap"
  local doing = pet.doing
  if doing == "hop" or doing == "up" or doing == "rise" then return end

  -- Both stay where they were at its last look.
  local crumb = pet.crumb
  if resting and crumb and crumb.x == at.x and crumb.y == at.y and far <= FOLLOW_AT and not (pet.lost or bench or pet.asked) then return end

  -- Beside an owner who sits on a bench.
  if bench and far < 12 then
    if pet.bench == bench then
      pet.crumb = nil
      return
    end
    if resting and not pet.asked and tick >= (pet.ask_at or 0) then
      pet.ask_at = tick + 240
      if try_bench(key, pet, bench, true) then return end
    end
    if pet.asked then return end
  end

  if far > 60 or pet.lost and (pet.asked or not (far <= STRAIGHT and clear_line(surface, from.x, from.y, at.x, at.y))) then
    return find_leader(key, pet, at, surface, tick)
  end
  if blocked(surface, at.x, at.y) and not bench then -- over water, or on a roof of machines
    if far > FOLLOW_AT then pet.lost = pet.lost or tick end
    return
  end
  pet.lost, pet.tries = nil, 0

  local last = pet.crumb
  local moved = last and distance(last.x, last.y, at.x, at.y) or 0
  if far <= STRAIGHT and clear_line(surface, from.x, from.y, at.x, at.y) then
    pet.crumb, pet.trail = {x = at.x, y = at.y}, nil
    if doing == "go" and pet.plan == "heel" or far > (moved > CRUMB and FOLLOW_AT - 0.8 or FOLLOW_AT) then
      set_out(pet, {pet.crumb}, "heel", true)
    end
    return
  end
  if not last or moved > 5 then -- the trail is broken: they rode, or were moved
    pet.trail = nil
    return find_leader(key, pet, at, surface, tick)
  end
  if moved > CRUMB then
    local crumb = {x = at.x, y = at.y}
    pet.crumb = crumb
    if doing == "go" and pet.plan == "heel" then
      pet.route[#pet.route + 1] = crumb
      pet.left = pet.left + moved
    else
      pet.trail = pet.trail or {last}
      pet.trail[#pet.trail + 1] = crumb
    end
  end
  if doing ~= "go" and far > FOLLOW_AT and pet.trail then
    local trail = pet.trail
    pet.trail = nil
    set_out(pet, trail, "heel", true)
  end
end

-- Waiting by its owner's body ---------------------------------------------------------------------

-- Places round a body, in tiles from it, where a pet neither lies on it nor under it.
local BY_BODY =
{
  {x = 1.35, y = 0.1}, {x = 0.95, y = 0.75}, {x = 0, y = 1.25}, {x = -1.05, y = 0.75}, {x = -1.5, y = 0.1},
  {x = -1.1, y = -0.75}, {x = 0, y = -1.4}, {x = 0.95, y = -0.75},
}

-- The free place by the body that is nearest to the pet, but for the first `skip` of them.
local function spot_by_body(pet, at, skip)
  local from, spots = foot(pet), {}
  for _, by in ipairs(BY_BODY) do
    local x, y = at.x + by.x, at.y + by.y
    if not blocked(pet.surface, x, y) and not busy(pet.surface, x, y) then
      spots[#spots + 1] = {x = x, y = y, far = distance(from.x, from.y, x, y)}
    end
  end
  table.sort(spots, function(a, b) return a.far < b.far end)
  return spots[skip + 1]
end

local function stop_waiting(pet)
  pet.vigil, pet.asked = nil, nil
  pet.lost, pet.tries, pet.crumb, pet.trail = nil, 0, nil, nil
end

-- A body to wait by, if the pet is near enough to walk there. Only their last one counts.
local function wait_by(pet, corpse)
  stop_waiting(pet)
  local from, at = foot(pet), corpse.position
  if corpse.surface ~= pet.surface or distance(from.x, from.y, at.x, at.y) > WALKS_TO then return end
  pet.vigil = {corpse = corpse, since = game.tick, tries = 0}
  pet.asleep, pet.ask_at = nil, nil
end

local function go_to_body(key, pet, tick)
  local vigil = pet.vigil
  local spot = vigil.tries < 3 and spot_by_body(pet, vigil.corpse.position, vigil.tries)
  if not spot then return stop_waiting(pet) end -- no way there
  local from = foot(pet)
  if distance(from.x, from.y, spot.x, spot.y) <= STRAIGHT and clear_line(pet.surface, from.x, from.y, spot.x, spot.y) then
    vigil.there = true
    return set_out(pet, {{x = spot.x, y = spot.y}}, "sit", true)
  end
  pet.ask_at = tick + 30
  ask(key, pet, "body", {x = from.x, y = from.y}, {x = spot.x, y = spot.y}, 0.5)
end

-- Gets up, says hello and runs to its owner.
local function greet(key, pet, at)
  stop_waiting(pet)
  local from = foot(pet)
  local clear = clear_line(pet.surface, from.x, from.y, at.x, at.y)
  set_out(pet, clear and {{x = at.x, y = at.y}} or {}, "heel", true)
  if type(key) == "number" then speak(pet, game.get_player(key)) end
end

-- Whether it still waits by the body, and does nothing else.
local function keep_vigil(key, pet, tick)
  local vigil, from, who = pet.vigil, foot(pet), owner_of(key, pet)
  local far = 1e9
  if who and who.surface == pet.surface then
    local at = who.position
    far = distance(from.x, from.y, at.x, at.y)
    if far < GREETS_AT and pet.doing ~= "hop" and not pet.ride then
      greet(key, pet, at)
      return false
    end
  end
  if not vigil.corpse.valid and (far < WALKS_TO or not seen(pet.surface, from.x, from.y)) -- somebody else who emptied it doesn't see it vanish
    or tick - vigil.since > WAIT_MOST then
    stop_waiting(pet)
    return false
  end
  if vigil.corpse.valid and not (vigil.there or pet.asked or pet.ride or pet.doing == "hop") and tick >= (pet.ask_at or 0) then
    go_to_body(key, pet, tick)
  end
  return pet.vigil ~= nil
end

local function on_died(event)
  local index = event.player_index
  local pet = storage.pets and storage.pets[index]
  if not pet or not pet.follows or pet.absent or not pet.surface.valid then return end
  local player = game.get_player(index)
  local bodies = player.physical_surface.find_entities_filtered{type = "character-corpse", position = player.physical_position, radius = 6}
  for _, corpse in pairs(bodies) do -- none if they had nothing with them, or if another mod takes it away
    if corpse.character_corpse_player_index == index and corpse.character_corpse_tick_of_death == event.tick then return wait_by(pet, corpse) end
  end
end

-- A place just before a machine near home: one at work that is warm, or one that is retired.
local function beside(pet, filter, working)
  local found = pet.surface.find_entities_filtered{type = filter.type, name = filter.name, position = {pet.home.x, pet.home.y}, radius = ROAM + 6, limit = 20}
  local machine = found[1] and found[random(#found)]
  if not machine or working and machine.status ~= defines.entity_status.working then return end
  local box = machine.bounding_box
  return {x = box.left_top.x + random() * (box.right_bottom.x - box.left_top.x), y = box.right_bottom.y + 0.5}
end

local function garden_spot(surface, at, reach)
  for _ = 1, 8 do
    local angle, far = random() * 2 * math.pi, math.sqrt(random()) * reach
    local x, y = at.x + math.cos(angle) * far, at.y + math.sin(angle) * far
    local tile = surface.get_tile(x, y)
    if tile.valid then
      for _, name in pairs(GARDEN) do
        if tile.name == name and not blocked(surface, x, y) and not busy(surface, x, y) then return {x = x, y = y} end
      end
    end
  end
end

-- What a pet without anyone to follow does next: a bench, a warm machine, a retired one, the garden, or a few steps and a look round.
local function wander(key, pet, tick)
  if pet.doing ~= "sit" and pet.doing ~= "nap" or tick < pet.till or pet.asked then return end
  pet.till = tick + random(240, 600) -- if nothing comes of it
  local home, here = pet.home, {x = foot(pet).x, y = foot(pet).y}
  local away = distance(home.x, home.y, here.x, here.y)
  if away > 120 then
    if not seen(pet.surface, here.x, here.y) and not seen(pet.surface, home.x, home.y) then
      local spot = pet.surface.find_non_colliding_position("character", home, 8, 0.5)
      if spot then
        appear(pet, pet.surface, spot)
        pet.left, pet.plan, pet.pace = 0, "nap", 0
      end
    end
    return
  elseif away > ROAM * 2 then
    return ask(key, pet, "stroll", here, {x = home.x, y = home.y}, 3, {plan = "sit", hurry = "trot"})
  end
  local pick = random()
  if pick < 0.3 then
    local benches = pet.surface.find_entities_filtered{name = bench_look.entities, position = {home.x, home.y}, radius = ROAM + 4, limit = 30}
    if benches[1] and not pet.seat and try_bench(key, pet, benches[random(#benches)]) then return end
  elseif pick < 0.6 then
    local spot
    if pick < 0.45 then spot = beside(pet, WARM, true) else spot = beside(pet, {name = RETIRED}) end
    if spot and not blocked(pet.surface, spot.x, spot.y) and not busy(pet.surface, spot.x, spot.y) then
      return ask(key, pet, "stroll", here, spot, 0.5, {plan = "nap"})
    end
  end
  local spot = garden_spot(pet.surface, home, ROAM)
  if not spot or pick > 0.85 then
    spot = {x = here.x + random(-6, 6), y = here.y + random(-5, 5)}
    if blocked(pet.surface, spot.x, spot.y) or busy(pet.surface, spot.x, spot.y) then return end
  end
  ask(key, pet, "stroll", here, spot, 0.5, {plan = random() < 0.45 and "nap" or "sit"})
end

-- A rest is over when its place is gone: something was built there, or the bench was taken.
local function mind_the_place(pet)
  if pet.seat then
    local bench = pet.bench
    if bench and bench.valid and bench.direction == pet.seat.direction and not is_taken(bench, pet.half) then return end
    local down = pet.seat.from
    if blocked(pet.surface, down.x, down.y) then down = pet.surface.find_non_colliding_position("character", down, 6, 0.5) or down end
    pet.seat.from = down
    return set_out(pet, {{x = down.x, y = down.y + 0.3}}, "sit", false)
  end
  local bad = blocked(pet.surface, pet.x, pet.y)
  if not bad and not (pet.doing == "sit" and busy(pet.surface, pet.x, pet.y)) then return end
  for try = 1, 12 do
    local angle, far = random() * 2 * math.pi, 0.8 + try * 0.25
    local x, y = pet.x + math.cos(angle) * far, pet.y + math.sin(angle) * far
    if not blocked(pet.surface, x, y) and not busy(pet.surface, x, y) and (bad or clear_line(pet.surface, pet.x, pet.y, x, y)) then
      return set_out(pet, {{x = x, y = y}}, "sit", bad)
    end
  end
end

-- A pet whose surface was deleted waits on the first one, far from everything, until its owner can be reached.
local function find_ground(pet)
  if pet.surface.valid then return end
  undraw(pet)
  leave_bench(pet)
  pet.surface = game.surfaces[1]
  pet.x, pet.y, pet.seat, pet.home = 1e5, 1e5, nil, {x = 0, y = 0}
  pet.ride, pet.hop = nil, nil
  begin(pet, "sit", game.tick)
end

function think(key, pet, tick)
  local round = (tick - turn_of(key)) / THINK_TICKS -- counts its turns
  if type(key) == "number" then
    local player = game.get_player(key)
    local absent = not (player.connected and is_on(player)) or nil
    if absent ~= pet.absent then
      pet.absent, pet.asleep = absent, absent
      redraw(pet)
    end
    if absent then return end
  end
  find_ground(pet)
  local waits = pet.vigil and keep_vigil(key, pet, tick)
  if (pet.ride or not waits) and think_of_riding(key, pet, tick) then return end
  local at, surface, rides, bench
  if not waits then at, surface, rides, bench = leader_of(key, pet) end
  if at and surface ~= pet.surface and not is_home_ground(surface) then at = nil end
  if at then
    pet.asleep = nil
    follow(key, pet, at, surface, bench, tick)
  else
    -- Nobody near to see it: it keeps still, and costs nothing.
    if round % 6 == 0 then
      pet.asleep = not pet.leader and not (waits and pet.route) and true or nil
      for _, player in pairs(game.connected_players) do
        local p = player.position
        if abs(p.x - pet.x) < NEAR and abs(p.y - pet.y) < NEAR and player.surface == pet.surface then pet.asleep = nil end
      end
      if storage.pet_watched then pet.asleep = nil end
    end
    if pet.asleep then return end
    pet.crumb, pet.trail = nil, nil
    if pet.doing == "go" and pet.plan == "heel" then pet.left = min(pet.left, STOP_AT + 1.5) end -- it gives up the chase
    if not pet.follows then wander(key, pet, tick) end
    if rides then pet.lost = pet.lost or tick end
  end
  if pet.doing == "sit" or pet.doing == "nap" then
    if round % 6 == 0 then mind_the_place(pet) end
    if pet.follows and not pet.asked then
      if pet.doing == "sit" and tick >= pet.till then lie_down(pet)
      elseif waits and pet.doing == "nap" and not pet.seat and tick >= pet.till then set_out(pet, {}, "sit") end -- it looks up at the body now and then
    end
  end
end

-- Strays -----------------------------------------------------------------------------------------

local function new_pet(animal, coat, surface, x, y)
  return {
    animal = animal, coat = coat, name = "", surface = surface, x = x, y = y, way = 5, home = {x = x, y = y}, travel = 0, pace = 0,
    doing = "sit", since = game.tick, till = game.tick + 600,
  }
end

-- Sends a stray to a garden round this spot.
local function send_stray(key, surface, at)
  local spot = garden_spot(surface, at, GARDEN_REACH * 0.6) or garden_spot(surface, at, GARDEN_REACH)
  if not spot then return end
  local from = wings(surface, at, random() * 2 * math.pi, 0)
  if not from then return end
  local pet = new_pet(looks.animals[random(#looks.animals)], looks.coats[random(#looks.coats)], surface, spot.x, spot.y)
  ask(key, pet, "visit", from, spot, 0.5, {pet = pet, surface = surface})
end

local function has_garden(surface, at)
  return surface.count_tiles_filtered{name = GARDEN, position = at, radius = GARDEN_REACH, limit = GARDEN_TILES} >= GARDEN_TILES
end

local function look_for_gardens(event)
  for _, player in pairs(game.connected_players) do
    local index = player.index
    if not pets()[index] and player.character and is_on(player) then
      local surface, at = player.physical_surface, player.physical_position
      if is_home_ground(surface) and has_garden(surface, at) then
        storage.pet_visits = storage.pet_visits or {}
        local due = storage.pet_visits[index]
        if not due then
          storage.pet_visits[index] = event.tick + random(1200, 3600)
        elseif event.tick >= due then
          send_stray(index, surface, at) -- tried again next time if there was no way in
        end
      end
    end
  end
end

-- Told once, when it has settled in the garden.
local function announce()
  for key, pet in pairs(storage.pets or {}) do
    if not pet.claimed and not pet.told and pet.doing == "nap" and not pet.leader then
      local player = type(key) == "number" and game.get_player(key)
      pet.told = true
      if player and player.connected and is_on(player) then player.print({"solarpunk.pet-stray-" .. pet.animal}, {sound = defines.print_sound.never}) end
    end
  end
end

-- For the window ---------------------------------------------------------------------------------

-- Always on a surface that exists, even before its next turn to think, or while pets are off and it has none.
function lib.get(index)
  local pet = storage.pets and storage.pets[index]
  if pet then find_ground(pet) end
  return pet
end
lib.speak = speak

function lib.claim(player, pet)
  if pet.claimed then return end
  pet.claimed, pet.told, pet.follows = true, true, true
  achievements.player("solarpunk-who-adopted-whom", player)
  player.set_shortcut_available(SHORTCUT, true)
end

function lib.set_looks(pet, animal, coat)
  if animal == pet.animal and coat == pet.coat then return end
  pet.animal, pet.coat = animal, coat
  local clip, frame = pet.clip, pet.frame
  undraw(pet)
  if clip then show(pet, clip, frame ~= -1 and frame or nil) end
end

function lib.set_follows(pet, follows)
  pet.follows = follows
  stop_waiting(pet)
  if not follows then
    local from = foot(pet)
    pet.home = {x = from.x, y = from.y}
  end
end

-- The pet under the cursor, or nil: the nearest of those this player sees.
function lib.at(player, position)
  local best, key_of, near = nil, nil, 1
  for key, pet in pairs(storage.pets or {}) do
    if pet.body and pet.body.valid and pet.surface == player.surface and not pet.ride then -- a click there is for the vehicle
      local dx, dy = abs(position.x - pet.x) / 0.75, abs(position.y - (pet.y + (pet.seat and pet.seat.dy or 0) - 0.3)) / 0.6
      local off = max(dx, dy)
      if off < near then best, key_of, near = pet, key, off end
    end
  end
  return best, key_of
end

local function remove(index)
  local pet = storage.pets and storage.pets[index]
  if pet then
    undraw(pet)
    leave_bench(pet)
    storage.pets[index] = nil
  end
  if storage.pet_visits then storage.pet_visits[index] = nil end
end

-- The shortcut waits for its owner to have a pet.
local function set_shortcut(player)
  local pet = storage.pets and storage.pets[player.index]
  player.set_shortcut_available(SHORTCUT, pet and pet.claimed or false)
end

lib.on_configuration_changed = function()
  for _, player in pairs(game.players) do set_shortcut(player) end
  storage.pet_asks = nil
  for _, pet in pairs(storage.pets or {}) do
    pet.asked = nil
    undraw(pet)
    if not looks.tints[pet.coat] then pet.coat = looks.coats[1] end
  end
  find_viewers()
end

lib.add_remote_interface = function()
  -- For tests, scenes and trailers. A pet goes by any name instead of a player's index.
  remote.add_interface("solarpunk-pets", {
    -- {animal, coat, surface, position, leader = a character to follow, home}
    add = function(name, options)
      remove(name)
      local pet = new_pet(options.animal, options.coat, game.get_surface(options.surface), options.position.x, options.position.y)
      pet.leader, pet.follows, pet.claimed, pet.way = options.leader, options.leader ~= nil, true, options.way or 5
      if storage.pet_viewers == false and #game.connected_players == 0 then storage.pet_viewers = nil end
      pets()[name] = pet
      sit(pet)
      storage.pet_watched = true
    end,
    remove = remove,
    get = function(name)
      local pet = storage.pets and storage.pets[name]
      return pet and {
        x = pet.x, y = pet.y, doing = pet.doing, way = pet.way, clip = pet.clip, pace = pet.pace, seat = pet.seat and pet.half,
        animal = pet.animal, coat = pet.coat, claimed = pet.claimed, follows = pet.follows, lost = pet.lost, surface = pet.surface.index,
        waits = pet.vigil and pet.vigil.corpse, asleep = pet.asleep,
        drawn = pet.body ~= nil and pet.body.valid, ride = pet.ride and pet.ride.car.valid and pet.ride.car.unit_number, on = pet.ride and pet.ride.seat,
      }
    end,
    set_follows = function(name, follows) lib.set_follows(pets()[name], follows) end,
    set_looks = function(name, animal, coat) lib.set_looks(pets()[name], animal, coat) end,
    rest = function(name, till) pets()[name].till = till end, -- when its rest ends
    -- As if its leader sat on this bench, or on none.
    set_leader_bench = function(name, bench) pets()[name].leader_bench = bench end,
    set_leader = function(name, leader) pets()[name].leader, pets()[name].follows = leader, leader ~= nil end,
    -- As if its leader had died there, this many ticks ago.
    wait_by = function(name, corpse, ago)
      local pet = pets()[name]
      wait_by(pet, corpse)
      if pet.vigil then pet.vigil.since = game.tick - (ago or 0) end
    end,
    use_bench = function(name, bench) return try_bench(name, pets()[name], bench) end,
    stray = function(name, surface, position) send_stray(name, game.get_surface(surface), position) end,
    has_garden = function(surface, position) return has_garden(game.get_surface(surface), position) end,
  })
end

lib.events =
{
  [defines.events.on_tick] = move_all,
  [defines.events.on_script_path_request_finished] = on_path,
  [defines.events.on_player_created] = function(event) set_shortcut(game.get_player(event.player_index)) end,
  [defines.events.on_player_joined_game] = find_viewers,
  [defines.events.on_player_left_game] = find_viewers,
  [defines.events.on_player_removed] = function(event) remove(event.player_index) end,
  [defines.events.on_player_died] = on_died,
  [defines.events.on_runtime_mod_setting_changed] = function(event)
    if event.setting == SETTING then find_viewers() end
  end,
}

lib.on_nth_tick =
{
  [VISIT_TICKS] = function(event)
    look_for_gardens(event)
    announce()
  end,
}

return lib
