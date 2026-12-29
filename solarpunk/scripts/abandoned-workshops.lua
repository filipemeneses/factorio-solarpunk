-- Abandoned workshops: ruins on Nauvis where somebody once built something clever, from a small workshop to a whole city. One
-- part is missing. Put it back and the place runs again, and is yours. Each stands once on a map, on land that nobody has seen
-- yet, and nothing needs it.
--
-- On a new map the first stands just past the edge of the map that players are shown at the start, so that they come upon it,
-- and each next one in a ring farther out, never close to another. The map's seed draws the chunks: the same seed gives the
-- same places, whichever way a player goes. The first two get their places at once, and each later one when players have
-- found the one two before it: land that nobody goes to would only make the save larger. On a map that is already under way
-- they stand on new land beyond the first ring, a little aside of where players go. Whatever anybody has seen stays as it is.
--
-- A city is thousands of tiles and hundreds of things, 60 ms of work in one tick. So a place is built bit by bit, within a few seconds.
-- Somebody's map may get there in that time. So it builds faster while their map is near, and once their map reaches it, it stands
-- a fifth of a second later at most: nobody sees it appear on land they know, and no tick is long.
--
-- A workshop may have a signpost with a blank board. Once the workshop runs and the next one has its place, the board points
-- there, with a picture of what to bring and the distance in tiles. A board has only six directions, so the next workshop
-- always stands along one of them.
--
-- Until then all of it is neutral, and its garden sleeps too: a garden that grew unseen would bring players the achievement
-- for one in full bloom. While somebody is there or has built something there, it looks once a second whether goods come out at
-- its end, whether its last lamp has power, or whether the missing part is in its place, for parts that only work with others of
-- the same force. How a player got it to run doesn't matter: it is theirs then, to copy, change or clear, and its garden wakes
-- with bags of fertilizer. Whether somebody is there is asked for one workshop at a time, so all of them together cost next to nothing.
--
-- A plan (scripts/workshop-*.lua) has: name; ground, rows of letters, and tiles, what each letter lays; left and top, where
-- the first letter lies, from its middle; parts; and how to tell that it runs: proof (areas whose belts all carry something),
-- lit (an area with a lamp that has power) or missing. It may have: gap, the tile where its part is missing; signpost, where its board stands; rough, for a large one, which
-- levels cliffs and small water and lies among nests that died with it; finish(made), which gets the parts that have an id, to wire them.
-- A part has: name, position, direction, type; variation; goods, {name, count} or a list of those; slots, how many a body
-- holds; stays, for what the game would take away in time; fuel, coal for an arm that has none on its belt; recipe; id.

local gardens = require("scripts.garden-growth")
local own_turn = require("scripts.own-turn")
local signposts = require("scripts.timber-signpost")

local WORKSHOPS =
{
  require("scripts.workshop-two-lanes"), require("scripts.workshop-braid"), require("scripts.workshop-town"), require("scripts.workshop-wall"),
  require("scripts.workshop-smelter"), require("scripts.workshop-space-base"), require("scripts.workshop-city"),
}
local SETTING = "solarpunk-abandoned-workshops"
local SHOWN = 200          -- tiles to each side of the start that a new map shows
local BEYOND = 2           -- chunks: how far past that it may stand
local FAR = 300            -- tiles from the start: not in the corners, which are a long way off
local STEP, WIDTH = 120, 100 -- the second stands 380 to 480 tiles from the start, and each next one a step farther
local APART = 250          -- tiles between two workshops, at least
local ASIDE = 64           -- tiles beside the way a signpost shows, at most: whoever walks along it sees the workshop on the map
local ONE_IN = 8           -- of the chunks farther out, so that it doesn't stand right behind the old edge of the map
local WIDER = 3            -- rings farther out to look in when there is no place in its own
local EARLY = 2            -- of them get their places at once on a new map
local TREES = 40           -- a chunk with more is a forest
local NESTS = 42           -- tiles from its corners without a nest or a worm
local WET = 0.05           -- the share of a large one's ground that may be water
local LEVEL = prototypes.tile["grass-1"] and "grass-1" or "landfill" -- what lies there then; another mod's land may leave out the game's grass
local TUFTS = {"green-hairy-grass", "green-carpet-grass", "green-small-grass", "green-hairy-grass", "green-bush-mini", "green-carpet-grass"}
local LOOK_TICKS = 67      -- no other feature's
local BUILD_TICKS, BUILD_TURN = 3, 1 -- between two bits of a place that is being built, and on which of those ticks
local TILES, PARTS = 200, 40 -- in one bit, at most: about a millisecond
local NEAR = 32            -- tiles from somebody's map to a place that is being built: it hurries then
local HURRY, RUSH = 3, 6   -- bits in every tick then, and when their map has reached it

