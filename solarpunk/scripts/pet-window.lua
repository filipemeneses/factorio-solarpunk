-- The window of a player's own pet: cat or dog, coat, name, whether it follows, and the switch that turns all pets off for them.
-- A click on the pet opens it, and so does the shortcut, from anywhere. The first click makes a stray theirs. A click on
-- somebody else's pet says its name and lets it speak.
--
-- A pet is no entity, so the game knows nothing of such a click. The script waits a tick: if the game opened something, that
-- was meant.

local pets = require("scripts.pets")
local looks = require("scripts.pet-looks")

local WINDOW, SHORTCUT, SETTING = "solarpunk-pet", "solarpunk-pet", "solarpunk-pets"
local LONGEST = 60 -- bytes in a name: 60 plain letters, or 20 Chinese ones

-- storage.pet_clicks[player index] = {tick, position}

local function kind_name(animal) return {"solarpunk.pet-" .. animal} end
local function name_of(pet) return pet.name ~= "" and pet.name or kind_name(pet.animal) end

-- storage.pet_windows[player index] = true while theirs is open, so that nothing is looked up for the others
local function close(player)
  if storage.pet_windows then storage.pet_windows[player.index] = nil end
  local window = player.gui.screen[WINDOW]
  if window then window.destroy() end
end

local function aim_camera(camera, pet)
  camera.position = {pet.x, pet.y + (pet.seat and pet.seat.dy or 0) - 0.25}
  if camera.surface_index ~= pet.surface.index then camera.surface_index = pet.surface.index end
end

-- Marks what is chosen.
local function refresh(player)
  local window, pet = player.gui.screen[WINDOW], pets.get(player.index)
  if not (window and pet) then return end
  local on = pets.is_on(player)
  window.bar.title.caption = name_of(pet)
  local content = window.content
  content.view.visible = on
  for _, button in pairs(content.look.animals.children) do button.toggled = button.tags.animal == pet.animal end
  for _, button in pairs(content.look.coats.children) do
    button.toggled = button.tags.coat == pet.coat
    button.sprite = "solarpunk-pet-" .. pet.animal .. "-" .. button.tags.coat
  end
  content.follow.state, content.wander.state = pet.follows, not pet.follows
  content.show.state = on
  for _, part in pairs{content.look, content.naming, content.follow, content.wander} do part.visible = on end
end

