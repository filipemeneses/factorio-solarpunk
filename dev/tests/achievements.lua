-- Achievements: each first gives its own, once, to the player who is there. The game itself says which were gained.
local PORT, HIVE, BENCH = "solarpunk-restoration-port", "solarpunk-beehive", "solarpunk-timber-bench"
local NAMES = {"moving-in", "in-full-bloom", "who-adopted-whom", "greener-pastures", "good-company"}

return function(say, expect, lab_surface)
  local A, gained = {}, {}
  script.on_event(defines.events.on_achievement_gained, function(event)
    local name = event.achievement.name
    gained[name] = (gained[name] or 0) + 1
  end)
  local function has(name) return gained["solarpunk-" .. name] end

  local function lay(name, left, top, right, bottom)
    local tiles = {}
    for x = left, right - 1 do for y = top, bottom - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    A.surface.set_tiles(tiles, true, true, true, true)
  end
  local function put(name, x, y, direction)
    return A.surface.create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true} or error("can't place " .. name)
  end
  local function wait_for(name, ticks)
    return function()
      if has(name) or game.tick > A.since + ticks then
        expect(has(name) == 1, name, "gained", has(name), "after", game.tick - A.since)
        A.since = game.tick
        return 1
      end
      return 10, true
    end
  end
  local function port(x, sand, green)
    lay("concrete", x - 60, -60, x + 60, 60)
    lay("grass-1", x - green, -green, x + green, green)
    lay("sand-1", x - sand, -sand, x + sand, sand)
    put("electric-energy-interface", x, -8)
    put("substation", x + 3, -5)
    put("infinity-pipe", x - 2.5, -0.5).set_infinity_pipe_filter{name = "water", percentage = 1}
    return put(PORT, x, 0)
  end

  return {achievements = {
    function()
      for _, name in pairs(NAMES) do expect(prototypes.achievement["solarpunk-" .. name], "exists", name) end
      A.player = game.players[1]
      if A.player.controller_type == defines.controllers.cutscene then A.player.exit_cutscene() end
      A.surface = lab_surface("achievements")
      A.surface.request_to_generate_chunks({0, 0}, 9)
      A.surface.force_generate_chunk_requests()
      return 2
    end,

    function() -- a port that starts on desert, but is moved to land that is mostly green already; and later one that stays on desert
      A.mild = port(-150, 6, 6)
      A.start = game.tick
      return 10
    end,
    function()
      local status = A.mild.custom_status
      return 10, not (status and status.label[1] == "solarpunk.port-restoring") and game.tick < A.start + 2000
    end,
    function()
      expect(A.mild.custom_status and A.mild.custom_status.label[1] == "solarpunk.port-restoring", "it has counted its desert")
      port(0, 3, 12).destroy()
      return 60
    end,
    function()
      expect(A.mild.teleport({0, 0}, nil, true), "moved")
      A.start = game.tick
      return 10
    end,
    function() return 10, not A.mild.disabled_by_script and game.tick < A.start + 20000 end,
    function()
      expect(A.mild.disabled_by_script, "the first port is done", A.mild.status)
      return 300
    end,
    function()
      expect(not next(gained), "nothing gained yet", serpent.line(gained))
      A.mild.destroy()
      A.port, A.since = port(150, 6, 6), game.tick
      return 1
    end,
    wait_for("greener-pastures", 20000),

    function() -- a swarm, sooner with beeswax
      lay("solarpunk-flower-carpet", -110, -10, -90, 10)
      lay("solarpunk-garden-grass", -89, -10, -85, 10)
      A.hive = put(HIVE, -100, 14)
      A.hive.insert{name = "solarpunk-beeswax", count = 1}
      return 300
    end,
    function()
      expect(not has("in-full-bloom"), "a flower carpet that was laid is none that grew")
      return 1
    end,
    wait_for("moving-in", 6000),

    function()
      lay("solarpunk-flower-garden", -110, 40, -100, 50)
      lay("solarpunk-flower-carpet", -100, 40, -99, 50)
      remote.call("solarpunk-gardens", "set_growth_speed", 100)
      return 1
    end,
    wait_for("in-full-bloom", 6000),

    function() -- a bench, with someone on it who sits still
      remote.call("solarpunk-gardens", "set_growth_speed", 0)
      A.player.teleport({0, 90}, A.surface)
      A.bench = put(BENCH, 0, 88.5, defines.direction.south)
      return 60
    end,
    function()
      remote.call("solarpunk-timber-bench", "sit", A.player, A.bench)
      return 60
    end,
    function()
      expect(A.player.vehicle, "seated", A.player.vehicle and A.player.vehicle.name)
      A.since = game.tick
      return 1
    end,
    wait_for("good-company", 9000),

    function() -- a stray
      A.player.set_driving(false, true)
      lay("solarpunk-garden-grass", -8, 92, 8, 104)
      return 1
    end,
    function() -- it comes from a random side, and not at all if there is no way in from there: then another is sent
      local pet = remote.call("solarpunk-pets", "get", A.player.index)
      if not pet and game.tick < A.since + 3000 then
        remote.call("solarpunk-pets", "stray", A.player.index, A.surface.name, {x = 0, y = 98})
        return 60, true
      end
      expect(pet, "a stray comes")
      if pet then remote.call("solarpunk-pet-window", "click", A.player.index, {x = pet.x, y = pet.y - 0.2}) end
      A.since = game.tick
      return 1
    end,
    wait_for("who-adopted-whom", 600),

    function()
      local count = 0
      for name, times in pairs(gained) do
        count = count + 1
        expect(times == 1, "once", name, times)
      end
      expect(count == #NAMES, "all of them", serpent.line(gained))
      return 1
    end,
  }}
end
