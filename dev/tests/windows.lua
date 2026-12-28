-- Every window of the mod, opened for real and with everything in it pressed. Each press goes to every script that listens,
-- in the game's order: up to 0.0.29 the X of a planter box stopped the game, as the pond's script got the click too and found
-- the button gone.
--
-- A test run has a player with a real screen, but nothing can click there. So this loads the mod's own scripts a second time,
-- with this mod's storage, and hands them the events. Scripts that listen to clicks are found by themselves. One that no
-- entry of OPENERS can open fails the test, so a new window can't be forgotten.

local WINDOWS = {"screen", "relative", "left", "top", "center"} -- where a window may be

-- The libraries of the mod's control.lua, in its order. They are caught on their way to the game's event handler.
local libraries = {}
local handler = require("__core__/lualib/event_handler")
local add_libraries, add_lib = handler.add_libraries, handler.add_lib
handler.add_lib = function(lib) libraries[#libraries + 1] = lib end
handler.add_libraries = function(libs) for _, lib in ipairs(libs) do handler.add_lib(lib) end end
require("__solarpunk__/control")
handler.add_libraries, handler.add_lib = add_libraries, add_lib

return function(say, expect, lab_surface)
  local e = defines.events
  local player, surface, at, thing, pets
  local presses = 0

  local listeners = {} -- event id = its handlers, in order
  for _, id in pairs{e.on_gui_click, e.on_gui_checked_state_changed, e.on_gui_text_changed, e.on_gui_confirmed, e.on_gui_opened, e.on_gui_closed,
                     e.on_gui_selection_state_changed, e.on_gui_value_changed, e.on_gui_elem_changed, e.on_gui_switch_state_changed} do
    listeners[id] = {}
    for _, lib in ipairs(libraries) do listeners[id][#listeners[id] + 1] = lib.events and lib.events[id] end
  end

  local function where(run)
    local info = debug.getinfo(run, "S")
    return info.short_src .. ":" .. info.linedefined
  end

  local function send(id, event, what)
    event.name, event.tick, event.player_index = id, game.tick, player.index
    for _, run in ipairs(listeners[id]) do
      local ok, problem = xpcall(run, debug.traceback, event)
      expect(ok, what, "stops the game in", where(run), problem)
    end
  end

  -- How to open each window, by an event that only its script listens to: `make` what it is about, `open` it, `remove` it.
  local function building(name)
    return {
      make = function() return surface.create_entity{name = name, position = at, force = player.force, raise_built = true} end,
      open = function(lib)
        player.update_selected_entity(thing.position)
        lib.events[name .. "-open"]{player_index = player.index, tick = game.tick}
      end,
      remove = function() thing.destroy() end,
      closes_itself = true, -- when the building is gone. The game closes a signpost's window, and a pet stays
    }
  end
  local OPENERS =
  {
    ["solarpunk-planter-box-open"] = building("solarpunk-planter-box"),
    ["solarpunk-garden-pond-open"] = building("solarpunk-garden-pond"),
    ["solarpunk-topiary-open"] = building("solarpunk-topiary"),
    ["solarpunk-timber-bench-open"] = building("solarpunk-timber-bench"),
    ["solarpunk-garden-clutter-open"] = building("solarpunk-garden-clutter"),
    ["solarpunk-scrap-figures-open"] = building("solarpunk-scrap-figures"),
    ["solarpunk-pet-open"] =
    {
      make = function()
        pets.add(player.index, {animal = "cat", coat = "ginger", surface = surface.index, position = {x = at.x, y = at.y}})
        return {valid = true}
      end,
      open = function(lib) lib.events[e.on_lua_shortcut]{prototype_name = "solarpunk-pet", player_index = player.index, tick = game.tick} end,
      remove = function() pets.remove(player.index) end,
    },
    [e.on_player_reverse_selected_area] = -- the paint brush: its colours show while it is in the hand, so Esc changes nothing
    {
      make = function()
        player.cursor_stack.set_stack("solarpunk-paint-brush")
        return {valid = true}
      end,
      open = function(lib) lib.events[e.on_player_cursor_stack_changed]{player_index = player.index, tick = game.tick} end,
      remove = function() player.cursor_stack.clear() end,
      put_away = function(lib)
        player.cursor_stack.clear()
        lib.events[e.on_player_cursor_stack_changed]{player_index = player.index, tick = game.tick}
      end,
    },
    [e.on_player_flipped_entity] = -- the signpost
    {
      make = function()
        for _ = 1, 3 do surface.create_entity{name = "solarpunk-timber-signpost", position = at, force = player.force, raise_built = true} end
        player.insert{name = "solarpunk-timber-signpost", count = 5}
        return surface.find_entities_filtered{type = "display-panel", position = at, radius = 1}[1]
      end,
      open = function()
        player.opened = thing
        send(e.on_gui_opened, {gui_type = defines.gui_type.entity, entity = thing}, "opening a signpost")
      end,
      remove = function() for _, board in pairs(surface.find_entities_filtered{type = "display-panel", position = at, radius = 1}) do board.destroy() end end,
      closed = function() return {gui_type = defines.gui_type.entity, entity = thing.valid and thing or nil} end,
    },
  }

  if script.active_mods["space-age"] then
    for _, set in ipairs(require("__solarpunk__/prototypes/compat/figure-sets")) do OPENERS[set.name .. "-open"] = building(set.name) end
  end

  -- The window that is open, and the parts of it that the mouse can hit: {path of places in it, element}.
  local function shown()
    for _, place in ipairs(WINDOWS) do
      for _, window in pairs(player.gui[place].children) do
        if window.name:find("^solarpunk") then return window end
      end
    end
  end
  local function parts(element, path, out)
    if not element.ignored_by_interaction and element.enabled and element.visible then out[#out + 1] = path end
    if element.visible then
      for i, child in ipairs(element.children) do
        local further = {table.unpack(path)}
        further[#further + 1] = i
        parts(child, further, out)
      end
    end
    return out
  end
  local function find(window, path)
    for _, i in ipairs(path) do
      window = window and window.children[i]
    end
    return window
  end

  -- What makes one of a row of buttons the chosen one.
  local function is_button(element) return element.type == "button" or element.type == "sprite-button" end
  local function is_choice(element)
    if not is_button(element) then return false end
    for _, other in pairs(element.parent.children) do if is_button(other) and other.toggled then return true end end
    return false
  end

  local function press(element, what)
    presses = presses + 1
    local kind = element.type
    if kind == "checkbox" then element.state = not element.state elseif kind == "radiobutton" then element.state = true end
    send(e.on_gui_click, {element = element, button = defines.mouse_button_type.left, alt = false, control = false, shift = false}, what)
    if (kind == "checkbox" or kind == "radiobutton") and element.valid then
      send(e.on_gui_checked_state_changed, {element = element}, what)
    elseif kind == "textfield" and element.valid then
      for _, text in ipairs{"", "Ze", string.rep("ж", 100)} do
        element.text = text
        send(e.on_gui_text_changed, {element = element, text = text}, what .. " typing " .. #text .. " bytes")
      end
      send(e.on_gui_confirmed, {element = element, text = element.text, alt = false, control = false, shift = false}, what)
    end
  end

  local function clean(opener)
    if thing then opener.remove() end
    player.opened = nil
    local left = shown()
    if left then left.destroy() end
    thing = nil
  end

  local function try(lib, opener)
    local name
    local function open()
      clean(opener)
      thing = opener.make()
      opener.open(lib)
      local window = shown()
      expect(window, name or where(lib.events[e.on_gui_click]), "does not open")
      return window
    end

    local window = open()
    if not window then return end
    name = window.name
    local all = parts(window, {}, {})
    local closers, choices = 0, 0
    for _, path in ipairs(all) do
      -- What is pressed, first as usual, then with the building or pet gone behind its back.
      for _, gone in ipairs{false, true} do
        window = open()
        local element = window and find(window, path)
        if not element then expect(false, name, "is not the same when opened again") return end
        local kind, sprite = element.type, element.type == "sprite-button" and element.sprite or ""
        local tags = helpers.table_to_json(element.tags)
        local what = name .. " " .. kind .. " " .. sprite .. " " .. tags .. (gone and " with nothing left to look at" or "")
        -- An empty part does nothing, so one press is enough.
        if gone and tags == "{}" then break end
        local choice = is_choice(element)
        if gone then opener.remove() end
        press(element, what)
        if sprite == "utility/close" then
          closers = closers + (gone and 0 or 1)
          expect(not shown(), what, "leaves its window open")
        elseif choice and not gone then
          choices = choices + 1
          local now = shown() and find(shown(), path)
          expect(now and now.toggled, what, "is not chosen after a click on it")
        end
      end
    end

    -- Esc or E, or the tool put away.
    window = open()
    if opener.put_away then opener.put_away(lib) else send(e.on_gui_closed, opener.closed and opener.closed() or {gui_type = defines.gui_type.custom, element = window}, name .. " closing with Esc") end
    expect(not shown(), name, "stays after", opener.put_away and "its tool is put away" or "Esc")

    -- The scripts that look now and then whether the window should close.
    for ticks, run in pairs(lib.on_nth_tick or {}) do
      open()
      local ok, problem = xpcall(run, debug.traceback, {tick = game.tick, nth_tick = ticks})
      expect(ok and shown(), name, "does not stay open", problem)
      opener.remove()
      ok, problem = xpcall(run, debug.traceback, {tick = game.tick, nth_tick = ticks})
      expect(ok, name, "stops the game when its building is gone", problem)
      expect(not opener.closes_itself or not shown(), name, "stays open when its building is gone")
    end
    clean(opener)
    say(name .. ":", #all, "parts,", choices, "choices,", closers, "ways to close")
  end

  return {windows = {
    function()
      surface = lab_surface("windows")
      player = game.players[1]
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
    end,

    function()
      player.teleport({0, 0}, surface)
      if not player.character then player.create_character() end
      at = {x = 3, y = 0}
      -- The pets' own functions, which control.lua gives to other mods, but with this mod's storage.
      local real = remote
      remote = {add_interface = function(name, functions) if name == "solarpunk-pets" then pets = functions end end}
      for _, lib in ipairs(libraries) do
        if lib.add_remote_interface then lib.add_remote_interface() end
      end
      remote = real
      -- Only the mod itself may change its settings, so this keeps what is changed here.
      local changed, true_settings = {}, settings
      settings = setmetatable({get_player_settings = function(who)
        return setmetatable({}, {
          __index = function(_, name) return changed[name] or true_settings.get_player_settings(who)[name] end,
          __newindex = function(_, name, value) changed[name] = value end,
        })
      end}, {__index = true_settings})

      local found = 0
      for _, lib in ipairs(libraries) do
        if lib.events and lib.events[e.on_gui_click] then
          local opener
          for event, one in pairs(OPENERS) do if lib.events[event] then opener = one end end
          expect(opener, "a window without an entry in OPENERS of dev/tests/windows.lua:", where(lib.events[e.on_gui_click]))
          if opener then found = found + 1 try(lib, opener) end
        end
      end
      expect(found == table_size(OPENERS), "windows found:", found, "of", table_size(OPENERS))
      settings = true_settings
      say(presses, "presses")
    end,
  }}
end
