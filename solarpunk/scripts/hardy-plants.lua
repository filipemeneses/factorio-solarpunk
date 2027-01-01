-- Hardy plants: the trees that a team plants raise its level of a research without an end, and with it the dirt in which all that players
-- grow still grows at full speed (scripts/garden-air.lua). No lab can do it: prototypes/base/hardy-plants.lua.
--
-- A tree counts when it is planted: a sapling by hand or by a robot (scripts/sapling.lua), what a seed bomb brings up
-- (scripts/seed-bomb.lua), and Space Age's tree seeds by hand, as robots can't plant them. What works by itself doesn't count: agricultural
-- towers fell and plant the same trees for ever, and the restoration port is paid in water.
--
-- Only trees that still stand count, or planting and felling one tree would do. So the game is asked to tell of the end of each tree
-- counted, and it is taken off again. Once a level is reached its trees are forgotten and may be felled: a level is never lost.
--
-- Gardens belong to nobody, so the best level of all teams holds for everyone.
local built = require("scripts.built")
local clean_air_limit = require("scripts.clean-air")
local garden = require("prototypes.base.planter-garden")

local NAME, GARDENING = "solarpunk-hardy-plants-1", "solarpunk-gardening"
local TELL = 10 -- a player who plants one tree after another is told of the first and of every tenth

-- storage.hardy = {trees = {[registration number] = index of the force that planted it}, count = {[force's index] = its trees that count
-- now}, level = the best level that a force has reached, 0 for none}
local function measure()
  local all = storage.hardy or {trees = {}, count = {}}
  storage.hardy, all.level = all, 0
  for _, force in pairs(game.forces) do
    local technology = force.technologies[NAME]
    if technology then all.level = math.max(all.level, technology.level - 1) end -- the game counts the level that is worked on
  end
  return all
end

-- Fills the bar on the research screen.
local function show(force, technology)
  local count, need = storage.hardy.count[force.index] or 0, technology.research_unit_count
  technology.saved_progress = math.min(count / need, 0.999)
  return count, need
end

local function reach(force, technology)
  local all = storage.hardy
  for id, index in pairs(all.trees) do if index == force.index then all.trees[id] = nil end end
  all.count[force.index] = 0
  technology.saved_progress = 0
  local level = technology.level
  technology.level = level + 1 -- raises on_research_finished, below
  force.print({"solarpunk.hardy-plants-reached", tostring(level), string.format("%.0f", clean_air_limit() * (1 + garden.hardier * all.level))},
    {sound_path = "utility/research_completed"})
end

local lib = {}

-- A list of trees has been planted for a force, by a player if one is given, who is told how many there are now: always if `tell`.
function lib.planted(trees, force, player, tell)
  local technology = force and force.valid and force.technologies[NAME]
  if not (technology and technology.enabled and force.technologies[GARDENING].researched) then return end
  local all, index, reached, last = storage.hardy or measure(), force.index, false, nil
  for _, tree in ipairs(trees) do
    if tree.valid then
      local id = script.register_on_object_destroyed(tree)
      if not all.trees[id] then
        last = tree
        all.trees[id], all.count[index] = index, (all.count[index] or 0) + 1
        if all.count[index] >= technology.research_unit_count then
          reach(force, technology)
          reached = true
        end
      end
    end
  end
  if not last then return end
  local count, need = show(force, technology)
  if player and not reached and (tell or count == 1 or count % TELL == 0) then
    player.create_local_flying_text{text = {"solarpunk.hardy-plants-count", tostring(count), tostring(need)}, position = last.position, surface = last.surface}
  end
end

-- For a tree that is about to be replaced by its healthy twin: gives a function that hands its place in the count to the twin, if it has one.
function lib.stand_in(tree)
  local trees = storage.hardy and storage.hardy.trees or {}
  local id = next(trees) and script.register_on_object_destroyed(tree)
  local force = id and trees[id]
  return function(twin)
    if force then trees[id], trees[script.register_on_object_destroyed(twin)] = nil, force end
  end
end

-- Tree seeds. Saplings and seed bombs plant theirs by script, which raises other events.
lib.events = built.events("tree-plant", function(tree, event)
  if event.name ~= defines.events.on_built_entity then return end
  local player = game.get_player(event.player_index)
  lib.planted({tree}, player.force, player)
end)

local function changed(event)
  local technology = event.research
  if technology.name ~= NAME then return end
  measure()
  show(technology.force, technology)
end

local busy = false -- another mod may queue it again as soon as it is taken out

-- No lab can work on it, and in the queue it would hold up all that comes after it.
lib.events[defines.events.on_research_queued] = function(event)
  if busy or event.research.name ~= NAME then return end
  busy = true
  local force, queue = event.force, {}
  for _, technology in ipairs(force.research_queue) do
    if technology.name ~= NAME then queue[#queue + 1] = technology end
  end
  force.research_queue = queue
  busy = false
  local player = event.player_index and game.get_player(event.player_index)
  if player then
    player.create_local_flying_text{text = {"solarpunk.hardy-plants-by-planting"}, create_at_cursor = true}
    player.play_sound{path = "utility/cannot_build"}
  end
end

lib.events[defines.events.on_object_destroyed] = function(event)
  local all = storage.hardy
  local index = all and all.trees[event.registration_number]
  if not index then return end
  all.trees[event.registration_number] = nil
  all.count[index] = all.count[index] - 1
  local force = game.forces[index]
  local technology = force and force.technologies[NAME]
  if technology then show(force, technology) end
end

lib.events[defines.events.on_research_finished] = changed
lib.events[defines.events.on_research_reversed] = changed
lib.events[defines.events.on_forces_merged] = measure

lib.on_init = measure
lib.on_configuration_changed = measure

return lib
