-- Buildings marked for an upgrade to another quality. Robots take them one by one, and the scripts swap their neighbours
-- meanwhile: every tile of a wide gate and every board of a signpost still gets its turn, and the boards stay in their order.
-- A new look keeps the mark too. A sun lily in the middle of a row stays wired to both sides.
local hedge = require("__solarpunk__/scripts/hedge")
local arches = require("__solarpunk__/scripts/hedge-arch")

return function(say, expect, lab_surface)
  local FENCE, WALL, SIGN = "solarpunk-timber-fence", "solarpunk-timber-wall", "solarpunk-timber-signpost"
  local HEDGE, ARCH, BENCH = "solarpunk-hedge", "solarpunk-hedge-arch", "solarpunk-timber-bench"
  local LILY, LILY_POLE, LOCO = "solarpunk-sun-lily", "solarpunk-sun-lily-pole", "solarpunk-solar-locomotive"
  local BEST = "legendary"
  local s, D = nil, {}

  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for key, value in pairs(more or {}) do spec[key] = value end
    return s.create_entity(spec) -- nothing for a signpost, whose stand-in is swapped at once
  end
  local function mark(entity)
    expect(entity.order_upgrade{target = {name = entity.name, quality = BEST}, force = "player"}, entity.name, "can be marked")
  end
  local function quality_waiting(entity)
    if not entity.to_be_upgraded() then return end
    local target, quality = entity.get_upgrade_target()
    return target.name, quality.name
  end
  local function pieces(kind, y)
    return s.find_entities_filtered{type = kind, area = {{-20, y - 0.4}, {20, y + 0.4}}}
  end
  local function boards()
    local found = s.find_entities_filtered{type = "display-panel", position = D.sign}
    local level = {a = 1, b = 2, btop = 2, over = 2, c = 3, ctop = 3, d = 4}
    table.sort(found, function(a, b) return level[a.name:match("%-(%l+)%-[%ds]$")] < level[b.name:match("%-(%l+)%-[%ds]$")] end)
    return found
  end
  local function words()
    local all = {}
    for i, board in ipairs(boards()) do all[i] = (board.display_panel_text:gsub("^%[virtual%-signal=[%a-]+%-arrow%] ?", "")) end
    return table.concat(all, " ")
  end
  local function lily_nets()
    local nets = {}
    for i, x in ipairs{0, 6, 12} do
      local poles = s.find_entities_filtered{name = LILY_POLE, position = {x, 30}, radius = 1}
      expect(#poles == 1, "one pole for the lily at", x, #poles)
      nets[i] = poles[1] and poles[1].electric_network_id
    end
    nets[4] = D.shore.electric_network_id
    return nets
  end

  return
  {
    ["waiting-upgrades"] = script.active_mods["quality"] and
    {
      function()
        s = lab_surface("waiting-upgrades")
        local water = {}
        for x = -6, 20 do for y = 22, 36 do water[#water + 1] = {name = "water", position = {x, y}} end end
        s.set_tiles(water)
        for x = 0.5, 3.5 do
          put(FENCE .. "-gate", x, 0.5, {direction = defines.direction.east})
          put(WALL .. "-gate", x, 6.5, {direction = defines.direction.east})
        end
        D.sign = {8.5, 0.5}
        for i, text in ipairs{"one", "two", "three", "four"} do
          local before = {}
          for _, board in pairs(boards()) do before[board.unit_number] = true end
          put(SIGN, 8.5, 0.5, {direction = defines.direction.east})
          for _, board in pairs(boards()) do
            local got = board.display_panel_text:gsub("^%[virtual%-signal=[%a-]+%-arrow%] ?", "")
            if got == "" then board.display_panel_text = text end
          end
        end
        D.words = words()
        for i, x in ipairs{0, 6, 12} do put(LILY, x, 30) end
        D.shore = put("medium-electric-pole", 13.5, 21.5)
        local nets = lily_nets()
        say("lily networks", serpent.line(nets), "boards", D.words)

        put("electric-energy-interface", 10, 14)
        put("substation", 6, 14)
        put("roboport", 2, 14).insert{name = "construction-robot", count = 20}
        local chest = put("storage-chest", 6.5, 11.5)
        for name, count in pairs{[FENCE .. "-gate"] = 4, [WALL .. "-gate"] = 4, [SIGN] = 4, [LILY] = 3} do
          chest.insert{name = name, count = count, quality = BEST}
        end
        for _, y in pairs{0.5, 6.5} do for _, gate in pairs(pieces("gate", y)) do mark(gate) end end
        for _, board in pairs(boards()) do mark(board) end
        for _, x in pairs{0, 6, 12} do mark(s.find_entity(LILY, {x, 30})) end
        return 2400
      end,
      function()
        for _, y in pairs{0.5, 6.5} do
          local gates, best = pieces("gate", y), 0
          for _, gate in pairs(gates) do if gate.quality.name == BEST then best = best + 1 end end
          expect(#gates == 4 and best == 4, "every tile of a gate four wide is upgraded", y, "tiles", #gates, "upgraded", best)
        end
        local best = 0
        for _, board in pairs(boards()) do if board.quality.name == BEST then best = best + 1 end end
        expect(#boards() == 4 and best == 4, "every board of a signpost is upgraded", #boards(), best)
        expect(words() == D.words, "the boards keep their order and words", words(), "want", D.words)
        for _, x in pairs{0, 6, 12} do expect(s.find_entity({name = LILY, quality = BEST}, {x, 30}), "the lily is upgraded", x) end
        local nets = lily_nets()
        expect(nets[1] == nets[2] and nets[2] == nets[3] and nets[3] == nets[4], "a lily upgraded in the middle of a row keeps it wired", serpent.line(nets))
        -- A board marked for an upgrade and mined by hand is really gone, and the others close up.
        put("solarpunk-timber-signpost", 28.5, 0.5) put("solarpunk-timber-signpost", 28.5, 0.5) put("solarpunk-timber-signpost", 28.5, 0.5)
        D.sign = {28.5, 0.5}
        local all = boards()
        expect(#all == 3, "three boards", #all)
        mark(all[1])
        local player = game.players[1]
        if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
        player.teleport({28.5, 3.5}, s)
        if not player.character then player.create_character() end
        expect(player.mine_entity(all[1], true), "mined")
        local places = {}
        for i, board in ipairs(boards()) do places[i] = board.name:match("%-(%l+)%-[%ds]$") end
        expect(table.concat(places, " ") == "b ctop", "the rest close up", table.concat(places, " "))
        return 1
      end,
    } or nil,

    ["restyled-upgrades"] = script.active_mods["quality"] and
    {
      function()
        s = lab_surface("restyled-upgrades")
        local fence, wall, gate = put(FENCE, 0.5, 0.5), put(WALL, 0.5, 4.5), put(FENCE .. "-gate", 5.5, 0.5)
        local bench = put(BENCH, 10, 0.5)
        local arch = put(ARCH, 20, 0.5)
        for _, one in pairs{fence, wall, gate, bench, arch} do mark(one) end
        local function paint(entity, x, y)
          expect(remote.call("solarpunk-paint-brush", "paint", entity, "red"), "painted")
          local new = s.find_entities_filtered{type = {"wall", "gate"}, position = {x, y}}[1]
          local target, quality = quality_waiting(new)
          expect(target == new.name and quality == BEST, "a painted", new.name, "still waits for its upgrade", target, quality)
        end
        paint(fence, 0.5, 0.5) paint(wall, 0.5, 4.5) paint(gate, 5.5, 0.5)
        local new = remote.call("solarpunk-bench-look", "set", bench, 3)
        local target, quality = quality_waiting(new)
        expect(target == new.name and quality == BEST, "a bench with another look still waits for its upgrade", target, quality)

        -- The hedge and the arch are pressed as a player would: this mod has the scripts a second time.
        local player = game.players[1]
        if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
        player.teleport({30.5, 3.5}, s)
        if not player.character then player.create_character() end
        player.clear_cursor()
        local plant = put(HEDGE, 30.5, 0.5)
        mark(plant)
        player.selected = plant
        hedge.events[HEDGE .. "-restyle-one"]{player_index = player.index}
        new = s.find_entities_filtered{type = "wall", position = {30.5, 0.5}}[1]
        target, quality = quality_waiting(new)
        expect(new.name ~= HEDGE and target == new.name and quality == BEST, "a hedge with another shape still waits", new.name, target, quality)
        storage.hedge_arches = {sets = {}, owners = {}}
        arches.set_foot(arch, 2)
        new = s.find_entities_filtered{name = arches.NAMES, position = {20, 0.5}, radius = 1}[1]
        target, quality = quality_waiting(new)
        expect(new.name ~= ARCH and target == new.name and quality == BEST, "an arch with another foot still waits", new.name, target, quality)
        storage.hedge_arches = nil

        -- An order for another building stays one for that building, and one to take a piece away stays too.
        local low = put(FENCE, 40.5, 0.5)
        low.order_upgrade{target = {name = WALL, quality = "normal"}, force = "player"}
        remote.call("solarpunk-paint-brush", "paint", low, "blue")
        target = quality_waiting(s.find_entities_filtered{type = "wall", position = {40.5, 0.5}}[1])
        expect(target == WALL, "a painted fence is still to be a wall", target)
        local gone = put(FENCE, 42.5, 0.5)
        gone.order_deconstruction("player")
        remote.call("solarpunk-paint-brush", "paint", gone, "blue")
        expect(s.find_entities_filtered{type = "wall", position = {42.5, 0.5}}[1].to_be_deconstructed(), "a painted fence is still to be taken away")
        return 1
      end,
    } or nil,

    -- A solar locomotive's battery: a tenth full in a new one, but an upgraded or a cloned one keeps what it had.
    ["locomotive-charge"] = script.active_mods["quality"] and
    {
      function()
        s = lab_surface("locomotive-charge")
        s.daytime = 0.5 -- the roof adds nothing
        for y = -19, 39, 2 do
          s.create_entity{name = "straight-rail", position = {1, y}, direction = 0, force = "player"}
          s.create_entity{name = "straight-rail", position = {21, y}, direction = 0, force = "player"}
        end
        D.loco = put(LOCO, 1, 0)
        D.full = prototypes.item[LOCO .. "-charge"].fuel_value
        local charge = D.loco.burner.remaining_burning_fuel / D.full
        expect(math.abs(charge - 0.1) < 0.001, "a new one is a tenth full", charge)
        D.loco.burner.remaining_burning_fuel = 0.9 * D.full
        put("electric-energy-interface", 10, 14)
        put("substation", 6, 14)
        put("roboport", 10, 8).insert{name = "construction-robot", count = 5}
        put("storage-chest", 6.5, 11.5).insert{name = LOCO, count = 1, quality = BEST}
        local twin = D.loco.clone{position = {21, 0}}
        charge = twin and twin.burner.remaining_burning_fuel / D.full
        expect(charge and math.abs(charge - 0.9) < 0.01, "a cloned one keeps its charge", charge)
        if twin then twin.destroy() end
        mark(D.loco)
        return 1200
      end,
      function()
        local loco = s.find_entities_filtered{name = LOCO}[1]
        local charge = loco.burner.remaining_burning_fuel / D.full
        expect(loco.quality.name == BEST, "upgraded")
        expect(math.abs(charge - 0.9) < 0.01, "an upgraded one keeps its charge", charge)
        return 1
      end,
    } or nil,
  }
end
