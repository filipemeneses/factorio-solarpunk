-- Gardens grow. In clean air (scripts/clean-air.lua) garden grass turns by itself into the richer
-- garden tiles, a tier at a time, and in dirty air it waits. Nothing ever shrinks back.
--
-- A tile rarely blooms alone, but quickly beside one that already has, so flowers start in a few
-- spots and spread in patches. Each tier takes three times as long as the one before. A 16x16 lawn is
-- mostly meadow after half an hour, cottage garden after 2 hours, flower garden after 5 and flower
-- carpet after 13 or so, and a mix of tiers in between.
--
-- The work goes by plots, the quarters of a chunk: one plot per update, and none more often than it
-- needs. A plot grows as fast however often it comes up, as each visit makes up for the time since
-- the last. (Only past a few hundred chunks of garden is a round long enough to slow it a little.)

local clean_air_limit = require("scripts.clean-air")
local queue = require("scripts.queue")

local TIERS = {
  "solarpunk-garden-grass", "solarpunk-flower-meadow", "solarpunk-cottage-garden",
  "solarpunk-flower-garden", "solarpunk-flower-carpet",
}
local TOP = #TIERS
-- Seconds, on average, for a tile of each tier to become the next: alone, and for each side that
-- touches a richer tile.
local ALONE = {21600, 64800, 194400, 583200}
local BESIDE = {450, 1350, 4050, 12150}

local PLOT = 16
local UPDATE_TICKS = 10
local VISIT_TICKS = 600
local SPEED = "solarpunk-garden-growth-speed"

local GROWS = {}
for tier = 1, TOP - 1 do GROWS[TIERS[tier]] = true end

local function add_plot(surface_index, x, y)
  storage.gardens = storage.gardens or queue.new()
  queue.add(storage.gardens, surface_index .. ":" .. x .. ":" .. y,
    {surface = surface_index, x = x, y = y, tick = game.tick})
end

local function add_tile(surface_index, position)
  add_plot(surface_index, math.floor(position.x / PLOT), math.floor(position.y / PLOT))
end

-- One plot's growth. Tiles are looked up in a grid of the plot and the row of tiles round it, W wide.
local W = PLOT + 2
local function visit(record)
  local surface = game.surfaces[record.surface]
  if not surface then return false end
  local tick, speed = game.tick, settings.global[SPEED].value
  if tick - record.tick < math.max(60, VISIT_TICKS / math.max(speed, 1)) then return end
  local seconds = (tick - record.tick) / 60 * speed
  record.tick = tick
  local left, top = record.x * PLOT, record.y * PLOT
  if seconds == 0 or surface.get_pollution({left, top}) > clean_air_limit() then return end

  local area = {{left - 1, top - 1}, {left + PLOT + 1, top + PLOT + 1}}
  local grid, growing = {}, {}
  for tier = 1, TOP do
    for _, tile in pairs(surface.find_tiles_filtered{area = area, name = TIERS[tier]}) do
      local p = tile.position
      local x, y = p.x - left + 1, p.y - top + 1
      grid[y * W + x] = tier
      if tier < TOP and x >= 1 and x <= PLOT and y >= 1 and y <= PLOT then growing[#growing + 1] = y * W + x end
    end
  end
  if not growing[1] then return false end

  local grown = {}
  for _, at in pairs(growing) do
    local tier = grid[at]
    local rate = 1 / ALONE[tier]
    for _, side in pairs({-W, W, -1, 1}) do
      if (grid[at + side] or 0) > tier then rate = rate + 1 / BESIDE[tier] end
    end
    if math.random() < 1 - math.exp(-rate * seconds) then
      local x = at % W
      grown[#grown + 1] = {name = TIERS[tier + 1], position = {left + x - 1, top + (at - x) / W - 1}}
    end
  end
  -- No tile correction (garden tiles border anything), and nothing standing on the garden moves.
  if grown[1] then surface.set_tiles(grown, false, false, false, true) end
end

-- Finds the gardens in the world: when the mod is added or changed.
local function find_gardens()
  local names = {}
  for name in pairs(GROWS) do names[#names + 1] = name end
  for _, surface in pairs(game.surfaces) do
    local seen = {}
    for _, tile in pairs(surface.find_tiles_filtered{name = names}) do
      local p = tile.position
      local x, y = math.floor(p.x / PLOT), math.floor(p.y / PLOT)
      local key = x .. ":" .. y
      if not seen[key] then
        seen[key] = true
        add_plot(surface.index, x, y)
      end
    end
  end
end

local function built_tiles(event)
  if not GROWS[event.tile.name] then return end
  for _, tile in pairs(event.tiles) do add_tile(event.surface_index, tile.position) end
end

return {
  -- For scenarios and other mods, which can't change our setting themselves: 0 to 100, 1 is normal.
  add_remote_interface = function()
    remote.add_interface("solarpunk-gardens", {
      set_growth_speed = function(speed) settings.global[SPEED] = {value = speed} end,
    })
  end,
  on_init = find_gardens,
  on_configuration_changed = find_gardens,
  events = {
    [defines.events.on_player_built_tile] = built_tiles,
    [defines.events.on_robot_built_tile] = built_tiles,
    [defines.events.script_raised_set_tiles] = function(event)
      for _, tile in pairs(event.tiles) do
        if GROWS[tile.name] then add_tile(event.surface_index, tile.position) end
      end
    end,
  },
  on_nth_tick = {
    [UPDATE_TICKS] = function()
      if storage.gardens then queue.step(storage.gardens, 1, visit) end
    end,
  },
}
