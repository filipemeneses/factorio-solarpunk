-- Birds from the woods and fish in the garden pond, run by capture_woods.py. The engineer really fells a tree and the car
-- really passes: nothing is staged but the place.
local KINDS = {"tree-01", "tree-02", "tree-04", "tree-05"}
local WOOD, ROAD, POND = 0, 200, 400
local FELL, DRIVE, SWIM = 90, 60, 128 -- frames
local SWIM_AT = 8000 -- ticks

local function put(s, name, x, y, extra)
  local spec = {name = name, position = {x, y}, force = "player", raise_built = true, create_build_effect_smoke = false}
  for k, v in pairs(extra or {}) do spec[k] = v end
  return s.create_entity(spec) or error(name)
end

local function field(s, cx, tile)
  s.request_to_generate_chunks({cx, 0}, 3)
  s.force_generate_chunk_requests()
  local area = {{cx - 64, -64}, {cx + 64, 64}}
  for _, e in pairs(s.find_entities_filtered{area = area}) do if e.type ~= "character" then e.destroy() end end
  local tiles = {}
  for x = -64, 63 do for y = -64, 63 do tiles[#tiles + 1] = {name = tile(x, y), position = {cx + x, y}} end end
  s.set_tiles(tiles)
end
local function grass(x, y) return (math.sin(x * 0.3) + math.cos(y * 0.4 + x * 0.1) > 0.5) and "grass-2" or "grass-1" end

local function wood(s, cx, open)
  for x = -30, 30, 2.3 do for y = -20, 20, 2.3 do
    local px, py = x + math.random() * 1.4 - 0.7, y + math.random() * 1.4 - 0.7
    if not open(px, py) then put(s, KINDS[math.random(#KINDS)], cx + px, py, {force = "neutral"}) end
  end end
end

local function shot(s, name, x, y, size, zoom)
  game.take_screenshot{surface = s, position = {x, y}, resolution = size, zoom = zoom, anti_alias = true,
    daytime = 0, show_gui = false, show_entity_info = false, force_render = true, hide_clouds = true, path = name}
end

script.on_event(defines.events.on_player_created, function(event)
  local player, s = game.get_player(event.player_index), game.surfaces[1]
  if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
  s.freeze_daytime, s.daytime = true, 0
  math.randomseed(7)
  field(s, WOOD, grass)
  wood(s, WOOD, function(x, y) return x ^ 2 + (y - 2) ^ 2 < 9 or math.abs(x) < 2 and y > 2 end)
  field(s, ROAD, function(x, y) return math.abs(y - 1) < 2.5 and "dirt-3" or grass(x, y) end)
  wood(s, ROAD, function(_, y) return math.abs(y - 1.5) < 3.5 end)
  field(s, POND, function(x, y) return (x + 9) ^ 2 + (y - 5) ^ 2 < 16 and "solarpunk-flower-meadow" or "solarpunk-garden-grass" end)
  -- Not announced, or the script would begin their growth afresh.
  for i = 0, 2 do put(s, "solarpunk-garden-pond", POND + (i - 1) * 8, 0, {raise_built = false}).graphics_variation = i * 4 + 4 end
  put(s, "solarpunk-timber-bench", POND - 4, 3.5) put(s, "solarpunk-planter-box", POND + 4, 3)
  player.teleport{WOOD, 1.2}
  storage.start, storage.player = game.tick, player
end)

script.on_event(defines.events.on_tick, function(event)
  if not storage.start then return end
  local s, t, player = game.surfaces[1], event.tick - storage.start - 60, storage.player
  if t < 0 then return end
  game.speed = t > 400 and t < SWIM_AT - 100 and (storage.filmed or not storage.rose) and 20 or 1
  if t < FELL * 3 then
    if t % 3 == 0 then shot(s, string.format("fell%03d.png", t / 3), WOOD, -3, {1280, 720}, 1) end
    local tree = storage.tree
    if t == 20 then
      storage.tree = s.get_closest(player.position, s.find_entities_filtered{type = "tree", position = player.position, radius = 5})
    elseif tree and tree.valid then
      player.update_selected_entity(tree.position)
      player.mining_state = {mining = true, position = tree.position}
    end
  elseif t == FELL * 3 then
    player.teleport{ROAD - 24, 1}
    storage.car = put(s, "car", ROAD - 24, 1)
    storage.car.insert{name = "coal", count = 5}
    storage.car.set_driver(player)
    storage.car.orientation = 0.25
  elseif t >= 400 and t < SWIM_AT and not storage.filmed then
    local car = storage.car
    if car.position.x > ROAD + 26 then car.teleport{ROAD - 26, 1} end
    car.orientation, car.speed = 0.25, 0.14
    if not storage.rose then -- birds are rare: drive on until some rise before the camera
      for _, o in pairs(rendering.get_all_objects("solarpunk")) do
        if o.type == "animation" and o.animation == "solarpunk-bird-flying" then
          local at = o.target.position
          if math.abs(at.x - ROAD) < 14 and math.abs(at.y) < 9 then storage.rose = t end
        end
      end
      if storage.rose then log("Birds after " .. t - 400 .. " ticks of driving") end
    end
    local step = storage.rose and t - storage.rose or -1
    if step >= 0 and step % 3 == 0 then shot(s, string.format("drive%03d.png", step / 3), ROAD, 0, {1280, 720}, 1) end
    storage.filmed = step == (DRIVE - 1) * 3
  elseif t >= SWIM_AT and t < SWIM_AT + SWIM * 6 then
    if (t - SWIM_AT) % 6 == 0 then shot(s, string.format("swim%03d.png", (t - SWIM_AT) / 6), POND, 0, {1104, 400}, 1.35) end
    if t == SWIM_AT then
      for i, name in ipairs{"rectangle", "bean", "round"} do shot(s, "pond-" .. name .. ".png", POND + (i - 2) * 8, 0, {1024, 768}, 4) end
    end
  elseif t == SWIM_AT + SWIM * 6 + 20 then log("Capture complete") end
end)
