-- Colours the ground round planter boxes and beehives, a square for each tile:
--   - with one in the hand, all the ground that one could reach from where the player stands;
--   - pointing at one that is built, the ground in its own reach, with rows in its tooltip.
-- Only that player sees it. The light grid under the mouse, which shows the tiles that the one in the hand would reach, is a picture
-- of the entity (radius_visualisation_specification, art/make_survey_grids.py), as a script never hears where the mouse is.
--
-- The colours are one picture with a pixel for each tile, which the game stretches over the ground without a blur. So all of it is there
-- at once, in the tick one takes the thing in the hand. The ground round a player goes by blocks of BLOCK tiles: the new ones as soon as
-- the player walks near them, and otherwise one a tick, to see whether it changed.
--
-- storage.garden_hands: by player, the ground coloured for what they hold. storage.garden_views: by player, the building they point at.
local garden = require("prototypes.base.planter-garden")
local forage = require("prototypes.base.forage")
local planters = require("scripts.planter-box")
local hives = require("scripts.beehive")
local clean_limit = require("scripts.clean-air")
local own_turn = require("scripts.own-turn")

local BOX, HIVE, GRASS = "solarpunk-planter-box", "solarpunk-beehive", "solarpunk-garden-grass"
local BLOCK = 8
local BUILD = 10 -- tiles from a player that they build at
local flowers = {} -- the tiles with nectar
for name in pairs(forage.nectar) do flowers[#flowers + 1] = name end

-- Premultiplied pixels. Fainter with one in the hand, as they cover most of the screen then.
local GREEN, YELLOW, ORANGE = 1, 2, 3
local CLEAR = string.char(0, 0, 0, 0)
local strong = {string.char(0, 128, 0, 128), string.char(128, 128, 0, 128), string.char(128, 45, 0, 128)}
local faint = {string.char(0, 64, 0, 64), string.char(64, 64, 0, 64), string.char(64, 22, 0, 64)}
local LINE, LINE_COLOR = 1 / 24, {0, 0, 0, 0.3} -- of a tile, between one and the next

-- Which tiles are green and which yellow, for a box and for a hive. All others are orange. `known` is both, to ask for the others.
local kinds = {}
local function kinds_for(name)
  if not kinds[name] then
    local green, yellow = flowers, {GRASS}
    if name == BOX then
      green, yellow = {GRASS}, planters.open_ground()
      for _, flower in ipairs(flowers) do green[#green + 1] = flower end
    end
    local known = {}
    for _, list in ipairs({green, yellow}) do for _, tile in ipairs(list) do known[#known + 1] = tile end end
    kinds[name] = {green = green, yellow = yellow, known = known}
  end
  return kinds[name]
end

-- The states of a square of tiles, row by row, of which `green` and `yellow` are known to have that colour. Only the tiles of the two
-- rarer colours are asked for, as to name tiles one by one costs the game a lot.
local function survey(surface, area, width, kind, green, yellow)
  local left, top, states = area[1][1], area[1][2], {}
  local function find(state, names, others)
    local tiles = surface.find_tiles_filtered{area = area, name = names, invert = others}
    for _, tile in ipairs(tiles) do
      local at = tile.position
      states[(at.y - top) * width + at.x - left + 1] = state
    end
    return #tiles
  end
  local orange, most = width * width - green - yellow, ORANGE
  if green > orange and green >= yellow then most = GREEN elseif yellow > orange then most = YELLOW end
  -- Land that isn't made yet has no tiles to find: it is orange too.
  if most ~= ORANGE and orange > 0 and find(ORANGE, kind.known, true) < orange then most = ORANGE end
  if most ~= GREEN and green > 0 then find(GREEN, kind.green) end
  if most ~= YELLOW and yellow > 0 then find(YELLOW, kind.yellow) end
  for i = 1, width * width do states[i] = states[i] or most end
  return states
end

local function wipe(v)
  for _, mark in ipairs(v.marks) do mark.destroy() end
  v.marks = {}
end

-- The pixels of a square of ground, a string for each row.
local function rows_of(states, width, colors)
  local rows, row = {}, {}
  for y = 0, width - 1 do
    for x = 1, width do row[x] = colors[states[y * width + x]] or CLEAR end
    rows[y + 1] = table.concat(row)
  end
  return rows
end

-- Half the length of each line between two rows of the tiles that a planter box reaches, from the top one to the bottom one.
local chords
local function chords_of_reach()
  if not chords then
    local reach, ends = garden.reach, {}
    for _, d in ipairs(planters.offsets) do ends[d.y] = math.max(ends[d.y] or 0, d.x + 1) end
    chords = {}
    for i = -reach, reach do chords[#chords + 1] = math.max(ends[i - 1] or 0, ends[i] or 0) end
  end
  return chords
end

-- Draws a square of ground anew: its `rows` of pixels, and lines between the tiles. `round`: only what a planter box in its middle reaches.
local function paint(v, surface, index, left, top, width, rows, round)
  wipe(v)
  local marks, players, x, y = v.marks, {index}, left + width / 2, top + width / 2
  marks[1] = rendering.draw_bitmap
  {
    surface = surface, players = players, target = {x, y}, render_layer = "ground-layer-5",
    pixels = table.concat(rows), bitmap_format = "rgba8888", bitmap_width = width, bitmap_height = width,
    sprite_width = width, sprite_height = width,
  }
  local new = {surface = surface, players = players, draw_on_ground = true, color = LINE_COLOR, width = 32 * LINE}
  local function draw(from, to)
    new.from, new.to = from, to
    marks[#marks + 1] = rendering.draw_line(new)
  end
  if round then
    for i, half in ipairs(chords_of_reach()) do
      draw({x - half, top + i - 1}, {x + half, top + i - 1})
      draw({left + i - 1, y - half}, {left + i - 1, y + half})
    end
  else
    -- A line as wide as the square, of which the dashes are all the lines one way.
    new.width, new.dash_length, new.gap_length = 32 * width, LINE, 1 - LINE
    draw({left - LINE / 2, y}, {left + width + LINE / 2, y})
    draw({x, top - LINE / 2}, {x, top + width + LINE / 2})
  end
end

-- Brings what is known of a square of ground up to date: patch = {left, top, width}, which gets `states`. Returns whether any tile has
-- another colour now. With `round` only the tiles that a planter box in its middle reaches, and patch.open tells how many are yellow.
--
-- To count tiles costs the game next to nothing. So the grid is worked out again only when one of the numbers is another than last
-- time, and at every fourth look, as two changes can cancel each other out.
local function look(patch, name, surface, round)
  local width, kind = patch.width, kinds_for(name)
  local area = {{patch.left, patch.top}, {patch.left + width, patch.top + width}}
  local green = surface.count_tiles_filtered{area = area, name = kind.green}
  local yellow = surface.count_tiles_filtered{area = area, name = kind.yellow}
  local ore = name == BOX and surface.count_entities_filtered{area = area, type = "resource"} or 0
  local numbers = green .. " " .. yellow .. " " .. ore
  if patch.numbers == numbers and patch.looks < 4 then
    patch.looks = patch.looks + 1
    return false
  end
  patch.numbers, patch.looks = numbers, 1

  local states = survey(surface, area, width, kind, green, yellow)
  if ore > 0 then
    for i = 1, width * width do
      if states[i] == YELLOW and planters.on_ore(surface, patch.left + (i - 1) % width, patch.top + math.floor((i - 1) / width)) then
        states[i] = ORANGE
      end
    end
  end
  if round then
    local all = states
    states, patch.open = {}, 0
    for _, d in ipairs(planters.offsets) do
      local i = (d.y + garden.reach) * width + d.x + garden.reach + 1
      states[i] = all[i]
      if all[i] == YELLOW then patch.open = patch.open + 1 end
    end
  end
  local old = patch.states
  patch.states = states
  if not old then return true end
  for i = 1, width * width do if old[i] ~= states[i] then return true end end
  return false
end

-- Pointing at a building ---------------------------------------------------------------------------

-- Tooltip rows belong to the entity. The last viewer removes them. 4201 and
-- 4202 belong to the planter's permanent air-cleaning readout.
local COUNT, GOAL, AIR, WATER = 4203, 4204, 4205, 4206
local function field(v, id, name, value)
  if v.fields[id] == value then return end
  if value then
    v.entity.set_tooltip_field{id = id, order = id-4120, name = {name}, value = value}
  else
    v.entity.clear_tooltip_field(id)
  end
  v.fields[id] = value
end

local function view(index) return storage.garden_views and storage.garden_views[index] end
local function hand_of(index) return storage.garden_hands and storage.garden_hands[index] end

-- Takes the rows out of the tooltip, unless another player points at the same building.
local function clear_tooltip(index, v)
  if not (v.entity and v.entity.valid) then return end
  for at, other in pairs(storage.garden_views) do if at ~= index and other.entity == v.entity then return end end
  for id = COUNT, WATER do v.entity.clear_tooltip_field(id) end
end

local function clear(index)
  local v = view(index)
  if not v then return end
  clear_tooltip(index, v)
  wipe(v)
  storage.garden_views[index] = nil
end

local function tell_planter(v, force)
  field(v, COUNT, "solarpunk.garden-space", tostring(v.open))
  local tech = force.technologies["solarpunk-gardening"]
  local grown = storage.gardening and storage.gardening[force.index] or 0
  field(v, GOAL, "technology-name.solarpunk-gardening", tech and not tech.researched and (grown .. " / " .. garden.unlock_tiles) or nil)
  local icons = planters.sources(v.entity)
  for i, name in ipairs(icons) do icons[i] = "[img=item/" .. name .. "]" end
  field(v, WATER, "fluid-name.water", icons[1] and table.concat(icons, " "))
end

local function tell_hive(v)
  local total, area = 0, hives.area_round(v.position)
  for name, worth in pairs(forage.nectar) do total = total + worth * v.surface.count_tiles_filtered{area = area, name = name} end
  local slot = storage.beehives and storage.beehives.index[v.entity.unit_number]
  local settled = slot and storage.beehives.list[slot].settled
  field(v, COUNT, "solarpunk.garden-nectar", settled and tostring(total) or (total .. " / " .. forage.threshold))
  local paused = not settled and total < forage.threshold and settings.global["solarpunk-garden-growth-speed"].value == 0
  field(v, GOAL, "solarpunk.fertilizer-growth-off", paused and "[img=item/solarpunk-garden-grass]" or nil)
end

local function draw(v, force)
  local round = v.name == BOX
  -- With one in the hand the ground has its colours already.
  if look(v, v.name, v.surface, round) and not hand_of(v.index) then
    paint(v, v.surface, v.index, v.left, v.top, v.width, rows_of(v.states, v.width, strong), round)
  end
  if round then tell_planter(v, force) else tell_hive(v) end
  local pollution, limit = v.surface.get_pollution(v.position), clean_limit()
  field(v, AIR, "virtual-signal-name.solarpunk-signal-pollution", pollution > limit and (math.ceil(pollution) .. " > " .. limit) or nil)
end

local function show(player, entity)
  local index = player.index
  clear(index)
  local position, reach = entity.position, entity.name == BOX and garden.reach or forage.side
  local v =
  {
    index = index, surface = player.surface, name = entity.name, position = position, entity = entity, fields = {},
    left = position.x - reach, top = position.y - reach, width = 2 * reach, marks = {},
  }
  storage.garden_views = storage.garden_views or {}
  storage.garden_views[index] = v
  draw(v, player.force)
end

local function point(player)
  local entity = player.selected
  if entity and (entity.name == BOX or entity.name == HIVE) and entity.force == player.force and entity.surface == player.surface then
    show(player, entity)
  else
    clear(player.index)
  end
end

local function refresh()
  if not storage.garden_views then return end
  for index, v in pairs(storage.garden_views) do
    local player = game.get_player(index)
    if not player or not player.connected or not v.surface.valid or player.surface ~= v.surface or not v.entity.valid
      or player.selected ~= v.entity or v.entity.force ~= player.force then clear(index)
    else
      local pos = v.entity.position
      if pos.x ~= v.position.x or pos.y ~= v.position.y then show(player, v.entity) else draw(v, player.force) end
    end
  end
end

-- One in the hand ----------------------------------------------------------------------------------

local function held(player)
  local stack = player.cursor_stack
  if stack and stack.valid_for_read then return stack.name end
  local ghost = player.cursor_ghost
  local name = ghost and ghost.name
  return type(name) == "userdata" and name.name or name
end

local function let_go(index)
  local hand = hand_of(index)
  if not hand then return end
  wipe(hand)
  storage.garden_hands[index] = nil
end

local function look_at(hand, block, force)
  -- What the player's map doesn't show stays unknown.
  if not force.is_chunk_visible(hand.surface, {math.floor(block.left / 32), math.floor(block.top / 32)}) then return false end
  if not look(block, hand.name, hand.surface) then return false end
  block.rows = rows_of(block.states, BLOCK, faint)
  return true
end

local unknown = CLEAR:rep(BLOCK)
local function paint_hand(index, hand, side)
  local parts, blocks = {}, hand.blocks
  for row = 0, side - 1 do
    for y = 1, BLOCK do
      for column = 1, side do
        local rows = blocks[row * side + column].rows
        parts[#parts + 1] = rows and rows[y] or unknown
      end
    end
  end
  paint(hand, hand.surface, index, blocks[1].left, blocks[1].top, side * BLOCK, parts)
end

-- The blocks round the one that the player stands in, by rows, as many to each side as cover all that a building set down within
-- BUILD tiles of any place in it reaches.
local function follow(player, hand)
  local at, force = player.position, player.force
  local x, y = math.floor(at.x / BLOCK), math.floor(at.y / BLOCK)
  local far = math.ceil((BUILD + (hand.name == BOX and garden.reach or forage.side)) / BLOCK)
  local side, changed = 2 * far + 1, false
  if hand.x ~= x or hand.y ~= y then
    local old, blocks = hand.blocks, {}
    local right, down = hand.x and x - hand.x or side, hand.y and y - hand.y or side
    for row = 0, side - 1 do
      for column = 1, side do
        local was_row, was_column = row + down, column + right
        local block = was_row >= 0 and was_row < side and was_column >= 1 and was_column <= side and old[was_row * side + was_column]
        if not block then
          block = {left = (x - far + column - 1) * BLOCK, top = (y - far + row) * BLOCK, width = BLOCK}
          look_at(hand, block, force)
        end
        blocks[#blocks + 1] = block
      end
    end
    hand.x, hand.y, hand.blocks, changed = x, y, blocks, true
  else
    hand.turn = hand.turn % #hand.blocks + 1
    changed = look_at(hand, hand.blocks[hand.turn], force)
  end
  if changed then paint_hand(player.index, hand, side) end
end

-- After whatever may have changed what a player holds.
local function hold(player)
  local index, name = player.index, held(player)
  if name ~= BOX and name ~= HIVE then name = nil end
  local hand = hand_of(index)
  if hand and hand.name == name and hand.surface == player.surface or not hand and not name then return end
  let_go(index)
  if name then
    hand = {name = name, surface = player.surface, blocks = {}, marks = {}, turn = 0}
    storage.garden_hands = storage.garden_hands or {}
    storage.garden_hands[index] = hand
    follow(player, hand)
  end
  point(player) -- a building pointed at leaves the ground to the hand, or gets it back
end

local function follow_all()
  local hands = storage.garden_hands
  if not hands then return end
  for index, hand in pairs(hands) do
    local player = game.get_player(index)
    if not player or not player.connected then let_go(index)
    elseif held(player) ~= hand.name or player.surface ~= hand.surface then hold(player)
    else follow(player, hand) end
  end
end

local function leave(event)
  let_go(event.player_index)
  clear(event.player_index)
end

own_turn.add(1, 0, follow_all)
return {
  events = {
    [defines.events.on_selected_entity_changed] = function(event) point(game.get_player(event.player_index)) end,
    [defines.events.on_player_cursor_stack_changed] = function(event) hold(game.get_player(event.player_index)) end,
    [defines.events.on_player_changed_surface] = function(event)
      local player = game.get_player(event.player_index)
      hold(player)
      point(player)
    end,
    [defines.events.on_player_left_game] = leave,
    [defines.events.on_player_removed] = leave,
  },
  on_nth_tick = own_turn.add(30, 16, refresh),
}
