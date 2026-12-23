-- Healthy woods where someone watches, cars drive by and trees are felled, and many fully grown ponds. For bench.py woods.
--
-- Benchmarked, the remote "watch" stands in for one player. In a test (--test-save), which has a real player, trees are
-- felled and timed: "BENCHW|what|how many|Duration: x ms".

local FROM, PONDS = -150, 400
local VIEW = {x = 0, y = 0}

script.on_init(function()
  local surface = game.create_surface("bench", {
    default_enable_all_autoplace_controls = false, starting_area = 1, water = 0,
    autoplace_settings = {
      entity = {treat_missing_as_default = false}, decorative = {treat_missing_as_default = false},
      tile = {treat_missing_as_default = false, settings = {["grass-1"] = {}}},
    },
  })
  surface.request_to_generate_chunks({0, 0}, 9)
  surface.force_generate_chunk_requests()
  surface.freeze_daytime, surface.daytime = true, 0
  local trees = 0
  for x = FROM, -FROM, 2 do for y = FROM, -FROM, 2 do
    if math.abs(y - 4) > 3 and surface.create_entity{name = "tree-0" .. math.random(1, 2), position = {x + math.random(), y + math.random()}} then trees = trees + 1 end
  end end
  storage.cars = {}
  for i = 1, 4 do storage.cars[i] = surface.create_entity{name = "car", position = {i * 12 - 30, 4}, force = "player"} end
  for i = 0, PONDS - 1 do -- 1 to 4 is a rectangle, 5 to 8 a bean, 9 to 12 a circle; the last of each is fully grown
    local pond = surface.create_entity{name = "solarpunk-garden-pond", position = {-130 + i % 40 * 7, 170 + math.floor(i / 40) * 6}, force = "player"}
    pond.graphics_variation = i % 3 * 4 + 4 -- not announced, or the script would begin its growth afresh
  end
  remote.call("solarpunk-ambient-life", "watch", "bench", VIEW)
  log("BENCHWOODS " .. trees .. " trees, " .. PONDS .. " ponds")
end)

script.on_nth_tick(10, function()
  for _, car in pairs(storage.cars) do
    if car.position.x > 40 then car.teleport{-40, 4} end
    car.orientation, car.speed = 0.25, 0.15
  end
end)

local function fell(what, area, n, how)
  local trees = game.surfaces.bench.find_entities_filtered{type = "tree", area = area, limit = n}
  local profiler = helpers.create_profiler()
  for _, tree in pairs(trees) do how(tree) end
  profiler.stop()
  log{"", "BENCHW|", what, "|", #trees, "|", profiler}
end

script.on_event(defines.events.on_tick, function(event)
  if #game.connected_players == 0 then return end
  local player, t = game.players[1], event.tick
  if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
  if player.surface.name ~= "bench" then
    player.set_controller{type = defines.controllers.god}
    player.teleport({0, 0}, "bench")
    storage.start = t
  end
  -- Five rounds, each in woods of its own.
  local round, step = math.floor((t - storage.start) / 60) - 1, (t - storage.start) % 60
  if round >= 0 and round < 5 and step == 0 then
    local left = FROM + round * 60
    fell("felled by hand", {{left, FROM}, {left + 60, -40}}, 500, function(tree) player.mine_entity(tree, true) end)
    fell("burnt", {{left, 40}, {left + 60, -FROM}}, 500, function(tree) tree.die() end)
  elseif round == 5 then script.finish_test(true) end
end)
