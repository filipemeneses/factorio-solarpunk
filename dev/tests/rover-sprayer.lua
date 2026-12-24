-- The solar rover's sprayer: it greens a wide strip at full speed, does all that the one in the hand does and harms
-- nobody. rover-sprayer-tonic: how tonic gets in, and how long it lasts. rover-sprayer-jobs: fires, planter boxes, harm.

local ROVER, TONIC = "solarpunk-solar-rover", "solarpunk-soil-tonic"
local BOX = "solarpunk-planter-box"
local SHOOT, STOP = defines.shooting.shooting_selected, defines.shooting.not_shooting

return function(say, expect, lab_surface)
  local C = {}

  local function lay(name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 do for y = y0, y1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    C.surface.set_tiles(tiles, false)
  end
  local function man(x, y) return C.surface.create_entity{name = "character", position = {x, y}, force = "player"} end
  local function rover(x, y, tonic)
    local one = C.surface.create_entity{name = ROVER, position = {x, y}, direction = defines.direction.east, force = "player", raise_built = true}
    one.orientation = 0.25
    if tonic then one.insert{name = TONIC, count = tonic} end
    return one
  end
  local function ammo(of) return of.get_inventory(defines.inventory.car_ammo) end
  local function shots(of)
    local n = 0
    for i = 1, #ammo(of) do local stack = ammo(of)[i] if stack.valid_for_read then n = n + (stack.count - 1) * 300 + stack.ammo end end
    return n
  end
  local function aim(who, x, y) who.shooting_state = {state = SHOOT, position = {x, y}} end
  local function rest(who) who.shooting_state = {state = STOP, position = {0, 0}} end
  local function watered(x0, x1)
    return C.surface.count_tiles_filtered{area = {{x0, -30}, {x1, 31}}, name = {"dirt-4", "dirt-6", "grass-1", "grass-2", "grass-3", "grass-4"}}
  end

  -- Driving: a run at full speed, aimed ahead, then another that sweeps from side to side.
  local function run(label, offset, want)
    return
    {
      function()
        C.surface = lab_surface("rover-sprayer " .. label)
        C.surface.request_to_generate_chunks({200, 0}, 9)
        C.surface.force_generate_chunk_requests()
        lay("sand-1", -20, -30, 420, 30)
        C.rover, C.t = rover(0, 0, 3), 0
        C.driver = man(0, 4)
        C.rover.set_driver(C.driver)
        C.rover.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.straight}
        return 1
      end,
      function()
        C.t = C.t + 1
        local x = C.rover.position.x
        if C.t == 420 then C.before, C.start = shots(C.rover), x end
        if C.t >= 420 then aim(C.driver, x + 9, offset(C.t)) end
        return 1, C.t < 420 + 480
      end,
      function()
        rest(C.driver)
        C.finish, C.after = C.rover.position.x, shots(C.rover)
        C.speed = (C.finish - C.start) / 8
        return 90
      end,
      function()
        local x0, x1 = math.floor(C.start + 25), math.floor(C.finish - 5)
        local tiles = watered(x0, x1)
        local width, all = tiles / (x1 - x0), watered(0, 420)
        local used = (C.before - C.after) / 300
        say(string.format("%s: %.1f tiles/s, strip %.1f wide, %d tiles in 8 s from %.2f canisters, %d a canister, %.1f times the hand",
          label, C.speed, width, all, used, all / used, all / 8 / 30))
        expect(C.speed > 18, "spraying doesn't slow the rover", C.speed)
        expect(width >= want, label, "a strip as wide as it should be", width)
        local gaps = 0
        for x = x0, x1 - 1 do if watered(x, x + 1) < want / 2 then gaps = gaps + 1 end end
        expect(gaps == 0, label, "without gaps", gaps)
        return 2000
      end,
      function()
        local bare = C.surface.count_tiles_filtered{name = {"dirt-4", "dirt-6"}}
        expect(bare == 0, "and all of it turns green", bare)
      end,
    }
  end

  local tonic =
  {
    function()
      C.surface = lab_surface("rover-sprayer-tonic")
      lay("sand-1", -60, -30, 60, 30)
      C.rover = rover(0, 0)
      expect(ammo(C.rover) and #ammo(C.rover) == 1, "one slot for tonic")
      expect(ammo(C.rover).can_insert{name = TONIC}, "it takes tonic")
      expect(not ammo(C.rover).can_insert{name = "firearm-magazine"}, "and no bullets")
      C.rover.insert{name = TONIC, count = 1}
      expect(ammo(C.rover).get_item_count(TONIC) == 1, "tonic goes to the slot, not to the cargo")
      C.driver = man(0, 4)
      C.rover.set_driver(C.driver)
      -- By inserter.
      C.fed = rover(-20, 0)
      local chest = C.surface.create_entity{name = "steel-chest", position = {-19.5, 3.5}, force = "player"}
      chest.insert{name = TONIC, count = 50}
      C.surface.create_entity{name = "burner-inserter", position = {-19.5, 2.5}, direction = defines.direction.south, force = "player"}.insert{name = "coal", count = 5}
      C.surface.create_entity{name = "burner-inserter", position = {-20.5, 1.5}, direction = defines.direction.south, force = "player"}.insert{name = "coal", count = 5}
      C.surface.create_entity{name = "steel-chest", position = {-20.5, 2.5}, force = "player"}.insert{name = TONIC, count = 50}
      -- By robot.
      C.served = rover(20, 0)
      C.surface.create_entity{name = "electric-energy-interface", position = {30, 10}, force = "player"}
      C.surface.create_entity{name = "medium-electric-pole", position = {27, 7}, force = "player"}
      local port = C.surface.create_entity{name = "roboport", position = {24, 10}, force = "player"}
      port.insert{name = "construction-robot", count = 5}
      C.surface.create_entity{name = "passive-provider-chest", position = {24.5, 6.5}, force = "player"}.insert{name = TONIC, count = 20}
      C.surface.create_entity{name = "item-request-proxy", position = C.served.position, force = "player", target = C.served, modules =
        {{id = {name = TONIC}, items = {in_inventory = {{inventory = defines.inventory.car_ammo, stack = 0, count = 10}}}}}}
      -- The passenger aims.
      C.shared = rover(0, 20, 1)
      C.shared.set_driver(man(0, 24))
      C.passenger = man(2, 24)
      C.shared.set_passenger(C.passenger)
      C.shared.driver_is_gunner = false
      aim(C.passenger, 10, 20)
      aim(C.driver, 0, -10)
      C.t = 0
      return 1
    end,
    function()
      C.t = C.t + 1
      if C.t == 120 then rest(C.passenger) C.by_passenger = shots(C.shared) end
      return 1, shots(C.rover) > 0 and C.t < 2000
    end,
    function()
      say("the canister lasted", C.t, "ticks")
      expect(math.abs(C.t - 600) < 30, "a canister lasts 10 seconds", C.t)
      expect(C.by_passenger < 300, "a passenger can spray", C.by_passenger)
      return 600
    end,
    function()
      say("by inserter", ammo(C.fed).get_item_count(TONIC), "in the slot,", C.fed.get_inventory(defines.inventory.car_trunk).get_item_count(TONIC), "in the cargo; by robot", ammo(C.served).get_item_count(TONIC))
      expect(ammo(C.fed).get_item_count(TONIC) > 0, "inserters load it")
      expect(ammo(C.served).get_item_count(TONIC) == 10, "robots load it", ammo(C.served).get_item_count(TONIC))
      say("one canister, standing still in one place:", C.surface.count_tiles_filtered{area = {{-15, -30}, {15, 0}}, name = {"dirt-4", "dirt-6", "grass-1", "grass-2", "grass-3", "grass-4"}})
    end,
  }

  local FIRES = {"fire-flame", "fire-flame-on-tree"}
  local function status(box) return box.custom_status and box.custom_status.label[1] end
  local jobs =
  {
    function()
      C.surface = lab_surface("rover-sprayer-jobs")
      C.surface.request_to_generate_chunks({100, 0}, 5)
      C.surface.force_generate_chunk_requests()
      lay("concrete", -30, -30, 200, 30)
      lay("sand-1", -30, 5, 30, 20)
      C.boxes = {}
      for i = 0, 5 do C.boxes[i + 1] = C.surface.create_entity{name = BOX, position = {100 + i * 4, -8}, force = "player", raise_built = true} end
      C.away = C.surface.create_entity{name = BOX, position = {110, 14}, force = "player", raise_built = true}
      return 180 * 60 -- until they are dry
    end,
    function()
      C.rover = rover(0, 0, 10)
      C.driver = man(0, 3)
      C.rover.set_driver(C.driver)
      for i = 0, 8 do
        local at = {1 + i % 3 * 1.5, 9 + math.floor(i / 3) * 1.5}
        C.surface.create_entity{name = "tree-01", position = at}
        C.surface.create_entity{name = "fire-flame-on-tree", position = at}
        C.surface.create_entity{name = "fire-flame", position = {-5 + i % 3, 9 + math.floor(i / 3)}}
      end
      C.biter = C.surface.create_entity{name = "small-biter", position = {-10, 10}, force = "enemy"}
      C.biter.disabled_by_script = true
      C.chest = C.surface.create_entity{name = "wooden-chest", position = {-10, 12}, force = "player"}
      C.other = man(-8, 11)
      C.t = 0
      return 60
    end,
    function()
      C.t = C.t + 1
      aim(C.driver, 7 * math.sin(C.t / 20) - 2, 10.5)
      if not C.out and C.surface.count_entities_filtered{name = FIRES} == 0 then C.out = C.t end
      return 1, C.t < 300
    end,
    function()
      rest(C.driver)
      say("the fires were out after", C.out, "ticks")
      expect(C.out and C.out < 150, "it puts out fires", C.out)
      for what, one in pairs{biter = C.biter, chest = C.chest, man = C.other, rover = C.rover, driver = C.driver} do
        expect(one.valid and one.get_health_ratio() == 1, "it harms nobody:", what)
      end
      expect(C.surface.count_tiles_filtered{name = {"dirt-4", "dirt-6"}} > 50, "and waters the ground after that")
      C.rover.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.straight}
      return 1
    end,
    -- Past the boxes at full speed.
    function()
      local x = C.rover.position.x
      if x > 80 and x < 126 then aim(C.driver, x + 6, -8) else rest(C.driver) end
      if x > 100 and not C.speed then C.speed = C.rover.speed * 60 end
      return 1, x < 135
    end,
    function()
      say("past the boxes at", C.speed, "tiles/s")
      C.rover.riding_state = {acceleration = defines.riding.acceleration.braking, direction = defines.riding.direction.straight}
      return 180 -- the boxes look at their water now and then
    end,
    function()
      for i, box in ipairs(C.boxes) do expect(status(box) ~= "solarpunk.planter-needs-water", "box", i, "is watered in passing", status(box)) end
      expect(status(C.away) == "solarpunk.planter-needs-water", "a box out of reach stays dry", status(C.away))
      return 275 * 60
    end,
    function()
      for i, box in ipairs(C.boxes) do expect(status(box) ~= "solarpunk.planter-needs-water", "box", i, "still wet after 275 s", status(box)) end
    end,
  }
  return
  {
    ["rover-sprayer"] = run("straight ahead", function() return 0 end, 7),
    ["rover-sprayer-sweep"] = run("from side to side", function(t) return 5 * math.sin(t / 8) end, 7),
    ["rover-sprayer-tonic"] = tonic,
    ["rover-sprayer-jobs"] = jobs,
  }
end
