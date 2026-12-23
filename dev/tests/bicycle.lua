-- The bicycle, as far as a map without players goes: no fuel, quicker on floors, the swap to the
-- parked one with everything kept, and crashes that hurt only the bicycle. Getting on and off needs a player, so check that in the game.

local PARKED, RIDDEN, FALLEN = "solarpunk-bicycle", "solarpunk-bicycle-ridden", "solarpunk-bicycle-fallen"
local EAST = defines.direction.east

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
      expect(technology.research_unit_ingredients[1].name == "automation-science-pack" and #technology.research_unit_ingredients == 1, "red science only")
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
    if name == "car" then vehicle.get_fuel_inventory().insert{name = "solid-fuel", count = 50} end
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
      expect(math.abs(kmh.legendary / kmh.car - 1) < 0.03, "legendary keeps up with a car", kmh.legendary, kmh.car)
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
  return {["bicycle"] = steps, ["bicycle-quality"] = script.active_mods.quality and quality_steps or nil}
end
