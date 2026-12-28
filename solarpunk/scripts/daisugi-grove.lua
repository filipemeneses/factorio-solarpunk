-- Draws the daisugi grove's six trees and its harvester arm. The machine itself is the engine's: it drinks, waits and
-- gives wood.
--
-- One craft is one pole, and the poles are cut in turn, tree after tree. So the count of finished cuts and the progress
-- of the next one tell how tall every pole is, and nothing about the trees is saved: a grove that waits for water, power
-- or room for its wood simply stops growing. The poles take their small steps of growth one at a time, one pole at each
-- moment, so nobody sees the grove change. After a cut the arm turns to that pole, fetches it, turns back and strips it
-- into the shed. The engine plays each of these clips: the script only starts them, one after another.
--
-- A grove that is turned has its water come in from another side, where one of the trees stands. That tree then stands in
-- the south instead. Everything else keeps its place.

local built = require("scripts.built")
local queue = require("scripts.queue")
local layout = require("prototypes.base.daisugi-layout")

local NAME = "solarpunk-daisugi-grove"
local UPDATE_TICKS = 10
local ROUND = 6                       -- updates to look at every grove once, so once a second
local TURN_SPEED, SPEED = 0.6, 0.2    -- pictures a tick, of the turns and of the work
local POLES = #layout.poles
local MOMENTS = layout.stages         -- of a cut: about one a second. At each of them one pole takes a step of growth,
                                      -- and a pole's turn comes every POLES moments, so it is full grown after all its cuts
local ROUND_MOMENTS = POLES * MOMENTS

-- Which pole takes its step at a moment, and how far each pole's steps are ahead. Neighbours do not follow each other.
local ahead, turn_of = {}, {}
for i = 1, POLES do
  ahead[i] = i * 7 % POLES
  turn_of[ahead[i]] = i
end

-- What the arm does for each pole of the tree at a place: clips of {animation, first picture, speed, ticks}, some with a
-- sound. Every clip ends on an update.
local function work_at(place)
  local heading = layout.turns[place]
  local reach = NAME .. "-reach-" .. place
  local ticks = math.max(2, math.ceil(heading / TURN_SPEED / UPDATE_TICKS)) * UPDATE_TICKS -- in less, a turn is a twitch
  local work = {}
  for i = 1, layout.on_tree do
    local first = (i - 1) * layout.reach
    work[i] =
    {
      {NAME .. "-turn", 0, heading / ticks, ticks, sound = NAME .. "-turn-" .. place},
      {reach, first, SPEED, layout.sawn / SPEED, sound = NAME .. "-cut"}, -- it lasts until the arm is folded again
      {reach, first + layout.sawn, SPEED, (layout.reach - layout.sawn) / SPEED, sawn = true},
      {NAME .. "-back-" .. place, 0, SPEED, layout.back / SPEED},
      {NAME .. "-turn-loaded", layout.turn - 1 - heading, heading / ticks, ticks, sound = NAME .. "-turn-" .. place},
      {NAME .. "-strip", 0, SPEED, layout.strip / SPEED, sound = NAME .. "-strip"},
    }
  end
  return work
end

-- plans[where a grove faces]: what is drawn where, and the arm's work for each pole. Places 1 to 6 are a tree's own, the
-- last is the one in the south.
local SOUTH = #layout.trees + 1
local works, plans = {}, {}
for place = 1, SOUTH do works[place] = work_at(place) end
for way, direction in pairs({north = defines.direction.north, east = defines.direction.east,
  south = defines.direction.south, west = defines.direction.west}) do
  local plan = {trunks = {}, poles = {}, work = {}}
  for tree, at in ipairs(layout.trees) do
    local moved = tree == layout.moved.from[way]
    local place = moved and SOUTH or tree
    if moved then at = layout.moved.tree end
    plan.trunks[tree] = {animation = NAME .. "-stool-" .. place, offset = {at[1], at[2] - layout.behind}}
    for k = 1, layout.on_tree do
      local i = (tree - 1) * layout.on_tree + k
      local pole = moved and layout.moved.poles[k] or layout.poles[i]
      plan.poles[i] = {animation = NAME .. "-pole-" .. pole[3], offset = {pole[1], pole[2]}}
      plan.work[i] = works[place][k]
    end
  end
  plans[direction] = plan
end

local function moment(machine)
  return math.floor((machine.products_finished + math.min(machine.crafting_progress, 0.999)) * MOMENTS)
end

-- The picture of pole i: 0 when it has just been cut.
local function stage(i, now)
  return math.min(math.floor(((now - i * MOMENTS) % ROUND_MOMENTS + ahead[i]) / POLES), layout.stages)
end

local function grow(grove, now)
  local last = grove.now
  grove.now = now
  if now < last or now - last >= POLES then
    for i, pole in pairs(grove.poles) do
      if i ~= grove.standing then pole.animation_offset = stage(i, now) end
    end
    return
  end
  for at = last + 1, now do
    local i = turn_of[-at % POLES]
    if i ~= grove.standing then grove.poles[i].animation_offset = stage(i, at) end
  end
end

local function erase(grove)
  for _, trunk in pairs(grove.trunks or {}) do trunk.destroy() end
  for _, pole in pairs(grove.poles or {}) do pole.destroy() end
  if grove.arm then grove.arm.destroy() end
