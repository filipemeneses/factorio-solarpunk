-- Draws the daisugi grove's six trees and its harvester arm. The machine itself is the engine's: it drinks, waits and
-- gives wood.
--
-- One craft is one pole, and the poles are cut in turn, tree after tree. So the count of finished cuts and the progress
-- of the next one tell how tall every pole is, and nothing about the trees is saved: a grove that waits for water, power
-- or room for its wood simply stops growing. The poles take their small steps of growth one at a time, one pole at each
-- moment, so nobody sees the grove change. After a cut the arm turns to that pole, fetches it, turns back and strips it
-- into the shed. The engine plays each of these clips: the script only starts them, one after another.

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

-- What the arm does for each pole: clips of {animation, first picture, speed, ticks}, some with a sound.
-- Every clip ends on an update.
local work = {}
for i = 1, POLES do
  local tree = math.ceil(i / layout.on_tree)
  local heading, first = layout.turns[tree], (i - 1) % layout.on_tree * layout.reach
  local reach = NAME .. "-reach-" .. tree
  local ticks = math.ceil(heading / TURN_SPEED / UPDATE_TICKS) * UPDATE_TICKS
  work[i] =
  {
    {NAME .. "-turn", 0, heading / ticks, ticks, sound = NAME .. "-turn-" .. tree},
    {reach, first, SPEED, layout.sawn / SPEED, sound = NAME .. "-cut"}, -- it lasts until the arm is folded again
    {reach, first + layout.sawn, SPEED, (layout.reach - layout.sawn) / SPEED, sawn = true},
    {NAME .. "-back-" .. tree, 0, SPEED, layout.back / SPEED},
    {NAME .. "-turn-loaded", layout.turn - 1 - heading, heading / ticks, ticks, sound = NAME .. "-turn-" .. tree},
    {NAME .. "-strip", 0, SPEED, layout.strip / SPEED, sound = NAME .. "-strip"},
  }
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
  arm.animation = NAME .. "-turn"
  arm.animation_speed = 0
  arm.animation_offset = 0 -- last: the game shifts it when the speed changes
end

local function draw(grove)
  local machine = grove.machine
  erase(grove)
  grove.trunks, grove.poles = {}, {}
  local function piece(key, x, y, offset)
    return rendering.draw_animation
    {
      animation = NAME .. key, animation_speed = 0, animation_offset = offset, render_layer = "object",
      surface = machine.surface, target = {entity = machine, offset = {x, y}},
    }
  end
  local now = moment(machine)
  for i, at in pairs(layout.trees) do grove.trunks[i] = piece("-stool-" .. i, at[1], at[2] - layout.behind, 0) end
  for i, at in pairs(layout.poles) do grove.poles[i] = piece("-pole-" .. at[3], at[1], at[2], stage(i, now)) end
  grove.arm = rendering.draw_animation
  {
    animation = NAME .. "-turn", animation_speed = 0, animation_offset = 0, render_layer = "object",
    surface = machine.surface, target = {entity = machine, offset = {0, layout.front}},
  }
  rest(grove)
  grove.cuts, grove.now = machine.products_finished, now
end

local function play(grove, n, tick)
  local clip, arm = work[grove.pole][n], grove.arm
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

local function whole(grove)
  return grove.arm.valid and grove.poles[1].valid -- another mod or a command clears them all at once
end

local function visit(grove)
  local machine = grove.machine
  if not machine.valid then return false end
  if not whole(grove) then return draw(grove) end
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

lib.on_nth_tick =
{
  [UPDATE_TICKS] = function(event)
    if not storage.daisugi then return rebuild() end
    local tick = event.tick
    for unit, grove in pairs(storage.daisugi.working) do
      if not grove.machine.valid then storage.daisugi.working[unit] = nil
      elseif tick >= grove.until_tick then
        if not whole(grove) then draw(grove)
        elseif work[grove.pole][grove.clip + 1] then play(grove, grove.clip + 1, tick)
        else rest(grove) end
      end
    end
    local groves = storage.daisugi.groves
    queue.step(groves, queue.share(groves, ROUND), visit)
  end,
}

return lib
