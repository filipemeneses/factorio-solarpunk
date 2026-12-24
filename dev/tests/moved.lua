-- Buildings that another mod moves, as Even Pickier Dollies does: `teleport`, then `script_raised_teleported`.
return function(say, expect, lab_surface)
  local s, all, tiles
  local MOVE = 9 -- tiles south
  local function put(name, x, y, direction)
    return assert(s.create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true}, name)
  end
  -- Every part is with its building, and there is one of each.
  local PARTS =
  {
    ["solarpunk-wind-pole"] = {"solarpunk-wind-pole-rotor"},
    ["solarpunk-charging-post"] = {"solarpunk-charging-post-power"},
    ["solarpunk-sunflower-tracker"] = {"solarpunk-sunflower-tracker-power", "solarpunk-sunflower-tracker-cone"},
    ["solarpunk-planter-box"] = {"solarpunk-planter-box-water"},
    ["solarpunk-sun-lily"] = {"solarpunk-sun-lily-power", "solarpunk-sun-lily-pole"},
  }
  local function check(label)
    for name, parts in pairs(PARTS) do
      for _, part in pairs(parts) do
        local found = s.find_entities_filtered{name = part}
        local at, want = found[1] and found[1].position, all[name].position
        expect(#found == 1 and at.x == want.x and at.y == want.y, label, part, #found, serpent.line(at), "want", serpent.line(want))
      end
    end
  end
  local function part(name) return s.find_entities_filtered{name = name}[1] end
  local function pool() return s.count_tiles_filtered{name = "solarpunk-restoration-port-pool"} end

  return
  {
    moved =
    {
      function()
        s = lab_surface("moved")
        local water = {}
        for x = 40, 70 do for y = -10, 30 do water[#water + 1] = {name = "water", position = {x, y}} end end
        s.set_tiles(water)
        all = {}
        all["solarpunk-wind-pole"] = put("solarpunk-wind-pole", 0, 0)
        all["solarpunk-sunflower-tracker"] = put("solarpunk-sunflower-tracker", 15.5, 0.5)
        all["solarpunk-planter-box"] = put("solarpunk-planter-box", 30, 0)
        all["solarpunk-sun-lily"] = put("solarpunk-sun-lily", 55, 0)
        all["solarpunk-restoration-port"] = put("solarpunk-restoration-port", -20, 0)
        for x = -55, -29, 2 do put("straight-rail", x, 1, defines.direction.east) end
        put("solarpunk-solar-locomotive", -42, 1, defines.direction.east)
        all["solarpunk-charging-post"] = put("solarpunk-charging-post", -44.5, 3.5)
        put("electric-energy-interface", -44, 6)
        part("solarpunk-planter-box-water").set_fluid(1, {name = "water", amount = 20})
        expect(pool() > 0, "the port has a pool")
        tiles = pool()
        return 180
      end,
      function()
        check("before")
        expect(s.count_entities_filtered{name = "solarpunk-charging-post-hum"} == 1, "the post charges")
        for name, entity in pairs(all) do
          expect(entity.teleport(0, MOVE, true) or entity.position.y > 8, name, "moves")
        end
        check("at once")
        expect(s.count_entities_filtered{name = "solarpunk-charging-post-hum"} == 0, "the post let go of the train")
        expect(pool() == tiles, "one pool", pool(), "want", tiles)
        local at = all["solarpunk-restoration-port"].position
        expect(s.get_tile(at.x, at.y - 1.5).name == "solarpunk-restoration-port-pool", "under the port")
        expect(part("solarpunk-planter-box-water").get_fluid_count() > 0, "the box keeps its water")
        return 300
      end,
      function()
        check("later")
        local pole = all["solarpunk-wind-pole"]
        local rotor = part("solarpunk-wind-pole-rotor")
        expect(rotor.electric_network_id and rotor.electric_network_id == pole.electric_network_id, "the rotor feeds the pole",
          rotor.electric_network_id, pole.electric_network_id)
        local lily_power, lily_pole = part("solarpunk-sun-lily-power"), part("solarpunk-sun-lily-pole")
        expect(lily_power.electric_network_id == lily_pole.electric_network_id, "the lily's panel feeds its pole")
        expect(part("solarpunk-sunflower-tracker-power").power_production > 0, "the tracker makes power")
        -- Back again, beside the train: the post takes it once more.
        all["solarpunk-charging-post"].teleport(0, -MOVE, true)
        return 180
      end,
      function()
        check("back")
        expect(s.count_entities_filtered{name = "solarpunk-charging-post-hum"} == 1, "the post charges again")
        for _, entity in pairs(all) do entity.destroy() end
        return 120
      end,
      function()
        for _, parts in pairs(PARTS) do
          for _, name in pairs(parts) do expect(s.count_entities_filtered{name = name} == 0, "nothing stays", name) end
        end
        expect(pool() == 0, "nor the pool", pool())
      end,
    },
  }
end
