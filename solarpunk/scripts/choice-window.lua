-- The window of a building whose look the player picks (scripts/choice.lua) as they would pick a recipe, and
-- copying and pasting that choice from one to another. It works on ghosts too. It also says how the building is
-- doing (its custom status), as an assembling machine's window does.
--
-- options:
--   entity: its name. The prototype adds the custom inputs ENTITY-open, -copy and -paste
--   entities: the names of all its prototypes, if it has one for each choice. choice.set then gives the new entity
--   leaves(player, position): true for a click that is not for this window. Optional
--   window: the window's name
--   choice: from scripts/choice.lua
--   prefix: of the choices' sprites ("solarpunk-" .. prefix .. name) and names ({"solarpunk." .. prefix .. name})
--   name_of(name), sprite_of(name): a choice's translated name and its sprite, where they are not those. Optional
--   windows, copied: where storage keeps the open windows and what each player copied
return function(options)

local ENTITY, WINDOW, WINDOWS, COPIED = options.entity, options.window, options.windows, options.copied
local choice, prefix = options.choice, options.prefix
local CHECK_TICKS = 15
local OURS = {}
for _, name in pairs(options.entities or {ENTITY}) do OURS[name] = true end

local function name_of(index)
  local name = choice.names[index]
  return options.name_of and options.name_of(name) or {"solarpunk." .. prefix .. name}
end

local function reaches(player, entity)
  return player.force == entity.force and (player.controller_type == defines.controllers.remote or player.can_reach_entity(entity))
end

-- The building or ghost under the player's empty hand.
local function pointed_at(player)
  local entity = player.is_cursor_empty() and player.selected
  if entity and (OURS[entity.name] or entity.type == "entity-ghost" and OURS[entity.ghost_name]) and reaches(player, entity) then
    return entity
  end
end

local function close(player)
  if storage[WINDOWS] then storage[WINDOWS][player.index] = nil end
  local window = player.gui.screen[WINDOW]
  if window then window.destroy() end
end

-- Marks the building's choice in every window open on it, as two players may look at the same one.
local function refresh(entity)
  local current = choice.get(entity)
  for index, shown in pairs(storage[WINDOWS] or {}) do
    local window = shown == entity and game.get_player(index).gui.screen[WINDOW]
    if window then
      window.content.choice.caption = name_of(current)
      for i, button in ipairs(window.content.slots.choices.children) do button.toggled = i == current end
    end
  end
end

