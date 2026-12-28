-- Steam propulsion where it is likely to break: odd suns, odd builds, mixed and starved ships.
-- Space Age only.
return function(say, expect)
  if not script.active_mods["space-age"] then return {} end
  local BOILER, THRUSTER = "solarpunk-sun-boiler", "solarpunk-steam-thruster"
  local PLACES = {"nauvis", "vulcanus", "gleba", "fulgora", "aquilo"}
  local STEAM = {name = "steam", amount = 1000, temperature = 315}

  local function platform(name, place, x1, y1, x2, y2)
    for _, p in pairs(PLACES) do game.forces.player.unlock_space_location(p) end
    game.map_settings.asteroids.spawning_rate = 0
    local p = game.forces.player.create_space_platform{name = name, planet = place, starter_pack = "space-platform-starter-pack"}
    p.apply_starter_pack()
    local tiles = {}
    for x = x1, x2 do for y = y1, y2 do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end end
    p.surface.set_tiles(tiles)
    return p
  end
  local function put(surface, name, x, y, extra)
    local options = {name = name, position = {x, y}, force = "player", raise_built = true}
    for key, value in pairs(extra or {}) do options[key] = value end
    return surface.create_entity(options)
  end
  local function sun(boiler) return boiler.custom_status and tonumber(boiler.custom_status.label[2]) end
  local function go(p, to)
    p.schedule = {current = 1, records = {{station = to, wait_conditions = {{type = "time", compare_type = "and", ticks = 1e7}}}}}
    p.paused = false
  end

  -- Steam made at suns and builds of every kind, a minute each -------------------------------------
  local L = {sites = {}, tick = 0}
  local N = require("numbers")
  local LESS = N.steam -- what boilers make and thrusters use
  local function site(name, boiler, want) L.sites[name] = {boiler = boiler, want = want * LESS, made = 0} end
  local light =
  {
    function()
      local p = platform("a", "aquilo", -20, -20, 20, 20)
      site("aquilo", put(p.surface, BOILER, -10.5, 8.5), 2)
      site("aquilo, legendary", put(p.surface, BOILER, -4.5, 8.5, {quality = "legendary"}), 5)
      site("aquilo, one craft of water at a time", put(p.surface, BOILER, 1.5, 8.5), 2)
      L.sites["aquilo, one craft of water at a time"].drip = true
      site("aquilo, built by a script that tells no one", put(p.surface, BOILER, 7.5, 8.5, {raise_built = false}), 2)
      local copy = L.sites["aquilo"].boiler.clone{position = {13.5, 8.5}}
      site("aquilo, cloned", copy, 2)
      local flipped = put(p.surface, BOILER, -10.5, 14.5, {mirror = true})
      for i = 1, 2 do
        local c = flipped.get_fluid_box_pipe_connections(i)[1]
        -- both sides have the same flange, so either way round it fits the picture
        local x, y = c.position.x - flipped.position.x, c.position.y - flipped.position.y
        expect(math.abs(x) == 2 and y == 1, "a flipped boiler's pipe", i, "isn't where one is drawn:", x, y)
      end
      -- buildable on platforms alone: not on Nauvis, nor on an airless moon of another mod
      local function allowed(surface, x, y)
        return surface.can_place_entity{name = BOILER, position = {x, y}, force = "player", build_check_type = defines.build_check_type.manual}
      end
      local function ground(surface)
        surface.request_to_generate_chunks({0, 0}, 2)
        surface.force_generate_chunk_requests()
        for _, e in pairs(surface.find_entities{{-12, -12}, {12, 12}}) do if e.type ~= "character" then e.destroy() end end
        local tiles = {}
        for x = -10, 10 do for y = -10, 10 do tiles[#tiles + 1] = {name = "concrete", position = {x, y}} end end
        surface.set_tiles(tiles)
      end
      local moon = game.create_surface("moon", {width = 64, height = 64})
      ground(moon)
      moon.set_property("pressure", 0)
      moon.set_property("gravity", 1.6)
      ground(game.surfaces.nauvis)
      expect(allowed(p.surface, 13.5, 14.5), "can't be built on a platform")
      expect(not allowed(moon, 0.5, 0.5), "can be built on an airless moon")
      expect(not allowed(game.surfaces.nauvis, 0.5, 0.5), "can be built on Nauvis")
      moon.set_property("gravity", 0) -- so it is the gravity that forbids it, not the ground
      expect(allowed(moon, 0.5, 0.5), "the moon test proves nothing")
      return 20
    end,
    function()
      for name, s in pairs(L.sites) do
        expect(s.boiler and s.boiler.valid, name, "not built")
        s.boiler.clear_fluid(2)
        s.boiler.set_fluid(1, {name = "water", amount = s.drip and 4 or 16})
        s.start = s.boiler.crafting_progress
      end
      return 1
    end,
    function() -- 100 seconds
      for _, s in pairs(L.sites) do
        local now = s.boiler.get_fluid(2)
        if now then s.made = s.made + now.amount; s.boiler.clear_fluid(2) end
        if not s.drip then s.boiler.set_fluid(1, {name = "water", amount = 16})
        elseif L.tick % 1200 == 0 then s.boiler.insert_fluid{name = "water", amount = 4} end
      end
      L.tick = L.tick + 1
      return 1, L.tick < 6000
    end,
    function()
      for name, s in pairs(L.sites) do
        local rate = (s.made + 40 * (s.boiler.crafting_progress - s.start)) / 100
        say(name, "steam/s", string.format("%.2f", rate), "want", s.want, "says", sun(s.boiler))
        expect(math.abs(rate - s.want) < 0.05 * s.want + 0.05, name, "makes", rate, "steam/s, want", s.want)
      end
    end,
  }

  -- Sunlight on the way, both ways -------------------------------------------------------------------
  local W = {}
  local way =
  {
    function()
      for _, trip in pairs({{"nauvis", "vulcanus"}, {"vulcanus", "nauvis"}}) do
        local p = platform(trip[1], trip[1], -20, -20, 20, 20)
        local engines = {}
        for i = 0, 4 do engines[i + 1] = put(p.surface, "thruster", -8 + 4 * i, 18.5) end
        W[#W + 1] = {p = p, engines = engines, boiler = put(p.surface, BOILER, -4.5, 9.5), from = trip[1], to = trip[2], at = {}}
        go(p, trip[2])
      end
      return 30
    end,
    function()
      for _, t in ipairs(W) do
        for _, e in pairs(t.engines) do
          e.set_fluid(1, {name = "thruster-fuel", amount = 1000}); e.set_fluid(2, {name = "thruster-oxidizer", amount = 1000})
        end
        t.boiler.clear_fluid(2); t.boiler.set_fluid(1, {name = "water", amount = 16})
        if t.p.space_connection then
          t.gone = true
          local d = math.floor(t.p.distance * 10)
          if sun(t.boiler) then t.at[d] = sun(t.boiler) end
        elseif t.gone and t.p.space_location then t.done = t.p.space_location.name end
      end
      W.n = (W.n or 0) + 1
      return 30, W.n < 1000 and not (W[1].done and W[2].done)
    end,
    function()
      for _, t in ipairs(W) do
        say(t.from, "to", t.to, "sunlight by distance", serpent.line(t.at), "arrived", t.done)
        expect(t.done == t.to, "never arrived")
        local near = t.at[1]
        -- distance runs from the connection's first planet, whichever way the ship flies
        expect(near and t.at[8] and near < t.at[8], t.from, "to", t.to, "the light changes the wrong way")
      end
    end,
  }

  -- Mixed and small ships: the top speed each reaches ---------------------------------------------------
  local S = {n = 0}
  local ships =
  {
    function()
      local plans =
      {
        {"3 vanilla", 3, 0}, {"3 vanilla + 2 steam", 3, 2}, {"3 vanilla + 2 empty steam", 3, 2, 0},
        {"1 steam", 0, 1}, {"2 steam", 0, 2}, {"5 steam", 0, 5},
        {"1 steam, half its steam", 0, 1, 0.5}, {"1 steam, 60%", 0, 1, 0.6}, {"2 steam, a fifth of their steam", 0, 2, 0.2},
        {"1 vanilla", 1, 0},
        {"1 early steam", 0, 1, early = true},
      }
      for i, plan in ipairs(plans) do
        local p = platform(plan[1], "nauvis", -12, 3, 11, 19)
        local s = {name = plan[1], p = p, vanilla = {}, steam = {}, feed = plan[4] or 1, top = 0}
        for k = 1, plan[2] do s.vanilla[k] = put(p.surface, "thruster", -14 + 4 * k, 17.5) end
        for k = 1, plan[3] do s.steam[k] = put(p.surface, plan.early and THRUSTER .. "-early" or THRUSTER, -14 + 4 * (plan[2] + k), 17.5) end
        expect(#s.vanilla == plan[2] and #s.steam == plan[3], plan[1], "engines missing")
        go(p, "gleba")
        S[i] = s
      end
      return 1
    end,
    function()
      for _, s in ipairs(S) do
        for _, e in pairs(s.vanilla) do
          e.set_fluid(1, {name = "thruster-fuel", amount = 1000}); e.set_fluid(2, {name = "thruster-oxidizer", amount = 1000})
        end
        for _, e in pairs(s.steam) do
          for i = 1, 2 do
            if s.feed == 1 then e.set_fluid(i, STEAM)
            elseif s.feed > 0 then local f = e.get_fluid(i); e.set_fluid(i, {name = "steam", amount = (f and f.amount or 0) + s.feed * 5 * LESS, temperature = 315}) end
          end
        end
        s.top = math.max(s.top, s.p.speed * 60)
        s.last = s.p.speed * 60
        if s.p.distance and s.p.space_connection then s.far = math.max(s.far or 0, s.p.distance) end
        s.state = s.p.state
      end
      S.n = S.n + 1
      return 30, S.n < 240
    end,
    function()
      for _, s in ipairs(S) do
        say(s.name, "| t", math.floor(s.p.weight / 1000), "| top km/s", string.format("%.0f", s.top), "| after 2 min", string.format("%.0f", s.last), "| way", s.far and string.format("%.2f", s.far) or "never left")
      end
      expect(S[2].top > S[3].top + 5, "steam engines add nothing to a mixed ship")
      expect(math.abs(S[5].top / S[10].top - 1) < 0.02, "two steam engines don't push like one vanilla engine:", S[5].top, "against", S[10].top)
      expect(math.abs(S[11].top / 36.6 - 1) < 0.02, "an early engine does not push as it did in 0.24.0:", S[11].top, "km/s, was 36.6") -- in the first half of the way
    end,
  }

  -- A long row on one pipe, next to vanilla's, and a platform taken away ------------------------------------
  local R = {n = 0}
  local row =
  {
    function()
      local p = platform("row", "nauvis", -44, 3, 47, 19)
      R.p, R.engines = p, {}
      for i = 1, 20 do R.engines[i] = put(p.surface, THRUSTER, -44 + 4 * i, 17.5) end
      R.vanilla = put(p.surface, "thruster", 40, 17.5)
      expect(#R.engines == 20 and R.vanilla, "the row is not complete")
      local last = R.engines[20]
      for i = 1, 2 do for _, n in pairs(last.get_fluid_box_neighbours(i)) do
        expect((n.owner or n).name ~= "thruster", "joined to a vanilla thruster")
      end end
      R.vanilla.set_fluid(1, {name = "thruster-fuel", amount = 1000}); R.vanilla.set_fluid(2, {name = "thruster-oxidizer", amount = 1000})
      go(p, "gleba")
      R.boilers = {}
      for i = 1, 4 do R.boilers[i] = put(p.surface, BOILER, -40.5 + 6 * i, 9.5) end
      return 1
    end,
    function() -- fed only at the first engine
      for i = 1, 2 do R.engines[1].set_fluid(i, STEAM) end
      R.n = R.n + 1
      return 1, R.n < 1800
    end,
    function()
      local least, most = 1e9, 0
      for _, e in ipairs(R.engines) do for i = 1, 2 do
        local n = e.get_fluid(i); n = n and n.amount or 0
        least, most = math.min(least, n), math.max(most, n)
      end end
      say("row of 20 fed at one end: inlets hold", least, "to", most, "speed", R.p.speed * 60)
      expect(least > 500, "the far end of the row starves:", least)
      local f = R.vanilla.get_fluid(1)
      expect(not f or f.name == "thruster-fuel", "steam in a vanilla thruster")
      -- upgrade one to a better quality in place, then delete the platform with its boilers at work
      local b = R.boilers[1]
      local better = R.p.surface.create_entity{name = BOILER, position = b.position, force = "player", quality = "rare", fast_replace = true, raise_built = true}
      expect(better and better.valid, "a boiler can't be upgraded in place")
      for _, x in pairs(R.boilers) do if x.valid then x.set_fluid(1, {name = "water", amount = 16}) end end
      return 60
    end,
    function() R.p.destroy(1); return 120 end,
    function()
      expect(not R.p.valid, "the platform is still there")
      local left = 0
      for _, o in pairs(rendering.get_all_objects("solarpunk")) do if not (o.target and o.target.entity) then left = left + 1 end end
      expect(left == 0, left, "gauges left behind")
    end,
  }

  -- Every unit of water becomes steam, also where the light is weakest --------------------------------------
  local D = {n = 0}
  local water =
  {
    function()
      D.b = put(platform("w", "aquilo", -20, -20, 20, 20).surface, BOILER, -10.5, 8.5)
      return 60
    end,
    function() D.b.set_fluid(1, {name = "water", amount = 12}); return 1 end, -- three crafts
    function()
      D.n = D.n + 1
      return 60, D.n < 75 / LESS
    end,
    function() expect(D.b.products_finished == 3, "12 water made", D.b.products_finished, "crafts of 4, want 3") end,
  }

  -- A turbine on the boiler's steam: near what solar panels give a tile above Nauvis, not far over it ------------
  local P = {}
  local power =
  {
    function()
      local s = platform("power", "nauvis", -20, -20, 20, 20).surface
      P.turbine = put(s, "steam-turbine", -10.5, 10.5)
      put(s, "substation", -7, 11)
      put(s, "solarpunk-tests-sink", -7, 14)
      return 30
    end,
    function()
      P.turbine.set_fluid(1, STEAM)
      P.n = (P.n or 0) + 1
      return 1, P.n < 60
    end,
    function()
      local full = P.turbine.energy_generated_last_tick * 60 / 1000 -- kW
      local share = 10 * LESS / (P.turbine.prototype.get_fluid_usage_per_tick() * 60) -- of a turbine, for what a boiler makes a second
      local tile = full * share / (25 + 15 * share)
      local panel = N.panel * 3 / 1000 / 9 -- three times the sun on nine tiles
      say("turbine", full, "kW; a boiler's share", full * share, "kW, a tile", tile, "against a panel's", panel)
      expect(tile > 0.75 * panel and tile < 1.25 * panel, "kW a tile", tile, "against a panel's", panel)
    end,
  }

  return {["steam-power"] = power, ["steam-water"] = water, ["steam-light"] = light, ["steam-way"] = way, ["steam-ships"] = ships, ["steam-row"] = row}
end
