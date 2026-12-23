-- A click that closes one of the mod's windows also reaches the handlers of its other windows, which then find a
-- button that no longer exists. Up to 0.0.29 the X of a planter box stopped the game that way.
-- Nothing can click without graphics, so the click goes to the mod's own handlers with a stand-in player and button.

return function(say, expect)
  -- Everything that listens to on_gui_click, in the order of control.lua.
  local libraries = {}
  for i, name in ipairs{"planter-window", "pond-window", "pet-window", "paint-brush", "timber-signpost"} do
    libraries[i] = {name = name, click = require("__solarpunk__/scripts/" .. name).events[defines.events.on_gui_click]}
  end

  -- Like a LuaGuiElement: once destroyed, only `valid` may be read.
  local function button(tags)
    local there = true
    local element = setmetatable({}, {__index = function(_, key)
      if key == "valid" then return there end
      if not there then error("LuaGuiElement API call when LuaGuiElement was invalid.") end
      return key == "tags" and tags or nil
    end})
    return element, function() there = false end
  end

  local function click(window, tags)
    local element, destroy = button(tags)
    local screen = {}
    screen[window] = {destroy = function() destroy() screen[window] = nil end}
    local player = {index = 1, gui = {screen = screen}}
    local real = game
    game = {get_player = function() return player end}
    for _, library in ipairs(libraries) do
      local ok, problem = pcall(library.click, {element = element, player_index = 1})
      expect(ok, "a click on", window, tags[window], "stops the game in", library.name, problem)
    end
    game = real
    expect(not screen[window] and not element.valid, window, "stays open after", tags[window])
  end

  return {windows = {
    function()
      for _, library in ipairs(libraries) do expect(library.click, library.name, "no longer listens to clicks") end
      click("solarpunk-planter-window", {["solarpunk-planter-window"] = "close"})
      click("solarpunk-pond-window", {["solarpunk-pond-window"] = "close"})
      click("solarpunk-pet", {["solarpunk-pet"] = "close"})
      -- A choice for a building that is gone closes the window too.
      click("solarpunk-planter-window", {["solarpunk-planter-window"] = "choose", index = 1})
      click("solarpunk-pond-window", {["solarpunk-pond-window"] = "choose", index = 1})
    end,
  }}
end
