-- Placing a culture tank: only on a patch of ore or right beside it, and one to a patch.
--
-- With one in the hand, every patch in sight that is still without a tank gets one highlight over all of its ground, and the tank must at least touch it. Pointing at a tank
-- shows its own patch. Only that player sees it. Patches are found by scripts/culture-tank.lua, and those that were only looked at are forgotten when the hand is empty again.
--
-- The game tells us right before it builds. Where a tank may not go, something invisible stands in its way for that tick, and the game refuses it itself: the tank
-- stays in the hand, the grass on the ground, and there is nothing to undo. A script never learns where the mouse is, so the tank in the hand can't turn red.
--
-- storage.culture_hands: by player, {surface, force, turn = the block that was looked at last, shown = {[patch's id] = its highlight}}. storage.culture_views: by player, the
-- highlight of the tank they point at. A highlight is {patch, marks}. storage.culture_blocks: what stands in the way.
local built = require("scripts.built")
local held = require("scripts.held")
local own_turn = require("scripts.own-turn")
local shape = require("prototypes.compat.culture-tank-shape")
local tanks = require("scripts.culture-tank")

local NAME, BLOCKER, CELL, BESIDE = shape.NAME, shape.BLOCK, tanks.CELL, shape.BESIDE
local BLOCK = 8 -- tiles along the blocks in which ore is looked for round a player
local WIDE, HIGH = 6, 4 -- blocks to each side of theirs: as much as a screen shows
local PART = 12 -- of them in a tick
local band, lshift = bit32.band, bit32.lshift

-- Those blocks, as steps from the player's own, the nearest first.
local BLOCKS = {}
for x = -WIDE, WIDE do for y = -HIGH, HIGH do BLOCKS[#BLOCKS + 1] = {x = x, y = y, order = (x * x + y * y) * 1000 + #BLOCKS} end end
table.sort(BLOCKS, function(a, b) return a.order < b.order end)

-- The highlight ----------------------------------------------------------------------------------

local FILL, CLEAR = string.char(18, 55, 15, 64), string.char(0, 0, 0, 0) -- premultiplied
local EDGE = {0.27, 0.86, 0.24, 0.8}

-- The ground of a patch, tile by tile: its ore and what counts as beside it, without holes. Returns its left and top tile, its size and [row][column] = true.
local function ground_of(patch)
  local box = patch.box
  local edge = BESIDE + 1
  local left, top = box[1] - edge, box[2] - edge
  local width, height = box[3] - left + 1 + edge, box[4] - top + 1 + edge
  local along, rows = {}, {}
  for y = -BESIDE, height - 1 + BESIDE do along[y] = {} end
  for key, mask in pairs(patch.cells) do
    local x0, y0 = tanks.corner(key)
    x0, y0 = x0 - left, y0 - top
    for i = 0, CELL * CELL - 1 do
      if band(mask, lshift(1, i)) ~= 0 then
        local row, x = along[y0 + math.floor(i / CELL)], x0 + i % CELL
        for near = x - BESIDE, x + BESIDE do row[near] = true end
      end
    end
  end
  for y = 0, height - 1 do
    local row = {}
    for near = y - BESIDE, y + BESIDE do for x in pairs(along[near]) do row[x] = true end end
    rows[y] = row
  end
  -- From the corner, which is never part of it, over all that is outside. What stays is a hole.
  local outside, open = {}, {0}
  outside[0] = true
  while open[1] do
    local at = table.remove(open)
    local x, y = at % width, math.floor(at / width)
    for step = 1, 4 do
      local nx, ny = x + (step == 1 and 1 or step == 2 and -1 or 0), y + (step == 3 and 1 or step == 4 and -1 or 0)
      local to = ny * width + nx
      if nx >= 0 and ny >= 0 and nx < width and ny < height and not outside[to] and not rows[ny][nx] then
        outside[to], open[#open + 1] = true, to
      end
    end
  end
  for y = 0, height - 1 do for x = 0, width - 1 do rows[y][x] = not outside[y * width + x] or nil end end
  return left, top, width, height, rows
end

local function wipe(mark)
  for _, part in ipairs(mark.marks) do part.destroy() end
  mark.marks = {}
end

local function draw(index, mark)
  wipe(mark)
  local patch, marks, players = mark.patch, mark.marks, {index}
  local left, top, width, height, rows = ground_of(patch)
  local pixels = {}
  for y = 0, height - 1 do for x = 0, width - 1 do pixels[#pixels + 1] = rows[y][x] and FILL or CLEAR end end
  marks[1] = rendering.draw_bitmap
  {
    surface = patch.surface, players = players, target = {left + width / 2, top + height / 2}, render_layer = "radius-visualization",
    pixels = table.concat(pixels), bitmap_format = "rgba8888", bitmap_width = width, bitmap_height = height, sprite_width = width, sprite_height = height,
  }
  local function edge(x1, y1, x2, y2)
    marks[#marks + 1] = rendering.draw_line{surface = patch.surface, players = players, draw_on_ground = true, color = EDGE, width = 3, from = {left + x1, top + y1}, to = {left + x2, top + y2}}
  end
  -- Its edge, in lines as long as it runs straight.
  for y = 1, height - 1 do
    local from
    for x = 0, width do
      local here = x < width and (rows[y][x] or false) ~= (rows[y - 1][x] or false)
      if here and not from then from = x elseif from and not here then edge(from, y, x, y) from = nil end
    end
  end
  for x = 1, width - 1 do
    local from
    for y = 0, height do
      local here = y < height and (rows[y][x] or false) ~= (rows[y][x - 1] or false)
      if here and not from then from = y elseif from and not here then edge(x, from, x, y) from = nil end
    end
  end
end

-- One in the hand --------------------------------------------------------------------------------

local function let_go(index)
  local hand = storage.culture_hands and storage.culture_hands[index]
  if not hand then return end
  for _, mark in pairs(hand.shown) do wipe(mark) end
  storage.culture_hands[index] = nil
  tanks.forget(index)
end

local function look_round(player, hand)
  local index, surface, force = player.index, hand.surface, hand.force
  for id, mark in pairs(hand.shown) do
    local patch = mark.patch
    if not tanks.known(patch) or patch.over or tanks.tended(patch) then
      wipe(mark)
      hand.shown[id] = nil
    end
  end
  local at = player.position
  local x, y = math.floor(at.x / BLOCK), math.floor(at.y / BLOCK)
  for _ = 1, PART do
    hand.turn = hand.turn % #BLOCKS + 1
    local block = BLOCKS[hand.turn]
    local left, top = (x + block.x) * BLOCK, (y + block.y) * BLOCK
    -- What the player's map doesn't show stays unknown.
    if player.force.is_chunk_charted(surface, {math.floor(left / 32), math.floor(top / 32)}) then
      local ore = surface.find_entities_filtered{area = {{left, top}, {left + BLOCK, top + BLOCK}}, name = tanks.ORES, limit = 1}[1]
      if ore then
        local key = tanks.key_of(ore.position.x, ore.position.y)
        local patch = tanks.patch_at(surface, force, key)
        if not patch then tanks.look_for(surface, force, key, index)
        elseif not hand.shown[patch.id] and not tanks.tended(patch) then
          local mark = {patch = patch, marks = {}}
          hand.shown[patch.id] = mark
          draw(index, mark)
        end
      end
    end
  end
end

-- After whatever may have changed what a player holds.
local function hold(player)
  local index, hand = player.index, storage.culture_hands and storage.culture_hands[player.index]
  local holds = held(player) == NAME
  if hand and holds and hand.surface.valid and hand.surface == player.surface and hand.force == player.force_index or not hand and not holds then return end
  let_go(index)
  if holds then
    storage.culture_hands = storage.culture_hands or {}
    storage.culture_hands[index] = {surface = player.surface, force = player.force_index, turn = 0, shown = {}}
  end
end

local function follow_all()
  if storage.culture_blocks then
    for _, block in pairs(storage.culture_blocks) do block.destroy() end
    storage.culture_blocks = nil
  end
  for index, hand in pairs(storage.culture_hands or {}) do
    local player = game.get_player(index)
    if not player or not player.connected then let_go(index)
    elseif held(player) ~= NAME or not hand.surface.valid or player.surface ~= hand.surface or player.force_index ~= hand.force then hold(player)
    else look_round(player, hand) end
  end
end

-- Pointing at one that stands --------------------------------------------------------------------

local function clear(index)
  local view = storage.culture_views and storage.culture_views[index]
  if not view then return end
  wipe(view)
  storage.culture_views[index] = nil
end

local function point(player)
  local index, entity = player.index, player.selected
  clear(index)
  if not (entity and entity.name == NAME and entity.force == player.force) or held(player) == NAME then return end
  local patch = tanks.patch_of(entity)
  if not patch or patch.over or not patch.surface.valid or patch.tank ~= entity.unit_number then return end
  local view = {patch = patch, marks = {}}
  storage.culture_views = storage.culture_views or {}
  storage.culture_views[index] = view
  draw(index, view)
end

-- Setting it down --------------------------------------------------------------------------------

-- Why a tank can't go there, or nil. The tank or ghost that already stands in that very place doesn't count: the new one replaces it.
local function wrong(surface, force, at)
  local here = {{at.x - 1, at.y - 1}, {at.x + 1, at.y + 1}}
  local old = surface.find_entities_filtered{area = here, name = NAME, limit = 1}[1]
  local unit = old and old.unit_number
  local key, patch = tanks.nearest_ore(surface, force, at, unit)
  if not key then return not old and {"solarpunk.culture-no-ore"} or nil end
  if not patch then return end -- nobody has looked at it yet. If a tank stands for it after all, this one will wait for it
  if tanks.tended(patch, unit) then return {"solarpunk.culture-other"} end
  local box = patch.box
  local area = {{box[1] - shape.REACH, box[2] - shape.REACH}, {box[3] + 1 + shape.REACH, box[4] + 1 + shape.REACH}}
  for _, ghost in pairs(surface.find_entities_filtered{area = area, ghost_name = NAME, force = force}) do
    local its = ghost.position
    if math.abs(its.x - at.x) > 1 or math.abs(its.y - at.y) > 1 then
      local _, other = tanks.nearest_ore(surface, force, its)
      if other == patch then return {"solarpunk.culture-other"} end
    end
  end
end

local function refuse(player, why, at)
  player.create_local_flying_text{text = why, position = at}
  player.play_sound{path = "utility/cannot_build"}
end

local function before_building(event)
  local player = game.get_player(event.player_index)
  if held(player) ~= NAME then return end
  local at, surface = event.position, player.surface
  local why = wrong(surface, player.force_index, at)
  if not why then return end
  storage.culture_blocks = storage.culture_blocks or {}
  table.insert(storage.culture_blocks, surface.create_entity{name = BLOCKER, position = at, force = "neutral"})
  if not event.created_by_moving then refuse(player, why, at) end -- only for the click, not all the way the mouse is dragged
end

-- Out of a blueprint, or by undoing. Robots may build whatever a ghost stood for, as its ore was there once.
local lib = built.events({}, function(entity, event)
  local player = event.player_index and game.get_player(event.player_index)
  if not player or entity.type ~= "entity-ghost" then return end
  local at = entity.position
  local why = wrong(entity.surface, entity.force_index, at)
  if not why then return end
  entity.destroy()
  refuse(player, why, at)
end, {NAME})

own_turn.add(1, 0, follow_all)

local function leave(event)
  let_go(event.player_index)
  clear(event.player_index)
end
local function again(event)
  local player = game.get_player(event.player_index)
  hold(player)
  point(player)
end
lib.events =
{
  [defines.events.on_pre_build] = before_building,
  [defines.events.on_selected_entity_changed] = function(event) point(game.get_player(event.player_index)) end,
  [defines.events.on_player_cursor_stack_changed] = again,
  [defines.events.on_player_changed_surface] = again,
  [defines.events.on_player_left_game] = leave,
  [defines.events.on_player_removed] = leave,
}
return lib
