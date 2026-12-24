local name = "solarpunk-seed-bomb"
script.on_init(function()
  local s = game.surfaces[1]
  s.request_to_generate_chunks({24, 12}, 2)
  s.force_generate_chunk_requests()
  for _, e in pairs(s.find_entities_filtered{area = {{0, 0}, {48, 24}}}) do e.destroy() end
  local tiles = {}
  for x = 0, 47 do
    for y = 0, 23 do
      tiles[#tiles+1] = {name = x < 24 and "grass-1" or "water", position = {x, y}}
    end
  end
  s.set_tiles(tiles)
  -- With Space Age the bomb comes with tree seeds.
  game.forces.player.technologies["solarpunk-gardening"].researched = true
  assert(game.forces.player.recipes[name].enabled == not script.active_mods["space-age"])
  storage.chest = assert(s.create_entity{name = "iron-chest", position = {12.5, 12.5}, force = "player"})
  storage.health = storage.chest.health
  storage.tree = assert(s.create_entity{name = "tree-01", position = {14, 12}})
  for _, x in ipairs({12, 36}) do
    assert(s.create_entity{name = name, position = {x, 2}, target = {x, 12}, speed = 0.3, force = "player"})
  end
end)

script.on_nth_tick(90, function(event)
  if event.tick == 0 then return end
  local s = game.surfaces[1]
  assert(storage.chest.valid and storage.chest.health == storage.health)
  assert(storage.tree.valid)
  local area = {{0, 0}, {24, 24}}
  local count = s.count_entities_filtered{area = area, type = "tree"} - 1
  if script.active_mods["space-age"] then
    assert(count == 0, "Expected seedlings instead of mature trees")
    count = s.count_entities_filtered{area = area, name = "tree-plant"}
  end
  assert(count >= 5 and count <= 10, "Grove size " .. count)
  assert(s.count_entities_filtered{area = {{24, 0}, {48, 24}}, type = {"tree", "plant"}} == 0)
  log("PASS seed-bomb") -- running out of ticks ends well too, so dev/check.py asks for this
  script.finish_test()
end)
