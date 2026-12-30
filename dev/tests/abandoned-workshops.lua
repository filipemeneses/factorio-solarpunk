-- The abandoned workshops. Each one stands whole, waits at its gap by day and by night, and belongs to nobody. Mended, it
-- sorts without a mistake, belongs to the player and goes on. And where it stands on a map: the same seed gives the same
-- place, just past the map shown at the start, once, and nowhere when the setting is off. On a dry start they stand as well, and on
-- a map that is under way whatever players have seen stays as it is.

return function(say, expect, lab_surface)
  local NORTH, EAST, SOUTH, WEST = defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west
  local SHOP = "solarpunk-workshops"
  local NOBODYS = {["tree"] = true, ["corpse"] = true, ["rail-remnants"] = true, ["character-corpse"] = true}
  local DRY = prototypes.map_gen_preset["solarpunk-dry-start"] ~= nil -- not offered with Alien Biomes
  local C = {}

  local function state() return remote.call(SHOP, "state") end
  -- The game's own achievements count any generator that works, whoever it belongs to: a ruin with a solar panel gave players
  -- "Solar power" at once, and took "Steam all the way" from them. They go by the name, and scripts hear nothing of it.
  local function no_achievement(surface, when)
    local counted = surface.find_entities_filtered{name = {"solar-panel", "steam-engine", "steam-turbine"}}
    expect(#counted == 0, when, "nothing makes power that an achievement counts", counted[1] and counted[1].name)
  end

  local function area_of(plan, x, y) return {{x + plan.left, y + plan.top}, {x + plan.left + plan.width, y + plan.top + plan.height}} end

  -- Every part is there, whose, and how many are missing.
  local function parts_there(surface, plan, x, y, force)
    local missing = 0
    for _, part in pairs(plan.parts) do
      local at = {x + part.position[1], y + part.position[2]}
      local prototype = prototypes.entity[part.name]
      local found = prototype and surface.find_entities_filtered{name = part.name, position = at, radius = 0.8} or {}
      local ok = not prototype or NOBODYS[prototype.type] and found[1] or false -- the base game has no foundry
      for _, entity in pairs(found) do
        if entity.force.name == force then ok = true end
      end
      if not ok then missing = missing + 1 say("missing", part.name, at[1], at[2], found[1] and found[1].force.name) end
    end
    return missing
  end

  local function ore_on(surface, x, y, name)
    local belt = surface.find_entities_filtered{position = {x, y}, type = {"transport-belt", "splitter", "underground-belt"}}[1]
    local count = 0
    for line = 1, belt and belt.get_max_transport_line_index() or 0 do count = count + belt.get_transport_line(line).get_item_count(name) end
    return count
  end
  -- What lies on the way home: the upper row and the lower one.
  local function home(name)
    local upper, lower = 0, 0
    for x = -6.5, 4.5 do
      upper, lower = upper + ore_on(C.s, x, -3.5, name), lower + ore_on(C.s, x, 4.5, name)
    end
    return upper, lower
  end
  local function chests()
    local iron, copper = C.s.find_entity("wooden-chest", {-6.5, -1.5}), C.s.find_entity("wooden-chest", {-6.5, 2.5})
    return iron.get_item_count("iron-ore"), copper.get_item_count("copper-ore"), iron.get_item_count("copper-ore") + copper.get_item_count("iron-ore")
  end

  -- Small seeds give nearly the same land, so these lie far apart.
  local function spread(seed) return seed * 2654435761 % 2 ^ 32 end
  -- What of a place stands in water.
  local function in_water(surface, plan, x, y)
    local count = 0
    for _, part in pairs(plan.parts) do
      if surface.get_tile(math.floor(x + part.position[1]), math.floor(y + part.position[2])).collides_with("water_tile") then count = count + 1 end
    end
    return count
  end

  -- A Nauvis of its own.
  local function nauvis(name, seed, change)
    local settings = game.surfaces.nauvis.map_gen_settings
    settings.seed = seed
    if change then change(settings) end
    return game.create_surface(name, settings)
  end
  -- Finds a workshop a place there and gives it.
  local function found_on(surface, at)
    if not remote.call(SHOP, "find", surface.index, at or 1) then return end
    local asleep = state().asleep
    return asleep[#asleep]
  end
  -- How many chunks past the map shown at the start, which goes 200 tiles to each side.
  local function past_shown(shop)
    local x, y = math.floor(shop.x / 32), math.floor(shop.y / 32)
    return math.max(-7 - x, x - 6, -7 - y, y - 6)
  end

  local function far(shop) return math.sqrt(shop.x ^ 2 + shop.y ^ 2) end
  -- Whether the second stands in its ring, away from the first.
  local function farther_out(first, second)
    return far(second) >= 380 and far(second) <= 480 and (first.x - second.x) ^ 2 + (first.y - second.y) ^ 2 >= 250 ^ 2
  end

  -- How far the second lies beside the way a board at the first can show, which goes by eighths of a turn but not up or down.
  local function beside(first, second)
    local right, down = second.x - first.x, second.y - first.y
    return math.min(math.abs(down), math.abs(right - down) * math.sqrt(0.5), math.abs(right + down) * math.sqrt(0.5))
  end
  local function boards(surface, shop)
    return surface.find_entities_filtered{type = "display-panel", position = {shop.x + C.plan.signpost[1], shop.y + C.plan.signpost[2]}, radius = 0.6}
  end

  -- How much of something lies on the belts of an area.
  local function on_belts(surface, area, name)
    local count = 0
    for _, belt in pairs(surface.find_entities_filtered{area = area, type = {"transport-belt", "underground-belt"}}) do
      for line = 1, belt.get_max_transport_line_index() do count = count + belt.get_transport_line(line).get_item_count(name) end
    end
    return count
  end
  local WEAVE, HOME = {{0, -8}, {1, 11}}, {{-6, 7}, {0, 8}}
  local LEFT, RIGHT = {{-7, -5}, {0, 8}}, {{1, -8}, {9, 11}}
  local MIDDLE = {{0, -3}, {1, -1}} -- red belts come up there
  -- Iron only on the left ring, copper only on the right one, and nothing lost.
  local function unmixed(surface, when)
    local iron, copper = on_belts(surface, LEFT, "iron-plate"), on_belts(surface, RIGHT, "copper-plate")
    local all_iron, all_copper = iron + on_belts(surface, WEAVE, "iron-plate"), copper + on_belts(surface, WEAVE, "copper-plate")
    expect(on_belts(surface, LEFT, "copper-plate") == 0 and on_belts(surface, RIGHT, "iron-plate") == 0, when, "the two never mix")
    C.all_iron, C.all_copper = C.all_iron or all_iron, C.all_copper or all_copper
    expect(all_iron == C.all_iron and all_copper == C.all_copper, when, "nothing is lost", all_iron, all_copper)
  end

  -- All of them on a usual map: whether each finds a place, how far out, and how much land that takes.
  local function rings(seed)
    return
    {
      function()
        remote.call(SHOP, "old_map")
        C.s, C.at, C.found = nauvis("rings", spread(seed)), 1, 0
        return 1
      end,
      function()
        local plan = remote.call(SHOP, "plan", C.at)
        if not plan then return 1 end
        local shop = found_on(C.s, C.at)
        if shop then
          C.found = C.found + 1
          local chunks, area = 0, area_of(plan, shop.x, shop.y)
          for _ in C.s.get_chunks() do chunks = chunks + 1 end
          say(plan.name, shop.x, shop.y, "tiles from the start", math.floor(far(shop)), "chunks", chunks)
          expect(parts_there(C.s, plan, shop.x, shop.y, "neutral") == 0, plan.name, "stands whole")
          expect(C.s.count_entities_filtered{area = area, type = {"resource", "cliff"}} == 0, plan.name, "not on ore or a cliff")
          expect(C.s.count_entities_filtered{position = {shop.x, shop.y}, radius = 50, force = "enemy"} == 0, plan.name, "no nest near")
          expect(in_water(C.s, plan, shop.x, shop.y) == 0, plan.name, "nothing of it stands in water", in_water(C.s, plan, shop.x, shop.y))
          local wet = C.s.count_tiles_filtered{area = area, collision_mask = "water_tile"}
          expect(wet <= 0.05 * plan.width * plan.height, plan.name, "hardly any water", wet)
        else say("no place for", plan.name) end
        C.at = C.at + 1
        return 1, true
      end,
      function()
        expect(C.found == 7, "a usual map has a place for each", C.found)
        return 1
      end,
    }
  end

  -- A map of the dry start: every place, whether the green round each stays, and whether the small wood at the first lake does.
  local GREEN = {"grass-1", "grass-2", "grass-3", "grass-4", "solarpunk-garden-grass", "solarpunk-flower-meadow", "solarpunk-cottage-garden", "solarpunk-flower-garden"}
  local function dry(seed)
    local function oasis()
      return C.s.count_tiles_filtered{position = {0, 0}, radius = 180, name = GREEN}, C.s.count_entities_filtered{position = {0, 0}, radius = 180, type = "tree"}
    end
    local function green(shop) return C.s.count_tiles_filtered{area = area_of(remote.call(SHOP, "plan", shop.at), shop.x, shop.y), name = GREEN} end
    return
    {
      function()
        remote.call(SHOP, "old_map")
        C.s = nauvis("dry-" .. seed, spread(seed), function(settings) -- as the new game window makes it
          local basic = prototypes.map_gen_preset["solarpunk-dry-start"].basic_settings
          settings.starting_area = basic.starting_area
          for name, control in pairs(basic.autoplace_controls) do for key, value in pairs(control) do settings.autoplace_controls[name][key] = value end end
          for name, expression in pairs(basic.property_expression_names) do settings.property_expression_names[name] = expression end
          settings.property_expressions = basic.property_expressions
        end)
        C.s.request_to_generate_chunks({0, 0}, 6)
        C.s.force_generate_chunk_requests()
        C.at, C.shops, C.lawn, C.wood = 1, {}, oasis()
        return 1
      end,
      function()
        local plan = remote.call(SHOP, "plan", C.at)
        if not plan then return 7200 end
        local shop = found_on(C.s, C.at)
        expect(shop, plan.name, "has a place on a dry start")
        if shop then
          local area = area_of(plan, shop.x, shop.y)
          C.shops[#C.shops + 1] = {at = C.at, x = shop.x, y = shop.y}
          C.shops[#C.shops].green = green(C.shops[#C.shops])
          expect(parts_there(C.s, plan, shop.x, shop.y, "neutral") == 0, plan.name, "stands whole")
          expect(in_water(C.s, plan, shop.x, shop.y) == 0, plan.name, "nothing of it stands in water", in_water(C.s, plan, shop.x, shop.y))
          expect(C.s.count_entities_filtered{area = area, type = {"resource", "cliff"}} == 0, plan.name, "not on ore or a cliff")
          expect(far(shop) - math.max(plan.width, plan.height) / 2 > 180, plan.name, "well away from the first lake", far(shop))
        end
        C.at = C.at + 1
        return 1, true
      end,
      function()
        for _, shop in pairs(C.shops) do expect(shop.green > 100 and green(shop) == shop.green, "its green stays", shop.at, shop.green, green(shop)) end
        local lawn, wood = oasis()
        say("green at the first lake", C.lawn, lawn, "trees", C.wood, wood)
        expect(lawn == C.lawn and wood == C.wood, "the wood at the first lake stays as it is", C.lawn, lawn, C.wood, wood)
        return 1
      end,
    }
  end

  -- What lies in a chunk and doesn't move by itself, as one number.
  local MOVES = {["fish"] = true, ["unit"] = true, ["character"] = true, ["smoke-with-trigger"] = true}
  local function print_of(surface, x, y)
    local sum = 0
    for _, entity in pairs(surface.find_entities_filtered{area = {{x * 32, y * 32}, {x * 32 + 32, y * 32 + 32}}}) do
      local at = entity.position
      if not MOVES[entity.type] and math.floor(at.x / 32) == x and math.floor(at.y / 32) == y then sum = sum + #entity.name + at.x * 3 + at.y * 7 end
    end
    for name in pairs(prototypes.get_tile_filtered{{filter = "autoplace"}}) do
      sum = sum + #name * surface.count_tiles_filtered{area = {{x * 32, y * 32}, {x * 32 + 32, y * 32 + 32}}, name = name}
    end
    return sum
  end
  -- Finds the chunks that came onto the map since, and looks at them a moment later: a place that was being built there stands by then.
  local function find_new()
    local surface, force = game.surfaces.nauvis, game.forces.player
    for chunk in surface.get_chunks() do
      local key = chunk.x .. ":" .. chunk.y
      local wreck = math.abs(chunk.x) <= 2 and math.abs(chunk.y) <= 2 -- the ship that crashed there still burns
      if not C.prints[key] and not wreck and force.is_chunk_charted(surface, chunk) then
        C.prints[key], C.charted = {x = chunk.x, y = chunk.y}, C.charted + 1
        C.new[#C.new + 1] = C.prints[key]
      end
    end
  end
  local function look_at_new()
    for _, chunk in pairs(C.new) do chunk.is = print_of(game.surfaces.nauvis, chunk.x, chunk.y) end
    C.new = {}
  end

  return
  {
    -- On a map that is under way, with somebody who drives round it: the places stand aside of the way, and all land that was
    -- seen, before or since, stays as it was the first time.
    ["workshop-explored"] =
    {
      function()
        remote.call(SHOP, "old_map")
        local player = game.players[1]
        if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
        player.set_controller{type = defines.controllers.god}
        C.prints, C.new, C.charted, C.begun = {}, {}, 0, game.tick
        return 300
      end,
      function()
        local gone = (game.tick - C.begun - 300) * 0.3 -- tiles, as fast as a car
        local x, y = math.min(gone, 420), 0
        local round = math.max(0, gone - 420) -- and then in a square round the start
        local leg = {{0, 1, 420}, {-1, 0, 840}, {0, -1, 840}, {1, 0, 840}, {0, 1, 420}}
        for _, way in ipairs(leg) do
          local part = math.min(round, way[3])
          x, y, round = x + way[1] * part, y + way[2] * part, round - part
        end
        game.players[1].teleport({x, y}, game.surfaces.nauvis)
        if game.tick % 30 == 0 then find_new() elseif game.tick % 30 == 15 then look_at_new() end
        return 1, gone < 420 + 3360
      end,
      function()
        local surface = game.surfaces.nauvis
        look_at_new()
        local changed = 0
        for _, was in pairs(C.prints) do
          local is = print_of(surface, was.x, was.y)
          if is ~= was.is then changed = changed + 1 say("chunk", was.x, was.y, "was", was.is, "is", is) end
        end
        expect(changed == 0, "land that was seen stays as it was", changed, "of", C.charted)
        for _, shop in pairs(state().placed) do
          local plan = remote.call(SHOP, "plan", shop.at)
          say(plan.name, shop.x, shop.y, "tiles from the start", math.floor(far(shop)))
          expect(far(shop) > 280 and parts_there(surface, plan, shop.x, shop.y, "neutral") == 0, plan.name, "stands whole")
        end
        say("seen", C.charted, "chunks, places", #state().placed)
        expect(#state().placed >= 1, "a ruin found its place on the way", #state().placed)
        return 1
      end,
    },

    -- Somebody's map gets to a city while it is built, which takes three seconds. With their map a chunk away it builds faster,
    -- and when their map reaches it, it stands a moment later.
    ["workshop-seen-while-built"] =
    {
      function()
        remote.call(SHOP, "allow", false)
        C.plan = remote.call(SHOP, "plan", 7)
        C.begin = function(name, right) -- and has somebody's map show the chunk there, so many to the right of the first one of the place
          C.s = lab_surface(name)
          C.s.request_to_generate_chunks({0, 0}, 6)
          C.s.force_generate_chunk_requests()
          remote.call(SHOP, "place", C.s.index, 7, 0, 0, true)
          local area = area_of(C.plan, 0, 0)
          C.chunk, C.asked = {math.floor(area[1][1] / 32) + right, 0}, game.tick
          game.forces.player.chart(C.s, {{C.chunk[1] * 32 + 16, 16}, {C.chunk[1] * 32 + 16, 16}})
        end
        C.begin("seen-beside", -1)
        return 1
      end,
      function()
        if not game.forces.player.is_chunk_charted(C.s, C.chunk) then return 1, game.tick < C.asked + 600 end
        return 30
      end,
      function()
        expect(not state().building, "with their map beside it, it is done within half a second")
        expect(parts_there(C.s, C.plan, 0, 0, "neutral") == 0, "every part stands")
        C.begin("seen-on-it", 1)
        return 1
      end,
      function()
        if not game.forces.player.is_chunk_charted(C.s, C.chunk) then return 1, game.tick < C.asked + 600 end
        return 12
      end,
      function()
        expect(not state().building, "with their map on it, it stands a moment later")
        expect(parts_there(C.s, C.plan, 0, 0, "neutral") == 0, "every part stands")
        return 1
      end,
    },

    -- A script makes the map smaller during a game: the search doesn't wait for land past the new edge, which never comes.
    ["workshop-smaller-map"] =
    {
      function()
        local surface = game.surfaces.nauvis
        remote.call(SHOP, "old_map")
        surface.request_to_generate_chunks({600, 0}, 5)
        surface.force_generate_chunk_requests()
        local settings = surface.map_gen_settings
        settings.height = 320
        surface.map_gen_settings = settings
        C.asked = game.tick
        expect(#state().tries > 0, "there is land to try", #state().tries)
        return 1
      end,
      function() return 30, #state().tries > 0 and game.tick < C.asked + 6000 end,
      function()
        expect(#state().tries == 0, "the search comes to an end", #state().tries, "left after", game.tick - C.asked)
        return 1
      end,
    },

    -- With the setting off from the start there is never one, nor any land made for them.
    ["workshop-off"] =
    {
      function()
        remote.call(SHOP, "allow", false)
        return 3000
      end,
      function()
        local surface = game.surfaces.nauvis
        surface.request_to_generate_chunks({600, 0}, 5)
        surface.force_generate_chunk_requests()
        return 1000
      end,
      function()
        local surface, ours = game.surfaces.nauvis, 0
        expect(#state().placed == 0 and not state().building and #state().tries == 0, "none stands", #state().placed, #state().tries)
        for _, entity in pairs(surface.find_entities()) do if entity.name:find("^solarpunk") and not entity.name:find("spring") then ours = ours + 1 say(entity.name) end end
        expect(ours == 0, "nothing of ours lies about", ours)
        remote.call(SHOP, "allow", true) -- and turned on later, on the land explored from then on
        surface.request_to_generate_chunks({-800, 0}, 6)
        surface.force_generate_chunk_requests()
        -- a lake or a wood there would rule out every chunk of it, and the place would go to land made elsewhere later
        local tiles = {}
        for x = -992, -577 do
          for y = -192, 223 do tiles[#tiles + 1] = {name = "grass-1", position = {x, y}} end
        end
        surface.set_tiles(tiles)
        for _, tree in pairs(surface.find_entities_filtered{area = {{-992, -192}, {-576, 224}}, type = "tree"}) do tree.destroy() end
        for _, enemy in pairs(surface.find_entities_filtered{position = {-800, 0}, radius = 350, force = "enemy"}) do enemy.destroy() end
        C.asked = game.tick
        return 60
      end,
      function() return 30, #state().placed < 1 and game.tick < C.asked + 6000 end,
      function()
        local shop = state().placed[1]
        expect(shop and shop.x < -500, "one stands on land explored after it was turned on", shop and shop.x, shop and shop.y)
        return 1
      end,
    },

    ["abandoned-workshops"] =
    {
      function()
        remote.call(SHOP, "allow", false) -- or this run's own Nauvis would soon have one too
        C.s, C.plan = lab_surface("workshop"), remote.call(SHOP, "plan", 1)
        C.before = #state().asleep
        remote.call(SHOP, "place", C.s.index, 1, 0, 0)
        expect(parts_there(C.s, C.plan, 0, 0, "neutral") == 0, "every part stands")
        expect(#state().asleep == C.before + 1, "is asleep")
        expect(C.s.count_tiles_filtered{name = "solarpunk-overgrown-concrete"} > 100, "has its floor")
        return 1500
      end,
      function()
        expect(ore_on(C.s, 0.5, 0.5, "iron-ore") == 4 and ore_on(C.s, 0.5, 0.5, "copper-ore") == 4, "both ores wait at the gap")
        expect(C.s.find_entity("accumulator", {-9, 3}).energy > 1e6, "the sun fills the accumulator")
        expect(#state().asleep == C.before + 1, "still asleep")
        C.s.daytime = 0.5 -- and the night comes, with a belt put in the wrong way
        C.belt = C.s.create_entity{name = "transport-belt", position = {1.5, 0.5}, direction = WEST, force = "player", raise_built = true}
        return 600
      end,
      function()
        expect(#state().asleep == C.before + 1, "a belt the wrong way mends nothing")
        expect(ore_on(C.s, 2.5, 1, "iron-ore") + ore_on(C.s, 2.5, 1, "copper-ore") == 0, "nothing past the gap")
        C.belt.direction = EAST
        return 800 -- as long as the ore takes to come round, and a moment
      end,
      function()
        local iron_up, iron_low = home("iron-ore")
        local copper_up, copper_low = home("copper-ore")
        say("on the way home: iron", iron_up, iron_low, "copper", copper_up, copper_low)
        expect(iron_up > 0 and iron_low == 0, "iron takes the upper way only", iron_up, iron_low)
        expect(copper_low > 0 and copper_up == 0, "copper takes the lower way only", copper_up, copper_low)
        expect(#state().asleep == C.before, "is awake")
        expect(parts_there(C.s, C.plan, 0, 0, "player") == 0, "every part is the player's")
        local area = area_of(C.plan, 0, 0)
        for _, entity in pairs(C.s.find_entities_filtered{area = area, force = "neutral"}) do
          expect(entity.type == "tree" or entity.type == "corpse", "nothing is left neutral but trees:", entity.name)
        end
        local iron, copper, wrong = chests()
        C.iron, C.copper = iron, copper
        expect(wrong == 0, "no ore in the wrong chest")
        C.s.freeze_daytime, C.s.daytime = false, 0
        C.till, C.lowest = game.tick + 2 * C.s.ticks_per_day, math.huge
        return 1
      end,
      function() -- two days and nights
        C.lowest = math.min(C.lowest, C.s.find_entity("accumulator", {-9, 3}).energy)
        return 200, game.tick < C.till
      end,
      function() -- it goes on for good, as the ore comes back
        local iron, copper, wrong = chests()
        say("chests", C.iron, C.copper, "then", iron, copper, "least power in a night", C.lowest)
        expect(C.lowest > 1e5, "it has power all night", C.lowest)
        expect(wrong == 0, "still no ore in the wrong chest", wrong)
        no_achievement(C.s, "once it runs")
        expect(iron > 30 and copper > 30, "the ore comes back", iron, copper)
        local moving = 0
        for _, inserter in pairs(C.s.find_entities_filtered{type = "inserter", force = "player"}) do
          if inserter.status == defines.entity_status.working then moving = moving + 1 end
        end
        expect(moving >= 3, "the inserters still work", moving)
        -- the player's own, so planners take hold of it
        local area = area_of(C.plan, 0, 0)
        local stock = game.create_inventory(1)
        stock.insert("blueprint")
        stock[1].create_blueprint{surface = C.s, force = "player", area = area}
        local names = {}
        for _, entity in pairs(stock[1].get_blueprint_entities() or {}) do names[entity.name] = (names[entity.name] or 0) + 1 end
        expect(names["splitter"] == 1 and names["underground-belt"] == 4 and names["inserter"] == 4, "a blueprint copies it")
        local panels = 0
        for _, need in pairs(stock[1].cost_to_build) do if need.name == "solar-panel" then panels = need.count end end
        expect(names["solarpunk-old-solar-panel"] == 1 and panels == 1, "and asks for a solar panel", panels)
        local old = C.s.find_entities_filtered{name = "solarpunk-old-solar-panel"}[1]
        expect(old.prototype.mineable_properties.products[1].name == "solar-panel", "mined, it is a solar panel")
        C.s.deconstruct_area{area = area, force = "player"}
        local left = 0
        for _, entity in pairs(C.s.find_entities_filtered{area = area, force = "player"}) do
          if not entity.to_be_deconstructed() and entity.prototype.has_flag("player-creation") then left = left + 1 say("not marked", entity.name) end
        end
        expect(left == 0, "a planner clears it", left)
        stock.destroy()
        return 1
      end,
      function() -- another one, that somebody takes apart
        C.s2 = lab_surface("workshop-2")
        remote.call(SHOP, "place", C.s2.index, 1, 0, 0)
        for _, belt in pairs(C.s2.find_entities_filtered{type = "transport-belt"}) do belt.destroy() end
        C.s2.create_entity{name = "wooden-chest", position = {0.5, 9.5}, force = "player"} -- it only looks where somebody is or was
        return 400
      end,
      function()
        expect(#state().asleep == C.before, "one taken apart is forgotten", #state().asleep)
        -- and one mended by a player's own hands
        local player = game.players[1]
        if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
        C.s3 = lab_surface("workshop-3")
        player.teleport({1.5, -4.8}, C.s3)
        if not player.character then player.create_character() end
        remote.call(SHOP, "place", C.s3.index, 1, 0, 0)
        return 1500
      end,
      function()
        local player = game.players[1]
        expect(#state().asleep == C.before + 1, "a player who only stands there mends nothing")
        local chest = C.s3.find_entity("wooden-chest", {-6.5, -1.5})
        player.teleport({-4.5, 1.5}, C.s3)
        player.opened = chest
        expect(player.opened == chest, "a player can look into its chests")
        player.opened = nil
        player.teleport({1.5, -0.8}, C.s3)
        player.cursor_stack.set_stack{name = "transport-belt", count = 2}
        player.build_from_cursor{position = {1.5, 0.5}, direction = EAST}
        expect(player.cursor_stack.count == 1, "the belt goes in by hand")
        player.clear_cursor()
        return 800
      end,
      function()
        expect(#state().asleep == C.before, "it runs")
        expect(parts_there(C.s3, C.plan, 0, 0, "player") == 0, "and is the player's")
        return 1
      end,
    },

    ["workshop-braid"] =
    {
      function()
        remote.call(SHOP, "allow", false)
        C.s, C.plan = lab_surface("braid"), remote.call(SHOP, "plan", 2)
        C.before = #state().asleep
        remote.call(SHOP, "place", C.s.index, 2, 0, 0)
        expect(parts_there(C.s, C.plan, 0, 0, "neutral") == 0, "every part stands")
        expect(#state().asleep == C.before + 1, "is asleep")
        unmixed(C.s, "at first")
        expect(C.all_iron > 70 and C.all_copper > 65, "its goods lie on the belts", C.all_iron, C.all_copper)
        C.seen, C.till = 0, game.tick + 1500
        return 1
      end,
      function()
        if on_belts(C.s, MIDDLE, "copper-plate") > 0 then C.seen = C.seen + 1 end
        return 25, game.tick < C.till
      end,
      function()
        expect(C.seen > 10 and C.seen < 55, "the red ring goes round by itself", C.seen)
        expect(on_belts(C.s, {{0, 1}, {1, 2}}, "iron-plate") > 0, "iron waits at the gap")
        expect(on_belts(C.s, HOME, "iron-plate") == 0, "none gets past it")
        unmixed(C.s, "with the gap")
        local player = game.players[1]
        if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
        player.teleport({2.5, 2.5}, C.s)
        if not player.character then player.create_character() end
        C.try = 0
        return 1
      end,
      function() -- what doesn't mend it: a plain belt, a red piece, and the right one the wrong way round
        if C.wrong then
          expect(#state().asleep == C.before + 1 and on_belts(C.s, HOME, "iron-plate") == 0, "a wrong part mends nothing", C.try, C.wrong.name)
          expect(on_belts(C.s, LEFT, "copper-plate") + on_belts(C.s, RIGHT, "iron-plate") == 0, "and mixes nothing", C.try)
          C.wrong.destroy()
        end
        C.try = C.try + 1
        local part = ({{name = "transport-belt", direction = SOUTH}, {name = "fast-underground-belt", direction = SOUTH, type = "input"},
                       {name = "underground-belt", direction = NORTH, type = "input"}, {name = "underground-belt", direction = SOUTH, type = "output"}})[C.try]
        if not part then return 1 end
        C.wrong = C.s.create_entity{name = part.name, position = {0.5, 2.5}, direction = part.direction, type = part.type, force = "player", raise_built = true}
        return 300, true
      end,
      function() -- some iron went away with those; the right one goes in by hand
        C.iron = on_belts(C.s, LEFT, "iron-plate") + on_belts(C.s, WEAVE, "iron-plate")
        local player = game.players[1]
        player.cursor_stack.set_stack{name = "underground-belt", count = 2}
        player.build_from_cursor{position = {0.5, 2.5}, direction = SOUTH}
        expect(player.cursor_stack.valid_for_read and player.cursor_stack.count == 1, "the part goes in by hand")
        player.clear_cursor()
        return 140
      end,
      function()
        expect(#state().asleep == C.before, "is awake at once")
        expect(parts_there(C.s, C.plan, 0, 0, "player") == 0, "every part is the player's")
        for _, entity in pairs(C.s.find_entities_filtered{area = area_of(C.plan, 0, 0), force = "neutral"}) do
          expect(entity.type == "tree" or entity.type == "corpse", "nothing is left neutral but trees:", entity.name)
        end
        C.home, C.seen, C.till = 0, 0, game.tick + 7200
        return 1
      end,
      function()
        if on_belts(C.s, HOME, "iron-plate") > 0 then C.home = C.home + 1 end
        if on_belts(C.s, MIDDLE, "copper-plate") > 0 then C.seen = C.seen + 1 end
        return 25, game.tick < C.till
      end,
      function()
        say("in two minutes: iron on its way home", C.home, "copper in the middle", C.seen, "of 288 looks, iron", C.iron)
        expect(C.home > 150, "the iron goes round", C.home)
        expect(C.seen > 60, "the copper still does", C.seen)
        expect(on_belts(C.s, LEFT, "copper-plate") == 0 and on_belts(C.s, RIGHT, "iron-plate") == 0, "the two never mix")
        local iron = on_belts(C.s, LEFT, "iron-plate") + on_belts(C.s, WEAVE, "iron-plate")
        local copper = on_belts(C.s, RIGHT, "copper-plate") + on_belts(C.s, WEAVE, "copper-plate")
        expect(iron == C.iron and copper == C.all_copper, "nothing is lost", iron, copper)
        local area = area_of(C.plan, 0, 0)
        local stock = game.create_inventory(1)
        stock.insert("blueprint")
        stock[1].create_blueprint{surface = C.s, force = "player", area = area}
        local names = {}
        for _, entity in pairs(stock[1].get_blueprint_entities() or {}) do names[entity.name] = (names[entity.name] or 0) + 1 end
        expect(names["underground-belt"] == 4 and names["fast-underground-belt"] == 6, "a blueprint copies it", serpent.line(names))
        stock.destroy()
        C.s.deconstruct_area{area = area, force = "player"}
        local left = 0
        for _, entity in pairs(C.s.find_entities_filtered{area = area, force = "player"}) do
          if not entity.to_be_deconstructed() and entity.type ~= "character" and entity.prototype.has_flag("player-creation") then left = left + 1 say("not marked", entity.name) end
        end
        expect(left == 0, "a planner clears it", left)
        C.s2 = lab_surface("braid-2")
        remote.call(SHOP, "place", C.s2.index, 2, 0, 0)
        for _, belt in pairs(C.s2.find_entities_filtered{type = "transport-belt"}) do belt.destroy() end
        C.s2.create_entity{name = "wooden-chest", position = {0.5, 9.5}, force = "player"} -- it only looks where somebody is or was
        return 400
      end,
      function()
        expect(#state().asleep == C.before, "one taken apart is forgotten", #state().asleep)
        return 1
      end,
    },

    -- The board at the first one: blank until that runs and the second has its place, then it points there.
    ["workshop-signpost"] =
    {
      function()
        remote.call(SHOP, "allow", false)
        C.plan, C.posts = remote.call(SHOP, "plan", 1), {}
        local cases = -- where the second stands, seen from the first, and the direction of the board
        {
          {"up right", 300, -280, 1, 410}, {"right", 400, 50, 2, 400}, {"down right", 300, 340, 3, 450},
          {"down left", -260, 300, 5, 400}, {"left", -300, -60, 6, 310}, {"up left", -300, -250, 7, 390},
          {"own", 400, 0, nil}, {"taken", 400, 0, nil}, {"alone"},
        }
        for i, case in pairs(cases) do
          local surface = lab_surface("signpost-" .. i)
          remote.call(SHOP, "place", surface.index, 1, 0, 0)
          local shop = {name = case[1], surface = surface, x = 0, y = 0, aim = case[4], tiles = case[5]}
          C.posts[i] = shop
          if case[2] and i ~= 2 then -- the second case gets its second workshop only after the first one runs
            surface.request_to_generate_chunks({case[2], case[3]}, 1)
            surface.force_generate_chunk_requests()
            remote.call(SHOP, "place", surface.index, 2, case[2], case[3])
          end
        end
        return 1000
      end,
      function()
        for _, shop in pairs(C.posts) do
          local board = boards(shop.surface, shop)[1]
          expect(board and board.name:sub(-2) == "-s" and not board.display_panel_icon and board.display_panel_text == "", shop.name, "blank while the workshop is broken", board and board.name)
          if shop.name == "own" then board.force = "player" board.display_panel_text = "mine" end
          if shop.name == "taken" then board.destroy() end
          shop.surface.create_entity{name = "transport-belt", position = {1.5, 0.5}, direction = EAST, force = "player", raise_built = true}
        end
        return 1000
      end,
      function()
        local shop = C.posts[2]
        expect(boards(shop.surface, shop)[1].name:sub(-2) == "-s", "blank while there is nothing to point to")
        expect(boards(shop.surface, shop)[1].force.name == "player", "but the player's")
        shop.surface.request_to_generate_chunks({400, 50}, 1)
        shop.surface.force_generate_chunk_requests()
        remote.call(SHOP, "place", shop.surface.index, 2, 400, 50)
        return 140
      end,
      function()
        for _, shop in pairs(C.posts) do
          local found = boards(shop.surface, shop)
          local board = found[1]
          if shop.aim then
            local icon = board and board.display_panel_icon
            expect(#found == 1 and board.name:sub(-2) == "-" .. shop.aim, shop.name, "points to it", board and board.name)
            expect(icon and icon.name == "underground-belt", shop.name, "shows what to bring", serpent.line(icon))
            expect(board and board.display_panel_text:find("^%[virtual%-signal=[%a-]+%-arrow%] " .. shop.tiles .. "$"), shop.name, "tells how far", board and board.display_panel_text)
            expect(board and board.force.name == "player", shop.name, "is the player's")
            local drawn = 0
            for _, object in pairs(rendering.get_all_objects("solarpunk")) do
              if object.target.entity == board then drawn = drawn + 1 end
            end
            expect(drawn == 1, shop.name, "has the dark patch behind its picture", drawn)
          elseif shop.name == "own" then
            expect(#found == 1 and board.name:sub(-2) == "-s" and board.display_panel_text == "mine", "one that somebody wrote on stays as it is")
          elseif shop.name == "taken" then
            expect(#found == 0, "one that is gone stays away")
          else
            expect(#found == 1 and board.name:sub(-2) == "-s", "one with nowhere to point stays blank")
          end
        end
        C.names = {}
        for _, shop in pairs(C.posts) do C.names[#C.names + 1] = boards(shop.surface, shop)[1] and boards(shop.surface, shop)[1].name end
        boards(C.posts[1].surface, C.posts[1])[1].display_panel_text = "changed"
        return 300
      end,
      function()
        local names = {}
        for _, shop in pairs(C.posts) do names[#names + 1] = boards(shop.surface, shop)[1] and boards(shop.surface, shop)[1].name end
        expect(serpent.line(names) == serpent.line(C.names), "none turns again")
        expect(boards(C.posts[1].surface, C.posts[1])[1].display_panel_text == "changed", "a player's change stays")
        return 1
      end,
    },

    ["workshop-place"] =
    {
      function() -- the map of this run itself, by the game's own events
        C.plan, C.plan2 = remote.call(SHOP, "plan", 1), remote.call(SHOP, "plan", 2)
        return 60, #state().placed < 2 and game.tick < 5900
      end,
      function()
        local found, surface, force = state().asleep, game.surfaces.nauvis, game.forces.player
        expect(state().next == 3 and #found == 2 and #state().tries == 0, "the first two stand on a new map", state().next, #found, #state().tries)
        if found[2] then
          say("the second at", found[2].x, found[2].y, "tiles from the start:", far(found[2]))
          expect(farther_out(found[1], found[2]), "the second stands farther out")
          expect(beside(found[1], found[2]) <= 64, "where a signpost can show it", beside(found[1], found[2]))
          expect(#boards(surface, found[1]) == 1 and boards(surface, found[1])[1].name:sub(-2) == "-s", "the board points nowhere yet")
          expect(not force.is_chunk_charted(surface, {math.floor(found[2].x / 32), math.floor(found[2].y / 32)}), "and nobody sees that one yet")
          expect(parts_there(surface, C.plan2, found[2].x, found[2].y, "neutral") == 0, "every part of it stands")
        end
        local shop = found[1]
        if shop then
          say("stands at", shop.x, shop.y, "after", game.tick, "ticks, tiles from the start:", math.sqrt(shop.x ^ 2 + shop.y ^ 2))
          expect(shop.surface == surface.index and past_shown(shop) >= 1 and past_shown(shop) <= 2, "just past the map shown at the start", past_shown(shop))
          expect(force.is_chunk_charted(surface, {6, 0}) and force.is_chunk_charted(surface, {-7, 0}), "that map goes as far as thought")
          expect(not force.is_chunk_charted(surface, {math.floor(shop.x / 32), math.floor(shop.y / 32)}), "nobody sees it yet")
          expect(parts_there(surface, C.plan, shop.x, shop.y, "neutral") == 0, "every part stands")
        end
        surface.request_to_generate_chunks({900, 0}, 6)
        surface.force_generate_chunk_requests()
        C.found, C.next, C.begun = {}, 3, game.tick
        return 200
      end,
      function() -- each later one only gets its place when players have found the one two before it
        local surface = game.surfaces.nauvis
        if not C.asked then
          expect(state().next == C.next and #state().tries == 0, "waits for players", C.next, state().next, #state().tries)
          local before = state().placed[C.next - 2]
          game.forces.player.chart(surface, {{before.x - 40, before.y - 40}, {before.x + 40, before.y + 40}})
          C.asked = game.tick
        end
        if #state().placed < C.next and (state().drawing or state().building) and game.tick < C.asked + 5000 then return 30, true end
        local plan, shop = remote.call(SHOP, "plan", C.next), state().placed[C.next]
        expect(shop, "the next one stands", C.next, "tries left", #state().tries, "drawing", state().drawing, "after", game.tick - C.asked)
        if not shop then return 1 end
        local chunks = 0
        for _ in surface.get_chunks() do chunks = chunks + 1 end
        say(plan.name, "at", shop.x, shop.y, "tiles from the start", math.floor(far(shop)), "after", game.tick - C.asked, "ticks, chunks of the map", chunks)
        expect(parts_there(surface, plan, shop.x, shop.y, "neutral") == 0, plan.name, "stands whole")
        expect(surface.count_entities_filtered{position = {shop.x, shop.y}, radius = 60, force = "enemy"} == 0, plan.name, "no nest near")
        local last = state().placed[C.next - 1]
        expect(not remote.call(SHOP, "plan", C.next - 1).signpost or beside(last, shop) <= 64, plan.name, "where a signpost can show it", beside(last, shop))
        C.next, C.asked = C.next + 1, nil
        return 140, remote.call(SHOP, "plan", C.next) ~= nil
      end,
      function()
        local count = #state().placed
        expect(count == 7 and #state().asleep == 7 and not state().drawing, "each stands once", count, #state().asleep)
        no_achievement(game.surfaces.nauvis, "on a new map")
        remote.call(SHOP, "allow", false)
        remote.call(SHOP, "old_map")
        game.surfaces.nauvis.request_to_generate_chunks({-900, 0}, 6)
        game.surfaces.nauvis.force_generate_chunk_requests()
        return 140
      end,
      function()
        expect(#state().asleep == 0, "none while the setting is off", #state().asleep)
        expect(not state().building, "nor is one being built")
        remote.call(SHOP, "allow", true)
        nauvis("other", 5) -- not on any other surface
        game.surfaces.nauvis.request_to_generate_chunks({0, 900}, 6)
        game.surfaces.nauvis.force_generate_chunk_requests()
        C.tries, C.asked = #state().tries, game.tick
        return 1
      end,
      function() return 30, (#state().tries > 0 or state().building) and game.tick < C.asked + 6000 end,
      function()
        say("on an old map: chunks to try", C.tries, "found one:", #state().asleep, "after", game.tick - C.asked, "ticks")
        return 1
      end,
      function()
        local shop = state().asleep[1]
        expect(shop and shop.at == 1 and shop.surface == game.surfaces.nauvis.index and shop.x ^ 2 + shop.y ^ 2 > 300 ^ 2, "on an old map, on the land just explored", #state().asleep, shop and shop.x, shop and shop.y)
        game.delete_surface("other")
        -- the same seed twice
        local one, two = found_on(nauvis("same-1", 4711)), found_on(nauvis("same-2", 4711))
        expect(one and two and one.x == two.x and one.y == two.y, "the same seed gives the same place", one and one.x, one and one.y, two and two.x, two and two.y)
        return 1
      end,
    },

    ["workshop-rings-1"] = rings(1), ["workshop-rings-2"] = rings(2), ["workshop-rings-3"] = rings(3),
    ["workshop-dry-1"] = DRY and dry(4) or nil, ["workshop-dry-2"] = DRY and dry(5) or nil, ["workshop-dry-3"] = DRY and dry(6) or nil,

    ["workshop-seeds"] =
    {
      function()
        remote.call(SHOP, "old_map")
        C.plan, C.plan2 = remote.call(SHOP, "plan", 1), remote.call(SHOP, "plan", 2)
        C.places, C.seconds = {}, {}
        C.seed = 0
        return 1
      end,
      function() -- many seeds, on usual maps and on two hard ones
        C.seed = C.seed + 1
        local kinds = {{"usual"}, {"wet", function(s) s.autoplace_controls["water"] = {frequency = 1, size = 3} end},
                       {"wooded", function(s) s.autoplace_controls["trees"] = {frequency = 2, size = 3} end},
                       {"narrow", function(s) s.height = 200 end}}
        for _, kind in pairs(kinds) do
          local surface = nauvis(kind[1] .. C.seed, spread(C.seed + 100), kind[2])
          local shop = found_on(surface)
          C.places[kind[1]] = (C.places[kind[1]] or 0) + (shop and 1 or 0)
          if shop then
            local missing = parts_there(surface, C.plan, shop.x, shop.y, "neutral")
            expect(missing == 0, kind[1], C.seed, "stands whole", missing)
            local area = area_of(C.plan, shop.x, shop.y)
            expect(surface.count_entities_filtered{area = area, type = {"resource", "cliff"}} == 0, kind[1], C.seed, "not on ore or a cliff")
            expect(surface.count_tiles_filtered{area = area, collision_mask = "water_tile"} == 0, kind[1], C.seed, "not in water")
            expect(past_shown(shop) >= 1 and past_shown(shop) <= 2, kind[1], C.seed, "just past the map shown at the start", shop.x, shop.y)
            expect(surface.count_entities_filtered{position = {shop.x, shop.y}, radius = 50, force = "enemy"} == 0, kind[1], C.seed, "no nest near")
            local second = found_on(surface, 2)
            C.seconds[kind[1]] = (C.seconds[kind[1]] or 0) + (second and 1 or 0)
            if second then
              expect(farther_out(shop, second), kind[1], C.seed, "the second stands farther out", second.x, second.y)
              expect(beside(shop, second) <= 64, kind[1], C.seed, "where a signpost can show it", beside(shop, second))
              expect(parts_there(surface, C.plan2, second.x, second.y, "neutral") == 0, kind[1], C.seed, "and stands whole")
              expect(surface.count_entities_filtered{position = {second.x, second.y}, radius = 50, force = "enemy"} == 0, kind[1], C.seed, "no nest near it either")
            end
          end
          game.delete_surface(surface)
        end
        return 1, C.seed < 5
      end,
      function()
        say("found a place: usual", C.places.usual, "wet", C.places.wet, "wooded", C.places.wooded, "narrow", C.places.narrow, "of 5")
        say("and for the second: usual", C.seconds.usual, "wet", C.seconds.wet, "wooded", C.seconds.wooded, "narrow", C.seconds.narrow, "of 5")
        expect(C.places.usual == 5 and C.seconds.usual == 5, "every usual map has a place for both", C.places.usual, C.seconds.usual)
        return 1
      end,
    },
  }
end
