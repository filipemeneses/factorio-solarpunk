-- The planter box's window, where the player picks what grows in it as they would pick a recipe, and
-- copying and pasting that choice from one box to another. It works on ghosts of boxes too. It also says
-- how the box is doing (scripts/planter-box.lua), as an assembling machine's window does.
local plantings = require("prototypes.base.plantings")
local planting = require("scripts.planting")

local BOX = "solarpunk-planter-box"
local WINDOW = "solarpunk-planter-window"
local CHECK_TICKS = 15

local function name_of(index) return {"solarpunk.planting-" .. plantings[index]} end

local function reaches(player, box)
  return player.force == box.force and (player.controller_type == defines.controllers.remote or player.can_reach_entity(box))
end

-- The box or ghost under the player's empty hand.
local function pointed_at(player)
  local box = player.is_cursor_empty() and player.selected
  if box and (box.name == BOX or box.type == "entity-ghost" and box.ghost_name == BOX) and reaches(player, box) then
    return box
  end
end

local function close(player)
  if storage.planter_windows then storage.planter_windows[player.index] = nil end
  local window = player.gui.screen[WINDOW]
  if window then window.destroy() end
end

-- Marks the box's planting in every window open on it, as two players may look at the same box.
local function refresh(box)
  local current = planting.get(box)
  for index, shown in pairs(storage.planter_windows or {}) do
    local window = shown == box and game.get_player(index).gui.screen[WINDOW]
    if window then
      window.content.planting.caption = name_of(current)
      for i, button in ipairs(window.content.slots.choices.children) do button.toggled = i == current end
    end
  end
end

local LIGHTS = {[defines.entity_status_diode.green] = "utility/status_working", [defines.entity_status_diode.yellow] = "utility/status_yellow"}
local function show_status(window, box)
  local line, status = window.content.status, box.type ~= "entity-ghost" and box.custom_status
  line.visible = status and true or false
  if not status then return end
  line.light.sprite = LIGHTS[status.diode]
  line.label.caption = status.label
end

local function open(player, box)
  close(player)
  local window = player.gui.screen.add{type = "frame", name = WINDOW, direction = "vertical"}

  local bar = window.add{type = "flow", style = "horizontal_flow"}
  bar.style.horizontal_spacing = 8
  bar.drag_target = window
  bar.add{type = "label", caption = {"entity-name." .. BOX}, style = "frame_title", ignored_by_interaction = true}
  local handle = bar.add{type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true}
  handle.style.horizontally_stretchable = true
  handle.style.height = 24
  bar.add{type = "sprite-button", style = "close_button", sprite = "utility/close", tooltip = {"gui.close-instruction"},
    tags = {planter_window = "close"}}

  local content = window.add{type = "frame", name = "content", direction = "vertical", style = "inside_shallow_frame_with_padding"}
  local line = content.add{type = "flow", name = "status", direction = "horizontal"}
  line.style.vertical_align = "center"
  line.style.bottom_margin = 4
  line.add{type = "sprite", name = "light"}
  line.add{type = "label", name = "label"}
  local preview = content.add{type = "frame", style = "deep_frame_in_shallow_frame"}.add{type = "entity-preview", style = "wide_entity_button"}
  preview.entity = box
  local label = content.add{type = "label", name = "planting", style = "semibold_label"}
  label.style.top_margin, label.style.bottom_margin = 8, 4
  local slots = content.add{type = "frame", name = "slots", style = "slot_button_deep_frame"}
  local choices = slots.add{type = "table", name = "choices", column_count = 10, style = "filter_slot_table"}
  for i, name in ipairs(plantings) do
    choices.add{type = "sprite-button", style = "slot_button", sprite = "solarpunk-planting-" .. name, tooltip = name_of(i),
      tags = {planter_window = "choose", planting = i}}
  end

  storage.planter_windows = storage.planter_windows or {}
  storage.planter_windows[player.index] = box
  refresh(box)
  show_status(window, box)
  window.force_auto_center()
  player.opened = window
end

local lib = {}

-- The next version's window may look different.
function lib.on_configuration_changed()
  for _, player in pairs(game.players) do close(player) end
end

lib.events =
{
  [BOX .. "-open"] = function(event)
    local player = game.get_player(event.player_index)
    local box = pointed_at(player)
    if box then open(player, box) end
  end,

  [BOX .. "-copy"] = function(event)
    local player = game.get_player(event.player_index)
    if not player.selected then return end
    local box = pointed_at(player)
    storage.copied_plantings = storage.copied_plantings or {}
    storage.copied_plantings[player.index] = box and planting.get(box) -- copying anything else forgets it, as in the game
    if box then player.play_sound{path = "utility/entity_settings_copied"} end
  end,

  [BOX .. "-paste"] = function(event)
    local copied = storage.copied_plantings and storage.copied_plantings[event.player_index]
    if not copied then return end
    local player = game.get_player(event.player_index)
    local box = pointed_at(player)
    if not box then return end
    planting.set(box, copied)
    refresh(box)
    player.play_sound{path = "utility/entity_settings_pasted"}
  end,

  [defines.events.on_gui_click] = function(event)
    local tags = event.element.tags
    if not tags.planter_window then return end
    local player = game.get_player(event.player_index)
    local box = storage.planter_windows and storage.planter_windows[player.index]
    if tags.planter_window == "close" or not (box and box.valid and reaches(player, box)) then
      close(player)
    else
      planting.set(box, tags.planting)
      refresh(box)
    end
  end,

  [defines.events.on_gui_closed] = function(event)
    if event.element and event.element.valid and event.element.name == WINDOW then close(game.get_player(event.player_index)) end
  end,

  [defines.events.on_player_removed] = function(event)
    if storage.planter_windows then storage.planter_windows[event.player_index] = nil end
    if storage.copied_plantings then storage.copied_plantings[event.player_index] = nil end
  end,
}

-- Like the game's own windows, it closes when its box is gone or out of reach. A player who dies or
-- leaves gets no on_gui_closed, so this catches them too.
lib.on_nth_tick =
{
  [CHECK_TICKS] = function()
    if not (storage.planter_windows and next(storage.planter_windows)) then return end
    for index, box in pairs(storage.planter_windows) do
      local player = game.get_player(index)
      if not (player.connected and box.valid and player.opened == player.gui.screen[WINDOW] and reaches(player, box)) then
        close(player)
      else
        show_status(player.gui.screen[WINDOW], box)
      end
    end
  end,
}

return lib
