-- Draws the daisugi grove's six trees and its crane. The machine itself is the engine's: it drinks, waits and gives wood.
--
-- One craft is one cut, and the trees are cut in turn. So the count of finished cuts and the progress of the next one
-- tell how tall every tree is, and nothing about the trees is saved: a grove that waits for water, power or room for
-- its wood simply stops growing. After a cut the crane swings over that tree and parks before the next. The engine
-- plays the swing: the script only starts it, shows the tree as cut when the saw is there, and stops it.

local built = require("scripts.built")
local queue = require("scripts.queue")
local layout = require("prototypes.base.daisugi-layout")

local NAME = "solarpunk-daisugi-grove"
local UPDATE_TICKS = 10
local ROUND = 6                       -- updates to look at every grove once, so once a second
local SWING = 240                     -- ticks, a multiple of UPDATE_TICKS
local TREES, TOP, HEADINGS = #layout.trees, layout.stages - 1, layout.headings

-- The crane's picture halfway between two trees, before the given one. Goes on rising after the first turn.
local park = {}
for i = 1, TREES do
  local before = i == 1 and layout.turns[TREES] - HEADINGS or layout.turns[i - 1]
  park[i] = (before + layout.turns[i]) / 2
end
park[TREES + 1] = park[1] + HEADINGS

-- How tall tree i (from 1) is after `cuts` cuts, in pictures. Tree 1 is the first to be cut.
local function stage(i, cuts, progress)
  return math.floor(((cuts - i) % TREES + progress) / TREES * TOP + 0.5)
end

local function show_trees(grove, cuts, progress)
  for i, tree in pairs(grove.trees) do
    local now = stage(i, cuts, progress)
    if now ~= grove.stages[i] then
      grove.stages[i] = now
      tree.animation_offset = now
    end
  end
end

local function next_tree(cuts) return cuts % TREES + 1 end

local function erase(grove)
  for _, tree in pairs(grove.trees or {}) do tree.destroy() end
  if grove.crane then grove.crane.destroy() end
end

local function draw(grove)
  local machine = grove.machine
  erase(grove)
  grove.trees, grove.stages, grove.swing = {}, {}, nil
  storage.daisugi.swinging[machine.unit_number] = nil
  for i, at in pairs(layout.trees) do
    grove.stages[i] = 0
    grove.trees[i] = rendering.draw_animation
    {
      animation = NAME .. "-tree", animation_speed = 0, animation_offset = 0, render_layer = "object",
      surface = machine.surface, target = {entity = machine, offset = at},
    }
  end
  grove.cuts = machine.products_finished
  grove.crane = rendering.draw_animation
  {
    animation = NAME .. "-crane", animation_speed = 0, animation_offset = park[next_tree(grove.cuts)] % HEADINGS, render_layer = "object",
    surface = machine.surface, target = {entity = machine, offset = {0, layout.front}},
  }
  show_trees(grove, grove.cuts, machine.crafting_progress)
end

local function start_swing(grove, cuts)
  local i, tick = next_tree(cuts - 1), game.tick
  local from, to = park[i], park[i + 1]
  local speed = (to - from) / SWING
  grove.swing = {cut = tick + (layout.turns[i] - from) / speed, stop = tick + SWING, rest = to % HEADINGS}
  grove.crane.animation_speed = speed
  grove.crane.animation_offset = (from - tick * speed) % HEADINGS
  storage.daisugi.swinging[grove.machine.unit_number] = grove
end

-- Until the saw is over the tree, it still stands at its full height.
local function swing_on(grove, tick)
  local swing = grove.swing
  if swing.cut and tick >= swing.cut then
    swing.cut = nil
    grove.cuts = grove.machine.products_finished
    show_trees(grove, grove.cuts, grove.machine.crafting_progress)
  end
  if tick < swing.stop then return end
  grove.crane.animation_speed = 0
  grove.crane.animation_offset = swing.rest
  grove.swing = nil
  storage.daisugi.swinging[grove.machine.unit_number] = nil
end

local function whole(grove)
  if not grove.crane.valid then return false end
  return grove.trees[1].valid -- another mod or a command clears them all at once
end

local function visit(grove)
  local machine = grove.machine
  if not machine.valid then return false end
  if not whole(grove) then return draw(grove) end
  if grove.swing then return end
  local cuts = machine.products_finished
  if cuts ~= grove.cuts then return start_swing(grove, cuts) end
  show_trees(grove, cuts, machine.crafting_progress)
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
  storage.daisugi = {groves = queue.new(), swinging = {}}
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
    for unit, grove in pairs(storage.daisugi.swinging) do
      if not grove.machine.valid then storage.daisugi.swinging[unit] = nil
      elseif not whole(grove) then draw(grove)
      else swing_on(grove, event.tick) end
    end
    local groves = storage.daisugi.groves
    queue.step(groves, queue.share(groves, ROUND), visit)
  end,
}

return lib
