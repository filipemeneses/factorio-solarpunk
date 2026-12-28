-- The timber signpost: puts the boards of a post in their places, turns them, and gives them the shape and colour
-- picked in their window. Every change swaps a board for another prototype (prototypes/base/timber-signpost.lua says why there are so many).
--
-- A post fills from the middle: one board at "b", then "c" and "d" above it, and the fourth at "a" below. When one goes, the
-- rest close up. Nothing here runs unless a board is built, changed or removed, or has its window open.
--
-- A board's aim is 1, 2, 3, 5, 6 or 7, clockwise from up in eighths of a turn, or "s": square, pointing nowhere.
--
-- A board with an icon has a dark patch in the middle of its paint, so the icon stands out. It is a drawing tied to the board,
-- which goes with it.

local built = require("scripts.built")
local orders = require("scripts.orders")
local paints = require("scripts.timber-signpost-paints")

local NAME = "solarpunk-timber-signpost"
local WINDOW = "solarpunk-signpost-shape"
local AIMS = {1, 2, 3, 5, 6, 7} -- the way R goes through them
local PLACES = {a = 1, b = 2, btop = 2, over = 2, c = 3, ctop = 3, d = 4} -- the level of each, from the ground up
local MOST = 4
local WAYS = {[1] = "up-right", [2] = "right", [3] = "down-right", [5] = "down-left", [6] = "left", [7] = "up-left"}

local BOARDS = {}
for _, paint in pairs(paints) do
  for place, level in pairs(PLACES) do
    for _, aim in pairs{1, 2, 3, 5, 6, 7, "s"} do
      local name = NAME .. "-" .. paint.name .. "-" .. place .. "-" .. aim
      BOARDS[name] = {paint = paint.name, place = place, level = level, aim = aim}
    end
  end
end

-- Blueprints turn a board's direction and leave its name. One turned straight up or down leans to the side it had.
local function aim_of(board)
  local was = BOARDS[board.name].aim
  if was == "s" then return was end
  local aim = math.floor(board.direction / 4) * 2 + was % 2
  if aim == 0 then return was < 4 and 1 or 7 end
  if aim == 4 then return was < 4 and 3 or 5 end
  return aim
end

local HEIGHT = {0.40, 1.00, 1.60, 2.20} -- of a board's middle at each level, as in the prototypes
local FOLDER = {["virtual"] = "virtual-signal"}

local function icon_of(board)
  local icon = board.display_panel_icon
  if not (icon and icon.name) then return end
  local kind = icon.type or "item"
  local sprite = (FOLDER[kind] or kind) .. "/" .. icon.name
  return helpers.is_valid_sprite_path(sprite) and sprite or nil
end

local function shade(board)
  storage.signpost_patches = storage.signpost_patches or {}
  local patches, id = storage.signpost_patches, board.unit_number
  local wanted = icon_of(board) ~= nil
  if wanted == (patches[id] ~= nil) then return end
  if not wanted then
    patches[id].destroy()
    patches[id] = nil
    return
  end
  local kind = BOARDS[board.name]
  patches[id] = rendering.draw_sprite
  {
    sprite = "solarpunk-signpost-patch-" .. kind.aim,
    surface = board.surface,
    target = {entity = board, offset = {0, 0.1 - HEIGHT[kind.level]}},
    render_layer = "wires-above", -- right under the icons
  }
  script.register_on_object_destroyed(board)
end

-- A board's text starts with an arrow that shows its direction, but not while someone edits it. Square boards have none.
local function label(board, plain)
  local text = board.display_panel_text
  if type(text) ~= "string" then return end
  local arrow = not plain and WAYS[BOARDS[board.name].aim]
  local words = text:gsub("^%[virtual%-signal=[%a-]+%-arrow%] ?", "")
  local wanted = words
  if arrow then
    wanted = "[virtual-signal=" .. arrow .. "-arrow]" .. (words ~= "" and " " .. words or "")
  end
  if wanted ~= text then board.display_panel_text = wanted end
end

local function opened_by_any(board)
  for _, player in pairs(game.connected_players) do
    if player.opened == board then return true end
  end
  return false
end

