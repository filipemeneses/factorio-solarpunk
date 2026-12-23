-- Frogs that call at night where a garden meets water, or a garden pond with lilies. The gardens' other voices need no script
-- (prototypes/base/garden-tiles.lua), but a tile can't tell that water is near.
--
-- Nothing is searched for or remembered in the world. Once a second, a few random spots round each player are
-- looked at, and a frog calls if one is garden with water beside it. So a long shore croaks more often than a
-- short one, and the cost is the same for any base. Only players on surfaces with Nauvis's air pressure hear them.

local shape = require("scripts.pond-shape")

local SOUND = "solarpunk-garden-frog"
local GARDEN = {
  ["solarpunk-garden-grass"] = true, ["solarpunk-flower-meadow"] = true, ["solarpunk-cottage-garden"] = true,
  ["solarpunk-flower-garden"] = true, ["solarpunk-flower-carpet"] = true,
}
local PRESSURE = 1000   -- Nauvis's
local DARK = 0.3        -- darkness: the last day birds stop at this much
local LOOK_TICKS = 60
local DARTS = 4         -- spots tried for each player each time
local REACH = {x = 26, y = 18} -- tiles from a player
local SHORE = 3         -- tiles from garden to water
local POND = "solarpunk-garden-pond"
local REST = {4, 12}    -- seconds a player hears no other frog

local random = math.random

-- The water beside the garden at this spot, or nil if either is missing.
local function water_by(surface, x, y)
  local tile = surface.get_tile(x, y)
  if not (tile.valid and GARDEN[tile.name]) then return end
  local water = surface.find_tiles_filtered{position = {x, y}, radius = SHORE, collision_mask = "water_tile", limit = 1}[1]
  if water then return {x = water.position.x + 0.5, y = water.position.y + 0.5} end
  -- A garden pond is a building: the game sees no water in it.
  local around = {{x - SHORE, y - SHORE}, {x + SHORE, y + SHORE}}
  local pond = surface.find_entities_filtered{name = POND, area = around, limit = 1}[1]
  return pond and shape.get_look(pond) > 1 and {x = pond.position.x, y = pond.position.y} or nil
end

-- storage.frogs[player index] = the tick from which that player may hear another
local function look(event)
  for _, player in pairs(game.connected_players) do
    local surface = player.surface
    local quiet = storage.frogs and storage.frogs[player.index]
    if surface.darkness > DARK and not (quiet and event.tick < quiet) and not surface.platform
      and player.render_mode ~= defines.render_mode.chart and surface.get_property("pressure") == PRESSURE then
      local at = player.position
      for _ = 1, DARTS do
        local spot = water_by(surface, at.x + (random() * 2 - 1) * REACH.x, at.y + (random() * 2 - 1) * REACH.y)
        if spot then
          player.play_sound{path = SOUND, position = spot}
          storage.frogs = storage.frogs or {}
          storage.frogs[player.index] = event.tick + random(REST[1] * 60, REST[2] * 60)
          break
        end
      end
    end
  end
end

return {
  water_by = water_by, -- for the tests
  events = {
    [defines.events.on_player_removed] = function(event)
      if storage.frogs then storage.frogs[event.player_index] = nil end
    end,
  },
  on_nth_tick = {[LOOK_TICKS] = look},
}
