-- Steam propulsion (Space Age): the boiler's rate at each planet's sun, its gauge, and the thruster's
-- thirst, push and refusal of cool steam. Without Space Age the machines must not exist.
return function(say, expect)
  local BOILER, THRUSTER = "solarpunk-sun-boiler", "solarpunk-steam-thruster"
  if not script.active_mods["space-age"] then
    return {["steam-propulsion"] = {function()
      expect(not prototypes.entity[BOILER] and not prototypes.entity[THRUSTER], "machines exist without Space Age")
      expect(prototypes.fluid["steam"].fuel_value == 0, "steam has a fuel value without Space Age")
    end}}
  end
  local W = {sites = {}}
  local SUNS = {nauvis = 10, vulcanus = 20, gleba = 20 / 3, fulgora = 4, aquilo = 2}
  local LESS = require("numbers").steam
  for place, rate in pairs(SUNS) do SUNS[place] = rate * LESS end

  local function platform(name, place)
    local p = game.forces.player.create_space_platform{name = name, planet = place, starter_pack = "space-platform-starter-pack"}
    p.apply_starter_pack()
    local tiles = {}
    for x = -14, 14 do for y = -14, 14 do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end end
    p.surface.set_tiles(tiles)
    return p
  end
  local function build(p, name, x, y)
    return p.surface.create_entity{name = name, position = {x, y}, force = "player", raise_built = true}
  end
  local function parts(boiler)
    local n = 0
    for _, o in pairs(rendering.get_all_objects("solarpunk")) do
      if o.target and o.target.entity == boiler then n = n + 1 end
    end
    return n
  end

  local steps =
  {
    function()
      for place in pairs(SUNS) do game.forces.player.unlock_space_location(place) end
      -- it comes after Aquilo
      local technology = prototypes.technology["solarpunk-steam-propulsion"]
      expect(technology.prerequisites["cryogenic-science-pack"], "waits for cryogenic science")
      local packs = 0
      for _, pack in pairs(technology.research_unit_ingredients) do packs = packs + (pack.name == "cryogenic-science-pack" and pack.amount or 0) end
      expect(packs == 1, "takes cryogenic packs", packs)
      for _, name in pairs({BOILER, THRUSTER}) do
        local lithium = 0
        for _, i in pairs(prototypes.recipe[name].ingredients) do lithium = lithium + (i.name == "lithium-plate" and i.amount or 0) end
        expect(lithium == 10, name, "takes lithium", lithium)
      end
      for place, rate in pairs(SUNS) do
        local p = platform(place, place)
        W.sites[place] = {platform = p, boiler = build(p, BOILER, -8.5, 8.5), rate = rate, made = 0}
      end
      -- three engines: hot steam, cool steam, none
      local p = platform("engines", "nauvis")
      W.p = p
      W.hot, W.cool = build(p, THRUSTER, -6, 12.5), build(p, THRUSTER, 0, 12.5)
      expect(W.hot and W.cool, "a thruster could not be placed")
      return 5
    end,
    function() -- dry: at rest, with its glass drawn
      for place, site in pairs(W.sites) do
        expect(site.boiler and site.boiler.valid, place, "no boiler")
        expect(site.boiler.status ~= defines.entity_status.working, place, "works without water")
        expect(parts(site.boiler) == 4, place, "gauge parts", parts(site.boiler))
        site.boiler.insert_fluid{name = "water", amount = 200}
      end
      return 60
    end,
    function()
      for _, site in pairs(W.sites) do
        site.boiler.clear_fluid(2)
        site.boiler.set_fluid(1, {name = "water", amount = 200})
        site.progress = site.boiler.crafting_progress
      end
      W.ticks = 0
      return 1
    end,
    function() -- 40 seconds, topped up and emptied each second
      for _, site in pairs(W.sites) do
        local steam = site.boiler.get_fluid(2)
        if steam then
          site.made = site.made + steam.amount
          site.temperature = steam.temperature
          site.boiler.clear_fluid(2)
        end
        site.boiler.set_fluid(1, {name = "water", amount = 200})
      end
      W.ticks = W.ticks + 1
      return 60, W.ticks < 40
    end,
    function()
      for place, site in pairs(W.sites) do
        local made = (site.made + 40 * (site.boiler.crafting_progress - site.progress)) / 40
        say(place, "steam/s", string.format("%.2f", made), "want", string.format("%.2f", site.rate))
        expect(math.abs(made - site.rate) < 0.04 * site.rate + 0.05, place, "steam/s", made, "want", site.rate)
        expect(site.temperature == 315, place, "temperature", site.temperature)
        local status = site.boiler.custom_status
        expect(status and status.label[1] == "solarpunk.boiler-sunlight", place, "says nothing of the sunlight")
      end
      -- a cleared gauge comes back; a full one stops
      local site = W.sites.nauvis
      rendering.clear("solarpunk")
      site.boiler.set_fluid(2, {name = "steam", amount = 1000, temperature = 315})
      return 240
    end,
    function()
      local site = W.sites.nauvis
      expect(parts(site.boiler) == 4, "gauge parts after a clear", parts(site.boiler))
      expect(site.boiler.status ~= defines.entity_status.working, "works with a full tank")
      expect(site.boiler.custom_status == nil, "keeps its sunlight status while at rest")
      -- another mod removes only one part: it is back once the level moves
      for _, part in pairs(rendering.get_all_objects("solarpunk")) do
        if part.target.entity == site.boiler and part.type == "sprite" and part.sprite == "solarpunk-sun-boiler-water" then part.destroy() break end
      end
      expect(parts(site.boiler) == 3, "gauge parts after one is removed", parts(site.boiler))
      site.boiler.set_fluid(1, {name = "water", amount = 4}) -- a quarter of what it holds
      return 60
    end,
    function()
      local site = W.sites.nauvis
      expect(parts(site.boiler) == 4, "gauge parts after a repair", parts(site.boiler))
      site.boiler.destroy()
      return 30
    end,
    function() -- fly
      local p = W.p
      p.schedule = {current = 2, records = {{station = "nauvis"}, {station = "vulcanus", wait_conditions = {{type = "time", compare_type = "and", ticks = 60}}}}}
      p.paused = false
      W.ticks, W.used, W.last = 0, 0, nil
      return 1
    end,
    function() -- 60 seconds at full inlets
      for i = 1, 2 do
        local now = W.hot.get_fluid(i)
        if W.ticks > 0 then W.used = W.used + 1000 - (now and now.amount or 0) end
        W.hot.set_fluid(i, {name = "steam", amount = 1000, temperature = 315})
        W.cool.set_fluid(i, {name = "steam", amount = 1000, temperature = 165})
      end
      W.top = math.max(W.top or 0, W.p.speed)
      W.ticks = W.ticks + 1
      return 60, W.ticks <= 60
    end,
    function()
      local cool = 0
      for i = 1, 2 do local f = W.cool.get_fluid(i); cool = cool + (f and f.amount or 0) end
      say("engine used", W.used / 60, "steam/s; platform", W.p.weight / 1000, "t; top speed", W.top * 60, "km/s")
      expect(math.abs(W.used / 60 - 20 * LESS) < 1, "engine used", W.used / 60, "steam/s, want", 20 * LESS)
      expect(cool > 1999, "165 °C steam was burned:", 2000 - cool)
      expect(W.top > 0, "the platform never moved")
      -- top speed from thrust, as measured in 2.1.25: 20.4 MN, 10 MN always lost leaving a planet
      local want = math.sqrt((3.56 * 20.4 - 36) * 1e6 / (90 * (W.p.weight / 200) ^ 0.8))
      say("top speed wanted about", want, "to", want - 10, "km/s")
    end,
    function() -- a destroyed one leaves its own wreck, and so does a boiler
      local machines = {W.hot, (assert(build(W.p, BOILER, 9, -9), "no boiler to destroy"))}
      for _, machine in pairs(machines) do
        local s, at, name = machine.surface, machine.position, machine.name
        machine.die()
        expect(s.count_entities_filtered{name = name .. "-remnants", position = at, radius = 3} == 1, "no wreck of its own:", name)
        expect(#s.find_entities_filtered{type = "corpse", position = at, radius = 3} == 1, "another wreck beside", name)
      end
    end,
  }

  -- A whole ship with real pipes: a tank of water, two boilers, two engines.
  local ship = {}
  local N, S = defines.direction.north, defines.direction.south
  local flight =
  {
    function()
      game.forces.player.unlock_space_location("vulcanus")
      game.map_settings.asteroids.spawning_rate = 0
      local p = game.forces.player.create_space_platform{name = "ship", planet = "vulcanus", starter_pack = "space-platform-starter-pack"}
      p.apply_starter_pack()
      local tiles = {}
      for x = -16, 7 do for y = 3, 19 do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end end
      p.surface.set_tiles(tiles)
      local function put(name, x, y, direction)
        return p.surface.create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true}
      end
      local function line(x1, y1, x2, y2) for x = x1, x2 do for y = y1, y2 do put("pipe", x, y) end end end
      ship.boilers = {put(BOILER, -7.5, 8.5), put(BOILER, 0.5, 8.5)}
      ship.engines = {put(THRUSTER, -4, 17.5), put(THRUSTER, 0, 17.5)}
      ship.tank = put("storage-tank", -12.5, 11.5)
      ship.tank.set_fluid(1, {name = "water", amount = 25000})
      line(-10.5, 9.5, -10.5, 12.5); line(-9.5, 12.5, -2.5, 12.5); line(-2.5, 9.5, -2.5, 11.5)
      line(-4.5, 9.5, -4.5, 10.5); put("pipe-to-ground", -4.5, 11.5, N); put("pipe-to-ground", -4.5, 13.5, S)
      line(-6.5, 14.5, 3.5, 14.5); line(3.5, 9.5, 3.5, 13.5); line(-6.5, 15.5, -6.5, 17.5)
      p.schedule = {current = 1, records = {{station = "nauvis", wait_conditions = {{type = "time", compare_type = "and", ticks = 1e7}}}}}
      p.paused = false
      ship.p, ship.at = p, 0
      return 600
    end,
    function()
      ship.at = ship.at + 10
      ship.top = math.max(ship.top or 0, ship.p.speed * 60)
      local sun = ship.boilers[1].custom_status
      say(ship.at, "s, km/s", ship.p.speed * 60, "sunlight", sun and sun.label[2], "steam at an inlet", ship.engines[2].get_fluid_count("steam"))
      if ship.p.space_connection then ship.away = true end
      return 600, ship.at < 600 and not (ship.away and ship.p.space_location)
    end,
    function()
      expect(ship.away and ship.p.space_location and ship.p.space_location.name == "nauvis", "the ship never reached Nauvis")
      expect(ship.top > 40, "slow ship", ship.top)
      local used = 4 * (ship.boilers[1].products_finished + ship.boilers[2].products_finished) -- boiled; the rest fills the pipes
      say("arrived after", ship.at, "s, water boiled", used, "weight", ship.p.weight / 1000)
      expect(used > 300 and used < 1500, "boiled", used, "water")
    end,
  }
  return {["steam-propulsion"] = steps, ["steam-ship"] = flight}
end
