-- The restoration port's window and info panel as the game shows them, run by capture_port_hud.py.
-- Each state is a port of its own, 300 tiles apart. Written for looking at, not for the mod page.
local PORT = "solarpunk-restoration-port"
local SPACE_AGE = script.active_mods["space-age"] ~= nil
local READY = 6000 -- by then the resting port has looked at all of its land
local STATES = SPACE_AGE and {"ground", "seeds", "no-seeds"} or {"working", "fertilized", "no-water", "restored"}
local LAND = {working = "sand-1", fertilized = "sand-1", ["no-water"] = "sand-1", ground = "sand-1"}

local function put(s, name, x, y, extra)
  local spec = {name = name, position = {x, y}, force = "player", raise_built = true, create_build_effect_smoke = false}
  for k, v in pairs(extra or {}) do spec[k] = v end
  return s.create_entity(spec) or error(name)
end

local function field(s, cx, name)
  s.request_to_generate_chunks({cx, 0}, 3)
  s.force_generate_chunk_requests()
  local area = {{cx - 75, -75}, {cx + 75, 75}}
  for _, e in pairs(s.find_entities_filtered{area = area}) do if e.type ~= "character" then e.destroy() end end
  local tiles = {}
  for x = -75, 74 do for y = -75, 74 do tiles[#tiles + 1] = {name = name, position = {cx + x, y}} end end
  s.set_tiles(tiles)
  s.destroy_decoratives{area = area}
end

script.on_event(defines.events.on_player_created, function(event)
  local player = game.get_player(event.player_index)
  local s = game.surfaces[1]
  s.freeze_daytime, s.daytime = true, 0
  game.forces.player.technologies[PORT].researched = true
  if SPACE_AGE then game.forces.player.technologies["tree-seeding"].researched = true end
  storage.ports = {}
  for i, state in ipairs(STATES) do
    local x = (i - 1) * 300
    field(s, x, LAND[state] or "grass-1")
    local port = put(s, PORT, x, 0)
    storage.ports[i] = port
    put(s, "electric-energy-interface", x + 8, -8); put(s, "substation", x + 5, -5)
    if state ~= "no-water" then put(s, "infinity-pipe", x - 2.5, -0.5).set_infinity_pipe_filter{name = "water", percentage = 1} end
    if state == "seeds" or state == "no-seeds" then
      for tx = -20, 20, 2 do for ty = 6, 40, 2 do put(s, "dead-tree-desert", x + tx, ty, {force = "neutral"}) end end
    end
  end
  player.insert{name = "solarpunk-fertilizer", count = 100}
  game.speed = 20
  storage.start, storage.player = game.tick, player
end)

script.on_event(defines.events.on_tick, function(event)
  if not storage.start then return end
  local s, t, player = game.surfaces[1], event.tick - storage.start, storage.player
  if t == READY then game.speed = 1 end
  local step = t - READY
  if step < 0 then return end
  -- Waits here until the pointer is over the port: see port_under_pointer in capture_port_hud.py.
  if step % 240 == 60 and storage.ports[math.floor(step / 240) + 1] and not player.selected
    and (storage.waited or 0) < 2400 then
    storage.waited = (storage.waited or 0) + 1 -- somebody is using the computer: go on without the panels
    storage.start = storage.start + 1
    return
  end
  local i, part = math.floor(step / 240) + 1, step % 240
  local port = storage.ports[i]
  if not port then
    if part == 60 then log("Capture complete") end
    return
  end
  local function shot(kind)
    game.take_screenshot{player = player, surface = s, position = player.position, resolution = {1600, 1000}, zoom = 1,
      anti_alias = true, daytime = 0, show_gui = true, show_entity_info = true, force_render = true, hide_clouds = true,
      path = "hud-" .. STATES[i] .. "-" .. kind .. ".png"}
  end
  if part == 0 and STATES[i] == "seeds" then port.insert{name = "tree-seed", count = 20} end
  if part == 0 and STATES[i] ~= "working" and STATES[i] ~= "no-water" then port.insert{name = "solarpunk-fertilizer", count = 18} end
  if part == 0 then player.opened = nil; player.teleport({port.position.x, 5})
  end
  if part == 70 then log("Panel " .. STATES[i])
  elseif part == 200 then player.opened = port
  elseif part == 230 then shot("window") end
end)