-- storage.workshops = {next = the first of WORKSHOPS without a place, tries = chunks to try, the first one first,
-- drawing = whether the seed gives those, wider = how many rings past its own they come from, placed = {{at, surface, x, y, runs, pointed}},
-- asleep = {{at, surface, x, y, area, busy = somebody is there}}, turn = whose turn it is to be asked that,
-- building = {at, surface, x, y, area, wet, rows and parts done, made = the parts with an id}, waking = {{surface, area}}, land = land_of(nauvis),
-- asking = {x, y, at}: the first try waits for its land, and this many chunks of the square round it have been asked for}

-- What matters here of a surface's settings. The game hands them out as a table of hundreds of values, so not once for every chunk.
local function land_of(surface)
  local settings = surface.map_gen_settings
  local start = settings.starting_points and settings.starting_points[1] or {x = 0, y = 0}
  return {seed = settings.seed, x = start.x, y = start.y, across = settings.width / 2, down = settings.height / 2}
end

local function how_far(start, x, y) return math.sqrt((x * 32 + 16 - start.x) ^ 2 + (y * 32 + 16 - start.y) ^ 2) end

-- Whether any of a chunk is on the map, which may be a narrow one.
local function on_map(land, x, y)
  return math.max(x * 32, -(x + 1) * 32) < land.across and math.max(y * 32, -(y + 1) * 32) < land.down
end

local function standing(surface_index, at)
  for _, shop in pairs(storage.workshops.placed) do
    if shop.surface == surface_index and shop.at == at then return shop end
  end
end

-- The direction of a signpost's board that comes closest to the way from one place to another, and how many tiles beside
-- that way the other lies.
local HALF = math.sqrt(0.5)
local WAYS = {[1] = {HALF, -HALF}, [2] = {1, 0}, [3] = {HALF, HALF}, [5] = {-HALF, HALF}, [6] = {-1, 0}, [7] = {-HALF, -HALF}}
local AIMS = {1, 2, 3, 5, 6, 7}
local function way(from, x, y)
  local right, down, best, most = x - from.x, y - from.y, nil, 0
  for _, aim in ipairs(AIMS) do
    local ahead = right * WAYS[aim][1] + down * WAYS[aim][2]
    if ahead > most then best, most = aim, ahead end
  end
  return best, math.abs(right * WAYS[best][2] - down * WAYS[best][1])
end

-- Whether a workshop there would be far enough from every other one, and where the signpost of the one before can show it.
local function fits(surface, at, x, y)
  for _, other in pairs(storage.workshops.placed) do
    if other.surface == surface.index and (other.x - x) ^ 2 + (other.y - y) ^ 2 < APART ^ 2 then return false end
  end
  local before = at > 1 and WORKSHOPS[at - 1].signpost and standing(surface.index, at - 1)
  if not before then return true end
  local _, aside = way(before, x, y)
  return aside <= ASIDE
end

