-- What is made of Aquilo's ice: the lit path and the lantern.
return function(say, expect, lab_surface)
  if not script.active_mods["space-age"] then return {} end
  local PATH, LANTERN, WAX = "solarpunk-ice-path", "solarpunk-ice-lantern", "solarpunk-beeswax-lantern"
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
  local function fits(on, name, x, y) return on.can_place_entity{name = name, position = {x, y}, force = "player", build_check_type = MANUAL} end
  local function lays(on, name, x, y) return on.can_place_entity{name = "tile-ghost", inner_name = name, position = {x, y}, force = "player", build_check_type = MANUAL} end

  return {["aquilo-decor"] = {
    function()
      s, C = planet("aquilo"), {}
      fill(s, "ice-platform", -45, -45, 45, 45)
      fill(s, "ammoniacal-ocean", 30, 30, 40, 40)
      -- Both are made in an assembling machine or by hand.
      put(s, "electric-energy-interface", -30, -30) put(s, "substation", -26, -30)
      put(s, "heat-interface", -23.5, -27.5).set_heat_setting{temperature = 1000, mode = "exactly"}
      for i, name in ipairs{PATH, LANTERN} do
        local recipe = game.forces.player.recipes[name]
        expect(not recipe.enabled, name, "waits for its step")
        recipe.enabled = true
        expect(recipe.prototype.has_category("crafting"), name, "is made by hand")
        local machine = put(s, "assembling-machine-3", -29.5 + i * 4, -27.5)
        machine.set_recipe(name)
        for _, x in pairs(recipe.ingredients) do machine.insert{name = x.name, count = x.amount} end
        C[name] = machine
      end
      -- The path: the pace of warm concrete, and mined it leaves the ground there was.
      fill(s, PATH, -30, 0, 10, 3)
      C.lab = lab_surface("aquilo-decor")
      fill(C.lab, "concrete", -30, 0, 10, 3)
      for key, on in pairs({path = s, concrete = C.lab}) do
        for _, e in pairs(on.find_entities{{-32, -2}, {12, 5}}) do e.destroy() end
        C[key] = put(on, "character", -28, 1.5)
        C[key].walking_state = {walking = true, direction = defines.direction.east}
      end
      -- It answers the steps of everybody, other mods' characters included, each of them once. The light itself is only for the eye, but the unseen thing that wakes it can be counted.
      local people = 0
      for name, person in pairs(prototypes.get_entity_filtered{{filter = "type", type = "character"}}) do
        local answers = 0
        for tile, effects in pairs(person.synced_footstep_particle_triggers or {}) do
          if tile == PATH then answers = answers + #effects end -- the key is the tile's name, whatever the documentation says
        end
        expect(answers == 1, "the path answers a step of", name, answers)
        people = people + 1
      end
      expect(people >= 5, "with other mods' characters among them", people)
      put(s, "solarpunk-tests-character-printless", -28, 2.5).walking_state = {walking = true, direction = defines.direction.east}
      -- One alone, eight behind one another in the same lane, and four who stand.
      for y, count in pairs{[-36.5] = 1, [-32.5] = 8, [-40.5] = 4} do
        fill(s, PATH, -44, y - 1.5, 20, y + 1.5)
        for i = 1, count do
          local one = put(s, "character", -44 + i, y)
          if y ~= -40.5 then one.walking_state = {walking = true, direction = defines.direction.east} end
        end
      end
      expect(prototypes.tile[PATH].vehicle_friction_modifier == prototypes.tile["concrete"].vehicle_friction_modifier, "wheels roll as on concrete")
      expect(not lays(s, PATH, 35, 35), "not on the ocean")
      expect(lays(s, PATH, -10, 20), "on ice")
      -- It is ice: what the planet's own ice carries it carries, and nothing else.
      for _, name in ipairs{"wooden-chest", "small-electric-pole", LANTERN, "stone-wall", "transport-belt", "pipe", "inserter", "assembling-machine-1", "stone-furnace", "heat-pipe"} do
        fill(s, "ice-rough", -5, -20, 5, -10)
        local ice = fits(s, name, 0.5, -14.5)
        fill(s, PATH, -5, -20, 5, -10)
        local path = fits(s, name, 0.5, -14.5)
        expect(ice == path, name, "stands on ice", ice, "and on the path", path)
        C[name .. "-stands"] = path
      end
      expect(C["wooden-chest-stands"] and C[LANTERN .. "-stands"] and not C["transport-belt-stands"] and not C["assembling-machine-1-stands"], "chests and lanterns stand on it, machines don't")
      -- Concrete can go over it, for those who want machines there, and it over concrete.
      expect(lays(s, "concrete", -20, 1), "concrete goes over the path")
      fill(s, "concrete", -30, 5, 10, 8)
      expect(lays(s, PATH, -20, 6), "the path goes over concrete")
      -- It is laid clean: no loose stone stays on it. Concrete leaves a few.
      local stones, spread = {}, {}
      for name in pairs(prototypes.decorative) do if name:find("^lithium") then stones[#stones + 1] = name end end
      table.sort(stones)
      fill(s, "ice-rough", -20, -26, 20, -23)
      for x = -19, 18 do spread[#spread + 1] = {name = stones[(x + 19) % #stones + 1], position = {x, -25}, amount = 4} end
      s.create_decoratives{check_collision = false, decoratives = spread}
      local function lying() return #s.find_decoratives_filtered{area = {{-20, -26}, {20, -23}}, name = stones} end
      local before = lying()
      fill(s, PATH, -20, -26, 20, -23)
      expect(before >= 30 and lying() == 0, "no stone stays on it: of", before, "left", lying())
      -- The lantern: at noon, without wire or heat.
      C.lantern = put(s, LANTERN, 0.5, 15.5)
      expect(not C.lantern.get_wire_connectors(false)[defines.wire_connector_id.circuit_red], "nothing to wire")
      return 120
    end,
    function()
      local function lit(y) return s.count_entities_filtered{name = "solarpunk-ice-path-lit", area = {{-45, y - 2}, {25, y + 2}}} end
      local one, eight, standing = lit(-36.5), lit(-32.5), lit(-40.5)
      expect(one >= 8, "steps wake lights", one)
      expect(eight > one and eight < one * 4, "eight in one lane wake far fewer than eight times as many", one, eight)
      expect(standing == 0, "who stands wakes none", standing)
      local a, b = C.path.position.x + 28, C.concrete.position.x + 28
      expect(a > 5 and math.abs(a / b - 1) < 0.01, "walked on it as fast as on concrete", a, b)
      C.path.walking_state = {walking = false}
      local at = C.path.position
      C.path.mine_tile(s.get_tile(at.x, at.y))
      expect(C.path.get_item_count(PATH) == 1, "mined gives itself")
      expect(s.get_tile(at.x, at.y).name == "ice-platform", "and leaves the ice", s.get_tile(at.x, at.y).name)
      expect(C.lantern.electric_network_id == nil, "without power")
      return 60 * 10
    end,
    function()
      for name, amount in pairs{[PATH] = 10, [LANTERN] = 8} do
        local got = C[name].get_output_inventory().get_item_count(name)
        expect(got == amount, name, "amount in one go", got)
      end
      -- Ten seconds of cold: concrete is under snow, the path is not, and the lantern burns.
      expect(s.get_tile(-20, 6).name == "frozen-concrete", "concrete froze over beside it", s.get_tile(-20, 6).name)
      expect(s.get_tile(-20, 1).name == PATH, "the path stays clear", s.get_tile(-20, 1).name)
      expect(not C.lantern.frozen, "the lantern doesn't freeze")
      expect(C.lantern.status == defines.entity_status.working, "burns at noon", C.lantern.status)
      -- Where they stand and lie: in air, on every planet.
      for pressure, air in pairs({[0] = false, [300] = true, [1000] = true, [4000] = true}) do
        s.set_property("pressure", pressure)
        expect(fits(s, LANTERN, -10.5, 12.5) == air, "the lantern at", pressure, "hPa")
        expect(fits(s, WAX, -10.5, 12.5) == air, "the beeswax lantern at", pressure, "hPa")
      end
      for _, name in ipairs{"nauvis", "vulcanus"} do
        local on = planet(name)
        fill(on, name == "nauvis" and "grass-1" or "volcanic-ash-flats", -10, -10, 10, 10)
        expect(lays(on, PATH, 1, 1), "the path lies on", name)
      end
      local platform = game.forces.player.create_space_platform{name = "test", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      platform.apply_starter_pack()
      fill(platform.surface, "space-platform-foundation", 10, 10, 20, 20)
      expect(not lays(platform.surface, PATH, 15, 15), "no path on a ship")
      expect(not fits(platform.surface, LANTERN, 15.5, 15.5), "no flame on a ship")
    end,
  }}
end
