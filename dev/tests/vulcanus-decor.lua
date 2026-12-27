-- Decoration for Vulcanus: basalt paving, the ember lantern and the ash hollow.
return function(say, expect, lab_surface)
  if not script.active_mods["space-age"] then return {} end
  local PAVING, LANTERN, HOLLOW = "solarpunk-basalt-paving", "solarpunk-ember-lantern", "solarpunk-ash-hollow"
  local MANUAL = defines.build_check_type.manual
  local s, C

  local function fill(on, name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    on.set_tiles(tiles, true)
  end
  local function put(on, name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    return assert(on.create_entity(spec), name)
  end
  local function planet(name)
    local on = game.planets[name].create_surface()
    on.request_to_generate_chunks({0, 0}, 2)
    on.force_generate_chunk_requests()
    for _, e in pairs(on.find_entities{{-60, -60}, {60, 60}}) do if e.type ~= "character" then e.destroy() end end
    on.freeze_daytime, on.daytime = true, 0
    return on
  end

  return {["vulcanus-decor"] = {
    function()
      s, C = planet("vulcanus"), {}
      fill(s, "volcanic-ash-flats", -40, -40, 40, 40)
      fill(s, "lava", 20, 20, 30, 30)
      -- Two foundries cast the paving and the lanterns.
      put(s, "electric-energy-interface", -30, -30) put(s, "substation", -26, -30) put(s, "substation", -12, -30)
      for i, name in ipairs{PAVING, LANTERN} do
        game.forces.player.recipes[name].enabled = true
        local machine = put(s, "foundry", -30.5 + i * 8, -23.5)
        expect(machine.set_recipe(name) and machine.get_recipe().name == name, name, "is cast in a foundry")
        for _, x in pairs(prototypes.recipe[name].ingredients) do
          if x.type == "fluid" then machine.insert_fluid{name = x.name, amount = x.amount} else machine.insert{name = x.name, count = x.amount} end
        end
        C[name] = machine
      end
      -- Paving: the same pace as concrete, and mined it leaves the ground there was.
      fill(s, PAVING, -30, 0, 10, 3) fill(s, "concrete", -30, 5, 10, 8)
      for y, key in pairs({[1.5] = "paving", [6.5] = "concrete"}) do
        C[key] = put(s, "character", -28, y)
        C[key].walking_state = {walking = true, direction = defines.direction.east}
      end
      expect(prototypes.tile[PAVING].vehicle_friction_modifier == prototypes.tile["concrete"].vehicle_friction_modifier, "wheels roll as on concrete")
      expect(not s.can_place_entity{name = "tile-ghost", inner_name = PAVING, position = {25, 25}, force = "player", build_check_type = MANUAL}, "not on lava")
      expect(s.can_place_entity{name = "tile-ghost", inner_name = PAVING, position = {-10, 20}, force = "player", build_check_type = MANUAL}, "on ash")
      -- Lanterns: lit at noon and at night, and with no power.
      C.lantern = put(s, LANTERN, 0.5, 15.5)
      -- Hollows: any of the plants, by chance.
      C.seen, C.kinds = {}, 0
      for i = 0, 39 do
        local hollow = put(s, HOLLOW, -30 + i % 10 * 4 + 0.5, 22 + math.floor(i / 10) * 4 + 0.5)
        local plant = hollow.graphics_variation
        if not C.seen[plant] then C.seen[plant], C.kinds = true, C.kinds + 1 end
      end
      expect(C.kinds >= 5, "the plants vary", C.kinds)
      -- A blueprint keeps the plant.
      local first = s.find_entities_filtered{name = HOLLOW}[1]
      first.graphics_variation = 3
      local inventory = game.create_inventory(1)
      inventory.insert("blueprint")
      inventory[1].create_blueprint{surface = s, force = "player", area = first.bounding_box}
      local kept = inventory[1].get_blueprint_entities()
      expect(kept and kept[1].variation == 3, "a blueprint keeps the plant", kept and serpent.line(kept[1]))
      -- Robots put better ones in place of eight of them.
      put(s, "electric-energy-interface", -26, 17) put(s, "substation", -16, 17)
      put(s, "roboport", -20, 17).insert{name = "construction-robot", count = 10}
      put(s, "storage-chest", -15.5, 19.5).insert{name = HOLLOW, count = 8, quality = "legendary"}
      C.upgraded = {}
      for i = 0, 7 do
        local at = {x = -26 + i % 4 * 4 + 0.5, y = 26.5 + math.floor(i / 4) * 4}
        local hollow = s.find_entity(HOLLOW, at)
        hollow.graphics_variation = i % C.kinds + 1
        expect(hollow.order_upgrade{target = {name = HOLLOW, quality = "legendary"}, force = "player"}, "can be marked")
        C.upgraded[i] = at
      end
      -- It stands in the way, as a planter box does.
      expect(not s.can_place_entity{name = "wooden-chest", position = first.position, force = "player"}, "nothing goes on it")
      return 120
    end,
    function()
      local a, b = C.paving.position.x + 28, C.concrete.position.x + 28
      expect(a > 5 and math.abs(a / b - 1) < 0.01, "walked on it as fast as on concrete", a, b)
      C.paving.walking_state = {walking = false}
      local at = C.paving.position
      C.paving.mine_tile(s.get_tile(at.x, at.y))
      expect(C.paving.get_item_count(PAVING) == 1, "mined gives itself")
      expect(s.get_tile(at.x, at.y).name == "volcanic-ash-flats", "and leaves the ash", s.get_tile(at.x, at.y).name)
      expect(C.lantern.status == defines.entity_status.working or C.lantern.status == defines.entity_status.normal, "the lantern is lit at noon", C.lantern.status)
      expect(C.lantern.electric_network_id == nil, "without power")
      return 60 * 12
    end,
    function()
      for name, amount in pairs{[PAVING] = 10, [LANTERN] = 8} do
        local got = C[name].get_output_inventory().get_item_count(name)
        expect(got >= amount and got < amount * 2, name, "amount in one go", got) -- a foundry gives half as much again at times
      end
      -- Where they stand.
      for pressure, vulcanus in pairs({[0] = false, [300] = false, [800] = false, [1000] = false, [2000] = false, [4000] = true}) do
        s.set_property("pressure", pressure)
        expect(s.can_place_entity{name = HOLLOW, position = {-10.5, 12.5}, force = "player", build_check_type = MANUAL} == vulcanus, "the hollow at", pressure, "hPa")
        expect(s.can_place_entity{name = LANTERN, position = {-10.5, 12.5}, force = "player", build_check_type = MANUAL}, "the lantern at", pressure, "hPa")
      end
      -- Aquilo: the paving freezes away from heat; the lantern stays lit.
      C.aquilo = planet("aquilo")
      fill(C.aquilo, "ice-platform", -30, -30, 30, 30)
      fill(C.aquilo, PAVING, -20, 0, 20, 3)
      put(C.aquilo, "heat-interface", 15.5, 1.5).set_heat_setting{temperature = 1000, mode = "exactly"}
      C.cold = put(C.aquilo, LANTERN, -10.5, 10.5)
      -- A platform in space.
      local platform = game.forces.player.create_space_platform{name = "test", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      platform.apply_starter_pack()
      fill(platform.surface, "space-platform-foundation", 10, 10, 20, 20)
      C.space = put(platform.surface, LANTERN, 15.5, 15.5)
      return 600
    end,
    function()
      for i = 0, 7 do
        local hollow = s.find_entities_filtered{name = HOLLOW, position = C.upgraded[i]}[1]
        expect(hollow and hollow.quality.name == "legendary", "robots built the better hollow", i)
        expect(hollow and hollow.graphics_variation == i % C.kinds + 1, "a better hollow keeps its plant", i % C.kinds + 1, hollow and hollow.graphics_variation)
      end
      expect(C.aquilo.get_tile(-10, 1).name == "solarpunk-frozen-basalt-paving", "paving freezes", C.aquilo.get_tile(-10, 1).name)
      expect(C.aquilo.get_tile(14, 1).name == PAVING, "and thaws beside heat", C.aquilo.get_tile(14, 1).name)
      for where, one in pairs{aquilo = C.cold, space = C.space} do
        expect(not one.frozen and one.status == C.lantern.status, "lit on", where, one.status, C.lantern.status)
      end
    end,
  }}
end
