-- The timber signpost: puts the boards of a post in their places, turns them by an eighth, and gives them the shape and paint
-- picked in their window. Every change swaps a board for another prototype (prototypes/base/timber-signpost.lua says why there are so many).
--
-- A post fills from the middle: one board at "b", then "c" and "d" above it, and the fourth at "a" below. When one goes, the
-- rest close up. Nothing here runs unless a board is built, changed or removed, or has its window open.
--
-- A board aims one of eight ways, 0 to 7 clockwise from up: its direction, plus an eighth for the "x" prototypes.
--
-- The game draws an icon without a shadow, so a black copy of it lies under each: a drawing tied to the board, which goes with it.

local built = require("scripts.built")

local NAME = "solarpunk-timber-signpost"
local WINDOW = "solarpunk-signpost-shape"
local SHAPES, PAINTS = {"pointed", "square"}, {"white", "old"}
local LEVELS = {"a", "b", "c", "d"} -- from the ground up
local MOST = #LEVELS

local BOARDS, names = {}, {NAME}
for _, shape in pairs(SHAPES) do
  for _, paint in pairs(PAINTS) do
    for level, place in ipairs(LEVELS) do
      for _, here in pairs(place == "b" and {"b", "over"} or {place}) do
        for aim = 0, shape == "square" and 6 or 7, shape == "square" and 2 or 1 do
          local name = NAME .. "-" .. shape .. "-" .. paint .. "-" .. here .. "-" .. (aim % 2 == 1 and "x" or "") .. math.floor(aim / 2)
          BOARDS[name] = {shape = shape, paint = paint, level = level, eighth = aim % 2}
          names[#names + 1] = name
        end
      end
    end
  end
end

local function aim_of(board)
  return math.floor(board.direction / 4) * 2 + BOARDS[board.name].eighth
end

-- The icon's shadow: its own picture in black, a little larger and lower.
local HEIGHT = {0.46, 0.92, 1.38, 1.84} -- of a board's middle at each level, as in the prototypes
local SHADOW = {{0.60, 0, 0.02, 0.75}, {0.56, 0.05, 0.07, 0.6}} -- scale against the icon's 0.5, right, down, darkness
local FOLDER = {["virtual"] = "virtual-signal"}

local function icon_of(board)
  local icon = board.display_panel_icon
  if not (icon and icon.name) then return end
  local kind = icon.type or "item"
  local sprite = (FOLDER[kind] or kind) .. "/" .. icon.name
  return helpers.is_valid_sprite_path(sprite) and sprite or nil
end

local function shade(board)
  storage.signpost_shadows = storage.signpost_shadows or {}
  local shadows = storage.signpost_shadows
  local id, sprite = board.unit_number, icon_of(board)
  local old = shadows[id]
  if old and old.sprite == sprite then return end
  for _, drawing in pairs(old and old.drawings or {}) do drawing.destroy() end
  shadows[id] = nil
  if not sprite then return end
  local drawings = {}
  for i, layer in ipairs(SHADOW) do
    drawings[i] = rendering.draw_sprite
    {
      sprite = sprite,
      surface = board.surface,
      target = {entity = board, offset = {layer[2], 0.1 - HEIGHT[BOARDS[board.name].level] + layer[3]}},
      x_scale = layer[1],
      y_scale = layer[1],
      tint = {0, 0, 0, layer[4]},
      render_layer = "wires-above", -- right under the icons
    }
  end
  shadows[id] = {sprite = sprite, drawings = drawings}
  script.register_on_object_destroyed(board)
end

-- Swaps a board for the prototype with this look, place and aim, unless it is that already. `low`: there is one at "a" below.
local function become(board, shape, paint, level, low, aim)
  if shape == "square" then aim = aim - aim % 2 end
  local place = level == 2 and low and "over" or LEVELS[level]
  local quarter = math.floor(aim / 2)
  local name = NAME .. "-" .. shape .. "-" .. paint .. "-" .. place .. "-" .. (aim % 2 == 1 and "x" or "") .. quarter
  local direction = quarter * 4
  if board.name == name and board.direction == direction then
    shade(board)
    return board
  end
  local new = board.surface.create_entity
  {
    name = name,
    position = board.position,
    direction = direction,
    force = board.force,
    quality = board.quality,
    create_build_effect_smoke = false,
  }
  if not new then return board end
  new.copy_settings(board)
  new.health = board.health
  if board.last_user then new.last_user = board.last_user end
  if board.to_be_deconstructed() then new.order_deconstruction(new.force) end
  local watching = {}
  for _, player in pairs(game.connected_players) do
    if player.opened == board then watching[#watching + 1] = player end
  end
  board.destroy()
  shade(new)
  for _, player in pairs(watching) do player.opened = new end
  return new
end

local function on_post(surface, position, force, leaving)
  local boards, ghosts, marked = {}, {}, false
  for _, board in pairs(surface.find_entities_filtered{name = names, position = position, force = force}) do
    if board ~= leaving and BOARDS[board.name] then
      boards[#boards + 1] = board
      marked = marked or board.to_be_deconstructed()
    end
  end
  for _, ghost in pairs(surface.find_entities_filtered{ghost_name = names, position = position, force = force}) do
    if ghost ~= leaving then ghosts[#ghosts + 1] = ghost end
  end
  return boards, ghosts, marked
end

-- Puts every board where it belongs. Boards still to be built or taken away keep the others where they are, so that a post
-- robots are working on keeps its order. Returns the boards from the ground up.
local function arrange(surface, position, force, leaving)
  local boards, ghosts, marked = on_post(surface, position, force, leaving)
  local levels, low = {}, false
  if #ghosts == 0 and not marked then
    table.sort(boards, function(one, other)
      local a, b = BOARDS[one.name].level, BOARDS[other.name].level
      if a ~= b then return a < b end
      return one.unit_number < other.unit_number
    end)
    local first = #boards >= MOST and 0 or 1
    for i in ipairs(boards) do levels[i] = math.min(first + i, MOST) end
  else
    for i, board in ipairs(boards) do levels[i] = BOARDS[board.name].level end
    for _, ghost in pairs(ghosts) do
      local kind = BOARDS[ghost.ghost_name]
      low = low or kind ~= nil and kind.level == 1
    end
  end
  for _, level in pairs(levels) do low = low or level == 1 end
  for i, board in ipairs(boards) do
    local kind = BOARDS[board.name]
    boards[i] = become(board, kind.shape, kind.paint, levels[i], low, aim_of(board))
  end
  table.sort(boards, function(one, other) return BOARDS[one.name].level < BOARDS[other.name].level end)
  return boards
end

local function give_back(board, player, message)
  if message and player then
    player.create_local_flying_text{text = {"solarpunk.signpost-full"}, position = board.position}
    player.play_sound{path = "utility/cannot_build"}
  end
  if player and player.mine_entity(board, true) then return end
  board.surface.spill_item_stack
  {
    position = board.position,
    stack = {name = NAME, count = 1, quality = board.quality},
    force = board.force,
    allow_belts = false,
  }
  board.destroy()
end

-- Holding the build button would fill a post at once: a second board needs a second click.
local function held(player, position)
  storage.signpost_clicks = storage.signpost_clicks or {}
  local last = storage.signpost_clicks[player.index]
  local again = last and last.x == position.x and last.y == position.y and game.tick - last.tick < 5
  storage.signpost_clicks[player.index] = {x = position.x, y = position.y, tick = game.tick}
  return again
end

-- Makes the stand-in a board: in the free place next to be filled, with the look used last on this post.
local function settle(standin, boards, ghosts)
  local taken, like, newest = {}, {shape = SHAPES[1], paint = PAINTS[1]}, 0
  for _, board in pairs(boards) do
    taken[BOARDS[board.name].level] = true
    if board.unit_number > newest then like, newest = BOARDS[board.name], board.unit_number end
  end
  for _, ghost in pairs(ghosts) do
    local kind = BOARDS[ghost.ghost_name]
    if kind then taken[kind.level] = true end
  end
  local level = not taken[2] and 2 or not taken[3] and 3 or not taken[4] and 4 or 1
  return become(standin, like.shape, like.paint, level, taken[1], math.floor(standin.direction / 4) * 2)
end

-- The game mirrors a direction, but not the eighth that an "x" board adds to it: a quarter back makes up for that.
local function mirror(entity, kind)
  if kind.eighth == 1 then entity.direction = (entity.direction - 4) % 16 end
end

local events = built.events(function(entity, event)
  local player = event.player_index and game.get_player(event.player_index)
  if entity.type == "entity-ghost" or BOARDS[entity.name] then
    local kind = BOARDS[entity.type == "entity-ghost" and entity.ghost_name or entity.name]
    if not kind then return end
    if player and storage.signpost_mirrored and storage.signpost_mirrored[player.index] == event.tick then mirror(entity, kind) end
    if entity.type == "entity-ghost" then return end
  elseif entity.name ~= NAME then
    return
  end
  local surface, position, force = entity.surface, entity.position, entity.force
  local boards, ghosts = on_post(surface, position, force, entity)
  if entity.name == NAME and player and held(player, position) and #boards > 0 then return give_back(entity, player) end
  if #boards >= MOST then return give_back(entity, player, true) end
  if entity.name == NAME then settle(entity, boards, ghosts) end
  arrange(surface, position, force)
end)

events[defines.events.on_pre_build] = function(event)
  local mirrored = (event.flip_horizontal or false) ~= (event.flip_vertical or false)
  if not mirrored and not storage.signpost_mirrored then return end
  storage.signpost_mirrored = storage.signpost_mirrored or {}
  storage.signpost_mirrored[event.player_index] = mirrored and event.tick or nil
end

for _, id in pairs{defines.events.on_player_mined_entity, defines.events.on_robot_mined_entity, defines.events.on_entity_died,
                   defines.events.script_raised_destroy} do
  events[id] = function(event)
    local entity = event.entity
    if entity.valid and BOARDS[entity.name] then arrange(entity.surface, entity.position, entity.force, entity) end
  end
end

-- The same board in another shape, paint or aim.
local function change(board, shape, paint, aim)
  local low = board.name:find("-over-", 1, true) ~= nil
  return become(board, shape, paint, BOARDS[board.name].level, low, aim % 8)
end

-- R: the game has turned the board by a quarter, and it should be an eighth.
events[defines.events.on_player_rotated_entity] = function(event)
  local board = event.entity
  local kind = BOARDS[board.name]
  if not kind then return end
  local step = (board.direction - event.previous_direction) % 16 == 4 and 1 or -1
  if kind.shape == "square" then step = 0 end -- it points nowhere
  change(board, kind.shape, kind.paint, math.floor(event.previous_direction / 4) * 2 + kind.eighth + step)
end

events[defines.events.on_player_flipped_entity] = function(event)
  local board = event.entity
  local kind = BOARDS[board.name]
  if not kind then return end
  mirror(board, kind)
  change(board, kind.shape, kind.paint, aim_of(board))
end

-- Beside the display panel's own window: the boards of the post, and the aim, shape and paint of the one that is open ----------

local ARROWS = {[0] = "up", "up-right", "right", "down-right", "down", "down-left", "left", "up-left"}
local PAD = {7, 0, 1, 6, false, 2, 5, 4, 3} -- the aims as they lie on a square of three by three

local function close(player)
  local window = player.gui.relative[WINDOW]
  if window then window.destroy() end
end

local function open(player, board)
  close(player)
  local now, aim = BOARDS[board.name], aim_of(board)
  local window = player.gui.relative.add
  {
    type = "frame",
    name = WINDOW,
    direction = "vertical",
    caption = {"solarpunk.signpost-post"},
    anchor = {gui = defines.relative_gui_type.display_panel_gui, position = defines.relative_gui_position.right},
  }
  local content = window.add{type = "frame", direction = "vertical", style = "inside_shallow_frame_with_padding"}
  local function heading(name, first)
    local label = content.add{type = "label", caption = {"solarpunk.signpost-" .. name}, style = "semibold_label"}
    if not first then label.style.top_margin = 8 end
  end

  heading("boards", true)
  local boards = on_post(board.surface, board.position, board.force)
  table.sort(boards, function(one, other) return BOARDS[one.name].level > BOARDS[other.name].level end)
  local list = content.add{type = "table", column_count = 1}
  for i, other in ipairs(boards) do
    local kind, icon = BOARDS[other.name], icon_of(other)
    local line = list.add{type = "flow", direction = "horizontal"}
    line.style.vertical_align = "center"
    local pick = line.add{type = "sprite-button", style = "slot_button", sprite = icon, number = i, tags = {signpost = "board", value = other.unit_number},
      tooltip = {"solarpunk.signpost-pick"}}
    pick.toggled = other == board
    if kind.shape == "pointed" then
      local arrow = line.add{type = "sprite", sprite = "virtual-signal/" .. ARROWS[aim_of(other)] .. "-arrow", resize_to_sprite = false}
      arrow.style.size = 20
    end
  end
  local tools = content.add{type = "flow", direction = "horizontal"}
  tools.add{type = "button", caption = {"solarpunk.signpost-add"}, tags = {signpost = "add"}, enabled = #boards < MOST,
    tooltip = #boards < MOST and {"solarpunk.signpost-add-tip"} or {"solarpunk.signpost-full"}}
  tools.add{type = "sprite-button", style = "tool_button_red", sprite = "utility/trash", tags = {signpost = "remove"}, tooltip = {"solarpunk.signpost-remove"}}

  if now.shape == "pointed" then
    heading("aim")
    local pad = content.add{type = "table", column_count = 3}
    pad.style.horizontal_spacing, pad.style.vertical_spacing = 0, 0
    for _, way in ipairs(PAD) do
      if way then
        local button = pad.add{type = "sprite-button", style = "slot_button", sprite = "virtual-signal/" .. ARROWS[way] .. "-arrow", tags = {signpost = "aim", value = way}}
        button.toggled = way == aim
      else
        pad.add{type = "empty-widget"}
      end
    end
  end
  for _, row in ipairs{{"shape", SHAPES}, {"paint", PAINTS}} do
    heading(row[1])
    local pair = content.add{type = "flow", direction = "horizontal"}
    for _, value in ipairs(row[2]) do
      local button = pair.add{type = "button", caption = {"solarpunk.signpost-" .. value}, tags = {signpost = row[1], value = value}}
      button.toggled = now[row[1]] == value
      button.style.minimal_width = 84
    end
  end
end

events[defines.events.on_gui_opened] = function(event)
  local board = event.entity
  if event.gui_type ~= defines.gui_type.entity or not board then return end
  local player = game.get_player(event.player_index)
  if not BOARDS[board.name] then return close(player) end
  open(player, board)
  storage.signpost_open = storage.signpost_open or {}
  storage.signpost_open[event.player_index] = board
end

events[defines.events.on_gui_closed] = function(event)
  if event.gui_type ~= defines.gui_type.entity then return end
  close(game.get_player(event.player_index))
  local board = event.entity
  if board and board.valid and BOARDS[board.name] then shade(board) end
  local open_boards = storage.signpost_open
  if open_boards and open_boards[event.player_index] == board then open_boards[event.player_index] = nil end
end

-- Takes a signpost from the player's inventory and puts it up. Returns the new board.
local function add_board(player, board)
  local inventory = player.get_main_inventory()
  local stack = inventory and inventory.find_item_stack(NAME)
  if not stack then
    player.create_local_flying_text{text = {"solarpunk.signpost-none"}, create_at_cursor = true}
    player.play_sound{path = "utility/cannot_build"}
    return
  end
  local surface, position, force = board.surface, board.position, board.force
  local boards, ghosts = on_post(surface, position, force)
  if #boards >= MOST then return end
  local new = surface.create_entity{name = NAME, position = position, force = force, quality = stack.quality, create_build_effect_smoke = false}
  if not new then return end
  stack.count = stack.count - 1
  new.last_user = player
  local level, newest = BOARDS[settle(new, boards, ghosts).name].level, nil
  for _, one in pairs(arrange(surface, position, force)) do
    if BOARDS[one.name].level == level then newest = one end
  end
  player.play_sound{path = "entity-build/wooden-chest"}
  return newest
end

local function remove_board(player, board)
  if player.controller_type == defines.controllers.remote then
    board.order_deconstruction(player.force, player)
    return board
  end
  local surface, position, force = board.surface, board.position, board.force
  if not player.mine_entity(board) then return board end
  local left = on_post(surface, position, force)
  table.sort(left, function(one, other) return BOARDS[one.name].level > BOARDS[other.name].level end)
  return left[1]
end

events[defines.events.on_gui_click] = function(event)
  local tags = event.element.valid and event.element.tags
  if not tags or not tags.signpost then return end
  local player = game.get_player(event.player_index)
  local board = player.opened
  if not board or board.object_name ~= "LuaEntity" or not BOARDS[board.name] then return close(player) end
  local kind, what, value, next = BOARDS[board.name], tags.signpost, tags.value, nil
  if what == "add" then
    next = add_board(player, board)
  elseif what == "remove" then
    next = remove_board(player, board)
    if not next then return close(player) end -- that was the last one
  elseif what == "board" then
    for _, other in pairs(on_post(board.surface, board.position, board.force)) do
      if other.unit_number == value then next = other end
    end
  elseif what == "aim" then
    next = change(board, kind.shape, kind.paint, value)
  else
    next = change(board, what == "shape" and value or kind.shape, what == "paint" and value or kind.paint, aim_of(board))
  end
  if not next then next = board end
  if not next.valid then return end
  if player.opened ~= next then player.opened = next end
  open(player, next)
end

events[defines.events.on_entity_settings_pasted] = function(event)
  if BOARDS[event.destination.name] then shade(event.destination) end
end

events[defines.events.on_object_destroyed] = function(event)
  if storage.signpost_shadows and event.type == defines.target_type.entity then storage.signpost_shadows[event.useful_id] = nil end
end

-- The game doesn't say when an icon is picked, so look while the window is open.
local function watch()
  for index, board in pairs(storage.signpost_open or {}) do
    if board.valid then shade(board) else storage.signpost_open[index] = nil end
  end
end

return {events = events, on_nth_tick = {[7] = watch}}
