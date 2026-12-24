-- Someone walks a round through a walled garden: out by one tall gate, along the boardwalk and back in by the other.
-- The wall goes on as the low fence.
-- Run with capture.py in a fresh base-game scenario.
local FRAMES, EVERY = 64, 3
local E, N, S, W = defines.direction.east, defines.direction.north, defines.direction.south, defines.direction.west
local ROUND = {{0.5, 5, S}, {9, 5, E}, {9, 0, N}, {0.5, 0, W}}
local FENCE, GATE = "solarpunk-timber-wall", "solarpunk-timber-wall-gate"

local function fill(s, name, x0, y0, x1, y1)
  local tiles = {}
  for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
  s.set_tiles(tiles, true)
end

local function prepare(s)
  s.request_to_generate_chunks({0, 0}, 3)
  s.force_generate_chunk_requests()
  local area = {{-40, -30}, {40, 40}}
  local player = game.connected_players[1]
  if player then player.set_controller{type = defines.controllers.spectator} end
  for _, e in pairs(s.find_entities_filtered{area = area}) do e.destroy() end
  fill(s, "solarpunk-garden-grass", -40, -30, 40, 40)
  s.destroy_decoratives{area = area}
  fill(s, "solarpunk-garden-grass", -40, -30, 40, 40)
  fill(s, "solarpunk-cottage-garden", -4, -1, 0, 2)
  fill(s, "solarpunk-flower-garden", 1, 1, 6, 2)
  fill(s, "solarpunk-gravel-path", 0, -1, 1, 4)
  fill(s, "solarpunk-gravel-path", 1, -1, 10, 1)
  fill(s, "solarpunk-gravel-path", 8, 1, 10, 4)
  fill(s, "solarpunk-boardwalk", -40, 4, 40, 6)
  local function place(name, x, y, direction)
    -- Raised, so the script hands the gates their leaves.
    return s.create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true, create_build_effect_smoke = false}
  end
  for x = -5, 6 do
    place(FENCE, x + 0.5, -1.5)
    place(x == 0 and GATE or FENCE, x + 0.5, 2.5, x == 0 and E or nil)
  end
  for y = -1, 1 do
    place(FENCE, -4.5, y + 0.5)
    place(y < 1 and GATE or FENCE, 6.5, y + 0.5, y < 1 and N or nil)
  end
  for x = -20, 20 do if x < -1 or x > 2 then place("solarpunk-timber-fence", x + 0.5, 6.5) end end
  for x = 7, 20 do place("solarpunk-timber-fence", x + 0.5, -1.5) end
  for x = -20, -6 do place("solarpunk-timber-fence", x + 0.5, -1.5) end
  place("solarpunk-planter-box", -2, 1)
  storage.walker, storage.leg = place("character", 0.5, 0), 1
  s.daytime, s.freeze_daytime, s.show_clouds = 0, true, false
end

script.on_event(defines.events.on_tick, function(event)
  local s, t = game.surfaces[1], event.tick - 240 -- by then every sprite is loaded
  if event.tick == 5 then prepare(s) end
  if t < 0 then return end
  local walker = storage.walker
  local leg = ROUND[storage.leg]
  if leg then
    local p = walker.position
    local left = leg[3] == S and leg[2] - p.y or leg[3] == E and leg[1] - p.x or leg[3] == N and p.y - leg[2] or p.x - leg[1]
    if left < 0.1 then storage.leg = storage.leg + 1 leg = ROUND[storage.leg] end
  end
  -- The last frame meets the first: back at the start, facing the first gate.
  walker.walking_state = {walking = leg ~= nil and t > 6, direction = leg and leg[3] or S}
  if t % EVERY == 0 and t / EVERY < FRAMES then
    game.take_screenshot{surface = s, position = {2.5, 1.2}, resolution = {768, 512}, zoom = 1.5,
                         path = string.format("wall%03d.png", t / EVERY), show_entity_info = false, force_render = true, daytime = 0}
  elseif t == FRAMES * EVERY + 30 then log("Capture complete, leg " .. storage.leg) end
end)