-- The chunks where a workshop may stand on a new map, in the order its seed gives.
local function draw(surface, at)
  local start, chunks = land_of(surface), {}
  local left, right = math.floor((start.x - SHOWN) / 32), math.floor((start.x + SHOWN) / 32)
  local top, bottom = math.floor((start.y - SHOWN) / 32), math.floor((start.y + SHOWN) / 32)
  local wider = (storage.workshops.wider or 0) * WIDTH
  local near = at > 1 and FAR + 80 + (at - 2) * STEP + wider or wider > 0 and FAR or 0
  local far = at > 1 and near + WIDTH or FAR + wider
  local beyond = (at > 1 or wider > 0) and math.ceil((far - SHOWN) / 32) or BEYOND
  for x = left - beyond, right + beyond do
    for y = top - beyond, bottom + beyond do
      local shown = x >= left and x <= right and y >= top and y <= bottom
      local away = (x * 32 + 16 - start.x) ^ 2 + (y * 32 + 16 - start.y) ^ 2 -- squared, as a ring has thousands of them
      if not shown and away >= near ^ 2 and away <= far ^ 2 and on_map(start, x, y) and fits(surface, at, x * 32 + 16, y * 32 + 16) then
        chunks[#chunks + 1] = {x = x, y = y}
      end
    end
  end
  local random = game.create_random_generator((start.seed + (at - 1) * 7919) % 2 ^ 32)
  for last = #chunks, 2, -1 do
    local pick = random(last)
    chunks[pick], chunks[last] = chunks[last], chunks[pick]
  end
  return chunks
end

-- The letter of a workshop's ground at a tile, measured from its middle.
local function letter(plan, x, y)
  local row = plan.ground[math.floor(y) - plan.top + 1]
  local place = math.floor(x) - plan.left + 1
  local found = row and place >= 1 and row:sub(place, place) or ""
  return found ~= "" and found or "."
end

-- How far from its middle no nest may be, and how many chunks around it must be there to know that.
local function clear_of(plan)
  local across = math.max(-plan.left, plan.left + #plan.ground[1])
  local down = math.max(-plan.top, plan.top + #plan.ground)
  return math.sqrt(across ^ 2 + down ^ 2) + NESTS
end
local function round_of(plan) return math.ceil((clear_of(plan) - 16) / 32) end

local function area_of(plan, x, y)
  return {{x + plan.left, y + plan.top}, {x + plan.left + #plan.ground[1], y + plan.top + #plan.ground}}
end

-- Whether players have seen any of an area: the chunks in it are on their map.
local function seen(surface, area)
  for _, force in pairs(game.forces) do
    if force.players[1] then
      for x = math.floor(area[1][1] / 32), math.floor((area[2][1] - 1) / 32) do
        for y = math.floor(area[1][2] / 32), math.floor((area[2][2] - 1) / 32) do
          if force.is_chunk_charted(surface, {x, y}) then return true end
        end
      end
    end
  end
  return false
end

-- Whether a workshop can stand there: dry, flat, without ore, nests or anything that is somebody's. A large one levels its ground,
-- and nests around it die with it, but nothing of that on land that players have seen. What the game counts by itself comes first.
local function suits(surface, plan, x, y)
  local area = area_of(plan, x, y)
  local size = #plan.ground[1] * #plan.ground
  local trees = math.floor(TREES * math.max(1, size / 1024))
  if surface.count_tiles_filtered{area = area, collision_mask = "water_tile"} > (plan.rough and WET * size or 0) then return false end
  if surface.count_entities_filtered{area = area, type = plan.rough and "resource" or {"resource", "cliff"}, limit = 1} > 0 then return false end
  if surface.count_entities_filtered{area = area, type = "tree", limit = trees + 1} > trees then return false end
  if not plan.rough and surface.count_entities_filtered{position = {x, y}, radius = clear_of(plan), force = "enemy", limit = 1} > 0 then return false end
  for _, entity in pairs(surface.find_entities_filtered{area = area, type = "tree", invert = true}) do
    local force = entity.force.name
    if force ~= "neutral" and not (plan.rough and force == "enemy") then return false end
    if entity.prototype.has_flag("player-creation") then return false end -- a ruin from another mod
  end
  if plan.rough then
    local changed = surface.find_entities_filtered{position = {x, y}, radius = clear_of(plan), force = "enemy"}
    local round = {{area[1][1] - 4, area[1][2] - 4}, {area[2][1] + 4, area[2][2] + 4}} -- the cliffs next to those that go change too
    for _, cliff in pairs(surface.find_entities_filtered{area = round, type = "cliff"}) do changed[#changed + 1] = cliff end
    local known = {}
    for _, entity in pairs(changed) do
      local at = entity.position
      local left, top = math.floor(at.x / 32), math.floor(at.y / 32)
      local key = left .. ":" .. top
      if known[key] == nil then known[key] = seen(surface, {{left * 32, top * 32}, {left * 32 + 32, top * 32 + 32}}) end
      if known[key] then return false end
    end
  end
  return true
end

-- Spreads goods over both halves of a belt.
local function lay(belt, goods)
  if not prototypes.item[goods.name] then return end
  for i = 0, goods.count - 1 do
    belt.get_transport_line(i % 2 + 1).insert_at(0.1 + math.floor(i / 2) * 0.5, {name = goods.name, count = 1})
  end
end

-- Puts a part's goods where they belong.
local function fill(entity, part)
  if entity.type == "transport-belt" then return lay(entity, part.goods) end
  for _, goods in ipairs(part.goods.name and {part.goods} or part.goods) do
    if prototypes.item[goods.name] then entity.insert(goods) end
  end
end

-- Clears the ground for a place.
local function clear(job, surface, plan)
  local x, y = job.x, job.y
  local area = area_of(plan, x, y)
  job.wet = plan.rough and surface.count_tiles_filtered{area = area, collision_mask = "water_tile", limit = 1} > 0
  if plan.rough then
    for _, cliff in pairs(surface.find_entities_filtered{area = area, type = "cliff"}) do
      if cliff.valid then cliff.destroy{do_cliff_correction = true} end
    end
    for _, enemy in pairs(surface.find_entities_filtered{position = {x, y}, radius = clear_of(plan), force = "enemy"}) do
      local at, body = enemy.position, next(enemy.prototype.corpses or {})
      enemy.destroy()
      local inside = at.x > area[1][1] and at.x < area[2][1] and at.y > area[1][2] and at.y < area[2][2] -- the plan has its own there
      local corpse = body and not inside and prototypes.entity[body].type == "corpse" and surface.create_entity{name = body, position = at, direction = defines.direction.north}
      if corpse then corpse.corpse_expires = false end
    end
  end
  for _, entity in pairs(surface.find_entities_filtered{area = area, type = {"tree", "simple-entity"}}) do
    local at = entity.position
    if entity.type == "simple-entity" or letter(plan, at.x - x, at.y - y) ~= "." then entity.destroy() end
  end
end

-- Lays a row of its ground: adds to the tiles, and to the tufts that grow on them.
local function lay_row(job, surface, plan, row, tiles, tufts)
  local letters, left, y = plan.ground[row], job.x + plan.left - 1, job.y + plan.top + row - 1
  for place = 1, #letters do
    local mark = letters:sub(place, place)
    local name = plan.tiles[mark]
    if job.wet and surface.get_tile(left + place, y).collides_with("water_tile") then
      job.drained[#job.drained + 1] = {left + place, y}
      if mark == "," then name = LEVEL end
    end
    if name and prototypes.tile[name] then
      local at = {left + place, y}
      tiles[#tiles + 1] = {name = name, position = at}
      surface.destroy_decoratives{position = at} -- sand would lie on the floor
      if name == "grass-1" then -- where the map drew it, tufts would stand on it too
        local kind = TUFTS[(row * 7 + place * 3) % 8 + 1]
        if kind and prototypes.decorative[kind] then
          tufts[#tufts + 1] = {name = kind, position = at, amount = 1 + (row + place) % 3}
        end
      end
    end
  end
end

local function put_part(job, surface, part)
  if not prototypes.entity[part.name] then return end -- another mod may have taken it out
  local entity = surface.create_entity
  {
    name = part.name, position = {job.x + part.position[1], job.y + part.position[2]}, direction = part.direction, type = part.type, inventory_size = part.slots,
    force = "neutral", raise_built = true, create_build_effect_smoke = false, preserve_ghosts_and_corpses = true,
  }
  if not (entity and entity.valid) then return end
  if part.variation then entity.graphics_variation = part.variation end
  if part.goods then fill(entity, part) end
  local fuel = part.fuel and entity.get_fuel_inventory() -- another mod may have given it power
  if fuel then fuel.insert{name = "coal", count = part.fuel} end
  if part.stays then entity.corpse_expires = false end
  if part.recipe and entity.type == "assembling-machine" and prototypes.recipe[part.recipe] then entity.set_recipe(part.recipe) end -- a furnace of Krastorio 2
  if part.id then job.made[part.id] = entity end
end

-- Builds one more bit of the place that is being built. Once it stands, somebody keeps an eye on it.
local function build()
  local state = storage.workshops
  local job = state and state.building
  if not job then return end
  local surface, plan = game.get_surface(job.surface), WORKSHOPS[job.at]
  if not surface then state.building = nil
  elseif not job.rows then
    clear(job, surface, plan)
    job.rows, job.parts, job.made = 0, 0, {}
  elseif job.rows < #plan.ground then
    local tiles, tufts = {}, {}
    job.drained = {}
    repeat
      job.rows = job.rows + 1
      lay_row(job, surface, plan, job.rows, tiles, tufts)
    until job.rows == #plan.ground or #tiles + #plan.ground[1] > TILES
    surface.set_tiles(tiles, true, false, true, false) -- without tile correction the grass would end in squares
    surface.create_decoratives{decoratives = tufts}
    for _, at in pairs(job.drained) do -- the water would come back where somebody takes up the floor
      if surface.get_hidden_tile(at) then surface.set_hidden_tile(at, LEVEL) end
    end
  elseif job.parts < #plan.parts then
    local last = math.min(#plan.parts, job.parts + PARTS)
    for i = job.parts + 1, last do put_part(job, surface, plan.parts[i]) end
    job.parts = last
  else
    for id, entity in pairs(job.made) do -- another mod may have put its own in the place of one
      if not entity.valid then job.made[id] = nil end
    end
    if plan.finish then plan.finish(job.made) end
    state.building = nil
    for _, force in pairs(game.forces) do -- somebody's map got here meanwhile, and shows the land as it was
      if force.players[1] and seen(surface, job.area) then force.chart(surface, job.area) end
    end
    state.placed[#state.placed + 1] = {at = job.at, surface = job.surface, x = job.x, y = job.y, runs = false, pointed = false}
    state.asleep[#state.asleep + 1] = {at = job.at, surface = job.surface, x = job.x, y = job.y, area = job.area}
  end
end

-- Whether the next one may stand on a chunk, as far as that can be told without its land.
local function free(surface, chunk)
  local at, x, y = storage.workshops.next, chunk.x * 32 + 16, chunk.y * 32 + 16
  return fits(surface, at, x, y) and not seen(surface, area_of(WORKSHOPS[at], x, y))
end

local function try(surface, chunk)
  local state = storage.workshops
  local x, y = chunk.x * 32 + 16, chunk.y * 32 + 16
  local plan = WORKSHOPS[state.next]
  if not suits(surface, plan, x, y) then return false end
  state.building = {at = state.next, surface = surface.index, x = x, y = y, area = area_of(plan, x, y)}
  state.next = state.next + 1
  return true
end

-- The settings of a surface's land. Nauvis's are kept, as reading them takes long.
local function land_on(surface)
  if surface.name ~= "nauvis" then return land_of(surface) end
  local state = storage.workshops
  state.land = state.land or land_of(surface)
  return state.land
end

-- Whether a chunk and the land around it are made, as far as the map goes.
local function land_is_there(surface, chunk, round)
  local land
  for x = chunk.x - round, chunk.x + round do
    for y = chunk.y - round, chunk.y + round do
      if not surface.is_chunk_generated({x, y}) then
        land = land or land_on(surface)
        if on_map(land, x, y) then return false end
      end
    end
  end
  return true
end

-- Asks for the next chunk of that land that is missing, from the side of the start on, where the land beside it is there
-- already. The game makes all that is asked for at once, and a whole square of it took 28 ms in one tick. False if none is left
-- to ask for.
local function ask(surface, asking, round)
  local side, land = 2 * round + 1, nil
  local right, down = asking.x < 0 and -1 or 1, asking.y < 0 and -1 or 1
  while asking.at < side * side do
    local x, y = asking.x + right * (math.floor(asking.at / side) - round), asking.y + down * (asking.at % side - round)
    asking.at = asking.at + 1
    if not surface.is_chunk_generated({x, y}) then
      land = land or land_on(surface)
      if on_map(land, x, y) then
        surface.request_to_generate_chunks({x * 32 + 16, y * 32 + 16}, 0)
        return true
      end
    end
  end
  return false
end

-- Whether it is time to look for a place for a workshop on a new map: when players have found the one two before it, or a later one.
local function due(surface, at)
  if at <= EARLY then return true end
  for _, shop in pairs(storage.workshops.placed) do
    if shop.surface == surface.index and shop.at >= at - 2 and seen(surface, {{shop.x, shop.y}, {shop.x + 1, shop.y + 1}}) then return true end
  end
  return false
end

-- Goes through the chunks to try, as far as their land is there, a few at a time.
local function search(surface)
  local state = storage.workshops
  local round = round_of(WORKSHOPS[state.next])
  for _ = 1, 5 do
    local chunk = state.tries[1]
    if not chunk then return end
    local hopeful = free(surface, chunk)
    if hopeful and not land_is_there(surface, chunk, round) then
      local asking = state.asking
      if not (asking and asking.x == chunk.x and asking.y == chunk.y) then
        state.asking = {x = chunk.x, y = chunk.y, at = 0}
        state.land = nil -- a script may have made the map smaller: what lies past its new edge never comes
      end
      return -- ask_on() asks for it, a chunk a tick, and a later look finds it there
    end
    table.remove(state.tries, 1)
    if hopeful and try(surface, chunk) then
      state.tries, state.wider = {}, nil
      state.drawing = state.drawing and WORKSHOPS[state.next] ~= nil
      return
    end
    if not state.tries[1] and state.drawing then -- no place in its ring: the next ones out, and then as on a map that is under way
      state.wider = (state.wider or 0) + 1
      if state.wider <= WIDER then state.tries = draw(surface, state.next) else state.drawing, state.wider = false, nil end
    end
  end
end

-- Land that somebody explores on a map that is under way.
local function chunk_generated(event)
  local surface, state, chunk = event.surface, storage.workshops, event.position
  if not state or state.drawing or not WORKSHOPS[state.next] or surface.name ~= "nauvis" then return end
  local land = land_on(surface)
  if (chunk.x * 3 + chunk.y * 5 + land.seed) % ONE_IN ~= 0 or how_far(land, chunk.x, chunk.y) <= FAR or not settings.global[SETTING].value then return end
  local now = state.tries[1] -- what the search asks for is not explored, or it would go on and on by itself
  if now and math.max(math.abs(chunk.x - now.x), math.abs(chunk.y - now.y)) <= round_of(WORKSHOPS[state.next]) then return end
  state.tries[#state.tries + 1] = {x = chunk.x, y = chunk.y}
end

local function carry(belts)
  for _, belt in pairs(belts) do
    if belt.get_transport_line(1).get_item_count() + belt.get_transport_line(2).get_item_count() > 0 then return true end
  end
  return false
end

-- Whether goods are on every row of belts that they only reach when the workshop runs, and one of its last lamps has power.
-- Nothing when such a row or all of those lamps are gone.
local function runs(surface, plan, x, y)
  local all = true
  if plan.lit then
    local lamps = surface.find_entities_filtered{type = "lamp", area = {{x + plan.lit[1][1], y + plan.lit[1][2]}, {x + plan.lit[2][1], y + plan.lit[2][2]}}}
    if not lamps[1] then return end
    all = false
    for _, lamp in pairs(lamps) do all = all or lamp.energy > 0 end
  end
  for _, row in pairs(plan.proof or {}) do
    local belts = surface.find_entities_filtered{area = {{x + row[1][1], y + row[1][2]}, {x + row[2][1], y + row[2][2]}}, type = "transport-belt"}
    if not belts[1] then return end
    all = all and carry(belts)
  end
  return all
end

-- The missing part, when a player has put it back the right way.
local function put_back(surface, plan, x, y)
  local part = plan.missing
  if not part then return end
  local found = surface.find_entities_filtered{name = part.name, position = {x + part.position[1], y + part.position[2]}, direction = part.direction}[1]
  if found and found.force.players[1] and (not part.type or found.belt_to_ground_type == part.type) then return found end
end

-- The force of whoever closed its gap, or else built something there, or stands there.
local function mender(surface, plan, area, x, y)
  if plan.gap then
    local at = {x + plan.gap[1] + 0.5, y + plan.gap[2] + 0.5}
    for _, entity in pairs(surface.find_entities_filtered{position = at, radius = 1, type = "character", invert = true}) do
      if entity.force.players[1] then return entity.force end
    end
  end
  for _, force in pairs(game.forces) do
    if force.players[1] and surface.count_entities_filtered{area = area, force = force, limit = 1} > 0 then return force end
  end
end

local NOBODYS = {["corpse"] = true, ["rail-remnants"] = true, ["character-corpse"] = true}
local function hand_over(surface, plan, area, force)
  local names, listed = {}, {}
  for _, part in pairs(plan.parts) do
    local prototype = prototypes.entity[part.name]
    if prototype and not NOBODYS[prototype.type] and not listed[part.name] then
      listed[part.name] = true
      names[#names + 1] = part.name
    end
  end
  local wrecks = surface.find_entities_filtered{area = area, type = {"corpse", "rail-remnants"}}
  for _, wreck in pairs(wrecks) do wreck.corpse_immune_to_entity_placement = true end -- what gets a new force wipes them away
  for _, entity in pairs(surface.find_entities_filtered{area = area, name = names, force = "neutral"}) do entity.force = force end
  for _, wreck in pairs(wrecks) do if wreck.valid then wreck.corpse_immune_to_entity_placement = false end end
  local waking = storage.workshops.waking or {}
  storage.workshops.waking = waking
  waking[#waking + 1] = {surface = surface.index, area = area}
end

-- Wakes the garden of a place that was handed over, a moment later: both in one tick would be too much for a large one.
local function wake(waking)
  local place = table.remove(waking)
  local surface, area = game.get_surface(place.surface), place.area
  if not surface then return end
  gardens.find_on(surface, area)
  for x = math.floor(area[1][1] / 16) * 16 + 8, area[2][1] + 8, 16 do -- every garden plot it has a part of
    for y = math.floor(area[1][2] / 16) * 16 + 8, area[2][2] + 8, 16 do gardens.feed(surface, {x = x, y = y}) end
  end
end

-- Turns the boards of workshops that run to the next one.
local function point()
  for _, shop in pairs(storage.workshops.placed) do
    local post = WORKSHOPS[shop.at].signpost
    local other = shop.runs and post and not shop.pointed and standing(shop.surface, shop.at + 1)
    local surface = other and game.get_surface(shop.surface)
    if surface then
      shop.pointed = true
      local aim = way(shop, other.x, other.y)
      local bring = (WORKSHOPS[other.at].missing or {}).name
      local tiles = math.floor(math.sqrt((other.x - shop.x) ^ 2 + (other.y - shop.y) ^ 2) / 10 + 0.5) * 10
      signposts.point(surface, {x = shop.x + post[1], y = shop.y + post[2]}, aim, bring, tostring(tiles))
    end
  end
end

-- Looks for a place for the next one.
local function seek(state)
  local surface = game.get_surface("nauvis")
  if not surface or not settings.global[SETTING].value then state.tries, state.drawing = {}, false
  elseif state.tries[1] then search(surface)
  elseif due(surface, state.next) then
    state.tries = draw(surface, state.next)
    if not state.tries[1] then -- its whole ring is taken or off the map
      state.wider = (state.wider or 0) + 1
      if state.wider > WIDER then state.drawing, state.wider = false, nil end
    end
  end
end

-- Whether a workshop runs or its missing part is back. It is handed over then. False once nobody has to look at it any more.
local function check(shop)
  local surface, plan = game.get_surface(shop.surface), WORKSHOPS[shop.at]
  if not surface then return false end
  local area = area_of(plan, shop.x, shop.y)
  local force = mender(surface, plan, area, shop.x, shop.y)
  shop.busy = force ~= nil or nil
  if not force then return end
  local running = runs(surface, plan, shop.x, shop.y)
  local part = running == false and put_back(surface, plan, shop.x, shop.y)
  if running == false and not part then return end
  hand_over(surface, plan, area, part and part.force or force)
  if running == nil then return false end -- somebody takes it apart: the rest is theirs too, for their robots
  for _, other in pairs(storage.workshops.placed) do
    if other.surface == shop.surface and other.at == shop.at and other.x == shop.x and other.y == shop.y then other.runs = true end
  end
  return false
end

local function look()
  local state = storage.workshops
  if not state then return end
  if (state.tries[1] or state.drawing) and not state.building then seek(state) end
  local asleep = state.asleep
  if asleep[1] then
    local turn = (state.turn or 0) % #asleep + 1
    state.turn = turn
    for i = #asleep, 1, -1 do
      if (i == turn or asleep[i].busy) and check(asleep[i]) == false then table.remove(asleep, i) end
    end
  end
  if state.placed[1] then point() end
end

-- Asks for more of the land that the first try waits for.
local function ask_on(state)
  local surface, chunk, plan, asking = game.get_surface("nauvis"), state.tries[1], WORKSHOPS[state.next], state.asking
  if not (surface and chunk and plan and settings.global[SETTING].value and asking.x == chunk.x and asking.y == chunk.y
    and ask(surface, asking, round_of(plan))) then state.asking = nil end
end

-- How many bits of a place to build in this tick.
local function pace(job, tick)
  local surface, area = game.get_surface(job.surface), job.area
  if surface and seen(surface, {{area[1][1] - NEAR, area[1][2] - NEAR}, {area[2][1] + NEAR, area[2][2] + NEAR}}) then
    if not job.rows then return 1 end -- to clear the ground is enough for one tick
    return seen(surface, area) and RUSH or HURRY
  end
  return tick % BUILD_TICKS == BUILD_TURN and 1 or 0
end

-- The heavy work, if there is any, bit by bit. Not on the ticks of look(), which has some of its own: it hands a place over.
local function work(event)
  local state = storage.workshops
  if not state or event.tick % LOOK_TICKS == 0 then return end
  if state.asking then ask_on(state) end
  if state.building then
    for _ = 1, pace(state.building, event.tick) do build() end
  elseif state.waking and state.waking[1] then wake(state.waking) end
end

local every_tick = own_turn.add(1, 0, work)
every_tick[LOOK_TICKS] = look

local function fresh() return {next = 1, tries = {}, drawing = false, placed = {}, asleep = {}} end

return
{
  on_init = function()
    if script.level.is_simulation then return end -- the scenes in Tips and tricks
    local surface = game.tick == 0 and game.get_surface("nauvis")
    storage.workshops = fresh()
    if surface then storage.workshops.tries, storage.workshops.drawing = draw(surface, 1), true end
  end,
  on_configuration_changed = function()
    storage.workshops = storage.workshops or fresh()
    storage.workshops.land = nil -- another mod may have changed the map's settings
  end,
  events = {[defines.events.on_chunk_generated] = chunk_generated},
  on_nth_tick = every_tick,
  -- For tests, which can't change our setting themselves, and for the pictures of the mod page.
  add_remote_interface = function()
    remote.add_interface("solarpunk-workshops", {
      allow = function(on) settings.global[SETTING] = {value = on} end,
      -- Finds one workshop a place on a surface, at once.
      find = function(surface_index, at)
        local surface, state = game.get_surface(surface_index), storage.workshops
        if at == 1 then state.placed = {} end -- those of a surface that is gone, whose number this one may have
        state.next, state.tries, state.drawing = at, draw(surface, at), false
        while state.tries[1] do
          local chunk = state.tries[1]
          surface.request_to_generate_chunks({chunk.x * 32 + 16, chunk.y * 32 + 16}, round_of(WORKSHOPS[at]))
          surface.force_generate_chunk_requests()
          search(surface)
        end
        while state.building do build() end
        return state.next > at
      end,
      -- Builds one there, bit by bit as in a game, or at once.
      place = function(surface_index, at, x, y, slowly)
        while storage.workshops.building do build() end
        storage.workshops.building = {at = at, surface = surface_index, x = x, y = y, area = area_of(WORKSHOPS[at], x, y)}
        while storage.workshops.building and not slowly do build() end
      end,
      state = function() return storage.workshops end,
      -- As on a map from before there were workshops.
      old_map = function() storage.workshops = fresh() end,
      plan = function(at)
        local plan = WORKSHOPS[at]
        return plan and {name = plan.name, parts = plan.parts, proof = plan.proof, lit = plan.lit, missing = plan.missing, gap = plan.gap, signpost = plan.signpost, left = plan.left, top = plan.top, width = #plan.ground[1], height = #plan.ground}
      end,
    })
  end,
}
