-- The dead tree previews for README.md, run by capture_trees.py.
-- With the base game, two GIFs: a seed bomb thrown at a dead grove, and a restoration port replacing a
-- dead forest. With Space Age, one still to check the alert: a port that has run out of tree seeds.
local KINDS = {"tree-01", "tree-02", "tree-04", "tree-05"}
local PORT = "solarpunk-restoration-port"
local BOMB = {x = 0, frames = 60}
local FOREST = {x = 200, frames = 84, every = 66}

local function put(s, name, x, y, extra)
  local spec = {name = name, position = {x, y}, force = "player", raise_built = true, create_build_effect_smoke = false}
  for k, v in pairs(extra or {}) do spec[k] = v end
  return s.create_entity(spec) or error(name)
end

local function field(s, cx, half)
  s.request_to_generate_chunks({cx, 0}, math.ceil(half / 32) + 1)
  s.force_generate_chunk_requests()
  local area = {{cx - half, -half}, {cx + half, half}}
  for _, e in pairs(s.find_entities_filtered{area = area}) do if e.type ~= "character" then e.destroy() end end
  local tiles = {}
  for x = -half, half - 1 do for y = -half, half - 1 do
    tiles[#tiles + 1] = {name = (math.sin(x * 0.3) + math.cos(y * 0.4 + x * 0.1) > 0.5) and "grass-2" or "grass-1", position = {cx + x, y}}
  end end
  s.set_tiles(tiles)
  s.destroy_decoratives{area = area}
end

-- As trees end up in dirty air: some bare, some with a few grey leaves.
local function dead_tree(s, x, y)
  if math.random() < 0.15 then return put(s, "dry-tree", x, y, {force = "neutral"}) end
  local tree = put(s, KINDS[math.random(#KINDS)], x, y, {force = "neutral"})
  local stage = math.random(2, 4)
  tree.tree_stage_index, tree.tree_gray_stage_index = stage, ({0, 12, 8, 4})[stage]
  return tree
end

local function shot(s, name, x, y, size, zoom, gui)
  game.take_screenshot{surface = s, position = {x, y}, resolution = size, zoom = zoom, anti_alias = true,
    daytime = 0, show_gui = gui or false, show_entity_info = false, force_render = true, hide_clouds = true, path = name}
end

script.on_event(defines.events.on_player_created, function(event)
  remote.call("solarpunk-view", "always", true) -- the camera is no player
  local player = game.get_player(event.player_index)
  player.set_controller{type = defines.controllers.spectator}
  local s = game.surfaces[1]
  s.freeze_daytime, s.daytime = true, 0
  math.randomseed(7)
  if script.active_mods["space-age"] then
    game.forces.player.technologies["tree-seeding"].researched = true
    field(s, 0, 64)
    player.teleport({0, 3})
  else
    field(s, BOMB.x, 32)
    for _, p in pairs{{-4, -1.5}, {-2, -3}, {0.5, -3.6}, {3, -2.4}, {4.2, 0}, {-3.2, 1.2}, {-1, 0}, {1.4, -0.4}, {2.4, 2.2}, {-1, 3}} do
      dead_tree(s, BOMB.x + p[1], p[2])
    end
    field(s, FOREST.x, 64)
    for x = -14, 14, 2.3 do for y = -9, 9, 2.3 do
      local px, py = x + math.random() - 0.5, y + math.random() - 0.5
      if math.abs(px) > 4.5 or math.abs(py) > 4.5 then dead_tree(s, FOREST.x + px, py) end
    end end
  end
  storage.port = put(s, PORT, script.active_mods["space-age"] and 0 or FOREST.x, 0)
  local x = storage.port.position.x
  put(s, "infinity-pipe", x - 2.5, -0.5).set_infinity_pipe_filter{name = "water", percentage = 1}
  put(s, "electric-energy-interface", x, 28); put(s, "substation", x + 3, 28); put(s, "substation", x + 3, 12); put(s, "substation", x, 10)
  if script.active_mods["space-age"] then
    for i = 0, 9 do dead_tree(s, -9 + i * 2, -7) end
    storage.port.set_recipe("solarpunk-replanting-flight")
    storage.port.insert{name = "tree-seed", count = 3}
  end
  for _, body in pairs(s.find_entities_filtered{type = "character"}) do body.destroy() end
  game.speed = 5
  storage.start, storage.player = game.tick, player
end)

script.on_event(defines.events.on_tick, function(event)
  if not storage.start then return end
  local s, t = game.surfaces[1], event.tick - storage.start
  if script.active_mods["space-age"] then
    -- First out of seeds, then full of wood.
    local function check(kind)
      local seen = {}
      for _, kinds in pairs(storage.player.get_alerts{}) do for _, alerts in pairs(kinds) do
        for _, alert in pairs(alerts) do seen[#seen + 1] = alert.icon and alert.icon.name or "?" end
      end end
      log("Alerts for " .. kind .. ": " .. table.concat(seen, ", "))
      storage.player.opened = storage.port
    end
    if t == 9000 then check("seeds")
    elseif t == 9010 then shot(s, "trees-alert-seeds.png", 0, 0, {1280, 800}, 1, true)
    elseif t == 9020 then
      storage.player.opened = nil
      storage.port.get_output_inventory().insert{name = "wood", count = 90}
      storage.port.insert{name = "tree-seed", count = 10}
    elseif t == 11000 then check("wood")
    elseif t == 11010 then shot(s, "trees-alert.png", 0, 0, {1280, 800}, 1, true)
    elseif t == 11020 then log("Capture complete") end
    return
  end
  local b = t - 60
  if b == 24 then put(s, "solarpunk-seed-bomb", BOMB.x, 9, {target = {BOMB.x, 0}, speed = 0.3}) end
  if b >= 0 and b < BOMB.frames * 3 and b % 3 == 0 then
    shot(s, string.format("bomb%03d.png", b / 3), BOMB.x, -1, {640, 400}, 1.1)
  end
  if t >= 60 and t < 60 + FOREST.frames * FOREST.every and b % FOREST.every == 0 then
    shot(s, string.format("forest%03d.png", b / FOREST.every), FOREST.x, 0, {960, 544}, 0.95)
  end
  if t == 100 + FOREST.frames * FOREST.every then log("Capture complete") end
end)