local function open(player)
  local pet = pets.get(player.index)
  close(player)
  local window = player.gui.screen.add{type = "frame", name = WINDOW, direction = "vertical"}
  storage.pet_windows = storage.pet_windows or {}
  storage.pet_windows[player.index] = true

  local bar = window.add{type = "flow", name = "bar", style = "horizontal_flow"}
  bar.style.horizontal_spacing = 8
  bar.drag_target = window
  local title = bar.add{type = "label", name = "title", style = "frame_title", ignored_by_interaction = true}
  title.style.maximal_width = 240
  local handle = bar.add{type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true}
  handle.style.horizontally_stretchable = true
  handle.style.height = 24
  bar.add{type = "sprite-button", style = "close_button", sprite = "utility/close", tooltip = {"gui.close-instruction"}, tags = {[WINDOW] = "close"}}

  local content = window.add{type = "frame", name = "content", direction = "vertical", style = "inside_shallow_frame_with_padding"}
  local view = content.add{type = "frame", name = "view", style = "deep_frame_in_shallow_frame"}
  local camera = view.add{type = "camera", name = "camera", position = {pet.x, pet.y}, surface_index = pet.surface.index, zoom = 3}
  camera.style.width, camera.style.height = 320, 160

  local naming = content.add{type = "flow", name = "naming", direction = "horizontal"}
  naming.style.vertical_align, naming.style.top_margin = "center", 8
  naming.add{type = "label", caption = {"solarpunk.pet-name"}, style = "semibold_label"}
  local field = naming.add{type = "textfield", name = "field", text = pet.name, tags = {[WINDOW] = "name"}, lose_focus_on_confirm = true}
  field.style.horizontally_stretchable, field.style.maximal_width = true, 0

  local look = content.add{type = "flow", name = "look", direction = "vertical"}
  look.style.top_margin, look.style.vertical_spacing = 8, 8
  local animals = look.add{type = "flow", name = "animals", direction = "horizontal"}
  for _, animal in ipairs(looks.animals) do
    local button = animals.add{type = "button", caption = kind_name(animal), auto_toggle = false, tags = {[WINDOW] = "animal", animal = animal}}
    button.style.horizontally_stretchable = true
  end
  local coats = look.add{type = "table", name = "coats", column_count = #looks.coats, style = "filter_slot_table"}
  for _, coat in ipairs(looks.coats) do
    coats.add{type = "sprite-button", style = "slot_button", tooltip = {"solarpunk.pet-coat-" .. coat}, tags = {[WINDOW] = "coat", coat = coat}}
  end

  local follow = content.add{type = "radiobutton", name = "follow", caption = {"solarpunk.pet-follow"}, state = false, tags = {[WINDOW] = "follow"}}
  follow.style.top_margin = 8
  content.add{type = "radiobutton", name = "wander", caption = {"solarpunk.pet-wander"}, tooltip = {"solarpunk.pet-wander-tip"}, state = false, tags = {[WINDOW] = "wander"}}
  local line = content.add{type = "line", direction = "horizontal"}
  line.style.top_margin, line.style.bottom_margin = 4, 4
  content.add{type = "checkbox", name = "show", caption = {"mod-setting-name." .. SETTING}, tooltip = {"solarpunk.pet-show-tip"}, state = true, tags = {[WINDOW] = "show"}}

  refresh(player)
  if pet.body then aim_camera(camera, pet) end
  window.force_auto_center()
  player.opened = window
end

local function answer_clicks(event)
  local clicks = storage.pet_clicks
  if not clicks then return end
  for index, click in pairs(clicks) do
    if event.tick > click.tick then
      clicks[index] = nil
      local player = game.get_player(index)
      if player and player.connected and player.opened == nil then
        local pet, key = pets.at(player, click.position)
        if pet then
          pets.speak(pet, player)
          if key == index then
            pets.claim(player, pet)
            open(player)
          elseif pet.claimed then
            player.create_local_flying_text{text = name_of(pet), position = {pet.x, pet.y - 1}}
          end
        end
      end
    end
  end
  if not next(clicks) then storage.pet_clicks = nil end
end

local DOES =
{
  close = function(player) close(player) end,
  animal = function(_, pet, tags) pets.set_looks(pet, tags.animal, pet.coat) end,
  coat = function(_, pet, tags) pets.set_looks(pet, pet.animal, tags.coat) end,
}

local function click(index, position)
  storage.pet_clicks = storage.pet_clicks or {}
  storage.pet_clicks[index] = {tick = game.tick, position = position}
end

local lib = {}

lib.add_remote_interface = function()
  remote.add_interface("solarpunk-pet-window", {click = click}) -- for tests, which have no mouse
end

function lib.on_configuration_changed()
  for _, player in pairs(game.players) do close(player) end
end

lib.events =
{
  ["solarpunk-pet-open"] = function(event)
    local player = game.get_player(event.player_index)
    if event.in_gui or not (storage.pets and next(storage.pets)) or player.opened or not player.is_cursor_empty() then return end
    click(event.player_index, event.cursor_position)
  end,

  [defines.events.on_tick] = answer_clicks,

  [defines.events.on_lua_shortcut] = function(event)
    if event.prototype_name ~= SHORTCUT then return end
    local player = game.get_player(event.player_index)
    local pet = pets.get(event.player_index)
    if player.gui.screen[WINDOW] then close(player) elseif pet and pet.claimed then open(player) end
  end,

  [defines.events.on_gui_click] = function(event)
    if not event.element.valid then return end -- it closed another of our windows (scripts share this event)
    local tags = event.element.tags
    local act = DOES[tags[WINDOW]]
    if not act then return end
    local player = game.get_player(event.player_index)
    local pet = pets.get(event.player_index)
    if not pet then return close(player) end
    act(player, pet, tags)
    refresh(player)
  end,

  [defines.events.on_gui_checked_state_changed] = function(event)
    local what = event.element.tags[WINDOW]
    if not what then return end
    local player = game.get_player(event.player_index)
    local pet = pets.get(event.player_index)
    if not pet then return close(player) end
    if what == "show" then
      settings.get_player_settings(player)[SETTING] = {value = event.element.state}
    else
      pets.set_follows(pet, what == "follow")
    end
    refresh(player)
  end,

  [defines.events.on_gui_text_changed] = function(event)
    if event.element.tags[WINDOW] ~= "name" then return end
    local pet = pets.get(event.player_index)
    if not pet then return end
    local name = event.element.text
    if #name > LONGEST then name = name:sub(1, LONGEST):gsub("[\192-\255][\128-\191]*$", "") end -- never half a letter
    pet.name = name
    refresh(game.get_player(event.player_index))
  end,

  [defines.events.on_gui_closed] = function(event)
    if event.element and event.element.valid and event.element.name == WINDOW then close(game.get_player(event.player_index)) end
  end,

  [defines.events.on_runtime_mod_setting_changed] = function(event)
    if event.setting == SETTING and event.player_index then refresh(game.get_player(event.player_index)) end
  end,
}

-- The picture in the window keeps up with the pet.
lib.on_nth_tick =
{
  [2] = function()
    for index in pairs(storage.pet_windows or {}) do
      local player, pet = game.get_player(index), pets.get(index)
      local window = player and player.gui.screen[WINDOW]
      if not window then storage.pet_windows[index] = nil
      elseif pet and pet.body then aim_camera(window.content.view.camera, pet) end
    end
  end,
}

return lib
