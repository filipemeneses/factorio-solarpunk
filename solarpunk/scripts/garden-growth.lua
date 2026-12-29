-- Gardens grow. In clean air garden grass turns by itself into the richer garden tiles, a tier at a time.
-- In dirty air it does so slower, down to not at all (scripts/garden-air.lua). Nothing ever shrinks back.
--
-- A tile rarely blooms alone, but quickly beside one that already has, so flowers start in a few
-- spots and spread in patches. Each tier takes three times as long as the one before. A 16x16 lawn is
-- mostly meadow after half an hour, cottage garden after 2 hours, flower garden after 5 and flower
-- carpet after 13 or so, and a mix of tiers in between.
--
-- The work goes by plots, the quarters of a chunk: one plot per update, and none more often than it
-- needs. A plot grows as fast however often it comes up, as each visit makes up for the time since
-- the last. (Only past a hundred chunks or two of garden is a round long enough to slow it a little: with nine it is 1%.)
--
-- Fertilizer (scripts/fertilizer.lua) gives a plot FEED seconds of growth on top of its own. The plot
-- takes them up over about 200 seconds, not in one jump, so flowers still spread in patches. Dirty
-- air slows that as it slows growth, and the rest waits in the soil.
--
-- Bees (scripts/beehive.lua) make a plot's own growth BEES times as fast while they work it. They don't
-- hurry fertilizer.
--
-- A garden pond with lilies makes the tiles in its reach grow garden.pond_growth times as fast by themselves, on top of
-- what bees add. More ponds in reach add nothing. A plot knows the ponds that reach into it (storage.pond_plots), as
-- they join when they are built (scripts/garden-pond.lua).
--
-- The spore garden of Gleba (prototypes/compat/gleba.lua) is a second family of three tiers, with plots of its own. It lives on what our
-- gardens can't stand: it grows at full speed where the air holds as many spores as our gardens' air may hold dirt, slower where there are
-- fewer, and not at all in air without. It takes none of them. Fertilizer, bees and ponds are nothing to it.

local garden = require("prototypes.base.planter-garden")
local achievements = require("scripts.achievements")
local clean_air_limit = require("scripts.clean-air")
local garden_air = require("scripts.garden-air")
local own_tiles = require("scripts.own-tiles")
local own_turn = require("scripts.own-turn")
local pond_shape = require("scripts.pond-shape")
local queue = require("scripts.queue")

-- tiers: the tiles, each growing into the next. alone, beside: seconds, on average, for a tile of each tier to become the next, alone and
-- for each side that touches a richer tile. speed(surface, position): how fast it grows in the air there, from 1 to 0.
local GARDENS =
{
  tiers = {"solarpunk-garden-grass", "solarpunk-flower-meadow", "solarpunk-cottage-garden", "solarpunk-flower-garden", "solarpunk-flower-carpet"},
  alone = {21600, 64800, 194400, 583200},
  beside = {450, 1350, 4050, 12150},
  speed = garden_air,
}
local SPORES =
{
  tiers = {"solarpunk-spore-garden", "solarpunk-moss-garden", "solarpunk-mushroom-garden"},
  alone = {21600, 64800},
  beside = {450, 1350},
  speed = function(surface, position)
    if not (surface.pollutant_type and surface.pollutant_type.name == "spores") then return 0 end
    local enough = clean_air_limit()
    return storage.clean_air.enabled == false and 1 or math.min(1, surface.get_pollution(position) / enough) -- a map without pollution has no spores either
  end,
}
local FAMILIES = {[""] = GARDENS, ["spores:"] = script.active_mods["space-age"] and SPORES or nil} -- by what their plots' keys begin with

local PLOT = 16
local UPDATE_TICKS = 20
local VISIT_TICKS = 600
local FEED = 600 -- seconds of growth in a bag of fertilizer
local FEED_RATE = 3 -- seconds of it a plot takes up each second
local FEED_PASS = 20 -- and grows by at a time, so what just bloomed spreads too
local BEES = 1.5
local SPEED = "solarpunk-garden-growth-speed"

