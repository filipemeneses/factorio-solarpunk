-- With Electric Grid, or the stand-in for it in dev/stand-ins: what prototypes/compat/electric-grid.lua and scripts/sun-lily.lua do for it.
return function(say, expect, lab_surface)
  local COPPER = defines.wire_connector_id.pole_copper
  local LILY, POLE = "solarpunk-sun-lily", "solarpunk-sun-lily-pole"
  local S, D = nil, {}

  local function put(name, x, y)
    local made = S.create_entity{name = name, position = {x, y}, force = "player", raise_built = true}
    expect(made, name, "can't be placed at", x, y)
    return made
  end
  local function lily(x, y)
    put(LILY, x, y)
    return S.find_entity(POLE, {x, y})
  end
  local function wires(pole) -- the names of what it is wired to
    local names = {}
    for _, wire in pairs(pole.get_wire_connector(COPPER, true).connections) do names[#names + 1] = wire.target.owner.name end
    table.sort(names)
    return table.concat(names, " ")
  end
  local function same(...)
    local id = (...).electric_network_id
    for _, pole in pairs({...}) do if pole.electric_network_id ~= id then return false end end
    return true
  end

  return {["electric-grid"] = {
    function()
      -- nothing of ours asks for a pole that nobody can make, or gives one back
      local gone = {["small-electric-pole"] = true, ["medium-electric-pole"] = true, ["big-electric-pole"] = true, ["substation"] = true}
      for name, recipe in pairs(prototypes.recipe) do
        if name:find("^solarpunk%-") then
          for _, list in pairs({recipe.ingredients, recipe.products}) do
            for _, part in pairs(list) do expect(not gone[part.name], name, "still names", part.name) end
          end
        end
      end
      for name, technology in pairs(prototypes.technology) do
        local trigger = technology.research_trigger
        if name:find("^solarpunk%-") and trigger and trigger.type == "craft-item" then
          expect(not gone[trigger.item.name], name, "still waits for", trigger.item.name)
        end
      end
      expect(prototypes.technology["solarpunk-offshore-wind"].prerequisites["eg-tech-1"], "offshore wind comes after the huge pole")

      local wind, big = prototypes.entity["solarpunk-wind-pole"], prototypes.entity["eg-big-electric-pole"]
      expect(wind.get_max_wire_distance() == big.get_max_wire_distance(), "the wind pole reaches as far as a big pole", wind.get_max_wire_distance())
      expect(wind.get_supply_area_distance() == big.get_supply_area_distance(), "and supplies as little", wind.get_supply_area_distance())

      S = lab_surface("electric-grid")
      local water = {}
      for x = -100, 100 do for y = 0, 60 do water[#water + 1] = {name = "water", position = {x, y}} end end
      S.request_to_generate_chunks({0, 0}, 5)
      S.force_generate_chunk_requests()
      S.set_tiles(water)
      local pole = put("solarpunk-wind-pole", 0, -40)
      expect(S.find_entity("solarpunk-wind-pole-rotor", pole.position).is_connected_to_electric_network(), "its rotor feeds the network")

      -- Built last, a lily takes the small pole and leaves the others, near as they are.
      put("eg-huge-electric-pole", -80, -2)
      put("eg-big-electric-pole", -78, -2)
      put("eg-substation", -76, -2)
      put("solarpunk-wind-pole", -82, -2)
      local small = put("eg-small-electric-pole", -84.5, -0.5)
      local one = lily(-80, 4)
      expect(wires(one) == "eg-small-electric-pole" and same(one, small), "a lily beside all sorts of poles is wired to", wires(one))

      -- A big pole is nearer than the medium one that it is wired to. The game would take only the big one.
      local far = put("eg-medium-electric-pole", -54.5, -1.5)
      local near = put("eg-big-electric-pole", -50, -1)
      expect(same(far, near), "the medium and the big pole are wired")
      one = lily(-50, 4)
      expect(wires(one) == "eg-medium-electric-pole", "a lily behind a big pole is wired to", wires(one))

      -- Lilies first: what must not be wired to them isn't, and finds its own way past them.
      one = lily(-20, 4)
      local two = lily(-14, 4)
      expect(same(one, two), "lilies are wired to each other")
      small = put("eg-small-electric-pole", -20.5, -0.5)
      expect(same(one, small), "a small pole built later is wired to them")
      for i, name in ipairs({"eg-huge-electric-pole", "eg-big-electric-pole", "eg-substation", "solarpunk-wind-pole"}) do
        local other = put(name, -20 + i * 2, -2)
        expect(not wires(other):find(POLE, 1, true), name, "built beside lilies is wired to", wires(other))
      end
      expect(not wires(one):find("big") and not wires(one):find("huge") and not wires(two):find("big") and not wires(two):find("huge"),
        "the lilies are wired to", wires(one), "and", wires(two))

      -- Two groups that only this pole joins.
      one, two = lily(12, 4), lily(25, 4)
      expect(not same(one, two), "two lilies out of each other's reach")
      expect(same(one, two, put("solarpunk-lamp-post-pole", 18.5, -0.5)), "a lamp-post pole joins both")
      expect(same(lily(44, 4), put("solarpunk-charging-post", 44.5, -0.5)), "a charging post is wired to a lily")
      expect(same(lily(56, 4), put("medium-electric-pole", 56.5, -0.5)), "the game's own medium pole too, where one still stands")

      -- Wired to a big pole from before the mod was added.
      local old = put("eg-big-electric-pole", 92, -1)
      one = lily(94, 4)
      one.get_wire_connector(COPPER, true).connect_to(old.get_wire_connector(COPPER, true))
      expect(wires(one) == "eg-big-electric-pole", "a wire laid by a script")
      script.raise_script_built{entity = S.find_entity(LILY, {94, 4})}
      expect(wires(one) == "", "an old wire to a big pole is cut", wires(one))

      -- One in the middle of a row goes: those beyond it stay on the network.
      D.row = {}
      for i = 0, 3 do D.row[i] = lily(-40, 10 + i * 4) end
      expect(same(D.row[0], D.row[1], D.row[2], D.row[3]), "a row is one network")
      S.find_entity(LILY, {-40, 14}).destroy()

      -- The pole on the shore goes, and another is in reach: the lily takes that one.
      D.alone = lily(80, 4)
      local last, next = put("eg-small-electric-pole", 80.5, -0.5), put("eg-medium-electric-pole", 84.5, -1.5)
      expect(same(D.alone, last, next), "a lily with two poles in reach")
      put("eg-big-electric-pole", 77, -1)
      last.destroy()
      D.next = next
      return 5
    end,
    function()
      expect(not D.row[1].valid, "its pole went with it")
      expect(same(D.row[0], D.row[2], D.row[3]), "the row is still one network", wires(D.row[0]), "|", wires(D.row[2]))
      expect(same(D.alone, D.next) and wires(D.alone) == "eg-medium-electric-pole", "without the small pole the lily is wired to", wires(D.alone))
      D.next.destroy()
      return 5
    end,
    function()
      expect(wires(D.alone) == "", "with only a big pole left it is wired to", wires(D.alone))
      return 1
    end,
  }}
end
