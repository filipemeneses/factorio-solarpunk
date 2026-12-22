-- Someone strolls along a boardwalk, out onto a pier and back. Run with capture.py in a fresh base-game scenario.
local FRAMES, EVERY = 96, 4
local function fill(s, name, x0, y0, x1, y1)
  local tiles = {}
  for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
  s.set_tiles(tiles, true)
end
local function prepare(s)
  s.request_to_generate_chunks({12, 6}, 3)
  s.force_generate_chunk_requests()
  local area = {{-30, -30}, {60, 45}}
  for _, e in pairs(s.find_entities_filtered{area = area}) do if e.type ~= "character" then e.destroy() end end
  s.destroy_decoratives{area = area}
  fill(s, "solarpunk-garden-grass", -30, -30, 60, 45)
  fill(s, "solarpunk-flower-meadow", -30, -30, 9, 3)
  fill(s, "solarpunk-flower-garden", 6, 8, 11, 45)
  fill(s, "solarpunk-gravel-path", 0, -30, 2, 5)
  fill(s, "water", 14, -30, 60, 45)
  fill(s, "solarpunk-boardwalk", -30, 5, 14, 8)
  fill(s, "solarpunk-boardwalk-horizontal", 3, 8, 5, 45)
  fill(s, "solarpunk-boardwalk-horizontal", 12, 8, 14, 12)
  fill(s, "solarpunk-pier", 14, 5, 21, 8)
  fill(s, "solarpunk-pier", 18, 3, 21, 10)
  local function place(name, x, y)
    return assert(s.create_entity{name = name, position = {x, y}, force = "player", create_build_effect_smoke = false}, name)
  end
  for x = -4.5, 13, 8 do place("solarpunk-lamp-post-pole", x, 4.5) end
  for x = 5, 9, 2 do place("solarpunk-planter-box", x, 3) end
  s.create_entity{name = "tree-01", position = {12, 2}, force = "neutral"}
  s.create_entity{name = "tree-01", position = {0, 11.5}, force = "neutral"}
  storage.walker = place("character", 1, 6.5)
  s.daytime, s.freeze_daytime, s.show_clouds = 0, true, false
end
script.on_event(defines.events.on_tick, function(event)
  local s, t = game.surfaces[1], event.tick - 60
  if event.tick == 5 then prepare(s) end
  if t < 0 then return end
  local e, half = storage.walker, FRAMES * EVERY / 2
  -- Out to the head of the pier, a look at the water, back and a rest: the last frame meets the first.
  local x, way = e.position.x, nil
  if t < half and x < 19.5 then way = defines.direction.east elseif t >= half and x > 1.15 then way = defines.direction.west end
  if way then e.walking_state = {walking = true, direction = way}
  else e.walking_state = {walking = false, direction = defines.direction.east} end
  if t % EVERY == 0 and t / EVERY < FRAMES then
    game.take_screenshot{surface = s, position = {11, 6.5}, resolution = {768, 384}, zoom = 1,
                         path = string.format("boardwalk%03d.png", t / EVERY), show_entity_info = false, force_render = true, daytime = 0}
  elseif t == FRAMES * EVERY + 30 then log("Capture complete") end
end)