local FAMILY_OF, GROWING = {}, {} -- the key of each growing tile's family, and all growing tiles
for key, family in pairs(FAMILIES) do
  family.tier_of, family.growing = {}, {}
  for tier, name in ipairs(family.tiers) do
    family.tier_of[name] = tier
    if tier < #family.tiers then
      FAMILY_OF[name], family.growing[tier], GROWING[#GROWING + 1] = key, name, name
    end
  end
end

local function add_plot(surface_index, x, y, key)
  storage.gardens = storage.gardens or queue.new()
  queue.add(storage.gardens, key .. surface_index .. ":" .. x .. ":" .. y,
    {surface = surface_index, x = x, y = y, tick = game.tick, family = key ~= "" and key or nil})
end

local function add_tile(surface_index, position, name)
  add_plot(surface_index, math.floor(position.x / PLOT), math.floor(position.y / PLOT), FAMILY_OF[name])
end

-- A new pond joins the plots it reaches into.
local function add_pond(pond)
  storage.pond_plots = storage.pond_plots or {}
  local at, reach = pond.position, garden.pond_reach
  for x = math.floor((at.x - reach) / PLOT), math.ceil((at.x + reach) / PLOT) - 1 do
    for y = math.floor((at.y - reach) / PLOT), math.ceil((at.y + reach) / PLOT) - 1 do
      local key = pond.surface_index .. ":" .. x .. ":" .. y
      storage.pond_plots[key] = storage.pond_plots[key] or {}
      storage.pond_plots[key][pond.unit_number] = pond
    end
  end
end

-- Another mod moved a pond.
local function move_pond(pond)
  for _, ponds in pairs(storage.pond_plots or {}) do ponds[pond.unit_number] = nil end
  add_pond(pond)
end

-- The middles of the ponds with lilies that reach into a plot, or nothing.
local function lily_ponds(key)
  local ponds = storage.pond_plots and storage.pond_plots[key]
  if not ponds then return end
  local found = {}
  for id, pond in pairs(ponds) do
    if not pond.valid then ponds[id] = nil
    elseif pond_shape.get_look(pond) > 1 then found[#found + 1] = pond.position end
  end
  if not next(ponds) then storage.pond_plots[key] = nil end
  return found[1] and found
end

-- One plot's growth. Tiles are looked up in a grid of the plot and the row of tiles round it, W wide.
local W = PLOT + 2
local function visit(record)
  local surface = game.surfaces[record.surface]
  if not surface then return false end
  local family = FAMILIES[record.family or ""]
  if not family then return false end -- Space Age was taken out
  local TIERS, TOP, TIER_OF, ALONE, BESIDE = family.tiers, #family.tiers, family.tier_of, family.alone, family.beside
  local tick, speed = game.tick, settings.global[SPEED].value
  if tick - record.tick < math.max(60, VISIT_TICKS / math.max(speed, 1)) then return end
  local seconds = (tick - record.tick) / 60 * speed
  record.tick = tick
  local left, top = record.x * PLOT, record.y * PLOT
  if seconds > 0 then seconds = seconds * family.speed(surface, {left, top}) end
  if seconds == 0 then return end
  local passes, own = 1, seconds
  if record.fed then
    local taken = math.min(record.fed, FEED_RATE * seconds / speed)
    record.fed = record.fed > taken and record.fed - taken or nil
    seconds = seconds + taken * speed
    passes = math.ceil(taken / FEED_PASS)
  end
  if record.bees then
    if record.bees >= tick then seconds = seconds + own * (BEES - 1) else record.bees = nil end
  end

  local get_tile, count = surface.get_tile, 0
  -- A plot lies in one chunk. Another mod may have deleted it: the plot goes too.
  if not get_tile(left, top).valid then return false end
  -- Reading every tile is three times as fast as searching for them and asking each where it is.
  local grid, growing = {}, {}
  for y = 0, PLOT + 1 do
    for x = 0, PLOT + 1 do
      local tile = get_tile(left + x - 1, top + y - 1)
      local inside = x >= 1 and x <= PLOT and y >= 1 and y <= PLOT
      -- The row round the plot may lie where the map isn't generated yet; its tiles aren't valid.
      local tier = (inside or tile.valid) and TIER_OF[tile.name]
      if tier then
        grid[y * W + x] = tier
        if inside and tier < TOP then
          count = count + 1
          growing[count] = y * W + x
        end
      end
    end
  end
  if not growing[1] then return false end

  -- The chance to rise in one pass, by tier and by how many sides touch a richer tile.
  local function chances(time)
    local chance = {}
    for tier = 1, TOP - 1 do
      chance[tier] = {}
      for sides = 0, 4 do
        chance[tier][sides] = 1 - math.exp(-(1 / ALONE[tier] + sides / BESIDE[tier]) * time / passes)
      end
    end
    return chance
  end
  local usual, by_pond, near_pond = chances(seconds), nil, {}
  local ponds = family == GARDENS and lily_ponds(record.key)
  if ponds then
    by_pond = chances(seconds + own * (garden.pond_growth - 1))
    local reach = garden.pond_reach * garden.pond_reach
    for _, at in pairs(growing) do
      local x = at % W
      local tile_x, tile_y = left + x - 0.5, top + (at - x) / W - 0.5
      for _, pond in pairs(ponds) do
        local dx, dy = tile_x - pond.x, tile_y - pond.y
        if dx * dx + dy * dy <= reach then near_pond[at] = true break end
      end
    end
  end

  local random, grown, full_bloom = math.random, {}, false
  for _ = 1, passes do
    local risen = {}
    for _, at in pairs(growing) do
      local tier = grid[at]
      if tier < TOP then
        local sides = 0
        if (grid[at - W] or 0) > tier then sides = sides + 1 end
        if (grid[at + W] or 0) > tier then sides = sides + 1 end
        if (grid[at - 1] or 0) > tier then sides = sides + 1 end
        if (grid[at + 1] or 0) > tier then sides = sides + 1 end
        local chance = near_pond[at] and by_pond or usual
        if random() < chance[tier][sides] then risen[at] = tier + 1 end
      end
    end
    for at, tier in pairs(risen) do
      grid[at] = tier
      if tier == TOP and family == GARDENS then full_bloom = true end
      local x = at % W
      grown[#grown + 1] = {name = TIERS[tier], position = {left + x - 1, top + (at - x) / W - 1}}
    end
  end
  -- With tile correction: without it the game draws no borders between the tiers and only the smallest of their pictures.
  if grown[1] then own_tiles.set(surface, grown, true) end
  if full_bloom then achievements.everyone("solarpunk-in-full-bloom") end -- a garden is nobody's own
end

-- Fertilizer for the plot at a position. Returns nothing when the plot takes it, or why it would do
-- nothing there: "no-garden", "full-bloom", "dirty-air" or "growth-off".
local function feed(surface, position)
  local x, y = math.floor(position.x / PLOT), math.floor(position.y / PLOT)
  local area = {{x * PLOT, y * PLOT}, {(x + 1) * PLOT, (y + 1) * PLOT}}
  local function has(tiles) return surface.count_tiles_filtered{area = area, name = tiles, limit = 1} > 0 end
  if not has(GARDENS.growing) then return has(GARDENS.tiers[#GARDENS.tiers]) and "full-bloom" or "no-garden" end
  if settings.global[SPEED].value == 0 then return "growth-off" end
  if garden_air(surface, area[1]) == 0 then return "dirty-air" end
  add_plot(surface.index, x, y, "")
  local record = storage.gardens.list[storage.gardens.index[surface.index .. ":" .. x .. ":" .. y]]
  record.fed = (record.fed or 0) + FEED
end

-- Bees work the growing plots whose middle lies in an area, until a tick.
local function pollinate(surface, area, till)
  local gardens = storage.gardens
  if not gardens then return end
  local left, top = math.ceil(area[1][1] / PLOT - 0.5), math.ceil(area[1][2] / PLOT - 0.5)
  local right, bottom = math.floor(area[2][1] / PLOT - 0.5), math.floor(area[2][2] / PLOT - 0.5)
  for x = left, right do
    for y = top, bottom do
      local at = gardens.index[surface.index .. ":" .. x .. ":" .. y]
      if at then gardens.list[at].bees = till end
    end
  end
end

-- Finds the gardens on a surface, or in an area of it. asleep: areas whose gardens don't grow yet.
local function find_on(surface, area, asleep)
  local seen = {}
  for _, tile in pairs(surface.find_tiles_filtered{area = area, name = GROWING}) do
    local p = tile.position
    local x, y = math.floor(p.x / PLOT), math.floor(p.y / PLOT)
    local family = FAMILY_OF[tile.name]
    local key = family .. x .. ":" .. y
    local sleeps = false
    for _, place in pairs(asleep or {}) do
      local from, to = place[1], place[2]
      sleeps = sleeps or p.x >= from[1] and p.x < to[1] and p.y >= from[2] and p.y < to[2]
    end
    if not seen[key] and not sleeps then
      seen[key] = true
      add_plot(surface.index, x, y, family)
    end
  end
end

-- Finds the gardens in the world: when the mod is added or changed. Those of an abandoned place sleep until it runs
-- (scripts/abandoned-workshops.lua).
local function find_gardens()
  local places, asleep = storage.workshops, {}
  if places then
    for _, place in pairs(places.asleep) do asleep[#asleep + 1] = place end
    asleep[#asleep + 1] = places.building
  end
  for _, surface in pairs(game.surfaces) do
    local areas = {}
    for _, place in pairs(asleep) do
      if place.surface == surface.index then areas[#areas + 1] = place.area end
    end
    find_on(surface, nil, areas)
  end
end

local function built_tiles(event)
  local name = event.tile.name
  if not FAMILY_OF[name] then return end
  for _, tile in pairs(event.tiles) do add_tile(event.surface_index, tile.position, name) end
end

return {
  feed = feed,
  find_on = find_on,
  pollinate = pollinate,
  add_pond = add_pond,
  move_pond = move_pond,
  -- For scenarios and other mods, which can't change our setting themselves: 0 to 100, 1 is normal.
  add_remote_interface = function()
    remote.add_interface("solarpunk-gardens", {
      set_growth_speed = function(speed) settings.global[SPEED] = {value = speed} end,
      find_again = find_gardens, -- for tests: as after a change of mods
    })
  end,
  on_init = find_gardens,
  on_configuration_changed = find_gardens,
  events = {
    [defines.events.on_player_built_tile] = built_tiles,
    [defines.events.on_robot_built_tile] = built_tiles,
    [defines.events.script_raised_set_tiles] = function(event)
      for _, tile in pairs(event.tiles) do
        if FAMILY_OF[tile.name] then add_tile(event.surface_index, tile.position, tile.name) end
      end
    end,
    -- Another mod copied land: the game raises no event for its tiles.
    [defines.events.on_area_cloned] = function(event)
      if event.clone_tiles then find_on(event.destination_surface, event.destination_area) end
    end,
    [defines.events.on_brush_cloned] = function(event)
      if not event.clone_tiles then return end
      local surface, from, to = event.destination_surface, event.source_offset, event.destination_offset
      for _, at in pairs(event.source_positions) do
        local x, y = at.x - from.x + to.x, at.y - from.y + to.y
        local tile = surface.get_tile(x, y)
        if tile.valid and FAMILY_OF[tile.name] then add_tile(surface.index, {x = x, y = y}, tile.name) end
      end
    end,
  },
  on_nth_tick = own_turn.add(UPDATE_TICKS, 3, function()
    if storage.gardens then queue.step(storage.gardens, 1, visit) end
  end),
}
