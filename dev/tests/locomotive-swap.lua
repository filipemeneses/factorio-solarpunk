-- A solar locomotive placed over a locomotive takes its place: by a player's hand, by robots with an upgrade planner, and back
-- again by undo. The train must not notice.
local SOLAR, COAL, STRANGER = "solarpunk-solar-locomotive", "locomotive", "solarpunk-tests-locomotive"
local CHARGE = SOLAR .. "-charge"
local NORTH, SOUTH = defines.direction.north, defines.direction.south
local state = defines.train_state
local on_pre_build = require("__solarpunk__/scripts/locomotive-swap").events[defines.events.on_pre_build]

return function(say, expect, lab_surface)
  local s, player, D = nil, nil, {}
  local quality = script.active_mods["quality"]

  local function start(name)
    s = lab_surface(name)
    s.request_to_generate_chunks({0, 0}, 8)
    s.force_generate_chunk_requests()
    player = game.players[1]
    if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
    player.teleport({-10, 0}, s)
    if not player.character then player.create_character() end
    player.get_main_inventory().clear()
  end

  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for key, value in pairs(more or {}) do spec[key] = value end
    return assert(s.create_entity(spec), name)
  end
  local function rails(x, from, to) for y = from, to, 2 do put("straight-rail", x, y) end end
  local function stop(x, y, name) put("train-stop", x + 2, y).backer_name = name end

  local WAIT = {{type = "time", compare_type = "and", ticks = 600}}
  local MARK = "[item=solarpunk-charging-post] low battery" -- what the interrupt of scripts/solar-recharge.lua is known by
  -- A train on a track that runs north: carriages from the north end, C coal, c the same facing south, S solar, w a wagon.
  local function train(x, y, layout, group)
    local all = {}
    for kind in layout:gmatch(".") do
      local name = kind == "S" and SOLAR or kind == "w" and "cargo-wagon" or COAL
      local entity = put(name, x, y + 7 * #all, {direction = kind == "c" and SOUTH or NORTH})
      all[#all + 1] = entity
      if kind == "w" then
        entity.insert{name = "iron-plate", count = 77}
      else
        entity.color = {0.2, 0.4, 0.6, 0.5}
        entity.backer_name = "Old " .. #all
        if kind ~= "S" then entity.insert{name = "coal", count = 20} end
      end
    end
    local schedule = all[1].train.get_schedule()
    schedule.set_records{{station = "A", wait_conditions = WAIT}, {station = "B" .. x, wait_conditions = WAIT}, {station = "C" .. x, wait_conditions = WAIT}}
    if group then all[1].train.group = group end
    schedule.add_interrupt{name = MARK, conditions = {}, targets = {{station = "Charge", wait_conditions = {}}}, inside_interrupt = false}
    return all
  end

  -- All that must be the same after a swap as before.
  local function plan(train, robots)
    local schedule = train.get_schedule()
    local current = not (robots and train.manual_mode) and schedule.current or nil -- a robot's swap sends a train in manual mode back to its first stop
    return serpent.line{schedule.get_records(), schedule.get_interrupts(), current = current, group = train.group or "", manual = train.manual_mode}
  end
  local function looks(entity)
    return serpent.line{entity.position, entity.orientation, entity.color, entity.copy_color_from_train_stop, entity.backer_name, #entity.train.carriages}
  end

  local function hold(name, best) player.cursor_stack.clear() player.cursor_stack.set_stack{name = name, count = 5, quality = best} end
  -- Clicks on a locomotive, and gives the one that stands there afterwards. build_from_cursor only finds one near whole tiles of
  -- straight track. A real mouse finds it anywhere (tried with the pretend mouse of the game's simulations), so for any other place
  -- the mod is told that a click is about to build there.
  local function tell(position)
    on_pre_build{name = defines.events.on_pre_build, tick = game.tick, player_index = player.index, position = position, build_mode = defines.build_mode.normal}
  end
  local function click(entity, anywhere)
    local at = entity.position
    player.teleport({at.x - 3, at.y}, s)
    if anywhere then
      tell(at)
    elseif player.can_build_from_cursor{position = at} then
      player.build_from_cursor{position = at}
    end
    player.teleport({-150, 150}, s) -- off the rails
    return entity.valid and entity or s.find_entities_filtered{type = "locomotive", position = at}[1]
  end
  local function build(x, y)
    player.teleport({x - 3, y}, s)
    player.build_from_cursor{position = {x, y}}
    player.teleport({-150, 150}, s)
  end
  local function left_in_hand() return player.cursor_stack.valid_for_read and player.cursor_stack.count or 0 end
  local function holds(name, best) return player.get_main_inventory().get_item_count{name = name, quality = best or "normal"} end

  local function swap(entity, label, anywhere)
    local before, look, count = plan(entity.train), looks(entity), #entity.train.carriages
    local plates = entity.train.get_item_count("iron-plate")
    local fuel = entity.get_fuel_inventory().get_item_count("coal")
    player.get_main_inventory().clear()
    hold(SOLAR)
    local new = click(entity, anywhere)
    expect(new and new.name == SOLAR, label, "swapped")
    if not (new and new.name == SOLAR) then return new end
    expect(#new.train.carriages == count and new.train.get_item_count("iron-plate") == plates, label, "keeps its wagons and their contents")
    expect(plan(new.train) == before, label, "keeps its schedule", plan(new.train), "want", before)
    expect(looks(new) == look, label, "keeps its place, colour and name", looks(new), "want", look)
    expect(left_in_hand() == 4 and holds(COAL) == 1 and holds("coal") == fuel, label, "gives back", holds(COAL), "locomotive and", holds("coal"), "coal of", fuel, "left in hand", left_in_hand())
    local burning = new.burner.currently_burning
    expect(burning and burning.name.name == CHARGE and math.abs(new.burner.remaining_burning_fuel / burning.name.fuel_value - 0.1) < 0.001,
      label, "has a tenth of a charge and no coal", burning and burning.name.name, new.burner.remaining_burning_fuel)
    return new
  end

  local by_hand =
  {
    function()
      start("swap-by-hand")
      local x = -119
      for layout, at in pairs{C = 1, Cwwc = 1, cwwC = 4, CCw = 1, wCw = 2, wwc = 3, SwC = 3, Swc = 3} do
        for _, group in pairs{"none", "own", "shared"} do
          for _, trip in pairs{false, true} do -- on a stop of its own, as a visit to the charging stop is
            for _, manual in pairs{false, true} do
              local label = layout .. ", group " .. group .. (trip and ", on a trip" or "") .. (manual and ", manual" or ", automatic")
              rails(x, -39, 81)
              stop(x, -10, "B" .. x) stop(x, -20, "C" .. x)
              local name = group ~= "none" and "group " .. x or nil
              local all = train(x, 1, layout, name)
              local other = group == "shared" and train(x, 61, "C", name)[1].train
              if other then -- on a trip too, which is its own business
                other.get_schedule().add_record{station = "Elsewhere", temporary = true}
                other.get_schedule().go_to_station(2)
              end
              local schedule = all[1].train.get_schedule()
              if trip then
                schedule.add_record{station = "B" .. x, temporary = true, created_by_interrupt = true, index = {schedule_index = 2}, wait_conditions = WAIT}
              end
              schedule.go_to_station(trip and 2 or 3)
              all[1].train.manual_mode = manual
              local others = other and plan(other)
              swap(all[at], label)
              expect(not other or plan(other) == others, label, "leaves the group's other train alone", other and plan(other), "want", others)
              for _, types in pairs{{"locomotive", "cargo-wagon"}, {"straight-rail", "train-stop"}} do
                for _, entity in pairs(s.find_entities_filtered{area = {{x - 3, -41}, {x + 3, 100}}, type = types}) do entity.destroy() end
              end
            end
          end
        end
      end
      return 1
    end,
    function()
      start("swap-refused")
      rails(1, -39, 39)
      -- Nothing is lost where there is nothing to swap, and a click on free track still places one.
      local stranger = put(STRANGER, 1, 1)
      hold(SOLAR)
      expect(click(stranger) == stranger and left_in_hand() == 5, "another mod's locomotive is left alone")
      stranger.destroy()
      for _, force in pairs{"enemy", "neutral"} do
        local coal = put(COAL, 1, 1, {force = force})
        hold(SOLAR)
        expect(click(coal) == coal and left_in_hand() == 5, "a locomotive of", force, "is left alone")
        coal.destroy()
      end
      hold(SOLAR)
      build(1, 1)
      local placed = s.find_entities_filtered{name = SOLAR}
      expect(#placed == 1 and left_in_hand() == 4, "a click on free track places one", #placed, left_in_hand())
      hold(COAL)
      build(1, 8)
      expect(#placed[1].train.carriages == 2 and left_in_hand() == 4, "one placed behind it is coupled on", #placed[1].train.carriages, left_in_hand())
      hold(SOLAR)
      expect(click(placed[1]) == placed[1] and left_in_hand() == 5, "a solar one over its like does nothing")
      build(50, 50)
      expect(left_in_hand() == 5, "a click beside the rails does nothing")
      for _, carriage in pairs(placed[1].train.carriages) do carriage.destroy() end

      -- Someone at the controls: the game waits until they get out.
      local all = train(1, 1, "Cw")
      local driver = put("character", 5, 5)
      all[1].set_driver(driver)
      local before = plan(all[1].train)
      hold(SOLAR)
      for _, anywhere in pairs{false, true} do
        expect(click(all[1], anywhere) == all[1] and left_in_hand() == 5 and driver.vehicle == all[1] and not all[1].to_be_upgraded(), "an occupied one is left alone")
      end
      driver.destroy()
      all[1].set_driver(player)
      hold(SOLAR)
      expect(not player.can_build_from_cursor{position = all[1].position} and player.vehicle == all[1], "and so is the player's own")
      player.driving = false
      expect(plan(all[1].train) == before, "its schedule is as it was", plan(all[1].train), "want", before)

      -- No room for what comes back: it lies on the ground.
      hold(SOLAR)
      local inventory = player.get_main_inventory()
      for i = 1, #inventory do inventory[i].set_stack{name = "wood", count = 100} end
      expect(click(all[1]).name == SOLAR, "swapped with a full inventory")
      local ground = {}
      for _, item in pairs(s.find_entities_filtered{type = "item-entity"}) do
        ground[item.stack.name] = (ground[item.stack.name] or 0) + item.stack.count
        item.destroy()
      end
      expect(ground[COAL] == 1 and ground["coal"] == 20, "what doesn't fit lies on the ground", serpent.line(ground))
      expect(holds("wood") == 100 * #inventory, "and nothing makes way for it")
      for _, carriage in pairs(all[2].train.carriages) do carriage.destroy() end

      -- One that robots are about to take away is not swapped, as with everything else. The last one in the hand is followed by the next.
      all = train(1, 1, "Cw")
      all[1].order_deconstruction("player")
      hold(SOLAR)
      expect(click(all[1]) == all[1] and all[1].to_be_deconstructed() and left_in_hand() == 5, "one marked to be taken away is left alone", left_in_hand())
      all[1].cancel_deconstruction("player")
      inventory.clear()
      inventory.insert{name = SOLAR, count = 3}
      hold(SOLAR)
      player.cursor_stack.count = 1
      expect(click(all[1]).name == SOLAR and left_in_hand() == 3 and holds(SOLAR) == 0 and holds(COAL) == 1, "the hand takes the next stack", left_in_hand(), holds(SOLAR))
      for _, carriage in pairs(all[2].train.carriages) do carriage.destroy() end

      -- The game takes a click beside a locomotive for a swap too, unless another track is nearer. Two tiles along the track it
      -- places another one instead.
      rails(3, -39, 39)
      local spots = {{0, 0, true}, {0, 0.9, true}, {-2.4, -0.9, true}, {0.9, 0, true}, {1.1, 0}, {2, 0}, {0, 2.1}, {0, -2.1}, {-2, 2.1}}
      for _, spot in pairs(spots) do
        local coal = put(COAL, 1, 1)
        hold(SOLAR)
        tell{x = 1 + spot[1], y = 1 + spot[2]}
        expect(coal.valid ~= (spot[3] or false) and left_in_hand() == (spot[3] and 4 or 5), "pointing", serpent.line(spot), left_in_hand())
        s.find_entities_filtered{type = "locomotive"}[1].destroy()
      end

      -- In the map editor the game makes the swap at once, and items cost nothing.
      local plain = put(COAL, 1, 1)
      plain.backer_name = "Edited"
      player.toggle_map_editor()
      hold(SOLAR)
      local edited = click(plain)
      expect(edited.name == SOLAR and edited.backer_name == "Edited" and left_in_hand() == 5, "swapped in the map editor", edited.name, edited.backer_name, left_in_hand())
      player.toggle_map_editor()
      edited.destroy()
      inventory = player.get_main_inventory()

      -- The other way round, and a better one over a good one.
      all = train(1, 1, "S", "back")
      all[1].train.get_schedule().go_to_station(2)
      before = plan(all[1].train)
      local look = looks(all[1])
      inventory.clear()
      hold(COAL)
      local coal = click(all[1])
      expect(coal.name == COAL and plan(coal.train) == before and looks(coal) == look and holds(SOLAR) == 1, "a locomotive over a solar one keeps all too",
        coal.name, plan(coal.train), looks(coal))
      expect(not coal.burner.currently_burning, "and has no charge to burn", coal.burner.currently_burning and coal.burner.currently_burning.name.name)
      if quality then
        coal.destroy()
        coal = put(COAL, 1, 1, {quality = "rare"})
        inventory.clear()
        hold(SOLAR, "epic")
        local new = click(coal)
        expect(new.name == SOLAR and new.quality.name == "epic" and holds(COAL, "rare") == 1, "an epic one takes a rare one's place", new.name, new.quality.name, holds(COAL, "rare"))
        before = plan(new.train)
        new.backer_name = "Epic"
        new.burner.remaining_burning_fuel = 0.7 * new.burner.currently_burning.name.fuel_value
        hold(SOLAR, "legendary")
        new = click(new)
        expect(new.quality.name == "legendary" and new.backer_name == "Epic" and plan(new.train) == before, "a legendary one takes its place in turn", new.quality.name, new.backer_name)
        expect(math.abs(new.burner.remaining_burning_fuel / new.burner.currently_burning.name.fuel_value - 0.7) < 0.001, "and its charge", new.burner.remaining_burning_fuel / new.burner.currently_burning.name.fuel_value)
      end
      return 1
    end,
  }

  -- Trains that stand closer together than coupled carriages do: the game couples them when it places a locomotive.
  local bumper_to_bumper =
  {
    function()
      start("swap-bumper-to-bumper")
      D = {}
      local x = -119
      for _, groups in pairs{{}, {"own", "own"}, {"shared", "shared"}, {nil, "own"}} do for _, layout in pairs{"C", "Cw", "wC"} do for _, ahead in pairs{true, false} do
        rails(x, -59, 59)
        local function group(i) return groups[i] and groups[i] .. (groups[i] == "own" and i or "") .. x end
        local mine = train(x, 1, layout, group(1))
        local at = layout:find("C") + 0
        local other = train(x, ahead and -25 or 7 * #layout + 13, "Cw", group(2))
        local trip = {station = "Elsewhere", temporary = true, index = {schedule_index = 2}}
        for i, one in pairs{mine[1].train, other[1].train} do
          local schedule = one.get_schedule()
          if not groups[i] then schedule.set_records{{station = "Nowhere " .. i}, {station = "Somewhere " .. i}} end
          if i == 2 then schedule.add_record(trip) end
          schedule.go_to_station(2)
          one.manual_mode = i == 1
        end
        D[#D + 1] = {old = mine[at], other = other[1], ahead = ahead, open = ahead and at == 1 or not ahead and at == #layout,
          label = (groups[1] or "no") .. " and " .. (groups[2] or "no") .. " group, " .. layout .. (ahead and " behind another" or " ahead of another")}
        x = x + 8
      end end end
      D.ticks = 0
      return 1
    end,
    function() -- the others roll up until they touch
      D.ticks = D.ticks + 1
      for _, one in ipairs(D) do
        one.other.train.manual_mode = true
        one.other.train.speed = D.ticks < 60 and (one.ahead ~= one.other.is_headed_to_trains_front and 0.2 or -0.2) or 0
      end
      return 1, D.ticks < 60
    end,
    function()
      for _, one in ipairs(D) do
        local others, count = one.other.train, #one.other.train.carriages
        one.other.train.get_schedule().go_to_station(2)
        others.speed = 0
        local before = plan(others)
        local new = swap(one.old, one.label)
        expect(plan(one.other.train) == before and #one.other.train.carriages == count, one.label, "leaves the other train alone", plan(one.other.train), "want", before)
        expect(new.train.id ~= one.other.train.id, one.label, "two trains still")
        if one.open then
          local gap = math.huge
          for _, a in pairs(new.train.carriages) do for _, b in pairs(one.other.train.carriages) do gap = math.min(gap, math.abs(a.position.y - b.position.y)) end end
          expect(gap < 7.9, one.label, "stood close enough to be coupled", gap)
        end
      end
      return 1
    end,
  }

  -- Trains that are at work ------------------------------------------------------------------------

  -- Rails from the last one on: names of pieces, always in the direction of travel.
  local function extend(rail_end, name, planner)
    for _, extension in pairs(rail_end.get_rail_extensions(planner or "rail")) do
      if extension.name == name then
        local rail = put(name, extension.position.x, extension.position.y, {direction = extension.direction})
        local ends = {rail.get_rail_end(defines.rail_direction.front), rail.get_rail_end(defines.rail_direction.back)}
        local at = rail_end.location.position
        local function far(one) return (one.location.position.x - at.x) ^ 2 + (one.location.position.y - at.y) ^ 2 end
        return far(ends[1]) > far(ends[2]) and ends[1] or ends[2]
      end
    end
    error("no " .. name .. " here")
  end
  local function send(x, layout, y)
    rails(x, -141, 141)
    stop(x, -100, "B" .. x) stop(x, -60, "C" .. x)
    local all = train(x, y or 0, layout, "line " .. x)
    all[1].train.get_schedule().go_to_station(3)
    return all[1]
  end

  local at_work =
  {
    function()
      start("swap-at-work")
      D.moving, D.waiting, D.alone, D.stopped = send(1, "Cww"), send(11, "Cwwc"), send(21, "C"), send(31, "Cw")
      local location = s.find_entity("straight-rail", {31, -21}).get_rail_end(defines.rail_direction.front).in_signal_location
      if location.position.x < 31 then location = s.find_entity("straight-rail", {31, -21}).get_rail_end(defines.rail_direction.back).in_signal_location end
      put("rail-signal", location.position.x, location.position.y, {direction = location.direction})
      D.wall = put("cargo-wagon", 31, -40)
      D.wall.insert("wood")
      return 120
    end,
    function()
      expect(D.moving.train.speed > 0.1, "on its way", D.moving.train.speed)
      D.moving = swap(D.moving, "a train on its way", true) -- it stops for it
      return 600
    end,
    function()
      expect(D.moving.train.state == state.wait_station, "the one on its way got to its stop", D.moving.train.state)
      for name, wanted in pairs{waiting = state.wait_station, alone = state.wait_station, stopped = state.wait_signal} do
        local old = D[name]
        expect(old.train.state == wanted, name, "is where it should be", old.train.state, "want", wanted)
        D[name .. "-at"] = old.position.y
        D[name] = swap(old, "a train at work, " .. name)
      end
      return 30
    end,
    function()
      for name, wanted in pairs{waiting = state.wait_station, alone = state.wait_station, stopped = state.wait_signal} do
        local new = D[name]
        expect(new.train.state == wanted and new.position.y == D[name .. "-at"], name, "still stands where it did", new.train.state, new.position.y)
      end
      D.wall.destroy()
      return 700 -- longer than the wait at a stop, which starts anew
    end,
    function()
      expect(D.stopped.train.state == state.wait_station and D.stopped.train.station.backer_name == "C31", "the one at the signal went on to its stop", D.stopped.train.state)
      for _, name in pairs{"waiting", "alone"} do
        expect(D[name].train.get_schedule().current == 1, name, "went on to the next stop of its schedule", D[name].train.get_schedule().current)
      end
      return 1
    end,
  }

  -- Along a track that bends, and one that climbs: every few ticks the train stops, both its locomotives are swapped, there or
  -- back, and on it goes.
  local function along(name, pieces, planner)
    return
    {
      function()
        start(name)
        local first = put("straight-rail", 1, 51)
        local last = first.get_rail_end(defines.rail_direction.front)
        if last.location.position.y > 51 then last = first.get_rail_end(defines.rail_direction.back) end
        for _, piece in pairs(pieces) do
          for _ = 1, piece[2] do last = extend(last, piece[1], planner) end
        end
        D = {all = train(1, 33, "CwC", name), seen = {}, ticks = 0, swaps = 0, top = 0}
        return 1
      end,
      function()
        local all = D.all
        D.ticks = D.ticks + 1
        if D.ticks % 8 == 0 then
          all[1].train.speed = 0
          for _, i in pairs{1, 3} do
            local place, height = string.format("%.3f", all[i].orientation), all[i].draw_data.height
            local label = "turned " .. place .. ", " .. height .. " up,"
            if all[i].name == COAL then
              all[i] = swap(all[i], label, true)
            else
              local before, look = plan(all[i].train), looks(all[i])
              hold(COAL)
              all[i] = click(all[i], true)
              expect(all[i].name == COAL and plan(all[i].train) == before and looks(all[i]) == look, label, "swapped back", all[i].name, looks(all[i]), "want", look)
            end
            expect(all[i].draw_data.height == height, label, "stays at its height", all[i].draw_data.height)
            D.seen[place], D.swaps, D.top = true, D.swaps + 1, math.max(D.top, height)
          end
          expect(all[1].train == all[3].train, "it stays one train")
        end
        all[1].train.speed = all[1].is_headed_to_trains_front and 0.3 or -0.3
        return 1, D.ticks < 150
      end,
      function()
        say(D.swaps, "swaps at", table_size(D.seen), "bearings, up to", D.top, "high, now at", serpent.line(D.all[1].position))
        if planner then expect(D.top == 3, "some of them on the elevated track", D.top)
        else expect(table_size(D.seen) > 8, "some of them all round the bend", table_size(D.seen)) end
        return 1
      end,
    }
  end
  local bend = along("swap-bend", {{"straight-rail", 14}, {"curved-rail-a", 1}, {"half-diagonal-rail", 2}, {"curved-rail-b", 1}, {"straight-rail", 16}})
  local climb = script.active_mods["elevated-rails"] and along("swap-climb", {{"straight-rail", 12}, {"rail-ramp", 1}, {"elevated-straight-rail", 16}}, "rail-ramp")

  -- An upgrade planner over the whole railway, and undo.
  local function each(run) for name, all in pairs(D.trains) do run(name, all) end end
  local function engines(all) return s.find_entities_filtered{type = "locomotive", area = {{all.x - 3, -200}, {all.x + 3, 200}}} end
  local function check(wanted, done)
    each(function(name, all)
      local now = engines(all)
      expect(#now == table_size(all.looks), name, "has as many locomotives", #now)
      for _, one in pairs(now) do
        expect(one.name == wanted and not one.to_be_upgraded(), name, done, one.name, one.to_be_upgraded())
        expect(all.looks[looks(one)], name, "keeps the place, colour and name of each", looks(one), "want", serpent.line(all.looks))
        local burning = one.burner.currently_burning
        expect(not burning or (burning.name.name == CHARGE) == (wanted == SOLAR), name, "burns what it should", burning and burning.name.name)
      end
      local train = now[1].train
      expect(plan(train, true) == all.plan, name, "keeps its schedule", plan(train, true), "want", all.plan)
      expect(train.state == all.state, name, "is as busy as before", train.state, "want", all.state)
    end)
  end
  local by_robots =
  {
    function()
      start("swap-by-robots")
      D.trains = {}
      for name, layout in pairs{["both ends"] = "Cwwc", alone = "C", ["at its stop"] = "Cwc", middle = "wCw"} do
        local x = 1 + 10 * table_size(D.trains)
        rails(x, -81, 81)
        local train = train(x, 1, layout, name ~= "both ends" and "all of them" or nil)[1].train
        local schedule = train.get_schedule()
        stop(x, name == "at its stop" and -30 or -60, schedule.get_record{schedule_index = 3}.station)
        schedule.go_to_station(3)
        schedule.change_wait_condition({schedule_index = 3}, 1, {type = "time", compare_type = "and", ticks = 100000})
        train.manual_mode = name ~= "at its stop"
        D.trains[name] = {x = x}
      end
      put("electric-energy-interface", -10, 7)
      put("substation", -6, 1)
      put("roboport", -10, 1).insert{name = "construction-robot", count = 20}
      player.force.worker_robots_speed_modifier = 4
      D.chest = put("storage-chest", -6.5, -2.5)
      D.chest.insert{name = SOLAR, count = 6}
      return 600
    end,
    function()
      each(function(name, all)
        all.looks = {}
        for _, one in pairs(engines(all)) do all.looks[looks(one)] = true end
        local train = engines(all)[1].train
        all.plan, all.state = plan(train, true), train.state
      end)
      expect(D.trains["at its stop"].state == state.wait_station, "one waits at its stop", D.trains["at its stop"].state)
      local planner = game.create_inventory(1)
      planner[1].set_stack("upgrade-planner")
      planner[1].set_mapper(1, "from", {type = "entity", name = COAL})
      planner[1].set_mapper(1, "to", {type = "entity", name = SOLAR})
      s.upgrade_area{area = {{-200, -200}, {200, 200}}, force = "player", player = player, item = planner[1]}
      planner.destroy()
      each(function(name, all) for _, one in pairs(engines(all)) do expect(one.to_be_upgraded(), name, "is marked") end end)
      return 1500
    end,
    function()
      check(SOLAR, "is solar now")
      expect(D.chest.get_item_count(COAL) == 6 and D.chest.get_item_count(SOLAR) == 0, "the locomotives are in the chest", D.chest.get_item_count(COAL), D.chest.get_item_count(SOLAR))
      player.teleport({-20, 0}, s)
      player.undo_redo_stack.undo()
      return 1500
    end,
    function()
      check(COAL, "runs on coal again")
      expect(D.chest.get_item_count(SOLAR) == 6, "the solar ones are in the chest", D.chest.get_item_count(SOLAR))
      return 1
    end,
  }

  return
  {
    ["locomotive-swap"] = by_hand,
    ["locomotive-swap-bumpers"] = bumper_to_bumper,
    ["locomotive-swap-at-work"] = at_work,
    ["locomotive-swap-bend"] = bend,
    ["locomotive-swap-climb"] = climb or nil,
    ["locomotive-swap-robots"] = by_robots,
  }
end
