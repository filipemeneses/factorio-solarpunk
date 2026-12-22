-- Draws the daisugi grove's six trees and its harvester arm. The machine itself is the engine's: it drinks, waits and
-- gives wood.
--
-- One craft is one pole, and the poles are cut in turn, tree after tree. So the count of finished cuts and the progress
-- of the next one tell how tall every pole is, and nothing about the trees is saved: a grove that waits for water, power
-- or room for its wood simply stops growing. After a cut the arm turns to that pole, fetches it, turns back and strips
-- it into the shed. The engine plays each of these four clips: the script only starts them, one after another.

local built = require("scripts.built")
local queue = require("scripts.queue")
local layout = require("prototypes.base.daisugi-layout")

local NAME = "solarpunk-daisugi-grove"
local UPDATE_TICKS = 10
local ROUND = 6                       -- updates to look at every grove once, so once a second
local TURN_SPEED, SPEED = 0.6, 0.2    -- pictures a tick, of the turns and of the work
local HEADINGS, POLES = layout.headings, #layout.turns
local PICTURES = layout.pictures
local STEP = PICTURES / POLES         -- pictures of a tree for each cut
local LATER = layout.poles * STEP     -- pictures that each tree is behind the one before it

-- What the arm does for each pole: clips of {animation, first picture, speed, ticks}. Every clip ends on an update.
local work = {}
for i, heading in pairs(layout.turns) do
  local ticks = math.ceil(heading / TURN_SPEED / UPDATE_TICKS) * UPDATE_TICKS
  work[i] =
  {
    {NAME .. "-turn", 0, heading / ticks, ticks},
    {NAME .. "-reach-" .. i, 0, SPEED, layout.sawn / SPEED},
    {NAME .. "-reach-" .. i, layout.sawn, SPEED, (layout.reach - layout.sawn) / SPEED, sawn = true},
    {NAME .. "-turn-loaded", HEADINGS - 1 - heading, heading / ticks, ticks},
    {NAME .. "-strip", 0, SPEED, layout.strip / SPEED},
  }
end

-- How far the whole grove has grown, in pictures. All its trees follow from this one number.
local function growth(cuts, progress)
  return math.floor((cuts + math.min(progress, 0.999)) * STEP) % PICTURES
end

local function show_trees(grove, now)
  if now == grove.growth then return end
  grove.growth = now
  for i, tree in pairs(grove.trees) do tree.animation_offset = (now - (i - 1) * LATER) % PICTURES end
end

local function erase(grove)
  for _, tree in pairs(grove.trees or {}) do tree.destroy() end
  if grove.arm then grove.arm.destroy() end
end

local function rest(grove)
  grove.clip, grove.pole, grove.until_tick = nil, nil, nil
  storage.daisugi.working[grove.machine.unit_number] = nil
  local arm = grove.arm
  arm.animation = NAME .. "-turn"
  arm.animation_speed = 0
  arm.animation_offset = 0 -- last: the game shifts it when the speed changes
end

local function draw(grove)
  local machine = grove.machine
  erase(grove)
  grove.trees, grove.growth = {}, nil
  for i, at in pairs(layout.trees) do
    grove.trees[i] = rendering.draw_animation
    {
      animation = NAME .. "-tree", animation_speed = 0, animation_offset = 0, render_layer = "object",
      surface = machine.surface, target = {entity = machine, offset = at},
    }
  end
  grove.arm = rendering.draw_animation
  {
    animation = NAME .. "-turn", animation_speed = 0, animation_offset = 0, render_layer = "object",
    surface = machine.surface, target = {entity = machine, offset = {0, layout.front}},
  }
  rest(grove)
  grove.cuts = machine.products_finished
  show_trees(grove, growth(grove.cuts, machine.crafting_progress))
end

local function play(grove, n, tick)
  local clip, arm = work[grove.pole][n], grove.arm
  grove.clip, grove.until_tick = n, tick + clip[4]
  arm.animation = clip[1]
  arm.animation_speed = clip[3]
  arm.animation_offset = clip[2] - tick * clip[3]
  if clip.sawn then -- until then the pole still stands
    grove.cuts = grove.machine.products_finished
    show_trees(grove, growth(grove.cuts, grove.machine.crafting_progress))
  end
end

local function whole(grove)
  return grove.arm.valid and grove.trees[1].valid -- another mod or a command clears them all at once
end

local function visit(grove)
  local machine = grove.machine
  if not machine.valid then return false end
  if not whole(grove) then return draw(grove) end
  if grove.clip then return end
  local cuts = machine.products_finished
  if cuts ~= grove.cuts then
    grove.pole = (cuts - 1) % POLES + 1
    storage.daisugi.working[machine.unit_number] = grove
    return play(grove, 1, game.tick)
  end
  show_trees(grove, growth(cuts, machine.crafting_progress))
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

lib.events = built.events(function(entity)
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
