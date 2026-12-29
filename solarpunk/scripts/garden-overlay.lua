-- Colours the ground in reach of a planter box or a beehive: of the one a player points at, for as long as they do, and with one
-- in the hand of the spot where they press Rotate, for PREVIEW_TICKS. Only that player sees it. The grid that moves with the hand is
-- a picture (radius_visualisation_specification), as the game only tells a script where the mouse is when a key is pressed.
local garden = require("prototypes.base.planter-garden")
local forage = require("prototypes.base.forage")
local planters = require("scripts.planter-box")
local hives = require("scripts.beehive")
local clean_limit = require("scripts.clean-air")
local own_turn = require("scripts.own-turn")

local BOX, HIVE, GRASS = "solarpunk-planter-box", "solarpunk-beehive", "solarpunk-garden-grass"
local PREVIEW_TICKS = 300
local flowers = {} -- the tiles with nectar
for name in pairs(forage.nectar) do flowers[#flowers + 1] = name end

-- Premultiplied, half transparent, with the same narrow gutters as the tower.
local GREEN, YELLOW, ORANGE = 1, 2, 3
local colors = {{0, 0.5, 0, 0.5}, {0.5, 0.5, 0, 0.5}, {0.5, 0.175, 0, 0.5}}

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

-- To count tiles costs the game next to nothing, to name them one by one a lot. So the grid is worked out again only when one of the
-- numbers is another than last time, and at every fourth look, as two changes can cancel each other out.
local function unchanged(v, numbers)
  local same = v.numbers == numbers and v.looks < 4
  v.numbers, v.looks = numbers, same and v.looks + 1 or 1
  return same
end

-- The states of a square of tiles, row by row, of which `green` and `yellow` are known to have that colour. Only the tiles of the two
-- rarer colours are asked for.
local function survey(v, area, width, green, yellow)
  local left, top, states, kind = area[1][1], area[1][2], {}, kinds_for(v.name)
  local function find(state, names, others)
    local tiles = v.surface.find_tiles_filtered{area = area, name = names, invert = others}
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

-- Planters grow one tile at a time. Hives group tiles into wider sectors.
-- Uniform sectors cost one drawing each. Mixed sectors keep exact tile colors
-- without extra gutters, so a single paved tile or flower stays visible: there, tiles of one
-- color side by side are one drawing.
local function paint(v, left, top, width, side, states)
  local pad = (math.ceil(width/side)*side - width)/2
  local gap, n = side/48, 0
  local new = {surface = v.surface, players = {v.index}, filled = true, draw_on_ground = true}
  local function rect(x, y, r, b, state)
    n = n+1
    local mark = v.marks[n]
    local a, z = {left+x, top+y}, {left+r, top+b}
    if mark and mark.valid then
      mark.set_corners(a, z)
      mark.color = colors[state]
    else
      new.left_top, new.right_bottom, new.color = a, z, colors[state]
      v.marks[n] = rendering.draw_rectangle(new)
    end
  end
  local changed = v.side ~= side
  for i = 1, width*width do
    if v.cells[i] ~= states[i] then changed = true break end
  end
  if not changed then return end
  v.cells, v.side = states, side
  for row = -pad, width-1, side do
    local t, b = math.max(row, 0), math.min(row+side, width)
    for col = -pad, width-1, side do
      local l, r = math.max(col, 0), math.min(col+side, width)
      local state, uniform = states[t*width+l+1], true
      for y = t, b-1 do for x = l, r-1 do
        if states[y*width+x+1] ~= state then uniform = false end
      end end
      if uniform then
        if state then rect(l+gap, t+gap, r-gap, b-gap, state) end
      else
        local runs, last = {}, {} -- last: the run that reached down to the row above, by where it begins
        for y = t, b-1 do
          local x, now = l, {}
          while x < r do
            local from, color = x, states[y*width+x+1]
            repeat x = x+1 until x == r or states[y*width+x+1] ~= color
            local run = last[from]
            if run and run.to == x and run.color == color then run.b = y+1
            else
              run = {from = from, to = x, t = y, b = y+1, color = color}
              runs[#runs+1] = run
            end
            now[from] = run
          end
          last = now
        end
        for _, run in ipairs(runs) do
          if run.color then
            rect(math.max(l+gap, run.from), math.max(t+gap, run.t), math.min(r-gap, run.to), math.min(b-gap, run.b), run.color)
          end
        end
      end
    end
  end
  for i = #v.marks, n+1, -1 do
    v.marks[i].destroy()
    v.marks[i] = nil
  end
end

-- Tooltip rows belong to the entity. The last viewer removes them. 4201 and
-- 4202 belong to the planter's permanent air-cleaning readout.
local COUNT, GOAL, AIR, WATER = 4203, 4204, 4205, 4206
local function field(v, id, name, value)
  if not v.entity or v.fields[id] == value then return end
  if value then
    v.entity.set_tooltip_field{id = id, order = id-4120, name = {name}, value = value}
  else
    v.entity.clear_tooltip_field(id)
  end
  v.fields[id] = value
end

local function view(index) return storage.garden_views and storage.garden_views[index] end

-- Takes the rows out of the tooltip, unless another player points at the same building.
local function clear_tooltip(index, v)
  -- A save from the original preview may still have a floating label.
  if v.label then v.label.destroy() end
  if not (v.entity and v.entity.valid) then return end
  for at, other in pairs(storage.garden_views) do if at ~= index and other.entity == v.entity then return end end
  for id = COUNT, WATER do v.entity.clear_tooltip_field(id) end
end

local function clear(index)
  local v = view(index)
  if not v then return end
  clear_tooltip(index, v)
  for _, mark in ipairs(v.marks) do mark.destroy() end
  storage.garden_views[index] = nil
end

local function planter(v, force)
  local s, width, kind = v.surface, garden.reach*2, kinds_for(BOX)
  local left, top = v.position.x-garden.reach, v.position.y-garden.reach
  local area = {{left, top}, {left+width, top+width}}
  local green = s.count_tiles_filtered{area = area, name = kind.green}
  local yellow = s.count_tiles_filtered{area = area, name = kind.yellow}
  local ore = s.count_entities_filtered{area = area, type = "resource"}
  if not unchanged(v, green .. " " .. yellow .. " " .. ore) then
    local square, round, open = survey(v, area, width, green, yellow), {}, 0
    for _, d in ipairs(planters.offsets) do
      local at = (d.y+garden.reach)*width+d.x+garden.reach+1
      local state = square[at]
      if state == YELLOW then
        if ore > 0 and planters.on_ore(s, v.position.x+d.x, v.position.y+d.y) then state = ORANGE else open = open+1 end
      end
      round[at] = state
    end
    paint(v, left, top, width, 1, round)
    field(v, COUNT, "solarpunk.garden-space", tostring(open))
  end
  if not v.entity then return end
  local tech = force.technologies["solarpunk-gardening"]
  local grown = storage.gardening and storage.gardening[force.index] or 0
  field(v, GOAL, "technology-name.solarpunk-gardening", tech and not tech.researched and (grown .. " / " .. garden.unlock_tiles) or nil)
  local icons = planters.sources(v.entity)
  for i, name in ipairs(icons) do icons[i] = "[img=item/" .. name .. "]" end
  field(v, WATER, "fluid-name.water", icons[1] and table.concat(icons, " "))
end

local function hive(v)
  local area, width, s = hives.area_round(v.position), forage.side*2, v.surface
  local total, green, numbers = 0, 0, ""
  for name, worth in pairs(forage.nectar) do
    local tiles = s.count_tiles_filtered{area = area, name = name}
    total, green, numbers = total + worth*tiles, green + tiles, numbers .. tiles .. " "
  end
  local yellow = s.count_tiles_filtered{area = area, name = GRASS}
  if not unchanged(v, numbers .. yellow) then
    paint(v, area[1][1], area[1][2], width, 4, survey(v, area, width, green, yellow))
  end
  if not v.entity then return end
  local slot = storage.beehives and storage.beehives.index[v.entity.unit_number]
  local settled = slot and storage.beehives.list[slot].settled
  field(v, COUNT, "solarpunk.garden-nectar", settled and tostring(total) or (total .. " / " .. forage.threshold))
  local paused = not settled and total < forage.threshold and settings.global["solarpunk-garden-growth-speed"].value == 0
  field(v, GOAL, "solarpunk.fertilizer-growth-off", paused and "[img=item/solarpunk-garden-grass]" or nil)
end

local function draw(v, force)
  if v.name == BOX then planter(v, force) else hive(v) end
  if not v.entity then return end
  local pollution, limit = v.surface.get_pollution(v.position), clean_limit()
  field(v, AIR, "virtual-signal-name.solarpunk-signal-pollution", pollution > limit and (math.ceil(pollution) .. " > " .. limit) or nil)
end

local function show(player, name, position, entity)
  local index, surface, marks = player.index, player.surface, {}
  local old = view(index)
  if old then
    clear_tooltip(index, old)
    -- To move the marks from one building to the next costs less than to make them anew.
    if old.surface.valid and old.surface == surface then marks = old.marks
    else for _, mark in ipairs(old.marks) do mark.destroy() end end
  end
  local v = {index = index, surface = surface, name = name, position = position, entity = entity, marks = marks, cells = {}, fields = {}}
  if not entity then v.until_tick = game.tick + PREVIEW_TICKS end
  storage.garden_views = storage.garden_views or {}
  storage.garden_views[index] = v
  draw(v, player.force)
end

local function held(player)
  local stack = player.cursor_stack
  if stack and stack.valid_for_read then return stack.name end
  local ghost = player.cursor_ghost
  local name = ghost and ghost.name
  return type(name) == "userdata" and name.name or name
end

local function selected(event)
  local index = event.player_index
  local player = game.get_player(index)
  local entity = player.selected
  if entity and (entity.name == BOX or entity.name == HIVE) and entity.force == player.force then
    return show(player, entity.name, entity.position, entity)
  end
  local v = view(index)
  -- A preview has its time, whatever the mouse passes over.
  if v and v.until_tick and v.until_tick > game.tick and held(player) == v.name then return end
  clear(index)
end

local function preview(event)
  if event.in_gui then return end
  local player = game.get_player(event.player_index)
  local name = held(player)
  if name ~= HIVE and name ~= BOX then return end
  local v = view(event.player_index)
  if v and v.entity and v.name == name then return end -- they point at one, and see its live view already
  local p = event.cursor_position
  local at = {x = math.floor(p.x+0.5), y = math.floor(p.y+0.5)}
  if not player.force.is_chunk_visible(player.surface, {math.floor(at.x/32), math.floor(at.y/32)}) then return end
  show(player, name, at)
end

local function leave(event) clear(event.player_index) end

local function refresh()
  if not storage.garden_views then return end
  for index, v in pairs(storage.garden_views) do
    local player = game.get_player(index)
    if not v.cells or not player or not player.connected or not v.surface.valid or player.surface ~= v.surface then clear(index)
    elseif v.until_tick then
      if v.until_tick <= game.tick or held(player) ~= v.name then selected{player_index = index} end
    elseif not v.entity.valid or player.selected ~= v.entity or v.entity.force ~= player.force then clear(index)
    else
      local pos = v.entity.position
      if pos.x ~= v.position.x or pos.y ~= v.position.y then selected{player_index = index}
      else draw(v, player.force) end
    end
  end
end

return {
  events = {
    [defines.events.on_selected_entity_changed] = selected,
    [defines.events.on_player_changed_surface] = leave,
    [defines.events.on_player_left_game] = leave,
    [defines.events.on_player_removed] = leave,
    [defines.events.on_player_cursor_stack_changed] = function(event)
      local v = view(event.player_index)
      if v and v.until_tick and held(game.get_player(event.player_index)) ~= v.name then selected(event) end -- one box less in the hand is no reason
    end,
    ["solarpunk-preview-garden"] = preview,
  },
  on_nth_tick = own_turn.add(30, 16, refresh),
}
