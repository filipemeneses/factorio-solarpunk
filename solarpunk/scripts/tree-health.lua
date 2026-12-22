-- Trees thinned by pollution slowly get their leaves and colour back in clean air. Dead ones don't
-- (scripts/dead-trees.lua): they wait for a seed bomb or a restoration port.
--
-- Which trees: only those that have lost colour. In the game's own forests about one tree in eight is
-- thin by nature, and a fire takes leaves too, but both keep their full colour (measured in 2.1.28).
-- Only pollution turns trees grey. So wild forests stay as varied as they were, and a burnt tree
-- doesn't grow green leaves on black wood. The few trees that pollution thinned but never greyed look
-- like thin wild ones, and stay so. Healing gives the last colour back last, so no tree stops halfway.
--
-- How it stays cheap:
-- * There is a record only for a chunk with trees to heal, and it is dropped once they are well or the
--   air is dirty again. It holds a time, not a list of trees.
-- * Such chunks are found by looking at a quarter of a random chunk per update, and of one near a player,
--   so what is on screen starts within half a minute.
-- * An update reads the trees of one quarter chunk, or of a few with hardly any trees.
-- * Each visit heals by the time since the last one, so the pace is the same however many chunks there are.

local clean_air_limit = require("scripts.clean-air")
local dead_trees = require("scripts.dead-trees")
local polluted_surfaces = require("scripts.polluted-surfaces")
local queue = require("scripts.queue")

local SETTING = "solarpunk-trees-heal"
local UPDATE_TICKS = 13 -- not a multiple of what other features use, so the work rarely falls in the same tick
local STEP_TICKS = 12 * 60 * 60 -- for a step; the worst that isn't dead is 10 steps, so 2 hours, as for worn land
local REST_TICKS = 3 * 60 * 60 -- between two rounds of a chunk: a quarter of its trees change in each
local ENOUGH = 24 -- trees read, after which an update starts on no other quarter
local LOOKS = 4 -- resting chunks passed over per update, at most
local LIMIT_TICKS = 600 -- how long the clean air limit and the list of surfaces are kept: reading them is slow
local NEAR_X, NEAR_Y = 4, 3 -- chunks from a player that count as near: about a screen, zoomed out
local TYPES = {"tree", "plant"} -- Space Age's planted trees are plants

local floor, random = math.floor, math.random

-- storage.trees = {list, index, at} (scripts/queue.lua), limit, surfaces and until_tick as in
--   scripts/land-health.lua, turn: counts updates. A record is a chunk: {key, tick = when its last round
--   began; during a round also quarter = the next one, 0 to 3, steps = how many each tree heals, and
--   left = some will still need more}
local ROW, PLANE = 65536, 65536 * 65536
local function chunk_key(surface_index, x, y) return surface_index * PLANE + (x + 32768) * ROW + y + 32768 end
local function chunk_of(key)
  local place = key % PLANE
  return floor(key / PLANE), floor(place / ROW) - 32768, place % ROW - 32768
end

local function can_heal(tree) return tree.tree_gray_stage_index > 0 and not dead_trees.is_dead(tree) end

local function quarter_of(x, y, quarter)
  local left, top = x * 32 + quarter % 2 * 16, y * 32 + floor(quarter / 2) * 16
  return left, top, {{left, top}, {left + 16, top + 16}}
end

-- Gives a tree some steps back: leaves and colour in turn, the last colour last. Returns whether it needs more.
local function heal(tree, steps)
  local stage, gray = tree.tree_stage_index, tree.tree_gray_stage_index
  for _ = 1, steps do
    if stage > 1 and gray <= 2 * (stage - 1) then stage = stage - 1 else gray = gray - 1 end
    if gray == 0 then break end
  end
  tree.tree_stage_index, tree.tree_gray_stage_index = stage, gray
  return gray > 0
end

-- Heals the trees of the next quarter of a chunk, and returns how many trees it read.
local function work(record, surface, x, y)
  local left, top, area = quarter_of(x, y, record.quarter)
  local found = surface.find_entities_filtered{area = area, type = TYPES}
  local whole = floor(record.steps)
  local part = record.steps - whole
  for _, tree in pairs(found) do
    if tree.tree_gray_stage_index > 0 then
      local steps = random() < part and whole + 1 or whole
      -- Most trees stay as they are in a round. One of those is enough to know that there is more to do.
      if (steps > 0 or not record.left) and not dead_trees.is_dead(tree) then
        -- A tree on the edge is found from both sides.
        local p = tree.position
        if p.x >= left and p.x < left + 16 and p.y >= top and p.y < top + 16
          and (steps == 0 or heal(tree, steps)) then record.left = true end
      end
    end
  end
  record.quarter = record.quarter + 1
  return #found