end

local function rest(grove)
  grove.clip, grove.pole, grove.standing, grove.until_tick = nil, nil, nil, nil
  storage.daisugi.working[grove.machine.unit_number] = nil
  local arm = grove.arm
  arm.animation = NAME .. "-rest"
  arm.animation_speed = 0
  arm.animation_offset = 0 -- last: the game shifts it when the speed changes
end

local function draw(grove)
  local machine = grove.machine
  erase(grove)
  grove.trunks, grove.poles = {}, {}
  local function piece(animation, at, offset)
    return rendering.draw_animation
    {
      animation = animation, animation_speed = 0, animation_offset = offset, render_layer = "object",
      surface = machine.surface, target = {entity = machine, offset = at},
    }
  end
  local now, plan = moment(machine), plans[machine.direction]
  for i, trunk in ipairs(plan.trunks) do grove.trunks[i] = piece(trunk.animation, trunk.offset, 0) end
  for i, pole in ipairs(plan.poles) do grove.poles[i] = piece(pole.animation, pole.offset, stage(i, now)) end
  grove.arm = piece(NAME .. "-rest", {0, layout.front}, 0)
  rest(grove)
  grove.facing = machine.direction
  grove.cuts, grove.now = machine.products_finished, now
end

local function play(grove, n, tick)
  local clip, arm = plans[grove.facing].work[grove.pole][n], grove.arm
  grove.clip, grove.until_tick = n, tick + clip[4]
  arm.animation = clip[1]
  arm.animation_speed = clip[3]
  arm.animation_offset = clip[2] - tick * clip[3]
  if clip.sound then grove.machine.surface.play_sound{path = clip.sound, position = grove.machine.position} end
  if clip.sawn then -- until then the pole still stands
    grove.standing = nil
    grove.poles[grove.pole].animation_offset = stage(grove.pole, grove.now)
  end
end

-- A grove was turned. Its trees keep their poles, each at the height it has. The arm goes on with its work if that tree
-- still stands where it stood. If not, it sets out anew for the pole, unless that is cut already.
local function turn(grove)
  local machine = grove.machine
  local was, plan = plans[grove.facing], plans[machine.direction]
  grove.facing = machine.direction
  for _, kind in ipairs({"trunks", "poles"}) do
    for i, new in ipairs(plan[kind]) do
      if new.animation ~= was[kind][i].animation or new.offset[2] ~= was[kind][i].offset[2] then
        local piece = grove[kind][i]
        piece.animation = new.animation
        piece.target = {entity = machine, offset = new.offset}
      end
    end
  end
  if grove.clip and plan.work[grove.pole] ~= was.work[grove.pole] then
    if grove.standing then play(grove, 1, game.tick) else rest(grove) end
  end
end

local function whole(grove)
  return grove.arm.valid and grove.poles[1].valid -- another mod or a command clears them all at once
end

local function visit(grove)
  local machine = grove.machine
  if not machine.valid then return false end
  if not whole(grove) then return draw(grove) end
  if machine.direction ~= grove.facing then turn(grove) end
  local cuts = machine.products_finished
  if not grove.clip and cuts ~= grove.cuts then
    grove.cuts, grove.pole = cuts, (cuts - 1) % POLES + 1
    grove.standing = grove.pole
    storage.daisugi.working[machine.unit_number] = grove
    play(grove, 1, game.tick)
  end
  grow(grove, moment(machine))
end

local function add(machine)
  local groves, unit = storage.daisugi.groves, machine.unit_number
  if groves.index[unit] then return end
  local grove = {machine = machine}
  draw(grove)
  queue.add(groves, unit, grove)
end

local function rebuild()
  for _, grove in pairs(storage.daisugi and storage.daisugi.groves.list or {}) do erase(grove) end
  storage.daisugi = {groves = queue.new(), working = {}}
  for _, surface in pairs(game.surfaces) do
    for _, machine in pairs(surface.find_entities_filtered{name = NAME}) do add(machine) end
  end
end

local lib = {}

lib.on_init = rebuild
lib.on_configuration_changed = rebuild

lib.events = built.events(NAME, function(entity)
  if entity.name ~= NAME then return end
  if storage.daisugi then add(entity) else rebuild() end
end)

-- Turned by a player. A grove that a script turns is noticed at its next visit, within a second.
local function turned(event)
  if event.entity.name ~= NAME or not storage.daisugi then return end
  local groves = storage.daisugi.groves
  local grove = groves.list[groves.index[event.entity.unit_number]]
  if grove then visit(grove) end
end
lib.events[defines.events.on_player_rotated_entity] = turned
lib.events[defines.events.on_player_flipped_entity] = turned

lib.on_nth_tick =
{
  [UPDATE_TICKS] = function(event)
    if not storage.daisugi then return rebuild() end
    local tick = event.tick
    for unit, grove in pairs(storage.daisugi.working) do
      if not grove.machine.valid then storage.daisugi.working[unit] = nil
      elseif tick >= grove.until_tick then
        if not whole(grove) then draw(grove)
        elseif plans[grove.facing].work[grove.pole][grove.clip + 1] then play(grove, grove.clip + 1, tick)
        else rest(grove) end
      end
    end
    local groves = storage.daisugi.groves
    queue.step(groves, queue.share(groves, ROUND), visit)
  end,
}

return lib
