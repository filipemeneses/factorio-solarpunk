-- The paint brush: paints timber fences, timber walls and their gates in the signpost's colours, one piece or many at a time.
--
-- It is a selection tool, handed out by a shortcut. While a player holds it, a row of paints stands above their quickbar.
-- A click or a drag paints, and with the right button it takes the paint off. It costs nothing and works on ghosts and
-- from the map too. Undo does not know of it, and passes over the building of a piece that was painted since: the game
-- forgets what a script replaces.

local fence = require("scripts.timber-fence")
local paints = require("scripts.timber-signpost-paints")

local BRUSH, WINDOW = "solarpunk-paint-brush", "solarpunk-paint-brush"
local FIRST = "red"

-- storage.paint_brushes[player index] = {paint = its name or "bare", location = where they dragged the window}
local function brush_of(player)
  storage.paint_brushes = storage.paint_brushes or {}
  local brush = storage.paint_brushes[player.index]
  if not brush then
    brush = {paint = FIRST}
    storage.paint_brushes[player.index] = brush
  end
  return brush
end

local function close(player)
  local window = player.gui.screen[WINDOW]
  if not window then return end
  brush_of(player).location = window.location
  window.destroy()
end

local function refresh(player)
  local window = player.gui.screen[WINDOW]
  if not window then return end
  local now = brush_of(player).paint
  for _, button in pairs(window.slots.paints.children) do button.toggled = button.tags[WINDOW] == now end
end

local function open(player)
  if player.gui.screen[WINDOW] then return end
  local window = player.gui.screen.add{type = "frame", name = WINDOW, direction = "vertical", caption = {"item-name." .. BRUSH}}
  local slots = window.add{type = "frame", name = "slots", style = "slot_button_deep_frame"}
  local row = slots.add{type = "table", name = "paints", column_count = #paints + 1, style = "filter_slot_table"}
  row.add{type = "sprite-button", style = "slot_button", sprite = "item/wood", tooltip = {"solarpunk.paint-bare"}, tags = {[WINDOW] = "bare"}}
  for _, paint in ipairs(paints) do
    row.add{type = "sprite-button", style = "slot_button", sprite = "solarpunk-signpost-" .. paint.name,
      tooltip = {"color." .. paint.name}, tags = {[WINDOW] = paint.name}}
  end
  local size, scale = player.display_resolution, player.display_scale
  window.location = brush_of(player).location or
    {math.max(0, size.width / 2 - ((#paints + 1) * 20 + 12) * scale), math.max(0, size.height - 260 * scale)}
  refresh(player)
end

local function look_at_hand(player)
  local stack = player.cursor_stack
  if stack and stack.valid_for_read and stack.name == BRUSH then open(player) else close(player) end
end

-- The pieces a player marked. A ghost may have been left out, so those are looked for.
local function paint_all(player, surface, area, entities, paint)
  local x0, y0, x1, y1 = area.left_top.x, area.left_top.y, area.right_bottom.x, area.right_bottom.y
  if x1 - x0 < 0.1 and y1 - y0 < 0.1 then -- a click: its whole tile
    x0, y0 = math.floor(x0), math.floor(y0)
    x1, y1 = x0 + 1, y0 + 1
  end
  local ghosts = surface.find_entities_filtered{type = "entity-ghost", force = player.force, area = {{x0, y0}, {x1, y1}}}
  local colour, changed = paint ~= "bare" and paint or nil, false
  for _, found in pairs{entities, ghosts} do
    for _, entity in pairs(found) do
      if entity.valid and entity.force == player.force and fence.paint(entity, colour) then changed = true end
    end
  end
  if changed then player.play_sound{path = "entity-build/wooden-chest", volume_modifier = 0.5} end
end

local function marked(event, paint)
  if event.item ~= BRUSH then return end
  local player = game.get_player(event.player_index)
  paint_all(player, event.surface, event.area, event.entities, paint or brush_of(player).paint)
end

local lib = {}

-- The next version's row of paints may be another.
function lib.on_configuration_changed()
  for _, player in pairs(game.players) do
    close(player)
    look_at_hand(player)
  end
end

lib.events =
{
  [defines.events.on_player_selected_area] = function(event) marked(event) end,
  [defines.events.on_player_alt_selected_area] = function(event) marked(event) end,
  [defines.events.on_player_reverse_selected_area] = function(event) marked(event, "bare") end,
  [defines.events.on_player_cursor_stack_changed] = function(event) look_at_hand(game.get_player(event.player_index)) end,

  [defines.events.on_gui_click] = function(event)
    if not event.element.valid then return end -- it closed another of our windows (scripts share this event)
    local paint = event.element.tags[WINDOW]
    if not paint then return end
    local player = game.get_player(event.player_index)
    brush_of(player).paint = paint
    refresh(player)
  end,

  [defines.events.on_player_removed] = function(event)
    if storage.paint_brushes then storage.paint_brushes[event.player_index] = nil end
  end,
}

lib.add_remote_interface = function()
  remote.add_interface("solarpunk-paint-brush", {paint = fence.paint}) -- for tests, and for other mods
end

return lib