end

-- One chunk's turn. Returns false to drop the chunk, and true as a second value if it did real work.
local function visit(record, limit, tick)
  if not record.quarter and tick - record.tick < REST_TICKS then return end
  local index, x, y = chunk_of(record.key)
  local surface = game.get_surface(index)
  if not surface or surface.get_pollution({x * 32, y * 32}) > limit then return false end
  if not record.quarter then
    record.quarter, record.steps, record.tick = 0, (tick - record.tick) / STEP_TICKS, tick
  end
  local read = 0
  repeat read = read + work(record, surface, x, y) until read >= ENOUGH or record.quarter == 4
  if record.quarter < 4 then return nil, true end
  local left = record.left
  record.quarter, record.steps, record.left = nil, nil, nil
  return left or false, true
end

-- Adds a chunk if a random quarter of it has a tree to heal in clean air.
local function look(trees, surface, x, y)
  local key = chunk_key(surface.index, x, y)
  if trees.index[key] or surface.get_pollution({x * 32, y * 32}) > trees.limit then return end
  local _, _, area = quarter_of(x, y, random(0, 3))
  for _, tree in pairs(surface.find_entities_filtered{area = area, type = TYPES}) do
    if can_heal(tree) then return queue.add(trees, key, {tick = game.tick}) end
  end
end

-- A chunk near a random player: works on it if it is known, and returns true if that did real work.
-- A chunk that is done is dropped when its own turn comes.
local function work_near_player(trees, tick)
  local players = game.connected_players
  if not players[1] then return end
  local player = players[random(#players)]
  local p, surface = player.position, player.surface
  local x, y = floor(p.x / 32) + random(-NEAR_X, NEAR_X), floor(p.y / 32) + random(-NEAR_Y, NEAR_Y)
  local at = trees.index[chunk_key(surface.index, x, y)]
  if at then
    local keep, busy = visit(trees.list[at], trees.limit, tick)
    return busy and keep ~= false
  end
  for _, index in pairs(trees.surfaces) do
    if index == surface.index then return look(trees, surface, x, y) end
  end
end

local function update()
  local trees, tick = storage.trees, game.tick
  if not settings.global[SETTING].value then storage.trees = nil; return end
  if not trees then trees = queue.new(); storage.trees = trees end
  if tick >= (trees.until_tick or 0) then
    trees.limit, trees.surfaces, trees.until_tick = clean_air_limit(), polluted_surfaces(), tick + LIMIT_TICKS
  end
  local turn = (trees.turn or 0) + 1
  trees.turn = turn
  if turn % 2 == 0 then
    if work_near_player(trees, tick) then return end
  else
    local surface = trees.surfaces[1] and game.get_surface(trees.surfaces[floor(turn / 2) % #trees.surfaces + 1])
    local chunk = surface and surface.get_random_chunk()
    if chunk then look(trees, surface, chunk.x, chunk.y) end
  end
  local worked
  local function step(record)
    local keep
    keep, worked = visit(record, trees.limit, tick)
    return keep
  end
  for _ = 1, math.min(LOOKS, #trees.list) do
    -- A chunk's quarters come one after another, so few records are halfway.
    local record = trees.list[trees.at]
    if record and record.quarter then trees.at = trees.at - 1 end
    queue.step(trees, 1, step)
    if worked or not trees.list[1] then return end
  end
end

return {
  -- For tests, which can't change our setting themselves.
  add_remote_interface = function()
    remote.add_interface("solarpunk-trees", {
      set_heals = function(on) settings.global[SETTING] = {value = on} end,
      -- Lets time pass for the trees alone.
      age = function(ticks) for _, record in pairs(storage.trees and storage.trees.list or {}) do record.tick = record.tick - ticks end end,
      hurry = function(updates) for _ = 1, updates do update() end end,
      chunks = function() return storage.trees and #storage.trees.list or 0 end,
    })
  end,
  on_nth_tick = {[UPDATE_TICKS] = update},
}
