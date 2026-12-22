-- The timber signpost: puts the boards of a post in their places, turns them by an eighth, and gives them the shape and paint
-- picked in their window. Every change swaps a board for another prototype (prototypes/base/timber-signpost.lua says why there are so many).
--
-- A post fills from the middle: one board at "b", then "c" and "d" above it, and the fourth at "a" below. When one goes, the
-- rest close up. Nothing here runs unless a board is built, changed or removed, or has its window open.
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
        for _, turn in pairs{"0", "1", "2", "3", "x"} do
          local name = NAME .. "-" .. shape .. "-" .. paint .. "-" .. here .. "-" .. turn
          BOARDS[name] = {shape = shape, paint = paint, level = level}
          names[#names + 1] = name
        end
      end
    end
  end
end

local function named(shape, paint, level, low, direction)
  local place = level == 2 and low and "over" or LEVELS[level]
  return NAME .. "-" .. shape .. "-" .. paint .. "-" .. place .. "-" .. (direction % 4 == 0 and string.format("%d", direction / 4) or "x")
end

-- The icon's shadow: its own picture in black, a little larger and lower.
local HEIGHT = {0.46, 0.92, 1.38, 1.84} -- of a board's middle at each level, as in the prototypes
local SHADOW = {{0.60, 0, 0.02, 0.75}, {0.56, 0.05, 0.07, 0.6}} -- scale against the icon's 0.5, right, down, darkness
local FOLDER = {["virtual"] = "virtual-signal"}

local function shade(board)
  storage.signpost_shadows = storage.signpost_shadows or {}
  local shadows = storage.signpost_shadows
  local id, icon = board.unit_number, board.display_panel_icon
  local kind = icon and (icon.type or "item")
  local sprite = icon and icon.name and (FOLDER[kind] or kind) .. "/" .. icon.name or nil
  local old = shadows[id]
  if old and old.sprite == sprite then return end
  for _, drawing in pairs(old and old.drawings or {}) do drawing.destroy() end
  shadows[id] = nil
  if not sprite or not helpers.is_valid_sprite_path(sprite) then return end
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

local function swap(board, name, direction)
  if board.name == name and board.direction == direction then return board end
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
-- robots are working on keeps its order.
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
    local kept = swap(board, named(BOARDS[board.name].shape, BOARDS[board.name].paint, levels[i], low, board.direction), board.direction)
    shade(kept)
  end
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
  local again = last and last.x == position.x and last.y == position.y and game.tick - last.tick < 12
  storage.signpost_clicks[player.index] = {x = position.x, y = position.y, tick = game.tick}
  return again
end

local events = built.events(function(entity, event)
  local name = entity.name
  if name ~= NAME and not BOARDS[name] then return end
  local surface, position, force = entity.surface, entity.position, entity.force
  local player = event.player_index and game.get_player(event.player_index)
  local boards, ghosts = on_post(surface, position, force, entity)
  if name == NAME and player and held(player, position) and #boards > 0 then return give_back(entity, player) end
  if #boards >= MOST then return give_back(entity, player, true) end
  if name == NAME then
    local taken, like, newest = {}, {shape = SHAPES[1], paint = PAINTS[1]}, 0
    for _, board in pairs(boards) do
      taken[BOARDS[board.name].level] = true
      if board.unit_number > newest then like, newest = BOARDS[board.name], board.unit_number end -- the look used last here
    end
    for _, ghost in pairs(ghosts) do
      local kind = BOARDS[ghost.ghost_name]
      if kind then taken[kind.level] = true end
    end
    local level = not taken[2] and 2 or not taken[3] and 3 or not taken[4] and 4 or 1
    swap(entity, named(like.shape, like.paint, level, taken[1], entity.direction), entity.direction)
  end
  arrange(surface, position, force)
end)

for _, id in pairs{defines.events.on_player_mined_entity, defines.events.on_robot_mined_entity, defines.events.on_entity_died,
                   defines.events.script_raised_destroy} do
  events[id] = function(event)
    local entity = event.entity
    if entity.valid and BOARDS[entity.name] then arrange(entity.surface, entity.position, entity.force, entity) end
  end
end

-- R -------------------------------------------------------------------------------------------------------------------------

-- The same board in another shape, paint or direction.
local function change(board, shape, paint, direction)
  local low = board.name:find("-over-", 1, true) ~= nil
  return swap(board, named(shape, paint, BOARDS[board.name].level, low, direction), direction)
end

local function turns(step)
  return function(event)
    local player = game.get_player(event.player_index)
    local board = player.selected
    if not (board and BOARDS[board.name]) or player.cursor_stack and player.cursor_stack.valid_for_read or player.cursor_ghost then return end
    if board.force ~= player.force or not (player.controller_type == defines.controllers.remote or player.can_reach_entity(board)) then return end
    local kind = BOARDS[board.name]
    if kind.shape == "square" then return end -- it points nowhere
    change(board, kind.shape, kind.paint, (board.direction + step) % 16)
    player.play_sound{path = "utility/rotated_small"}
  end
end
events["solarpunk-signpost-turn"] = turns(2)
events["solarpunk-signpost-turn-back"] = turns(-2)

-- Shape and paint, beside the display panel's own window ---------------------------------------------------------------------

local function close(player)
  local window = player.gui.relative[WINDOW]
  if window then window.destroy() end
end

local function open(player, board)
  close(player)
  local window = player.gui.relative.add
  {
    type = "frame",
    name = WINDOW,
    direction = "vertical",
    caption = {"solarpunk.signpost-look"},
    anchor = {gui = defines.relative_gui_type.display_panel_gui, position = defines.relative_gui_position.right},
  }
  local content = window.add{type = "frame", direction = "vertical", style = "inside_shallow_frame_with_padding"}
  local now = BOARDS[board.name]
  for _, row in ipairs{{"shape", SHAPES}, {"paint", PAINTS}} do
    local label = content.add{type = "label", caption = {"solarpunk.signpost-" .. row[1]}, style = "semibold_label"}
    if row[1] == "paint" then label.style.top_margin = 8 end
    for _, value in ipairs(row[2]) do
      local button = content.add{type = "button", caption = {"solarpunk.signpost-" .. value}, tags = {signpost = row[1], value = value}}
      button.toggled = now[row[1]] == value
      button.style.horizontally_stretchable = true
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

events[defines.events.on_gui_click] = function(event)
  local tags = event.element.valid and event.element.tags
  if not tags or not tags.signpost then return end
  local player = game.get_player(event.player_index)
  local board = player.opened
  if not board or board.object_name ~= "LuaEntity" or not BOARDS[board.name] then return close(player) end
  local kind = BOARDS[board.name]
  local look = {shape = kind.shape, paint = kind.paint}
  look[tags.signpost] = tags.value
  open(player, change(board, look.shape, look.paint, board.direction))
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