-- Gives the building its new look. Where that takes another entity, every window open on the old one goes over to it.
local function choose(entity, index)
  local watching = {}
  for i, shown in pairs(storage[WINDOWS] or {}) do
    if shown == entity then watching[#watching + 1] = i end
  end
  local now = choice.set(entity, index) or entity
  if not now.valid then return end
  if now ~= entity then
    for _, i in pairs(watching) do
      storage[WINDOWS][i] = now
      local window = game.get_player(i).gui.screen[WINDOW]
      if window then window.content.preview.shown.entity = now end
    end
  end
  refresh(now)
end

local LIGHTS = {[defines.entity_status_diode.green] = "utility/status_working", [defines.entity_status_diode.yellow] = "utility/status_yellow"}
local function show_status(window, entity)
  local line, status = window.content.status, entity.type ~= "entity-ghost" and entity.custom_status
  line.visible = status and true or false
  if not status then return end
  line.light.sprite = LIGHTS[status.diode]
  line.label.caption = status.label
end

local function open(player, entity)
  close(player)
  local window = player.gui.screen.add{type = "frame", name = WINDOW, direction = "vertical"}

  local bar = window.add{type = "flow", style = "horizontal_flow"}
  bar.style.horizontal_spacing = 8
  bar.drag_target = window
  bar.add{type = "label", caption = prototypes.entity[ENTITY].localised_name, style = "frame_title", ignored_by_interaction = true}
  local handle = bar.add{type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true}
  handle.style.horizontally_stretchable = true
  handle.style.height = 24
  bar.add{type = "sprite-button", style = "close_button", sprite = "utility/close", tooltip = {"gui.close-instruction"},
    tags = {[WINDOW] = "close"}}

  local content = window.add{type = "frame", name = "content", direction = "vertical", style = "inside_shallow_frame_with_padding"}
  local line = content.add{type = "flow", name = "status", direction = "horizontal"}
  line.style.vertical_align = "center"
  line.style.bottom_margin = 4
  line.add{type = "sprite", name = "light"}
  line.add{type = "label", name = "label"}
  local preview = content.add{type = "frame", name = "preview", style = "deep_frame_in_shallow_frame"}.add{type = "entity-preview", name = "shown", style = "wide_entity_button"}
  preview.entity = entity
  local label = content.add{type = "label", name = "choice", style = "semibold_label"}
  label.style.top_margin, label.style.bottom_margin = 8, 4
  local slots = content.add{type = "frame", name = "slots", style = "slot_button_deep_frame"}
  local choices = slots.add{type = "table", name = "choices", column_count = 10, style = "filter_slot_table"}
  for i, name in ipairs(choice.names) do
    local sprite = options.sprite_of and options.sprite_of(name) or "solarpunk-" .. prefix .. name
    choices.add{type = "sprite-button", style = "slot_button", sprite = sprite, tooltip = name_of(i),
      tags = {[WINDOW] = "choose", index = i}}
  end

  storage[WINDOWS] = storage[WINDOWS] or {}
  storage[WINDOWS][player.index] = entity
  refresh(entity)
  show_status(window, entity)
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
  [ENTITY .. "-open"] = function(event)
    local player = game.get_player(event.player_index)
    local entity = pointed_at(player)
    if entity and not (options.leaves and options.leaves(player, event.cursor_position)) then open(player, entity) end
  end,

  [ENTITY .. "-copy"] = function(event)
    local player = game.get_player(event.player_index)
    if not player.selected then return end
    local entity = pointed_at(player)
    storage[COPIED] = storage[COPIED] or {}
    storage[COPIED][player.index] = entity and choice.get(entity) -- copying anything else forgets it, as in the game
    if entity then player.play_sound{path = "utility/entity_settings_copied"} end
  end,

  [ENTITY .. "-paste"] = function(event)
    local copied = storage[COPIED] and storage[COPIED][event.player_index]
    if not copied then return end
    local player = game.get_player(event.player_index)
    local entity = pointed_at(player)
    if not entity then return end
    choose(entity, copied)
    player.play_sound{path = "utility/entity_settings_pasted"}
  end,

  [defines.events.on_gui_click] = function(event)
    if not event.element.valid then return end -- it closed another of our windows (scripts share this event)
    local tags = event.element.tags
    if not tags[WINDOW] then return end
    local player = game.get_player(event.player_index)
    local entity = storage[WINDOWS] and storage[WINDOWS][player.index]
    if tags[WINDOW] == "close" or not (entity and entity.valid and reaches(player, entity)) then
      close(player)
    else
      choose(entity, tags.index)
    end
  end,

  [defines.events.on_gui_closed] = function(event)
    if event.element and event.element.valid and event.element.name == WINDOW then close(game.get_player(event.player_index)) end
  end,

  [defines.events.on_player_removed] = function(event)
    if storage[WINDOWS] then storage[WINDOWS][event.player_index] = nil end
    if storage[COPIED] then storage[COPIED][event.player_index] = nil end
  end,
}

-- Like the game's own windows, it closes when its building is gone or out of reach. A player who dies or
-- leaves gets no on_gui_closed, so this catches them too.
lib.on_nth_tick =
{
  [CHECK_TICKS] = function()
    if not (storage[WINDOWS] and next(storage[WINDOWS])) then return end
    for index, entity in pairs(storage[WINDOWS]) do
      local player = game.get_player(index)
      if not (player.connected and entity.valid and player.opened == player.gui.screen[WINDOW] and reaches(player, entity)) then
        close(player)
      else
        show_status(player.gui.screen[WINDOW], entity)
      end
    end
  end,
}

return lib

end