-- Swaps a board for the prototype with this paint, place and aim, unless it is that already.
local function become(board, paint, place, aim)
  local name = NAME .. "-" .. paint .. "-" .. place .. "-" .. aim
  local direction = aim == "s" and 0 or math.floor(aim / 2) * 4
  if board.name == name and board.direction == direction then
    shade(board)
    if not opened_by_any(board) then label(board) end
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
  orders.give(new, orders.of(board))
  local watching = {}
  for _, player in pairs(game.connected_players) do
    if player.opened == board then watching[#watching + 1] = player end
  end
  board.destroy()
  shade(new)
  label(new)
  for _, player in pairs(watching) do player.opened = new end
  return new
end

local function on_post(surface, position, force, leaving)
  local boards, ghosts, marked = {}, {}, false
  -- By type: with all these names each search would take a millisecond.
  for _, board in pairs(surface.find_entities_filtered{type = "display-panel", position = position, force = force}) do
    if board ~= leaving and BOARDS[board.name] then
      boards[#boards + 1] = board
      marked = marked or board.to_be_deconstructed()
    end
  end
  for _, ghost in pairs(surface.find_entities_filtered{ghost_type = "display-panel", position = position, force = force}) do
    if ghost ~= leaving and (BOARDS[ghost.ghost_name] or ghost.ghost_name == NAME) then ghosts[#ghosts + 1] = ghost end
  end
  return boards, ghosts, marked
end

-- Puts every board where it belongs. Boards still to be built or taken away keep the others where they are, so that a post
-- robots are working on keeps its order. Returns the boards from the ground up.
local function arrange(surface, position, force, leaving)
  local boards, ghosts, marked = on_post(surface, position, force, leaving)
  local levels, taken = {}, {}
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
      if kind then taken[kind.level] = true end
    end
  end
  for _, level in pairs(levels) do taken[level] = true end
  local place =
  {
    "a",
    taken[1] and "over" or (taken[3] or taken[4]) and "b" or "btop",
    taken[4] and "c" or "ctop",
    "d",
  }
  for i, board in ipairs(boards) do
    boards[i] = become(board, BOARDS[board.name].paint, place[levels[i]], aim_of(board))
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

-- Makes the stand-in a board: in the free place next to be filled, with the colour used last on this post, square if that one was.
local function settle(standin, boards, ghosts)
  local taken, like, newest = {}, {paint = paints[1].name}, 0
  for _, board in pairs(boards) do
    taken[BOARDS[board.name].level] = true
    if board.unit_number > newest then like, newest = BOARDS[board.name], board.unit_number end
  end
  for _, ghost in pairs(ghosts) do
    local kind = BOARDS[ghost.ghost_name]
    if kind then taken[kind.level] = true end
  end
  local place = not taken[2] and "btop" or not taken[3] and "ctop" or not taken[4] and "d" or "a"
  return become(standin, like.paint, place, like.aim == "s" and "s" or standin.direction < 8 and 2 or 6)
end

-- The game mirrors a direction, but not the eighth that an odd aim adds to it: a quarter back makes up for that.
local function mirror(entity, kind)
  if kind.aim ~= "s" and kind.aim % 2 == 1 then entity.direction = (entity.direction - 4) % 16 end
end

local handled = {NAME}
for name in pairs(BOARDS) do handled[#handled + 1] = name end

local events = built.events(handled, function(entity, event)
  local ghost = entity.name == "entity-ghost"
  local kind = BOARDS[ghost and entity.ghost_name or entity.name]
  if ghost and not kind then return end
  local player = event.player_index and game.get_player(event.player_index)
  if kind and player and storage.signpost_mirrored and storage.signpost_mirrored[player.index] == event.tick then mirror(entity, kind) end
  if ghost then return end
  local surface, position, force = entity.surface, entity.position, entity.force
  local boards, ghosts = on_post(surface, position, force, entity)
  if entity.name == NAME and player and held(player, position) and #boards > 0 then return give_back(entity, player) end
  if #boards >= MOST then return give_back(entity, player, true) end
  if entity.name == NAME then settle(entity, boards, ghosts) end
  arrange(surface, position, force)
end, BOARDS)

events[defines.events.on_pre_build] = function(event)
  local mirrored = (event.flip_horizontal or false) ~= (event.flip_vertical or false)
  if not mirrored and not storage.signpost_mirrored then return end
  storage.signpost_mirrored = storage.signpost_mirrored or {}
  storage.signpost_mirrored[event.player_index] = mirrored and event.tick or nil
end

local wants = {}
for _, id in pairs{defines.events.on_player_mined_entity, defines.events.on_robot_mined_entity, defines.events.on_entity_died,
                   defines.events.script_raised_destroy} do
  wants[id] = {{filter = "type", type = "display-panel"}}
  events[id] = function(event)
    local entity = event.entity
    if not (entity.valid and BOARDS[entity.name]) then return end
    -- One that is being upgraded comes back at once: the others stay where they are, or it would find its place taken.
    if id == defines.events.on_robot_mined_entity and entity.to_be_upgraded() then return end
    arrange(entity.surface, entity.position, entity.force, entity)
  end
end

-- R: the game has turned the board by a quarter, and it should go to the next aim. A square one points nowhere.
events[defines.events.on_player_rotated_entity] = function(event)
  local board = event.entity
  local kind = BOARDS[board.name]
  if not kind then return end
  local step = (board.direction - event.previous_direction) % 16 == 4 and 1 or -1
  local aim = kind.aim
  for i, one in ipairs(AIMS) do
    if one == kind.aim then aim = AIMS[(i - 1 + step) % #AIMS + 1] end
  end
  become(board, kind.paint, kind.place, aim)
end

events[defines.events.on_player_flipped_entity] = function(event)
  local board = event.entity
  local kind = BOARDS[board.name]
  if not kind then return end
  mirror(board, kind)
  become(board, kind.paint, kind.place, aim_of(board))
end

-- Beside the display panel's own window: the boards of the post, and the aim and colour of the one that is open ----------

local PICTURES = {s = "solarpunk-signpost-square"}
for aim, way in pairs(WAYS) do
  PICTURES[aim] = "virtual-signal/" .. way .. "-arrow"
end
local PAD = {7, false, 1, 6, "s", 2, 5, false, 3} -- as they lie on a square of three by three

local function close(player)
  local window = player.gui.relative[WINDOW]
  if window then window.destroy() end
end

local function open(player, board)
  close(player)
  local now = BOARDS[board.name]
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
    local arrow = line.add{type = "sprite", sprite = PICTURES[kind.aim], resize_to_sprite = false}
    arrow.style.size = 20
    local colour = line.add{type = "sprite", sprite = "solarpunk-signpost-" .. kind.paint, resize_to_sprite = false}
    colour.style.size = 20
  end
  local tools = content.add{type = "flow", direction = "horizontal"}
  tools.add{type = "button", caption = {"solarpunk.signpost-add"}, tags = {signpost = "add"}, enabled = #boards < MOST,
    tooltip = #boards < MOST and {"solarpunk.signpost-add-tip"} or {"solarpunk.signpost-full"}}
  tools.add{type = "sprite-button", style = "tool_button_red", sprite = "utility/trash", tags = {signpost = "remove"}, tooltip = {"solarpunk.signpost-remove"}}

  local function grid(columns)
    local buttons = content.add{type = "table", column_count = columns}
    buttons.style.horizontal_spacing, buttons.style.vertical_spacing = 0, 0
    return buttons
  end
  heading("aim")
  local pad = grid(3)
  for _, aim in ipairs(PAD) do
    if aim then
      local button = pad.add{type = "sprite-button", style = "slot_button", sprite = PICTURES[aim], tags = {signpost = "aim", value = aim},
        tooltip = aim == "s" and {"solarpunk.signpost-square"} or nil}
      button.toggled = aim == now.aim
    else
      pad.add{type = "empty-widget"}
    end
  end
  heading("paint")
  local colours = grid(5)
  for _, paint in ipairs(paints) do
    local button = colours.add{type = "sprite-button", style = "slot_button", sprite = "solarpunk-signpost-" .. paint.name,
      tags = {signpost = "paint", value = paint.name}, tooltip = {"color." .. paint.name}}
    button.toggled = paint.name == now.paint
  end
end

events[defines.events.on_gui_opened] = function(event)
  local board = event.entity
  if event.gui_type ~= defines.gui_type.entity or not board then return end
  local player = game.get_player(event.player_index)
  if not BOARDS[board.name] then return close(player) end
  label(board, true)
  open(player, board)
  storage.signpost_open = storage.signpost_open or {}
  storage.signpost_open[event.player_index] = board
end

events[defines.events.on_gui_closed] = function(event)
  if event.gui_type ~= defines.gui_type.entity then return end
  close(game.get_player(event.player_index))
  local board = event.entity
  if board and board.valid and BOARDS[board.name] then
    shade(board)
    label(board)
  end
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
    next = become(board, kind.paint, kind.place, value)
  else
    next = become(board, value, kind.place, kind.aim)
  end
  if not next then next = board end
  if not next.valid then return end
  if player.opened ~= next then player.opened = next end
  open(player, next)
end

events[defines.events.on_entity_settings_pasted] = function(event)
  if not BOARDS[event.destination.name] then return end
  shade(event.destination)
  label(event.destination)
end

events[defines.events.on_object_destroyed] = function(event)
  if storage.signpost_patches and event.type == defines.target_type.entity then storage.signpost_patches[event.useful_id] = nil end
end

-- The game doesn't say when an icon is picked, so look while the window is open, and once more after it.
local function watch()
  for index, board in pairs(storage.signpost_open or {}) do
    local player = game.get_player(index)
    if board.valid then shade(board) end
    if not board.valid or not player or player.opened ~= board then
      storage.signpost_open[index] = nil
      if board.valid then label(board) end
    end
  end
end

-- Turns a post with nothing but one blank square board to a direction, with an item's picture and a text. Leaves any other
-- post alone, as somebody has made it their own.
local function point(surface, position, aim, item, text)
  local boards = {}
  for _, board in pairs(surface.find_entities_filtered{type = "display-panel", position = position}) do
    if BOARDS[board.name] then boards[#boards + 1] = board end
  end
  local board = boards[1]
  if #boards ~= 1 or BOARDS[board.name].aim ~= "s" or board.display_panel_icon or board.display_panel_text ~= "" then return end
  if item then board.display_panel_icon = {type = "item", name = item} end
  board.display_panel_text = text
  surface.play_sound{path = "entity-build/" .. NAME, position = position}
  return become(board, BOARDS[board.name].paint, BOARDS[board.name].place, aim)
end

return {events = events, wants = wants, on_nth_tick = {[7] = watch}, point = point}
