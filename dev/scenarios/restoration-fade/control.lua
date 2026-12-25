-- The setting "Restored land needs its port": when the last port over restored land is gone, nothing
-- happens for an hour, then the desert returns, slowly and from the outside in, to what it was.
-- Two deserts side by side: one loses its port for good, the other gets a new one half way through.
local DESERT = {"sand-1", "sand-2", "sand-3", "red-desert-0", "red-desert-1", "red-desert-2", "red-desert-3"}
local SOIL = {"dry-dirt", "dirt-1", "dirt-2", "dirt-3", "dirt-4", "dirt-5", "dirt-6", "dirt-7"}
local GRASS = {"grass-1", "grass-2", "grass-3", "grass-4"}
local PORT = "solarpunk-restoration-port"
local LOST, KEPT = 0, 160 -- the middles of the deserts, too far apart to share a port
local HALF = 15
local WORN = {{-30, -5}, {-26, 5}} -- grass that dirty air wore to soil, which hides the grass it was, beside the desert that loses its port

local function area(x, half) return {{x - half, -half}, {x + half, half}} end
local function count(box, names) return game.surfaces[1].count_tiles_filtered{area = box, name = names} end
local function fill(box, name)
  local tiles = {}
  for x = box[1][1], box[2][1] - 1 do for y = box[1][2], box[2][2] - 1 do
    tiles[#tiles + 1] = {name = name, position = {x, y}}
  end end
  game.surfaces[1].set_tiles(tiles)
end
local function build(name, position)
  local entity = game.surfaces[1].create_entity{name = name, position = position, force = "player", raise_built = true}
  assert(entity, "can't build " .. name)
  return entity
end
local function build_port(x)
  build("infinity-pipe", {x - 2.5, -0.5}).set_infinity_pipe_filter{name = "water", percentage = 1}
  return build(PORT, {x, 0})
end
local function needs_port(on) remote.call("solarpunk-restoration", "set_land_needs_port", on) end

script.on_init(function()
  local s = game.surfaces[1]
  s.request_to_generate_chunks({80, 0}, 6)
  s.force_generate_chunk_requests()
  for _, e in pairs(s.find_entities({{-96, -96}, {256, 96}})) do if e.type ~= "character" then e.destroy() end end
  fill({{-96, -96}, {256, 96}}, "grass-1")
  s.destroy_decoratives{}
  for _, x in pairs({LOST, KEPT}) do
    fill({{x - 15, -15}, {x, 15}}, "red-desert-1")
    fill({{x, -15}, {x + 15, 5}}, "sand-2")
    fill({{x, 5}, {x + 15, 15}}, "dirt-2") -- soil from the start goes back to soil
    fill({{x + 8, -10}, {x + 12, -6}}, "concrete")
  end
  fill(WORN, "dirt-4")
  for x = WORN[1][1], WORN[2][1] - 1 do for y = WORN[1][2], WORN[2][2] - 1 do s.set_hidden_tile({x, y}, "grass-1") end end
  -- Desert across the edge of a port's reach: it must still come to rest.
  fill({{KEPT + 52, -10}, {KEPT + 65, 10}}, "sand-1")
end)

local function setup()
  storage.ports = {}
  for _, x in pairs({LOST, KEPT}) do
    build("electric-energy-interface", {x, 24})
    build("substation", {x + 4, 20}); build("substation", {x + 4, 6})
    storage.ports[x] = build_port(x)
  end
end

local function desert_as_before(x)
  assert(count(area(x, HALF), GRASS) == 0, "no green left at " .. x)
  assert(count({{x - 15, -15}, {x, 15}}, "red-desert-1") == 450, "red desert again")
  assert(count({{x, -15}, {x + 15, 5}}, "sand-2") == 300 - 16, "sand again")
  assert(count({{x, 5}, {x + 15, 15}}, "dirt-2") == 150, "soil again")
  assert(count({{x + 8, -10}, {x + 12, -6}}, "concrete") == 16, "floors stay")
  assert(game.surfaces[1].get_tile(x + 9, -8).hidden_tile == "sand-2", "the ground under floors fades too")
end
local function bare(x) return count(area(x, HALF), DESERT) + count(area(x, HALF), SOIL) end

local HOUR = 3600
local at = -- seconds after the ports are gone
{
  [600] = function()
    assert(bare(LOST) + bare(KEPT) == 0, "with the setting off, green land needs no port")
    needs_port(true)
  end,
  [600 + HOUR - 60] = function() assert(bare(LOST) + bare(KEPT) == 0, "nothing changes in the first hour") end,
  [600 + HOUR + 1800] = function()
    local lost = bare(LOST)
    log("Bare after half an hour of fading: " .. lost .. " of 900 tiles, " .. count(area(LOST, HALF), DESERT) .. " of them desert")
    assert(lost > 200 and lost < 800, "slowly")
    assert(count(area(LOST, HALF), DESERT) == 0, "first only soil shows")
    assert(count(area(LOST, 4), GRASS) == 64, "the middle goes last")
    storage.back = build_port(KEPT)
  end,
}

script.on_nth_tick(60, function(event)
  local second, s = event.tick / 60, game.surfaces[1]
  if second == 1 then return setup() end
  if second < 60 then return end
  if not storage.left then
    if not (storage.ports[LOST].disabled_by_script and storage.ports[KEPT].disabled_by_script) then return end
    assert(bare(LOST) + bare(KEPT) == 0, "both are restored")
    assert(count(WORN, SOIL) == 0, "worn grass is green again")
    storage.natural = count({{-96, -96}, {256, 96}}, "grass-1") - count(area(LOST, HALF), "grass-1") - count(area(KEPT, HALF), "grass-1")
    storage.trees = s.count_entities_filtered{type = {"tree", "plant"}}
    storage.ports[LOST].destroy(); storage.ports[KEPT].destroy()
    for _, x in pairs({LOST, KEPT}) do s.find_entity("infinity-pipe", {x - 2.5, -0.5}).destroy() end
    storage.left = second
    log("Both restored at second " .. second)
    return
  end
  local since = second - storage.left
  if at[since] then return at[since]() end
  if storage.back and since % 60 == 0 and count(area(LOST, HALF), GRASS) == 0 and count(area(LOST, HALF), "dirt-4") + count(area(LOST, HALF), "dirt-6") == 0 then
    log("Desert again " .. (since - 600 - HOUR) / HOUR .. " hours after the first hour")
    desert_as_before(LOST)
    assert(count(WORN, SOIL) == 0, "worn land that was grass stays green, " .. count(WORN, SOIL) .. " tiles are soil")
    assert(bare(KEPT) == 0, "land with a port again is green again, " .. bare(KEPT) .. " tiles are not")
    assert(count({{-96, -96}, {256, 96}}, "grass-1") - count(area(KEPT, HALF), "grass-1") >= storage.natural - 40, "natural grass stays")
    assert(s.count_entities_filtered{type = {"tree", "plant"}} >= storage.trees, "trees stay")
    log("PASS restoration-fade at second " .. second)
    script.finish_test()
  end
  assert(since < 600 + HOUR + 3 * HOUR, "the desert should be back by now: "
    .. count(area(LOST, HALF), GRASS) .. " tiles of grass and " .. bare(LOST) .. " bare")
end)
