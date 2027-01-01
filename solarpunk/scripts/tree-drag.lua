-- Trees light up while a player drags over them to copy, if they are going to come along (scripts/tree-blueprints.lua).
-- The game lights up what it takes by itself, and it never takes trees. So its copy tool and its blueprint tell us of every
-- step of a drag (send_pre_selection_events, prototypes/final/sapling.lua), and each tree gets the game's own green box,
-- which only this player sees.
--
-- Nothing tells when the button is let go over an area from which the game takes nothing. With the copy tool the hand is
-- reported again, still holding the tool: then the trees are copied alone. With a blueprint nothing at all happens, so there
-- trees only light up beside something else.
--
-- With each step the game makes lists of all that is selected, 90 ms long over 200 by 200 tiles full of belts and concrete.
-- It only does so for who listens. So we listen while a player has the switch on, and pause after a long list.
-- No other script of ours may listen to that event: it is set on and off here, past event_handler.
--
-- storage.trees_on = {[player index] = true}, nil if nobody has the switch on.
-- storage.tree_drags = {[player index] = {surface, area, boxes = {[place] = {area, box}}}}, areas as {left, top, right, bottom}.
-- storage.tree_pause = the tick until which nobody listens.
local own_turn = require("scripts.own-turn")

local COPY, BLUEPRINT = "copy-paste-tool", "blueprint"
local TYPES = {"tree", "plant"}
local LONG, PER_TICK, LONGEST = 2000, 400, 60 -- entries of a long list, entries for each tick of pause, and the longest pause
local STAY = 3600 -- ticks a box stays by itself: a save made during a drag would keep it for good

local tree_drag = {}

-- Whether a force can make saplings: until then no tree comes along.
function tree_drag.has_saplings(force)
  for _, name in pairs({"solarpunk-sapling", "solarpunk-sapling-from-wood"}) do -- the second only with Space Age; another mod may have removed either
    local recipe = force.recipes[name]
    if recipe and recipe.enabled then return true end
  end
  return false
end

local kinds
-- The picture a sapling needs to stand for this tree, if it can be taken along.
function tree_drag.variation(tree)
  kinds = kinds or prototypes.mod_data["solarpunk-sapling-variations"].data
  local variation = kinds[tree.name]
  return variation and not tree.to_be_deconstructed() and variation or nil
end

function tree_drag.trees(surface, area)
  return surface.find_entities_filtered{area = area, type = TYPES}
end

local function corners(box) return {box.left_top.x, box.left_top.y, box.right_bottom.x, box.right_bottom.y} end
local function touch(a, b) return a[1] <= b[3] and b[1] <= a[3] and a[2] <= b[4] and b[2] <= a[4] end

-- The parts of an area that lie outside the last one.
local function added(now, before)
  if not before or not touch(now, before) then return {now} end
  local parts = {}
  if now[1] < before[1] then parts[#parts + 1] = {now[1], now[2], before[1], now[4]} end
  if now[3] > before[3] then parts[#parts + 1] = {before[3], now[2], now[3], now[4]} end
  if now[2] < before[2] then parts[#parts + 1] = {now[1], now[2], now[3], before[2]} end
  if now[4] > before[4] then parts[#parts + 1] = {now[1], before[4], now[3], now[4]} end
  return parts
end

-- A box may be gone before its time: after a minute, or with its surface.
local function put_out(lit)
  if lit.box.valid then lit.box.destroy() end
end

-- Ends a player's drag. Gives its surface and area, if there was one.
function tree_drag.finish(index)
  local drag = storage.tree_drags and storage.tree_drags[index]
  if not drag then return end
  for _, lit in pairs(drag.boxes) do put_out(lit) end
  storage.tree_drags[index] = nil
  return drag.surface, {{drag.area[1], drag.area[2]}, {drag.area[3], drag.area[4]}}
end

local function light_up(index, surface, area)
  local drags = storage.tree_drags or {}
  storage.tree_drags = drags
  if drags[index] and drags[index].surface ~= surface then tree_drag.finish(index) end
  local drag = drags[index] or {surface = surface, boxes = {}}
  drags[index] = drag
  local boxes = drag.boxes
  for place, lit in pairs(boxes) do
    if not touch(lit.area, area) then
      put_out(lit)
      boxes[place] = nil
    end
  end
  for _, part in pairs(added(area, drag.area)) do
    for _, tree in pairs(tree_drag.trees(surface, {{part[1], part[2]}, {part[3], part[4]}})) do
      local position = tree.position
      local place = position.x .. " " .. position.y
      if not boxes[place] and tree_drag.variation(tree) then
        local box = surface.create_entity{name = "highlight-box", position = position, source = tree, box_type = "copy", render_player_index = index, time_to_live = STAY}
        boxes[place] = {area = corners(tree.bounding_box), box = box}
      end
    end
  end
  drag.area = area
end

local listen

local function on_change(event)
  local taken = #event.entities + #event.tiles
  if taken >= LONG then
    storage.tree_pause = event.tick + math.min(LONGEST, math.floor(taken / PER_TICK))
    listen()
  end
  local index, item = event.player_index, event.item
  if not (storage.trees_on and storage.trees_on[index]) then return end
  if (item == COPY or item == BLUEPRINT and taken > 0) and tree_drag.has_saplings(game.get_player(index).force) then
    light_up(index, event.surface, corners(event.area))
  else
    tree_drag.finish(index)
  end
end

function listen()
  script.on_event(defines.events.on_player_change_selected_area, storage.trees_on and not storage.tree_pause and on_change or nil)
end

-- Every change of a player's switch has to be told here.
function tree_drag.follow(index, on)
  local all = storage.trees_on or {}
  all[index] = on or nil
  storage.trees_on = next(all) and all or nil
  if not on then tree_drag.finish(index) end
  listen()
end

-- For the tests, which have no mouse.
tree_drag.change = on_change

local function finish(event) tree_drag.finish(event.player_index) end

tree_drag.library =
{
  on_load = listen,
  events =
  {
    [defines.events.on_player_start_selected_area] = finish, -- one whose end went unnoticed
    [defines.events.on_player_cancel_selected_area] = finish,
  },
  on_nth_tick = own_turn.add(5, 4, function(event)
    if storage.tree_pause and event.tick >= storage.tree_pause then
      storage.tree_pause = nil
      listen()
    end
  end),
}

return tree_drag
