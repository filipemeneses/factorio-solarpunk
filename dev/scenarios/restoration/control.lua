-- Restoration ports: drones turn desert to soil and soil to grass, spend water to do it, leave what
-- isn't bare ground alone, and rest when the land is done.
-- Most of the area is grass from the start, so the test is short: a desert 60 tiles wide.
local DESERT = {"sand-1", "sand-2", "sand-3", "red-desert-0", "red-desert-1", "red-desert-2", "red-desert-3"}
local SOIL = {"dry-dirt", "dirt-1", "dirt-2", "dirt-3", "dirt-4", "dirt-5", "dirt-6", "dirt-7"}
local GRASS = {"grass-1", "grass-2", "grass-3", "grass-4"}
local LAND = {{-30, -30}, {30, 30}}
local PORT = "solarpunk-restoration-port"

local function count(area, names) return game.surfaces[1].count_tiles_filtered{area = area, name = names} end
local function fill(area, name)
  local tiles = {}
  for x = area[1][1], area[2][1] - 1 do for y = area[1][2], area[2][2] - 1 do
    tiles[#tiles + 1] = {name = name, position = {x, y}}
  end end
  game.surfaces[1].set_tiles(tiles)
end
local function build(name, position, force)
  local entity = game.surfaces[1].create_entity{name = name, position = position, force = force or "player", amount = 1000, raise_built = true}
  assert(entity, "can't build " .. name)
  return entity
end

script.on_init(function()
  local s = game.surfaces[1]
  s.request_to_generate_chunks({0, 0}, 6)
  s.force_generate_chunk_requests()
  for _, e in pairs(s.find_entities({{-190, -190}, {190, 190}})) do if e.type ~= "character" then e.destroy() end end
  fill({{-190, -190}, {190, 190}}, "grass-1")
  s.destroy_decoratives{}
  fill({{-30, -30}, {0, 30}}, "red-desert-1")
  fill({{0, -30}, {30, 30}}, "sand-2")
  fill({{10, 10}, {16, 16}}, "concrete")
  fill({{-20, 10}, {-14, 16}}, "water")
  fill({{10, -20}, {14, -16}}, "solarpunk-garden-grass")
end)

local function setup()
  local s = game.surfaces[1]
  remote.call("solarpunk-gardens", "set_growth_speed", 0) -- gardens keep the tier they are counted by
  assert(not game.forces.player.recipes[PORT].enabled, "the port waits for its technology")
  game.forces.player.technologies[PORT].researched = true
  assert(game.forces.player.recipes[PORT].enabled, "the technology unlocks the port")
  build("electric-energy-interface", {0, 40})
  build("substation", {4, 34}); build("substation", {8, 20}); build("substation", {8, 4})
  storage.port = build(PORT, {0, 0})
  storage.port.insert_fluid{name = "water", amount = 200}
  storage.kept =
  {
    ore = build("iron-ore", {-10.5, -10.5}, "neutral"), chest = build("wooden-chest", {-12.5, 5.5}),
    tree = build("tree-01", {20.5, -5.5}, "neutral"), cliff = build("cliff", {20, 20}, "neutral"),
  }
  storage.trees = s.count_entities_filtered{type = {"tree", "plant"}}
end

local at_seconds =
{
  [1] = setup,
}
-- Without water the port must stop. Then the water is turned on.
at_seconds[40] = function()
  local port = storage.port
  assert(count({{-2, -2}, {2, 2}}, PORT .. "-pool") == 12, "the game's water lies in the pool")
  assert(port.products_finished == 8, "200 water is 8 flights, not " .. port.products_finished)
  assert(count(LAND, SOIL) > 100, "desert turned to soil")
  assert(count(LAND, DESERT) > 2500, "and no more than 8 drones could reach")
  build("infinity-pipe", {-2.5, -0.5}).set_infinity_pipe_filter{name = "water", percentage = 1}
end

script.on_nth_tick(60, function(event)
  local second = event.tick / 60
  if at_seconds[second] then return at_seconds[second]() end
  if second < 41 then return end
  local s, port = game.surfaces[1], storage.port
  if not storage.second and port.disabled_by_script then
    log("Restored at second " .. second .. " after " .. port.products_finished .. " flights")
    assert(second > 300, "a slow change, not a sudden one")
    assert(count(LAND, DESERT) == 0 and count(LAND, SOIL) == 0, "no bare ground is left")
    assert(count({{10, 10}, {16, 16}}, "concrete") == 36 and count({{-20, 10}, {-14, 16}}, "water") == 36
      and count({{10, -20}, {14, -16}}, "solarpunk-garden-grass") == 16, "floors, water and gardens stay")
    for x = 10, 15 do
      local hidden = s.get_tile(x, 12).hidden_tile
      assert(hidden:find("^grass"), "the ground under floors is restored too, not " .. hidden)
    end
    for name, entity in pairs(storage.kept) do assert(entity.valid, "what stands on the land stays, " .. name .. " too") end
    assert(s.count_entities_filtered{type = {"tree", "plant"}} > storage.trees, "some trees are planted")
    local mix = {}
    for _, name in pairs(GRASS) do mix[#mix + 1] = name .. " " .. count(LAND, name) end
    log("Mix: " .. table.concat(mix, ", "))
    -- New bare ground wakes it. A second port shares the work, and the first is mined mid-flight.
    storage.second, storage.flights = second, port.products_finished
    fill({{-30, -30}, {-10, -10}}, "sand-1")
  elseif storage.second and not storage.other then
    assert(second < storage.second + 1200, "a resting port notices new bare ground")
    if port.products_finished > storage.flights + 3 then
      storage.other = build(PORT, {14, 0})
      build("infinity-pipe", {11.5, -0.5}).set_infinity_pipe_filter{name = "water", percentage = 1}
      port.destroy()
    end
  elseif storage.other and storage.other.disabled_by_script then
    assert(count({{-30, -30}, {-10, -10}}, DESERT) == 0 and count(LAND, SOIL) == 0, "another port finishes the job")
    -- The first port was lifted with its pool: the ground is back, and grass like the land around it.
    assert(count({{-190, -190}, {190, 190}}, PORT .. "-pool") == 12, "a port takes its pool along")
    assert(count({{-2, -2}, {2, 2}}, GRASS) == 16, "the ground under a lifted port is restored too")
    log("PASS restoration at second " .. second)
    script.finish_test()
  end
end)
