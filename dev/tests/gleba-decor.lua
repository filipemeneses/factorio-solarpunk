-- Decoration for Gleba: the spore garden, the mycelium lamp and the root arch.
return function(say, expect, lab_surface)
  if not script.active_mods["space-age"] then return {} end
  local GARDEN, MOSS, GLOW = "solarpunk-spore-garden", "solarpunk-moss-garden", "solarpunk-mushroom-garden"
  local LAMP, ARCH = "solarpunk-mycelium-lamp", "solarpunk-root-arch"
  local MANUAL = defines.build_check_type.manual
  local N, E, SOUTH = defines.direction.north, defines.direction.east, defines.direction.south
  local s, C

  local function fill(on, name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    on.set_tiles(tiles, true, true, true, true)
  end
  local function put(on, name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    return assert(on.create_entity(spec), name)
  end
  local function planet(name)
    local on = game.planets[name].create_surface()
    on.request_to_generate_chunks({0, 0}, 6)
    on.force_generate_chunk_requests()
    for _, e in pairs(on.find_entities{{-194, -130}, {130, 130}}) do if e.type ~= "character" then e.destroy() end end
    on.freeze_daytime, on.daytime = true, 0
    return on
  end
  local function can_lay(on, x, y)
    return on.can_place_entity{name = "tile-ghost", inner_name = GARDEN, position = {x, y}, force = "player", build_check_type = MANUAL}
  end
  -- Gardens of a whole chunk, each in air with this many spores. Where moss starts is chance: beds of 16 by 16 were too small, and failed on three maps of twelve.
  -- The one without spores stands well apart, as they drift.
  local AIR = {[-192] = 0, [-64] = 30, [0] = 60, [64] = 600}
  local function air(x, much) s.pollute({x + 16, 80}, much - s.get_pollution({x + 16, 80})) end
  local function count(x, name) return s.count_tiles_filtered{area = {{x, 64}, {x + 32, 96}}, name = name} end
  local function stage(arch) return arch.valid and (tonumber(arch.name:match("%-(%d)$")) or 1) end
  local function arch_at(x, y) return s.find_entities_filtered{position = {x, y}, name = C.names, radius = 0.5}[1] end
  local function legs_at(x, y) return s.count_entities_filtered{area = {{x - 2.5, y - 2.5}, {x + 2.5, y + 2.5}}, name = C.legs} end

  return {["gleba-decor"] = {
    function()
      s, C = planet("gleba"), {names = {}, legs = {ARCH .. "-leg"}}
      for i = 1, 4 do
        C.names[i] = ARCH .. (i > 1 and "-" .. i or "")
        C.legs[2 * i], C.legs[2 * i + 1] = C.names[i] .. "-leg-north", C.names[i] .. "-leg-south"
      end
      fill(s, "midland-turquoise-bark", -194, -130, 130, 130)
      -- Where the garden can lie.
      for i, ground in ipairs{"midland-turquoise-bark", "highland-dark-rock", "lowland-olive-blubber", "landfill"} do
        fill(s, ground, i * 4, -20, i * 4 + 2, -18)
        expect(can_lay(s, i * 4 + 0.5, -19.5), "it lies on", ground)
      end
      for i, ground in ipairs{"natural-jellynut-soil", "natural-yumako-soil", "artificial-jellynut-soil", "wetland-jellynut", "gleba-deep-lake"} do
        fill(s, ground, i * 4, -30, i * 4 + 2, -28)
        expect(not can_lay(s, i * 4 + 0.5, -29.5), "and not on", ground)
      end
      local nauvis = game.surfaces.nauvis
      nauvis.request_to_generate_chunks({0, 0}, 1)
      nauvis.force_generate_chunk_requests()
      fill(nauvis, "grass-1", 0, 0, 4, 4)
      expect(not can_lay(nauvis, 1.5, 1.5), "nor on Nauvis")
      -- It takes in as much as the ground did.
      local ground = prototypes.tile["midland-turquoise-bark"].absorptions_per_second
      for _, name in pairs{GARDEN, MOSS, GLOW} do
        expect(serpent.line(prototypes.tile[name].absorptions_per_second) == serpent.line(ground), name, "takes in as many spores as the ground", serpent.line(ground))
      end
      for x, much in pairs(AIR) do
        fill(s, GARDEN, x, 64, x + 32, 96)
        air(x, much)
      end
      -- Lamps: lit by day and by night, with no power, and where they can stand.
      C.lamp = put(s, LAMP, 0.5, 30.5)
      for name, allowed in pairs{nauvis = true, vulcanus = true, fulgora = true, aquilo = true} do
        local on = game.planets[name].surface or game.planets[name].create_surface()
        on.request_to_generate_chunks({0, 0}, 1)
        on.force_generate_chunk_requests()
        for _, e in pairs(on.find_entities{{-6, -6}, {6, 6}}) do if e.type ~= "character" then e.destroy() end end
        fill(on, "foundation", -4, -4, 4, 4)
        if name == "aquilo" then fill(on, "concrete", -4, -4, 4, 4) end
        expect(on.can_place_entity{name = LAMP, position = {0.5, 0.5}, force = "player", build_check_type = MANUAL} == allowed, "a lamp on", name)
        expect(not on.can_place_entity{name = ARCH, position = {0, 2.5}, force = "player", build_check_type = MANUAL}, "no root arch on", name)
      end
      -- Arches, over a path either way.
      C.north, C.east = put(s, ARCH, -20, 40.5), put(s, ARCH, -10.5, 40, {direction = E})
      C.gone, C.hurt, C.turned = put(s, ARCH, 0, 40.5), put(s, ARCH, 10, 40.5, {direction = SOUTH}), put(s, ARCH, 20, 40.5)
      for _, arch in pairs{C.north, C.east} do
        expect(stage(arch) == 1 and legs_at(arch.position.x, arch.position.y) == 2, "begins as canes, on two legs", stage(arch), legs_at(arch.position.x, arch.position.y))
      end
      C.walker = put(s, "character", -20, 44.5)
      C.walker.walking_state = {walking = true, direction = N}
      expect(not s.can_place_entity{name = "character", position = {-18.5, 40.5}} and not s.can_place_entity{name = "character", position = {-10.5, 41.5}},
        "but not through its legs")
      C.hurt.damage(50, "enemy", "physical")
      return 60
    end,
    function()
      expect(C.lamp.status == defines.entity_status.working, "the lamp shines at noon without power", C.lamp.status)
      expect(C.walker.position.y < 39, "people walk through the arch", C.walker.position.y)
      C.walker.destroy()
      C.start = game.tick
      return 1
    end,
    -- The air is kept as it was for half an hour.
    function()
      for x, much in pairs(AIR) do air(x, much) end
      local since = game.tick - C.start
      if not C.asked and since > 36000 + 600 then
        C.asked = true
        for _, arch in pairs{arch_at(-20, 40.5), arch_at(-10.5, 40)} do
          expect(stage(arch) == 2 and legs_at(arch.position.x, arch.position.y) == 2, "roots after ten minutes", stage(arch), legs_at(arch.position.x, arch.position.y))
        end
        local hurt = arch_at(10, 40.5)
        expect(math.abs(hurt.get_health_ratio() - 0.5) < 0.05, "a hurt arch stays hurt as it grows", hurt.get_health_ratio())
        -- Turned round it is another plant, and stays that one when it grows and when robots bring a better one.
        expect(hurt.direction == SOUTH, "it keeps its plant as it grows", hurt.direction)
        put(s, "electric-energy-interface", 18, 47) put(s, "substation", 14, 47)
        put(s, "roboport", 10, 47).insert{name = "construction-robot", count = 2}
        put(s, "storage-chest", 13.5, 44.5).insert{name = ARCH, count = 1, quality = "epic"}
        expect(hurt.order_upgrade{target = {name = hurt.name, quality = "epic"}, force = "player"}, "can be marked for a better one")
        -- One that is copied by a blueprint begins anew, a clone goes on, and one that is turned keeps its roots.
        local bag = game.create_inventory(1)
        bag.insert("blueprint")
        bag[1].create_blueprint{surface = s, force = "player", area = {{-22, 40}, {-18, 41}}}
        local kept = bag[1].get_blueprint_entities()
        expect(kept and #kept == 1 and kept[1].name == C.names[2], "a blueprint shows it as it is", kept and serpent.line(kept))
        for _, ghost in pairs(bag[1].build_blueprint{surface = s, force = "player", position = {-20, 50.5}}) do ghost.revive{raise_revive = true} end
        expect(stage(arch_at(-20, 50.5)) == 1, "and what is built of it begins with canes", stage(arch_at(-20, 50.5)))
        arch_at(-20, 40.5).clone{position = {-20, 60.5}}
        expect(stage(arch_at(-20, 60.5)) == 2 and legs_at(-20, 60.5) == 2, "a clone is as far", legs_at(-20, 60.5))
        arch_at(0, 40.5).destroy()
        -- A better one built over it, by hand, goes on where the old one was.
        local player = game.players[1]
        if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
        player.teleport({20, 45}, s)
        if not player.character then player.create_character() end
        player.cursor_stack.set_stack{name = ARCH, count = 1, quality = "legendary"}
        player.build_from_cursor{position = {20, 40.5}}
        player.clear_cursor()
        player.teleport({100, 100}, s)
        local better = arch_at(20, 40.5)
        expect(better.quality.name == "legendary" and stage(better) == 2 and better.max_health == 250 and legs_at(20, 40.5) == 2, "a better arch keeps its roots",
          better.quality.name, stage(better), better.max_health, legs_at(20, 40.5))
      end
      if since < 108000 then return 60, true end
      expect(legs_at(0, 40.5) == 0, "no legs are left where an arch is gone", legs_at(0, 40.5))
      local moss = {}
      for x, much in pairs(AIR) do moss[much] = count(x, {MOSS, GLOW}) say(much, "spores: moss", count(x, MOSS), "mushrooms", count(x, GLOW)) end
      expect(moss[0] == 0, "nothing grows without spores", moss[0])
      expect(moss[30] > 100 and moss[30] < moss[60] * 0.75, "it grows slower with few of them", moss[30], moss[60])
      expect(moss[60] > 750 and math.abs(moss[600] - moss[60]) < 250, "at full speed, 60 or 600 are the same", moss[60], moss[600])
      expect(stage(arch_at(-20, 40.5)) == 3, "at half an hour it is at the third stage", stage(arch_at(-20, 40.5)))
      local new = arch_at(10, 40.5)
      expect(new.quality.name == "epic" and new.direction == SOUTH and stage(new) == 3 and legs_at(10, 40.5) == 2, "one that robots made better keeps its plant and its time",
        new.quality.name, new.direction, stage(new), legs_at(10, 40.5))
      return 108000 + 4200
    end,
    function()
      for _, at in pairs{{-20, 40.5}, {-10.5, 40}, {-20, 60.5}, {20, 40.5}, {10, 40.5}} do
        local arch = arch_at(at[1], at[2])
        expect(stage(arch) == 4 and legs_at(at[1], at[2]) == 2, "closed after an hour", stage(arch), legs_at(at[1], at[2]))
      end
      -- Mined, it gives the arch and no more, and its leg takes it down.
      local bag = game.create_inventory(2)
      arch_at(-20, 60.5).mine{inventory = bag}
      expect(bag.get_item_count(ARCH) == 1, "mined gives itself")
      s.find_entities_filtered{name = C.legs, position = {-21.5, 40.5}}[1].die()
      return 2
    end,
    function()
      expect(not arch_at(-20, 40.5) and legs_at(-20, 40.5) == 0, "without a leg it falls")
      expect(legs_at(-20, 60.5) == 0, "and leaves nothing behind when it is mined", legs_at(-20, 60.5))
      -- On a map without pollution there are no spores to live on, and the garden grows as in a full cloud.
      s.clear_pollution()
      game.map_settings.pollution.enabled = false
      C.bare = count(-192, {MOSS, GLOW})
      remote.call("solarpunk-gardens", "set_growth_speed", 20)
      return 3600
    end,
    function()
      say("without pollution: moss", C.bare, "then", count(-192, {MOSS, GLOW}))
      expect(count(-192, {MOSS, GLOW}) > C.bare + 40, "it grows on a map without pollution", C.bare, count(-192, {MOSS, GLOW}))
    end,
  }}
end
