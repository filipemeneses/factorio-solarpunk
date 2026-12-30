-- The bicycle: no fuel, quicker on floors, the swap to the parked one with everything kept, crashes that hurt only the bicycle,
-- and belts that don't carry it. A player gets on and off in `bicycle-belts`; the vehicle key itself needs the game.

local PARKED, RIDDEN, FALLEN = "solarpunk-bicycle", "solarpunk-bicycle-ridden", "solarpunk-bicycle-fallen"
local EAST = defines.direction.east
local N = require("numbers")

return function(say, expect, lab_surface)
  local B = {}

  local function ride(name, y, tile)
    local tiles = {}
    for x = -100, 100 do for dy = -2, 2 do tiles[#tiles + 1] = {name = tile, position = {x, y + dy}} end end
    B.surface.set_tiles(tiles)
    local bicycle = B.surface.create_entity{name = name, position = {-90, y}, direction = EAST, force = "player", raise_built = true}
    bicycle.orientation = 0.25
    bicycle.set_driver(B.surface.create_entity{name = "character", position = {-94, y}, force = "player"})
    return bicycle
  end

  local steps =
  {
    function()
      B.surface = lab_surface("bicycle-test")
      B.lanes = {}
      for i, tile in ipairs{"grass-1", "solarpunk-gravel-path", "stone-path", "concrete", "solarpunk-overgrown-concrete", "landfill"} do
        B.lanes[tile] = ride(RIDDEN, i * 8 - 28, tile)
      end
      return 10
    end,
    function()
      for tile, bicycle in pairs(B.lanes) do
        bicycle.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.straight}
      end
      return 400
    end,
    function()
      local kmh = {}
      for tile, bicycle in pairs(B.lanes) do
        kmh[tile] = bicycle.speed * 216
        say(tile, string.format("%.0f km/h", kmh[tile]))
      end
      expect(kmh["grass-1"] > 36 and kmh["grass-1"] < 42, "grass beats walking's 32", kmh["grass-1"])
      expect(kmh["solarpunk-gravel-path"] / kmh["grass-1"] > 1.5, "gravel path is quick")
      expect(kmh["stone-path"] > kmh["solarpunk-gravel-path"] and kmh["concrete"] > kmh["stone-path"], "better floors are quicker")
      expect(math.abs(kmh["concrete"] - kmh["solarpunk-overgrown-concrete"]) < 1, "overgrown concrete is concrete")
      expect(kmh["landfill"] > 60, "landfill is laid by players, so it is a floor", kmh["landfill"])

      -- The rider dies in full flight: the bicycle falls, skids to a stop and keeps its things.
      local bicycle = B.lanes["concrete"]
      local basket = bicycle.get_inventory(defines.inventory.car_trunk)
      expect(#basket == 10, "basket slots", #basket)
      basket[3].set_stack{name = "wood", count = 7}
      basket[10].set_stack{name = "iron-plate", count = 9}
      if basket.supports_filters() then basket.set_filter(2, "coal") end
      if basket.supports_bar() then basket.set_bar(5) end
      bicycle.health = 61
      B.speed, B.at = bicycle.speed, bicycle.position
      bicycle.get_driver().die()
      return 12
    end,
    function()
      expect(not B.lanes["concrete"].valid, "the ridden bicycle is gone")
      local all = B.surface.find_entities_filtered{name = FALLEN}
      expect(#all == 1, "one fallen bicycle", #all)
      local bicycle = all[1]
      if not bicycle then return 1 end
      local basket = bicycle.get_inventory(defines.inventory.car_trunk)
      expect(basket[3].valid_for_read and basket[3].name == "wood" and basket[3].count == 7, "wood kept")
      expect(basket[10].valid_for_read and basket[10].count == 9, "plates kept")
      if basket.supports_filters() then
        local filter = basket.get_filter(2)
        expect(filter and (filter == "coal" or filter.name == "coal" or filter.name and filter.name.name == "coal"), "filter kept")
      end
      if basket.supports_bar() then expect(basket.get_bar() == 5, "bar kept", basket.get_bar()) end
      expect(bicycle.health == 61, "health kept", bicycle.health)
      expect(math.abs(bicycle.orientation - 0.25) < 0.01, "direction kept", bicycle.orientation)
      expect(bicycle.position.x > B.at.x and bicycle.speed < B.speed * 0.8, "it skids", bicycle.speed, B.speed)
      expect(B.surface.count_entities_filtered{name = RIDDEN} == 5, "the others ride on")

      B.fallen = bicycle
      return 60
    end,
    function()
      local skid = B.fallen.position.x - B.at.x
      say("skid", skid)
      expect(B.fallen.speed == 0 and skid > 1 and skid < 8, "it soon lies still", B.fallen.speed, skid)

      -- An empty ridden bicycle, as a clone or a blueprint makes it, parks.
      B.fallen.destroy()
      B.surface.create_entity{name = RIDDEN, position = {0, 40}, force = "player", raise_built = true}
      return 12
    end,
    function()
      expect(B.surface.count_entities_filtered{name = PARKED, position = {0, 40}, radius = 1} == 1, "an empty one parks")
      expect(prototypes.entity[PARKED].items_to_place_this[1].name == PARKED, "its item")

      -- Crashes at speed: into a chest, a wall, a tree, and one bicycle with little health left.
      B.crashes = {}
      for i, name in ipairs{"wooden-chest", "stone-wall", "tree-01", "stone-furnace"} do
        local y = 50 + i * 8
        local bicycle = ride(RIDDEN, y, "concrete")
        bicycle.teleport{-30, y}
        bicycle.get_driver().color = {r = 0.2, g = 0.4, b = 0.8}
        local thing = B.surface.create_entity{name = name, position = {0, y}, force = name == "tree-01" and "neutral" or "player"}
        if name == "stone-furnace" then bicycle.health = 4 end
        bicycle.speed = 0.3
        B.crashes[i] = {bicycle = bicycle, thing = thing}
      end
      return 160
    end,
    function()
      for i, crash in ipairs(B.crashes) do
        local thing, bicycle = crash.thing, crash.bicycle
        expect(thing.valid and thing.get_health_ratio() == 1, "a crash leaves things whole", i)
        if i == 4 then
          expect(not bicycle.valid, "a battered bicycle breaks")
          local wrecks = B.surface.find_entities_filtered{name = "solarpunk-bicycle-remnants"}
          expect(#wrecks == 1, "and leaves its wreck", #wrecks)
          expect(B.surface.count_entities_filtered{name = "character", position = {0, 82}, radius = 6} == 1, "its rider walks away")
        else
          expect(bicycle.valid and bicycle.health < 95 and bicycle.health > 70, "the crash hurts the bicycle", bicycle.valid and bicycle.health)
          say("crash", i, bicycle.valid and bicycle.health)
        end
      end
      -- Leaning on it does no more harm.
      local bicycle = B.crashes[1].bicycle
      B.leaning = bicycle.health
      bicycle.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.straight}
      return 120
    end,
    function()
      expect(B.crashes[1].bicycle.health == B.leaning, "leaning on a chest is no crash", B.crashes[1].bicycle.health, B.leaning)
      B.crashes[1].bicycle.get_driver().die()
      return 12
    end,
    function()
      local parked = B.surface.find_entities_filtered{name = PARKED, position = {0, 58}, radius = 4}[1]
      expect(parked and parked.color and math.abs(parked.color.b - 0.8) < 0.01, "it keeps its colour parked", parked and serpent.line(parked.color))
      local technology = prototypes.technology[PARKED]
      for _, pack in pairs(technology.research_unit_ingredients) do -- Krastorio 2 puts its basic tech card beside every early science
        expect(pack.name == "automation-science-pack" or pack.name == "kr-basic-tech-card", "red science only, not", pack.name)
      end

      -- A planner told to pick up bicycles takes those that lie on their side too, but not one that someone rides, and any other
      -- planner leaves them all.
      local surface = lab_surface("bicycle-planner")
      local standing = surface.create_entity{name = PARKED, position = {0, 0}, force = "player", raise_built = true}
      local lying = surface.create_entity{name = FALLEN, position = {5, 0}, force = "player", raise_built = true}
      local ridden = surface.create_entity{name = RIDDEN, position = {10, 0}, force = "player"}
      ridden.set_driver(surface.create_entity{name = "character", position = {10, 4}, force = "player"})
      local inventory = game.create_inventory(1)
      local planner = inventory[1]
      planner.set_stack("deconstruction-planner")
      local function marks()
        planner.deconstruct_area{surface = surface, force = "player", area = {{-5, -5}, {15, 3}}}
        return standing.to_be_deconstructed(), lying.to_be_deconstructed(), ridden.to_be_deconstructed()
      end
      local a, b, c = marks()
      expect(not (a or b or c), "a planner with an empty list marks bicycles", a, b, c)
      planner.set_entity_filter(1, PARKED)
      a, b, c = marks()
      expect(a and b and not c, "a planner for bicycles marks parked, fallen, ridden", a, b, c)
      inventory.destroy()
      return 1
    end,
  }
  -- With Space Age: each quality is quicker, and a legendary bicycle keeps up with a car on solid fuel.
  local Q = {}
  local function lane(name, y, tile, quality)
    local tiles = {}
    for x = -100, 700 do for dy = -2, 2 do tiles[#tiles + 1] = {name = tile, position = {x, y + dy}} end end
    Q.surface.set_tiles(tiles)
    local vehicle = Q.surface.create_entity{name = name, position = {-90, y}, direction = EAST, force = "player", quality = quality, raise_built = true}
    vehicle.orientation = 0.25
    if name == "car" then vehicle.get_fuel_inventory().insert{name = N.k2 and N.fuel or "solid-fuel", count = 50} end
    vehicle.set_driver(Q.surface.create_entity{name = "character", position = {-94, y}, force = "player"})
    return vehicle
  end
  local quality_steps =
  {
    function()
      Q.surface = lab_surface("bicycle-quality")
      for x = -4, 23 do Q.surface.request_to_generate_chunks({x * 32, 0}, 3) end
      Q.surface.force_generate_chunk_requests()
      Q.lanes = {}
      for i, quality in ipairs{"normal", "uncommon", "rare", "epic", "legendary"} do
        Q.lanes[quality] = lane(RIDDEN, i * 8 - 60, "concrete", quality)
      end
      Q.lanes.car = lane("car", -10, "concrete")
      Q.lanes.grass = lane(RIDDEN, 0, "grass-1", "legendary")
      Q.lanes.gravel = lane(RIDDEN, 10, "solarpunk-gravel-path", "legendary")
      return 10
    end,
    function()
      for _, vehicle in pairs(Q.lanes) do
        vehicle.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.straight}
      end
      return 700
    end,
    function()
      local kmh = {}
      for name, vehicle in pairs(Q.lanes) do
        kmh[name] = vehicle.speed * 216
        say(name, string.format("%.0f km/h", kmh[name]))
      end
      expect(math.abs(kmh.normal - 79) < 2, "a normal one is as it was", kmh.normal)
      expect(kmh.normal < kmh.uncommon and kmh.uncommon < kmh.rare and kmh.rare < kmh.epic and kmh.epic < kmh.legendary, "each is quicker")
      local ahead = kmh.legendary / kmh.car - 1 -- of Krastorio 2's car, which is slower
      expect(math.abs(ahead) < 0.03 or N.k2 and ahead > 0, "legendary keeps up with a car", kmh.legendary, kmh.car)
      local bicycle = Q.lanes.legendary
      Q.at = bicycle.position
      bicycle.get_driver().die()
      return 120
    end,
    function()
      local fallen = Q.surface.find_entities_filtered{name = FALLEN}[1]
      expect(fallen and fallen.speed == 0 and fallen.quality.name == "legendary", "it falls, stops and stays legendary", fallen and fallen.speed)
      say("skid", fallen and fallen.position.x - Q.at.x)
      return 1
    end,
  }
  -- Belts carry vehicles along, but no bicycle: not parked, fallen, ridden, or changing from one to another. The game's own car
  -- shows that the belts run. They are the fastest there are, and empty, as belts carry vehicles all the same.
  local L = {}
  local NORTH = defines.direction.north
  local PEDAL = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.straight}

  local function fastest(type)
    local best
    for _, prototype in pairs(prototypes.get_entity_filtered{{filter = "type", type = type}, {filter = "hidden", invert = true, mode = "and"}}) do
      if not best or prototype.belt_speed > best.belt_speed then best = prototype end
    end
    return best
  end

  local function belts(x1, x2, y1, y2, direction)
    for x = x1, x2 do for y = y1, y2 do
      L.surface.create_entity{name = L.belt.name, position = {x + 0.5, y + 0.5}, direction = direction, force = "player"}
    end end
  end

  local function put(name, x, y, orientation)
    local vehicle = L.surface.create_entity{name = name, position = {x, y}, force = "player", raise_built = true}
    vehicle.orientation = orientation
    if name == "car" then vehicle.get_fuel_inventory().insert{name = N.fuel, count = 50} end
    if name == RIDDEN or name == "car" then
      vehicle.set_driver(L.surface.create_entity{name = "character", position = {x, 60}, force = "player"})
    end
    return vehicle
  end

  local function stays(vehicle, x, y, ...)
    expect(vehicle and vehicle.valid and math.abs(vehicle.position.x - x) < 0.01 and math.abs(vehicle.position.y - y) < 0.01, ...)
  end

  local belt_steps =
  {
    function()
      for _, name in pairs{PARKED, RIDDEN, FALLEN} do expect(prototypes.entity[name].has_belt_immunity, "belts don't move", name) end
      L.surface, L.belt = lab_surface("bicycle-belts"), fastest("transport-belt")
      say("belt", L.belt.name, L.belt.belt_speed * 60, "tiles a second")

      -- Standing on belts that run north, facing along them and across.
      L.standing = {}
      for i, name in ipairs{"car", PARKED, FALLEN, RIDDEN} do
        for j, orientation in ipairs{0, 0.25} do
          local x = -80 + (i * 2 + j) * 8
          belts(x - 2, x + 1, -40, 19, NORTH)
          L.standing[#L.standing + 1] = {vehicle = put(name, x, 15, orientation), name = name, x = x, facing = orientation}
        end
      end
      -- Splitters carry vehicles too.
      local splitter = fastest("splitter").name
      for i, name in ipairs{"car", PARKED} do
        local x = 16 + i * 8
        for y = -40, 19 do for dx = -1, 1, 2 do
          L.surface.create_entity{name = splitter, position = {x + dx, y + 0.5}, direction = NORTH, force = "player"}
        end end
        L.standing[#L.standing + 1] = {vehicle = put(name, x, 15, 0), name = name, x = x, facing = "0 on splitters"}
      end
      return 180
    end,
    function()
      for _, s in ipairs(L.standing) do
        local at = s.vehicle.position
        say(s.name, "facing", s.facing, "moved", at.x - s.x, at.y - 15)
        if s.name == "car" then expect(at.y < 5, "belts carry a car", at.y)
        else stays(s.vehicle, s.x, 15, "belts carry", s.name, "facing", s.facing, serpent.line(at)) end
      end

      -- Ridden east over belts that run each way, next to one with no belts, on a floor and on grass.
      L.surface, L.lanes = lab_surface("bicycle-belts-ridden"), {}
      local y = -100
      for _, tile in ipairs{"concrete", "grass-1"} do
        for _, way in ipairs{"none", "north", "south", "east", "west"} do
          for _, name in ipairs(tile == "concrete" and {RIDDEN, "car"} or {RIDDEN}) do
            y = y + 12
            local tiles = {}
            for x = -100, 100 do for dy = -5, 4 do tiles[#tiles + 1] = {name = tile, position = {x, y + dy}} end end
            L.surface.set_tiles(tiles)
            if way ~= "none" then belts(-70, 90, y - 3, y + 2, defines.direction[way]) end
            local vehicle = put(name, -90, y, 0.25)
            vehicle.riding_state = PEDAL
            L.lanes[#L.lanes + 1] = {vehicle = vehicle, name = name, way = way, tile = tile, y = y}
          end
        end
      end
      L.looks = 0
      return 200
    end,
    function()
      L.looks = L.looks + 1
      local free = {}
      for _, lane in ipairs(L.lanes) do
        local vehicle = lane.vehicle
        local now = {x = vehicle.position.x, off = vehicle.position.y - lane.y, speed = vehicle.speed, way = vehicle.orientation}
        local kind = lane.name .. lane.tile
        if lane.way == "none" then free[kind] = now end
        local want = free[kind]
        local off = math.max(math.abs(now.x - want.x), math.abs(now.off))
        say(lane.name, lane.tile, "belts", lane.way, string.format("x %.2f, off course %.2f, %.1f km/h", now.x, now.off, now.speed * 216))
        if lane.name == RIDDEN then
          expect(off < 0.01 and math.abs(now.speed - want.speed) < 1e-4 and math.abs(now.way - want.way) < 1e-4,
            "belts running", lane.way, "change the ride on", lane.tile, serpent.line(now), serpent.line(want))
        elseif lane.way ~= "none" then
          expect(off > 1, "belts running", lane.way, "move a car", serpent.line(now), serpent.line(want))
        end
      end
      if L.looks < 3 then return 40, true end

      -- A player gets on and off, on belts all the while: every change makes another vehicle.
      L.surface, L.player = lab_surface("bicycle-belts-player"), game.players[1]
      belts(-60, 60, 60, 69, NORTH)
      if L.player.controller_type == defines.controllers.cutscene then L.player.exit_cutscene() end -- the landing
      L.player.teleport({0, 63}, L.surface)
      if not L.player.character then L.player.create_character() end
      L.bicycle = put(PARKED, 0, 65, 0.25)
      L.bicycle.set_driver(L.player)
      return 60
    end,
    function()
      L.bicycle = L.player.vehicle
      expect(L.bicycle and L.bicycle.name == RIDDEN, "the player rides", L.bicycle and L.bicycle.name)
      stays(L.bicycle, 0, 65, "carried after getting on", serpent.line(L.bicycle.position))
      L.player.driving = false
      return 60
    end,
    function()
      L.bicycle = L.surface.find_entities_filtered{type = "car"}[1]
      expect(L.bicycle.name == PARKED and not L.player.vehicle, "it is parked", L.bicycle.name)
      stays(L.bicycle, 0, 65, "carried after getting off", serpent.line(L.bicycle.position))
      L.bicycle.set_driver(L.player)
      return 2
    end,
    function()
      L.player.vehicle.speed = 0.2
      L.player.riding_state = PEDAL
      return 60
    end,
    function()
      expect(L.player.vehicle.speed > 0.1, "at speed", L.player.vehicle.speed)
      L.player.driving = false -- jumps off: it falls and skids
      return 60
    end,
    function()
      local all = L.surface.find_entities_filtered{type = "car"}
      L.bicycle = all[1]
      expect(#all == 1 and L.bicycle.name == FALLEN and L.bicycle.speed == 0, "it fell and lies still", #all, L.bicycle.name, L.bicycle.speed)
      L.at = L.bicycle.position
      expect(math.abs(L.at.y - 65) < 0.01, "it skids straight on", serpent.line(L.at))
      return 60
    end,
    function()
      stays(L.bicycle, L.at.x, L.at.y, "carried after a fall", serpent.line(L.bicycle.position), serpent.line(L.at))
      return 1
    end,
  }
  return {["bicycle"] = steps, ["bicycle-belts"] = belt_steps, ["bicycle-quality"] = script.active_mods.quality and quality_steps or nil}
end
