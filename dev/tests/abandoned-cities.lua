-- The larger abandoned places, from the town to the city. Each stands whole with nothing on top of anything else, waits at its
-- gap for good, does nothing for anybody, and does its one thing once the gap is closed, as its plan (scripts/workshop-*.lua)
-- tells it. And its dead stay, and give what they have to whoever finds them.

return function(say, expect, lab_surface)
  local SHOP = "solarpunk-workshops"
  local CENTRE = 0.5
  local NOBODYS = {["corpse"] = true, ["rail-remnants"] = true, ["character-corpse"] = true}
  local C = {}

  local function state() return remote.call(SHOP, "state") end
  local function area_of(plan) return {{plan.left, plan.top}, {plan.left + plan.width, plan.top + plan.height}} end
  local function plan_of(name)
    for at = 1, 20 do
      local plan = remote.call(SHOP, "plan", at)
      if not plan then return end
      if plan.name == name then plan.at = at return plan end
    end
  end

  local function missing_parts(surface, plan, force)
    local missing = 0
    for _, part in pairs(plan.parts) do
      local prototype = prototypes.entity[part.name]
      if prototype then
        local ok = false
        for _, entity in pairs(surface.find_entities_filtered{name = part.name, position = part.position, radius = 0.8}) do
          if NOBODYS[prototype.type] or prototype.type == "tree" or entity.force.name == force then ok = true end
        end
        local gone = force == "player" and (prototype.type == "character-corpse" or part.name == "transport-belt-remnants" or part.name == "big-electric-pole-remnants")
        if not ok and not gone then missing = missing + 1 say("missing", part.name, part.position[1], part.position[2]) end
      elseif not part.name:find("retired") then missing = missing + 1 say("no such thing", part.name) end
    end
    return missing
  end

  local function count_on(surface, area, name)
    local count = 0
    for _, belt in pairs(surface.find_entities_filtered{area = area, type = {"transport-belt", "underground-belt", "splitter"}}) do
      for line = 1, belt.get_max_transport_line_index() do
        count = count + (name and belt.get_transport_line(line).get_item_count(name) or not name and belt.get_transport_line(line).get_item_count() or 0)
      end
    end
    return count
  end

  -- Rails, and the wrecks of what ran on them.
  local function on_rails(entity) return entity.name:find("rail") or entity.name:find("wagon") or entity.name:find("locomotive") end

  -- Has a place built on a surface of its own, bit by bit as in a game: its belts already run while the rest still comes.
  local function build(name)
    return function()
      remote.call(SHOP, "allow", false)
      C.s, C.plan, C.before = lab_surface(name), plan_of(name), #state().asleep
      remote.call(SHOP, "place", C.s.index, C.plan.at, 0, 0, true)
      return 300
    end
  end
  local function stand()
    expect(missing_parts(C.s, C.plan, "neutral") == 0, "every part stands")
    expect(#state().asleep == C.before + 1, "is asleep")
    local counted = C.s.find_entities_filtered{name = {"solar-panel", "steam-engine", "steam-turbine", "laser-turret", "nuclear-reactor", "rocket-silo", "roboport"}}
    expect(#counted == 0, "nothing an achievement counts", counted[1] and counted[1].name)
  end
  -- What must be so before the gap is closed: it sleeps on and everything is still neutral.
  local function waits()
    expect(#state().asleep == C.before + 1, "still asleep")
    expect(C.s.count_entities_filtered{force = "player"} == 0, "nothing is the player's")
  end
  -- Closes the gap as a player would, by hand, with what the body there holds.
  local function mend()
    local gap, player = C.plan.gap, game.players[1]
    if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
    local name = gap[4] or "transport-belt"
    local x, y = gap[1] + (gap[4] and 0 or CENTRE), gap[2] + (gap[4] and 0 or CENTRE)
    player.teleport({x + 1.5, y + 2.5}, C.s)
    if not player.character then player.create_character() end
    local body
    for _, one in pairs(C.s.find_entities_filtered{type = "character-corpse", position = {x, y}, radius = 9}) do
      if one.get_item_count(name) > 0 then body = one end
    end
    expect(body, "a body near the gap has what is missing")
    if not body then return end
    player.opened = body
    expect(player.opened == body, "a player can open it")
    player.opened = nil
    player.cursor_stack.set_stack{name = name, count = body.remove_item{name = name, count = 1}}
    player.build_from_cursor{position = {x, y}, direction = gap[3]}
    expect(not player.cursor_stack.valid_for_read, "it fits in the gap by hand")
    player.clear_cursor()
    -- The rest of what it had: taken like from any body, it goes then.
    local things = body.get_item_count()
    expect(things > 0, "has something else too")
    local before = 0
    for _, stack in pairs(player.get_main_inventory().get_contents()) do before = before + stack.count end
    player.mine_entity(body, true)
    local after = 0
    for _, stack in pairs(player.get_main_inventory().get_contents()) do after = after + stack.count end
    say(C.plan.name, "body gave", after - before, "of", things, "gone", not body.valid)
    player.teleport({C.plan.left - 6, C.plan.top - 6}, C.s)
  end
  local function wakes()
    expect(#state().asleep == C.before, "is awake")
    expect(missing_parts(C.s, C.plan, "player") == 0, "every part is the player's")
    for _, entity in pairs(C.s.find_entities_filtered{area = area_of(C.plan), force = "neutral"}) do
      expect(entity.type == "tree" or NOBODYS[entity.type], "nothing is left neutral but trees and the dead:", entity.name)
    end
    local growing = 0
    for _, garden in pairs({C.s.count_tiles_filtered{area = area_of(C.plan), name = {"solarpunk-garden-grass", "solarpunk-flower-meadow", "solarpunk-cottage-garden", "solarpunk-flower-garden"}}}) do growing = growing + garden end
    expect(growing > 20, "it has gardens", growing)
  end

  local RINGS = {{{-5, -5}, {6, -4}}, {{-6, -6}, {7, -5}}, {{-6, 6}, {7, 7}}, {{-5, 5}, {6, 6}}}
  local function rings()
    local counts = {}
    for i, area in ipairs(RINGS) do counts[i] = count_on(C.s, area) end
    return counts
  end

  return
  {
    -- Nothing stands on top of anything else, in any of them.
    ["workshop-layouts"] =
    {
      function()
        remote.call(SHOP, "allow", false)
        for at = 1, 20 do
          local plan = remote.call(SHOP, "plan", at)
          if not plan then break end
          local surface = lab_surface("layout-" .. at)
          local parts, begun = #plan.parts, helpers.create_profiler()
          remote.call(SHOP, "place", surface.index, at, 0, 0)
          begun.stop()
          log({"", "time to build ", plan.name, " of ", parts, " parts: ", begun})
          local solid, over = {}, 0
          for _, entity in pairs(surface.find_entities_filtered{area = area_of(plan)}) do
            local box, wreck = entity.bounding_box, entity.type == "corpse"
            if wreck then
              local size, p = entity.prototype.selection_box, entity.position
              box = {left_top = {x = p.x + size.left_top.x, y = p.y + size.left_top.y}, right_bottom = {x = p.x + size.right_bottom.x, y = p.y + size.right_bottom.y}}
              if not entity.name:find("remnants") or entity.name:find("belt") or entity.name:find("wall") or entity.name:find("rail") then box = nil end
            elseif entity.type == "character-corpse" then box = nil end
            if box and box.right_bottom.x > box.left_top.x then solid[#solid + 1] = {entity = entity, box = box, wreck = wreck} end
          end
          for i, one in ipairs(solid) do
            for j = i + 1, #solid do
              local other = solid[j]
              local wide = math.min(one.box.right_bottom.x, other.box.right_bottom.x) - math.max(one.box.left_top.x, other.box.left_top.x)
              local high = math.min(one.box.right_bottom.y, other.box.right_bottom.y) - math.max(one.box.left_top.y, other.box.left_top.y)
              local least = (one.wreck or other.wreck) and 0.35 or 0.02
              if wide > least and high > least and not (on_rails(one.entity) and on_rails(other.entity)) then
                over = over + 1
                say(plan.name, one.entity.name, one.entity.position.x, one.entity.position.y, "lies on", other.entity.name, other.entity.position.x, other.entity.position.y)
              end
            end
          end
          expect(over == 0, plan.name, "nothing stands on top of anything else", over)
          local lost = 0
          for _, part in pairs(plan.parts) do
            local x, y = part.position[1], part.position[2]
            if x < plan.left + 0.5 or y < plan.top + 0.5 or x > plan.left + plan.width - 0.5 or y > plan.top + plan.height - 0.5 then lost = lost + 1 say(plan.name, "outside", part.name, x, y) end
          end
          expect(lost == 0, plan.name, "all of it lies within its ground")
        end
        return 1
      end,
    },

    ["workshop-town"] =
    {
      build("town"),
      function()
        stand()
        C.first = rings()
        say("goods on the rings at first", serpent.line(C.first))
        C.all = count_on(C.s, area_of(C.plan))
        return 3600
      end,
      function()
        waits()
        local now = rings()
        expect(now[1] > 0 and now[2] + now[3] + now[4] == 0, "only one ring has goods, and they wait", serpent.line(now))
        expect(count_on(C.s, {{-5, -3}, {-4, -2}}) >= 4, "they wait right before the gap")
        mend()
        return 3600
      end,
      function()
        wakes()
        C.sums, C.looks, C.till = {0, 0, 0, 0}, 0, game.tick + 1800
        return 1
      end,
      function()
        for i, count in ipairs(rings()) do C.sums[i] = C.sums[i] + count end
        C.looks = C.looks + 1
        return 13, game.tick < C.till
      end,
      function()
        local least, most = math.huge, 0
        for i, sum in ipairs(C.sums) do
          C.sums[i] = sum / C.looks
          least, most = math.min(least, C.sums[i]), math.max(most, C.sums[i])
        end
        say("goods on each ring", serpent.line(C.sums), "in all", C.all, count_on(C.s, area_of(C.plan)))
        expect(least > 0.7 * most, "each ring carries as much as the others", least, most)
        expect(count_on(C.s, area_of(C.plan)) == C.all, "nothing is lost")
        return 1
      end,
    },

    ["workshop-wall"] =
    {
      build("wall"),
      function()
        stand()
        return 5400
      end,
      function()
        waits()
        local fed, empty = 0, 0
        for _, turret in pairs(C.s.find_entities_filtered{name = "gun-turret"}) do
          if turret.get_item_count("firearm-magazine") > 0 then fed = fed + 1 end
          if turret.position.y < 0 and turret.get_item_count("firearm-magazine") == 0 then empty = empty + 1 end
        end
        expect(fed == 3 and empty == 3, "the turrets past the gap have nothing", fed, empty)
        mend()
        return 5400
      end,
      function()
        wakes()
        for _, turret in pairs(C.s.find_entities_filtered{name = "gun-turret"}) do
          expect(turret.get_item_count("firearm-magazine") >= 10, "a turret has magazines", turret.position.y, turret.get_item_count("firearm-magazine"))
        end
        local fuelled = 0
        for _, arm in pairs(C.s.find_entities_filtered{name = "burner-inserter"}) do
          if arm.get_fuel_inventory().get_item_count("coal") > 0 then fuelled = fuelled + 1 end
        end
        expect(fuelled == 8, "every arm took coal for itself", fuelled)
        for _, chest in pairs(C.s.find_entities_filtered{name = "wooden-chest"}) do say("left in a chest", serpent.line(chest.get_inventory(defines.inventory.chest).get_contents())) end
        -- And it does what it was built for.
        C.turret = C.s.find_entity("gun-turret", {5, -16})
        C.biter = C.s.create_entity{name = "small-biter", position = {15, -16}, force = "enemy"}
        return 300
      end,
      function()
        expect(not C.biter.valid, "its turrets shoot again")
        return 1
      end,
    },

    ["workshop-smelter"] =
    {
      build("smelter"),
      function()
        stand()
        return 3600
      end,
      function()
        waits()
        expect(count_on(C.s, {{-14, -1}, {-13, 0}}, "iron-ore") > 0 and count_on(C.s, {{-14, -1}, {-13, 0}}, "coal") > 0, "ore and coal wait before the gap")
        expect(count_on(C.s, {{-12, -8}, {12, 8}}) == 0, "nothing gets past it")
        mend()
        return 10800
      end,
      function()
        wakes()
        local worked = 0
        for _, furnace in pairs(C.s.find_entities_filtered{name = "stone-furnace"}) do
          if furnace.products_finished > 0 then worked = worked + 1 else say("idle furnace", furnace.position.x, furnace.position.y) end
        end
        expect(worked == 12, "every furnace smelted", worked)
        C.chest = C.s.find_entity("wooden-chest", {10.5, -0.5})
        C.plates = C.chest.get_item_count("iron-plate")
        expect(C.plates > 10, "plates come out", C.plates)
        C.s.daytime = 0.5
        return 3600
      end,
      function()
        local plates = C.chest.get_item_count("iron-plate")
        expect(plates > C.plates + 10, "by night too", C.plates, plates)
        local ore, coal = 0, 0
        for _, chest in pairs(C.s.find_entities_filtered{name = "wooden-chest"}) do ore, coal = ore + chest.get_item_count("iron-ore"), coal + chest.get_item_count("coal") end
        say("after three minutes: plates", plates, "ore left", ore, "coal left", coal)
        return 1
      end,
    },

    ["workshop-space-base"] =
    {
      build("space-base"),
      function()
        stand()
        return 3600
      end,
      function()
        waits()
        expect(count_on(C.s, {{6, -6}, {7, 7}}) == 0, "nothing gets past the gap")
        expect(count_on(C.s, {{-6, -6}, {-1, -5}}) > 0, "goods wait before it")
        mend()
        return 3600
      end,
      function()
        wakes()
        C.least, C.most, C.till = math.huge, 0, game.tick + 3600
        return 1
      end,
      function()
        for _, goods in pairs{"low-density-structure", "processing-unit", "rocket-fuel"} do
          local count = count_on(C.s, {{-6, -6}, {7, 7}}, goods)
          C.least, C.most = math.min(C.least, count), math.max(C.most, count)
        end
        return 31, game.tick < C.till
      end,
      function()
        say("of each kind on the loop", C.least, "to", C.most)
        expect(C.least >= 10 and C.most <= 14, "the loop keeps about twelve of each", C.least, C.most)
        -- One takes goods off, and the loop fills up again.
        for _, belt in pairs(C.s.find_entities_filtered{area = {{6, -6}, {7, 7}}, type = "transport-belt"}) do
          for line = 1, 2 do belt.get_transport_line(line).clear() end
        end
        return 1800
      end,
      function()
        for _, goods in pairs{"low-density-structure", "processing-unit", "rocket-fuel"} do
          local count = count_on(C.s, {{-6, -6}, {7, 7}}, goods)
          expect(count >= 11 and count <= 14, "what was taken is made up for", goods, count)
        end
        -- A working silo in the place of the old one is served.
        local old = C.s.find_entities_filtered{name = "solarpunk-retired-rocket-silo"}[1]
        old.destroy()
        C.silo = C.s.create_entity{name = "rocket-silo", position = {0.5, 0.5}, force = "player", raise_built = true}
        C.silo.set_recipe("rocket-part")
        return 1800
      end,
      function()
        local has = C.silo.get_inventory(defines.inventory.crafter_input)
        say("a working silo got", has and serpent.line(has.get_contents()))
        expect(has and has.get_item_count("processing-unit") > 0 and has.get_item_count("rocket-fuel") > 0 and has.get_item_count("low-density-structure") > 0, "a working silo is served")
        return 1
      end,
    },

    ["workshop-city"] =
    {
      build("city"),
      function()
        stand()
        C.lamps = {}
        for _, part in pairs(C.plan.parts) do
          if part.step then C.lamps[#C.lamps + 1] = {entity = C.s.find_entity("small-lamp", part.position), step = part.step, x = part.position[1], y = part.position[2]} end
        end
        return 1200
      end,
      function()
        waits()
        for _, lamp in pairs(C.lamps) do if lamp.entity.energy > 0 then expect(false, "a lamp has power", lamp.x) break end end
        local field, city = C.s.find_entity("big-electric-pole", {-32, 29}), C.s.find_entity("big-electric-pole", {18, 8})
        expect(field.electric_network_id ~= city.electric_network_id, "the field and the city are apart")
        mend()
        return 600
      end,
      function()
        wakes()
        C.s.daytime = 0.5
        C.looks, C.seen, C.wrong, C.moves = 0, {}, 0, 0
        return 300
      end,
      function()
        local lit, dark = {}, 0
        for _, lamp in pairs(C.lamps) do
          if lamp.entity.energy == 0 then dark = dark + 1 end
          if lamp.entity.status == defines.entity_status.working then lit[lamp.step] = (lit[lamp.step] or 0) + 1 end
        end
        if C.looks == 0 then expect(dark == 0, "every lamp has power", dark) end
        local steps = 0
        for step in pairs(lit) do steps, C.now = steps + 1, step end
        if steps > 1 then C.wrong = C.wrong + 1 if C.wrong < 4 then say(serpent.line(lit), defines.entity_status.working, defines.entity_status.disabled_by_control_behavior, C.looks) end end
        if steps == 1 then
          C.seen[C.now] = true
          if C.last and C.now ~= C.last then
            C.moves = C.moves + 1
            if C.now ~= (C.last + 1) % 8 and C.now ~= (C.last + 2) % 8 then C.wrong = C.wrong + 1 say("from", C.last, "to", C.now) end
          end
          C.last = C.now
        end
        C.looks = C.looks + 1
        return 8, C.looks < 60
      end,
      function()
        local seen = 0
        for _ in pairs(C.seen) do seen = seen + 1 end
        say("lamps", #C.lamps, "steps seen", seen, "moves", C.moves, "wrong", C.wrong)
        expect(#C.lamps == 72, "every lamp of the avenue is one of them", #C.lamps)
        expect(seen == 8 and C.moves > 40 and C.wrong == 0, "a light runs along the avenue", seen, C.moves, C.wrong)
        return 1
      end,
    },

    -- What a change of mods, players who take something away, and other mods do to a place that sleeps.
    ["workshop-kept"] =
    {
      build("city"),
      function()
        C.tiles = function()
          local tiles = {}
          for _, tile in pairs{"garden-grass", "flower-meadow", "cottage-garden", "flower-garden", "flower-carpet"} do
            tiles[#tiles + 1] = C.s.count_tiles_filtered{area = area_of(C.plan), name = "solarpunk-" .. tile}
          end
          return serpent.line(tiles)
        end
        C.before, C.asleep = C.tiles(), #state().asleep
        remote.call("solarpunk-gardens", "find_again")
        remote.call("solarpunk-gardens", "set_growth_speed", 100)
        return 3600
      end,
      function()
        expect(C.tiles() == C.before, "its garden sleeps on after a change of mods", C.before, C.tiles())
        local lamps = {}
        for _, part in pairs(C.plan.parts) do if part.step then lamps[#lamps + 1] = part.position end end
        C.last = lamps[#lamps]
        C.s.find_entity("small-lamp", C.last).destroy()
        C.s.create_entity{name = "wooden-chest", position = {C.plan.left + 0.5, C.plan.top + 0.5}, force = "player"}
        return 300
      end,
      function()
        expect(#state().asleep == C.asleep, "waits on when one lamp is gone")
        for _, lamp in pairs(C.s.find_entities_filtered{type = "lamp", area = {{33, -5}, {40, 5}}}) do lamp.destroy() end
        return 300
      end,
      function()
        expect(#state().asleep == C.asleep - 1, "is nobody's no longer once somebody takes it apart")
        local left = 0
        for _, entity in pairs(C.s.find_entities_filtered{area = area_of(C.plan), force = "neutral", type = {"lamp", "electric-pole", "solar-panel"}}) do left = left + 1 end
        expect(left == 0, "the rest of it is theirs, for their robots too", left)
        remote.call("solarpunk-gardens", "set_growth_speed", 1)
        return 1
      end,
    },
  }
end
