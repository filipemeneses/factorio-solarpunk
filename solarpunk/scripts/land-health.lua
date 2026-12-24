-- Dirty air wears the ground out: grass turns yellow, then to brown soil, then to pale soil. Once the air is
-- clean again it all comes back by itself, each tile as it was. It is only a look, so it never ends in sand:
-- the game's soil takes up as much pollution as its grass and is no slower to walk or drive on, but its sand
-- takes up less and slows vehicles. (Alien Biomes gives its soil less to take up than its grass, too.)
--
-- How it stays cheap:
-- * Each chunk under a cloud has one number, its wear, from 0 to 1, which slowly follows the pollution.
--   What a tile should look like follows from the wear and a fixed pattern in the map (dryness), so
--   nothing has to spread from tile to tile and nothing about single tiles is saved.
-- * The ground a worn tile had before is kept by the game itself, as the tile's hidden tile. It survives
--   a floor being laid over it and lifted again.
-- * One chunk is worked on per update, BATCH tiles of it, however large the cloud. A chunk that looks as
--   it should rests until its wear or a neighbour's changes, which costs next to nothing.
-- * A chunk with no ground that could change, such as a paved one, is passed over whole. In the others
--   only tiles that should look otherwise than in the last round are read from the game.
-- * Clouds are found by looking at random chunks, so there is no list of the whole map.
-- * In a cloud of thousands of chunks a round over all of them takes hours. Every other update goes to a
--   chunk near a player, so what is on screen keeps up whatever the size of the factory.
--
-- How it looks natural: the pattern is smooth, so worn ground grows as patches with a yellow rim, and
-- the wear is blended between the middles of chunks, so chunk borders don't show.
--
-- Only Nauvis's own ground changes, by name: floors, gardens, water and landfill stay. Trees have their
-- own withering in the game, and scripts/tree-health.lua heals it. A restoration port keeps the land
-- around it green.

local alien_ground = require("scripts.alien-ground")
local clean_air_limit = require("scripts.clean-air")
local own_tiles = require("scripts.own-tiles")
local polluted_surfaces = require("scripts.polluted-surfaces")
local queue = require("scripts.queue")

local SETTING = "solarpunk-land-wears-out"
local UPDATE_TICKS = 11 -- not a multiple of what other features use, so the work rarely falls in the same tick
local BATCH = 16 -- tiles read from the game per update, at most
local THOUGHT = 48 -- tiles worked out per update, at most: most turn out the same as in the last round
local LOOKS = 2 -- resting chunks passed over per update, at most
local LIMIT_TICKS = 600 -- how long the clean air limit and the list of surfaces are kept: reading the limit costs as much as all the rest of an update
local SAMPLES = 2 -- random chunks per update in which to look for dirty air
local WEAR_TICKS = 4 * 60 * 60 * 60 -- from untouched to fully worn, in the dirtiest air
local HEAL_TICKS = 2 * 60 * 60 * 60 -- and back
local NEAR_X, NEAR_Y = 4, 3 -- chunks from a player that count as near: about a screen, zoomed out
local ROUND_CHANGE = 0.1 -- the most wear may change during a round, so that a slow round never leaves speckles
local WORST = 20 -- times the clean air limit at which the land wears out fully
-- How much the wear in a chunk and the eight round it must change, added up, to wake it: at once, and
-- after a while. A chunk whose wear stays the same is still looked over now and then, as floors may
-- have been lifted.
local CHANGE, SMALL_CHANGE = 0.2, 0.01
local SMALL_TICKS, RECHECK_TICKS = 30 * 60 * 60, 4 * 60 * 60 * 60
local PORT_RADIUS, PORT_EDGE = 57, 16 -- a port's reach, and the tiles over which its protection ends

