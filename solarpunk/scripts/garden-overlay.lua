-- Gleba-style sectors. The moving cursor grid is neutral: the game supplies a
-- synchronised mouse position on Rotate, and the selected entity on hover.
local garden = require("prototypes.base.planter-garden")
local forage = require("prototypes.base.forage")
local planters = require("scripts.planter-box")
local hives = require("scripts.beehive")
local clean_limit = require("scripts.clean-air")
local own_turn = require("scripts.own-turn")

local BOX, HIVE, GRASS = "solarpunk-planter-box", "solarpunk-beehive", "solarpunk-garden-grass"
local flowers = {GRASS}
for name in pairs(forage.nectar) do flowers[#flowers + 1] = name end

-- Premultiplied, half transparent, with the same narrow gutters as the tower.
local GREEN, YELLOW, ORANGE = 1, 2, 3
local colors = {{0, 0.5, 0, 0.5}, {0.5, 0.5, 0, 0.5}, {0.5, 0.175, 0, 0.5}}
-- Planters grow one tile at a time. Hives group tiles into wider sectors.
-- Uniform sectors cost one drawing each. Mixed sectors keep exact tile colors
-- without extra gutters, so a single paved tile or flower stays visible.
local function paint(v, left, top, width, side, states)
  local pad = (math.ceil(width/side)*side - width)/2
  local gap, n = side/48, 0
  local function rect(x, y, r, b, state)
    n = n+1
    local mark = v.marks[n]
    local a, z = {left+x, top+y}, {left+r, top+b}
    if mark and mark.valid then
      mark.left_top, mark.right_bottom, mark.color = a, z, colors[state]
    else
      v.marks[n] = rendering.draw_rectangle{
        surface = v.surface, players = {v.index}, color = colors[state], filled = true,
        draw_on_ground = true, left_top = a, right_bottom = z,
      }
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
        for y = t, b-1 do for x = l, r-1 do
          local color = states[y*width+x+1]
          if color then
            rect(math.max(l+gap,x), math.max(t+gap,y), math.min(r-gap,x+1), math.min(b-gap,y+1), color)
          end
        end end
      end
    end
  end
  for i = #v.marks, n+1, -1 do
    if v.marks[i].valid then v.marks[i].destroy() end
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

local function clear(index)
  local views = storage.garden_views
  local v = views and views[index]
  if not v then return end
  for _, mark in ipairs(v.marks) do if mark.valid then mark.destroy() end end
  -- A save from the original preview may still have a floating label.
  if v.label and v.label.valid then v.label.destroy() end
  views[index] = nil
  if not (v.entity and v.entity.valid) then return end
  for _, other in pairs(views) do if other.entity == v.entity then return end end
  for id = COUNT, WATER do v.entity.clear_tooltip_field(id) end
end

local function water(v)
  local p, s = v.position, v.surface
  local sources = {}
  for _, source in pairs(s.find_entities_filtered{name = {"solarpunk-garden-pond", "solarpunk-sprinkler"}, position = p, radius = garden.pond_reach}) do
    local x, y = source.position.x-p.x, source.position.y-p.y
    if source.name == "solarpunk-garden-pond" or x*x+y*y <= garden.rain^2 and source.status == defines.entity_status.working then
      sources[source.name] = true
    end
  end
  local tank = s.find_entity(BOX .. "-water", p)
  if tank then
    for _, source in pairs(tank.fluidbox_neighbours[1] or {}) do
      if source.name == "solarpunk-rainwater-collector" then sources[source.name] = true
      elseif source.name == BOX .. "-water" then sources[BOX] = true end
    end
  end
  local icons = {}
  for name in pairs(sources) do icons[#icons+1] = "[img=item/" .. name .. "]" end
  field(v, WATER, "fluid-name.water", icons[1] and table.concat(icons, " "))
end

local function planter(v, force)
  local p, s, count = v.position, v.surface, 0
  local width, states = garden.reach*2, {}
  for _, d in ipairs(planters.offsets) do
    local x, y = p.x+d.x, p.y+d.y
    local tile = s.get_tile(x, y)
    local state = ORANGE
    if tile.name == GRASS or forage.nectar[tile.name] then state = GREEN
    elseif planters.can_grow(s, tile, x, y) then
      count = count + 1
      state = YELLOW
    end
    states[(d.y+garden.reach)*width+d.x+garden.reach+1] = state
  end
  paint(v, p.x-garden.reach, p.y-garden.reach, width, 1, states)
  if not v.entity then return end
  field(v, COUNT, "solarpunk.garden-space", tostring(count))
  local tech = force.technologies["solarpunk-gardening"]
  local grown = storage.gardening and storage.gardening[force.index] or 0
  field(v, GOAL, "technology-name.solarpunk-gardening", tech and not tech.researched and (grown .. " / " .. garden.unlock_tiles) or nil)
  water(v)
end

local function hive(v)
  local area = hives.area_round(v.position)
  local left, top = area[1][1], area[1][2]
  local width = forage.side*2
  local total, states = 0, {}
  for _, tile in pairs(v.surface.find_tiles_filtered{area = area, name = flowers}) do
    local pos, value = tile.position, forage.nectar[tile.name]
    total = total + (value or 0)
    states[(pos.y-top)*width + pos.x-left + 1] = value and GREEN or YELLOW
  end
  for i = 1, width*width do states[i] = states[i] or ORANGE end
  paint(v, left, top, width, 4, states)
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
  local index = player.index
  clear(index)
  local v = {index = index, surface = player.surface, name = name, position = position, entity = entity, marks = {}, cells = {}, fields = {}}
  if not entity then v.until_tick = game.tick + 300 end
  storage.garden_views = storage.garden_views or {}
  storage.garden_views[index] = v
  draw(v, player.force)
end

local function selected(event)
  local player = game.get_player(event.player_index)
  local entity = player.selected
  if entity and (entity.name == BOX or entity.name == HIVE) and entity.force == player.force then
    return show(player, entity.name, entity.position, entity)
  end
  clear(event.player_index)
end

local function held(player)
  local stack = player.cursor_stack
  if stack and stack.valid_for_read then return stack.name end
  local ghost = player.cursor_ghost
  local name = ghost and ghost.name
  return type(name) == "userdata" and name.name or name
end

local function preview(event)
  if event.in_gui then return end
  local player = game.get_player(event.player_index)
  local name = held(player)
  if name ~= HIVE and name ~= BOX then return end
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
      local v = storage.garden_views and storage.garden_views[event.player_index]
      if v and v.until_tick then selected(event) end
    end,
    ["solarpunk-preview-garden"] = preview,
  },
  on_nth_tick = own_turn.add(30, 8, refresh),
}
