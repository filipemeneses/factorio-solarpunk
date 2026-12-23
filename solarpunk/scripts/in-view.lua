-- in_view(tick, surface_index, position): whether a player may see this place now. For drawing that moves
-- every tick, such as swinging cables and falling water: where nobody looks, it can be left out.
--
-- Only for looks. What is drawn once and stays, or what changes the game, must not depend on it.
-- The view is taken half as large again as the screen, so nothing starts at its edge.
--
-- The list is made afresh in every tick that asks, only from what all computers in a multiplayer game
-- agree on. So it needs no place in storage.

local views, count, made = {}, 0, -1

local function look()
  count = 0
  for _, player in pairs(game.connected_players) do
    if player.render_mode ~= defines.render_mode.chart then
      count = count + 1
      local view = views[count] or {}
      views[count] = view
      local at, screen, zoom = player.position, player.display_resolution, player.zoom
      view.surface, view.x, view.y = player.surface_index, at.x, at.y
      -- 32 pixels a tile, half a screen each way, half as much again, and 10 tiles for what is large.
      view.wide, view.high = screen.width / zoom / 64 * 1.5 + 10, screen.height / zoom / 64 * 1.5 + 10
      if player.controller_type == defines.controllers.cutscene then -- its camera moves by itself
        view.wide, view.high = math.huge, math.huge
      end
    end
  end
end

local function in_view(tick, surface_index, position)
  if storage.always_in_view then return true end
  if made ~= tick then
    made = tick
    look()
  end
  local x, y = position.x, position.y
  for i = 1, count do
    local view = views[i]
    if view.surface == surface_index and math.abs(view.x - x) < view.wide and math.abs(view.y - y) < view.high then
      return true
    end
  end
  return false
end

return setmetatable({
  -- For tests, trailers and screenshots, where no player looks: draws everything, everywhere.
  add_remote_interface = function()
    remote.add_interface("solarpunk-view", {always = function(on) storage.always_in_view = on or nil end})
  end,
}, {__call = function(_, ...) return in_view(...) end})