-- How worn each kind of ground looks. Vanilla's own dry ground has its place too, and never goes below it.
-- Desert is past the last level: nothing wears into it. Worn land once ended in sand, and a tile of that
-- in an old save, known by the ground it hides, turns to pale soil or heals when it is next looked at.
local LEVEL =
{
  ["grass-1"] = 0, ["grass-2"] = 0, ["grass-3"] = 1, ["grass-4"] = 1, ["dry-dirt"] = 2,
  ["dirt-1"] = 4, ["dirt-2"] = 4, ["dirt-3"] = 3, ["dirt-4"] = 3, ["dirt-5"] = 3, ["dirt-6"] = 3, ["dirt-7"] = 3,
  ["sand-1"] = 5, ["sand-2"] = 5, ["sand-3"] = 5,
  ["red-desert-0"] = 5, ["red-desert-1"] = 5, ["red-desert-2"] = 5, ["red-desert-3"] = 5,
}
-- What worn ground turns into at each level: one of two, in patches.
local WORN = {{"grass-4", "grass-4"}, {"dry-dirt", "dry-dirt"}, {"dirt-4", "dirt-6"}, {"dirt-2", "dirt-1"}}
local GREEN = {"green-hairy-grass", "green-carpet-grass", "green-small-grass", "green-bush-mini"}
local PLANTS = GREEN -- all that is cleared from ground that dries out
-- Alien Biomes' ground wears the same way, and so that it still looks like it, mineral ground keeps its colour.
-- Its settings can leave any tile out, and vanilla's then stands in. By name, where it isn't the above:
local WORN_OF, TUFTS_OF = {}, {}
if script.active_mods["alien-biomes"] then
  local tiles, decoratives, by_colour = prototypes.tile, prototypes.decorative, {}
  local function pair(level, a, b)
    local other = WORN[level]
    return {tiles[a] and a or other[1], tiles[b] and b or other[2]}
  end
  PLANTS = {table.unpack(GREEN)}
  for name in pairs(tiles) do
    local kind, colour = alien_ground.kind(name)
    if alien_ground.FERTILE[kind] then
      LEVEL[name] = kind == "sand" and 5 or name == "mineral-tan-dirt-6" and 2 or kind == "dirt" and (name:find("[12]$") and 4 or 3)
        or name:find("[34]$") and 1 or 0
      local mineral = kind == "grass" and "tan" or colour
      local soil = "mineral-" .. mineral .. "-dirt-"
      WORN_OF[name] =
      {
        pair(1, "vegetation-green-grass-4", "vegetation-green-grass-4"),
        pair(2, "mineral-tan-dirt-6", "mineral-tan-dirt-6"),
        pair(3, soil .. 3, soil .. 5), pair(4, soil .. 2, soil .. 1),
      }
      if kind == "grass" and not by_colour[colour] then
        local tufts = {}
        for _, plant in pairs({"hairy-grass-", "carpet-grass-", "small-grass-", "bush-mini-"}) do
          if decoratives[plant .. colour] then tufts[#tufts + 1] = plant .. colour; PLANTS[#PLANTS + 1] = plant .. colour end
        end
        by_colour[colour] = tufts[1] and tufts or GREEN
      end
      if kind == "grass" then TUFTS_OF[name] = by_colour[colour] end
    end
  end
end
local TOP = 4
local CAN_WEAR, GROUND = {}, {} -- names: what can wear further, and all of it
for name, level in pairs(LEVEL) do
  GROUND[#GROUND + 1] = name
  if level < TOP then CAN_WEAR[#CAN_WEAR + 1] = name end
end
-- Only what never grows on grass by itself, so that healing can clear it.
local DRY = {"brown-fluff-dry", "brown-asterisk-mini", "sand-decal"}
local TUFT_CHANCE, DRY_CHANCE = 0.25, 0.04

local sin, floor, min, max = math.sin, math.floor, math.min, math.max

-- Fixed patterns in the map, from 0 to 1. `rank` is how long a tile holds out: broad patches, smaller
-- ones on them, and a little grain so that edges are ragged.
local function rank(x, y)
  local broad = sin(x * 0.071 + 1.3 * sin(y * 0.043)) * sin(y * 0.083 + 1.7 * sin(x * 0.037 + 2))
  local fine = sin(x * 0.29 + 2 * sin(y * 0.13 + 1)) * sin(y * 0.31 + 2 * sin(x * 0.11))
  local grain = sin(x * 12.9898 + y * 78.233) * 43758.5453
  return min(1, max(0, 0.5 + 0.38 * broad + 0.2 * fine + 0.12 * (grain - floor(grain) - 0.5)))
end

-- How dry a tile of a rank looks, as a level, for the wear there.
local function dryness(wear, held)
  local v = wear * 1.5 - held
  return (wear <= 0 or v <= 0) and 0 or min(TOP, 1 + floor(v / 0.17))
end

-- `name` is what the ground was before it wore.
local function worn_tile(name, level, x, y)
  local two = (WORN_OF[name] or WORN)[level]
  return sin(x * 0.17 + 2 * sin(y * 0.09)) * sin(y * 0.19 + 1) > 0.1 and two[1] or two[2]
end

-- storage.land = {list, index, at} (scripts/queue.lua), sandless: no land worn to sand is left unseen, limit, surfaces and until_tick: the
--   clean air limit and the surfaces with pollution, and when to read them again, turn: counts updates. A record is a chunk: {surface, x, y, wear, tick,
--   at = tiles looked at in this round, now = the wear of it and the eight round it as
--   the round began, row by row, last = the same for the last round, if its result can be relied on, seen = the wear in and round it as the round began,
--   done = the same for the last finished round, rested = its tick, read = the tick of the last round that
--   read every tile, ported = a port was near this round}
-- Keys are numbers: a text key for each of nine chunks a visit was most of the cost of a resting one.
local ROW, PLANE = 65536, 65536 * 65536
local function chunk_key(surface_index, x, y) return surface_index * PLANE + (x + 32768) * ROW + y + 32768 end

local function add_chunk(land, surface, x, y)
  local key = chunk_key(surface.index, x, y)
  if land.index[key] or not surface.is_chunk_generated({x, y}) then return end
  queue.add(land, key, {surface = surface.index, x = x, y = y, wear = 0, tick = game.tick, at = 0})
end

-- The ports close enough to matter to a chunk, or nil.
local function ports_near(record)
  local all, near = storage.restoration, nil
  if not all then return end
  local x, y, far = record.x * 32 + 16, record.y * 32 + 16, PORT_RADIUS + PORT_EDGE + 16
  for _, port in pairs(all.ports) do
    local p = port.position
    if port.surface == record.surface and math.abs(p.x - x) < far and math.abs(p.y - y) < far then
      near = near or {}
      near[#near + 1] = p
    end
  end
  return near
end

-- How much of the wear reaches a place near ports: none within their reach, all of it PORT_EDGE beyond.
local function exposure(ports, x, y)
  local share = 1
  for _, p in pairs(ports) do
    local beyond = max(math.abs(x - p.x), math.abs(y - p.y)) - PORT_RADIUS
    share = min(share, max(0, beyond / PORT_EDGE))
  end
  return share
end

-- Moves a chunk's wear towards what its air asks for.
local function update_wear(record, surface, limit, tick)
  local passed = tick - record.tick
  record.tick = tick
  local target = 0
  if limit then
    local dirt = surface.get_pollution({record.x * 32, record.y * 32}) / limit
    if dirt > 1 then target = min(1, math.log(dirt) / math.log(WORST)) end
  end
  local wear = record.wear
  local new = wear
  if wear < target then new = min(target, wear + passed / WEAR_TICKS)
  elseif wear > target then new = max(target, wear - passed / HEAL_TICKS) end
  if record.at == 0 or math.abs(new - record.now[5]) <= ROUND_CHANGE then record.wear = new end
  return target
end

-- Lays the changed tiles, and dresses them.
local function lay(surface, tiles, memory, greened, dried)
  own_tiles.set(surface, tiles, true) -- without tile correction every edge would be a row of squares
  for _, m in pairs(memory) do surface.set_hidden_tile(m.position, m.name) end
  local plants, random = {}, math.random
  for _, position in pairs(dried) do
    surface.destroy_decoratives{position = position, name = PLANTS}
    if random() < DRY_CHANCE then plants[#plants + 1] = {name = DRY[random(#DRY)], position = position, amount = 1} end
  end
  for _, tile in pairs(greened) do
    local position, tufts = tile.position, TUFTS_OF[tile.name] or GREEN
    surface.destroy_decoratives{position = position, name = DRY}
    if random() < TUFT_CHANCE then plants[#plants + 1] = {name = tufts[random(#tufts)], position = position, amount = 1} end
  end
  if plants[1] then surface.create_decoratives{check_collision = true, decoratives = plants} end
end

-- Whether a chunk has any ground that could wear further or heal.
local function can_change(record, surface)
  local x, y = record.x * 32, record.y * 32
  local area = {{x, y}, {x + 32, y + 32}}
  return surface.count_tiles_filtered{area = area, name = CAN_WEAR, limit = 1} > 0
    or surface.count_tiles_filtered{area = area, name = GROUND, has_hidden_tile = true, limit = 1} > 0
end

-- Looks at the next tiles of a chunk, and changes those that should look otherwise.
local function work(record, surface)
  local left, top, ports = record.x * 32, record.y * 32, ports_near(record)
  if ports then record.ported = true end
  local now, last = record.now, not record.ported and record.last or nil
  local tiles, memory, greened, dried = {}, {}, {}, {}
  local i, stop, reads = record.at, min(1024, record.at + THOUGHT), 0
  while i < stop and reads < BATCH do
    local n = i * 773 % 1024 -- every tile once a round, scattered
    i = i + 1
    local dx = n % 32
    local dy = (n - dx) / 32
    local x, y = left + dx, top + dy
    -- The wear blended between the middles of the four nearest chunks, now and in the last round.
    local u, v, at = (dx + 0.5) / 32 - 0.5, (dy + 0.5) / 32 - 0.5, 5
    if u < 0 then u, at = u + 1, at - 1 end
    if v < 0 then v, at = v + 1, at - 3 end
    local w = (now[at] * (1 - u) + now[at + 1] * u) * (1 - v) + (now[at + 3] * (1 - u) + now[at + 4] * u) * v
    if w > 0 and ports then w = w * exposure(ports, x + 0.5, y + 0.5) end
    local held = rank(x, y)
    local want, same = dryness(w, held), false
    if last then
      local old = (last[at] * (1 - u) + last[at + 1] * u) * (1 - v) + (last[at + 3] * (1 - u) + last[at + 4] * u) * v
      same = dryness(old, held) == want
    end
    if not same then
      reads = reads + 1
      local tile = surface.get_tile(x, y)
      local name = tile.valid and tile.name
      local level = LEVEL[name]
      if level and want ~= level then
        local before = tile.hidden_tile
        local own = before and LEVEL[before]
        if not own or own >= level then before, own = nil, level end
        want = max(want, own)
        if want ~= level then
          local position = {x, y}
          if want == own then tiles[#tiles + 1] = {name = before, position = position}
          else
            tiles[#tiles + 1] = {name = worn_tile(before or name, want, x, y), position = position}
            memory[#memory + 1] = {name = before or name, position = position}
          end
          if want < level then if want == own and want < 2 then greened[#greened + 1] = tiles[#tiles] end
          elseif want > 2 then dried[#dried + 1] = position end
        end
      end
    end
  end
  if tiles[1] then lay(surface, tiles, memory, greened, dried) end
  record.at = i
end

-- One chunk's turn. `limit` is the pollution of clean air, or nil if land doesn't wear out. Returns false
-- to drop the chunk, and true as a second value if it did real work.
local function visit(record, limit, tick)
  local surface = game.surfaces[record.surface]
  if not surface then return false end
  local land = storage.land
  local target = update_wear(record, surface, limit, tick)
  if record.at == 0 then
    local now, round = {}, 0
    local index, list = land.index, land.list
    local key = chunk_key(record.surface, record.x - 2, record.y - 2)
    for j = 1, 3 do
      for i = 1, 3 do
        local at = index[key + i * ROW + j]
        local w = at and list[at].wear or 0
        now[#now + 1] = w
        round = round + w
        -- The wear reaches into the chunks round it, so they need a record too.
        if not at and record.wear > 0 then add_chunk(land, surface, record.x + i - 2, record.y + j - 2) end
      end
    end
    local done = record.done
    if done then
      local change, rest = math.abs(round - done), tick - record.rested
      if round == 0 and done == 0 then
        if target == 0 then return false end
        if rest < RECHECK_TICKS then return end
      elseif round > 0 and change < CHANGE and rest < (change > SMALL_CHANGE and SMALL_TICKS or RECHECK_TICKS) then return end
      -- Now and then every tile is read, in case something else changed the ground.
      if tick - (record.read or 0) >= RECHECK_TICKS then record.last = nil end
    end
    if not surface.is_chunk_generated({record.x, record.y}) then return false end
    record.seen, record.now, record.ported = round, now, nil
    if not record.last then record.read = tick end
    if not can_change(record, surface) then record.at = 1024 end
  end
  -- The whole round goes by the wear it began with, or the next one couldn't tell what it left behind.
  if record.at < 1024 then work(record, surface) end
  if record.at >= 1024 then
    record.at = 0
    record.done, record.rested = record.seen, tick
    record.last = not record.ported and record.now or nil
  end
  return nil, true
end

-- Looks for dirty air in a few random chunks of one surface.
local function look_for_clouds(land, limit)
  local surface = land.surfaces[1] and game.get_surface(land.surfaces[land.turn % #land.surfaces + 1])
  if not surface then return end
  for _ = 1, SAMPLES do
    local chunk = surface.get_random_chunk()
    if chunk and surface.get_pollution({chunk.x * 32, chunk.y * 32}) > limit then
      add_chunk(land, surface, chunk.x, chunk.y)
    end
  end
end

-- A known chunk near a random player, or nil.
local function chunk_near_player(land)
  local players = game.connected_players
  if not players[1] then return end
  local random = math.random
  local player = players[random(#players)]
  local p = player.position
  local at = land.index[chunk_key(player.surface_index, floor(p.x / 32) + random(-NEAR_X, NEAR_X),
    floor(p.y / 32) + random(-NEAR_Y, NEAR_Y))]
  return at and land.list[at]
end

local function update()
  local on, limit = settings.global[SETTING].value, nil
  local land, tick = storage.land, game.tick
  if on and not land then land = queue.new(); land.sandless = true; storage.land = land end
  if not land then return end
  land.turn = (land.turn or 0) + 1
  if on then
    if tick >= (land.until_tick or 0) then
      land.limit, land.surfaces, land.until_tick = max(1, clean_air_limit()), polluted_surfaces(), tick + LIMIT_TICKS
    end
    limit = land.limit
    look_for_clouds(land, limit)
  end
  if not land.list[1] then return end
  if land.turn % 2 == 0 then
    local record = chunk_near_player(land)
    -- A chunk that is done is dropped when its own turn comes.
    if record then
      local _, busy = visit(record, limit, tick)
      if busy then return end
    end
  end
  local worked
  local function turn(record)
    local keep
    keep, worked = visit(record, limit, tick)
    return keep
  end
  for _ = 1, min(LOOKS, #land.list) do
    queue.step(land, 1, turn)
    if worked or not land.list[1] then return end
  end
end

-- Once for each save from when worn land ended in sand: chunks that rest or trust their last round would keep it for hours.
local function look_again()
  local land = storage.land
  if not land or land.sandless then return end
  land.sandless = true
  for _, record in pairs(land.list) do record.last, record.done, record.at = nil, nil, 0 end
end

return {
  on_configuration_changed = look_again,
  -- For scenarios and tests, which can't change our setting themselves, and for the scene in Tips and tricks.
  add_remote_interface = function()
    remote.add_interface("solarpunk-land", {
      set_wears_out = function(on) settings.global[SETTING] = {value = on} end,
      -- Makes chunks known without any dirty air. Works with the setting off too.
      watch = function(surface_index, chunks)
        storage.land = storage.land or queue.new()
        for _, chunk in pairs(chunks) do add_chunk(storage.land, game.get_surface(surface_index), chunk[1], chunk[2]) end
      end,
      -- Sets the wear of all known chunks at once, and gives their number. Every tile is then read again,
      -- unless `trust` is set. The time before now no longer counts, or it would heal some of the new wear.
      set_wear = function(wear, trust)
        for _, record in pairs(storage.land and storage.land.list or {}) do
          record.wear, record.tick, record.done, record.at = wear, game.tick, nil, 0
          if not trust then record.last = nil end
        end
        return storage.land and #storage.land.list or 0
      end,
      -- Lets time pass for the wear alone.
      age = function(ticks)
        for _, record in pairs(storage.land and storage.land.list or {}) do
          record.tick, record.done, record.at = record.tick - ticks, nil, 0
        end
      end,
      hurry = function(updates) for _ = 1, updates do update() end end,
      status = function()
        local worn, sum, resting, tick = 0, 0, 0, game.tick
        for _, r in pairs(storage.land and storage.land.list or {}) do
          if r.wear > 0 then worn = worn + 1 end
          if r.done and r.at == 0 and tick - r.rested < SMALL_TICKS then resting = resting + 1 end
          sum = sum + r.wear
        end
        return {chunks = storage.land and #storage.land.list or 0, worn = worn, wear = sum, resting = resting}
      end,
    })
  end,
  on_nth_tick = {[UPDATE_TICKS] = update},
}
