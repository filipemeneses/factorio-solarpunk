-- Solar trains that recharge by themselves: the low battery interrupt (scripts/solar-recharge.lua).
--
-- Each track is a line of its own, with a stop for each direction at A, C (the charging stop) and B. The route is A and B;
-- C lies between them. Trains have a locomotive at each end.
return function(say, expect, lab_surface)
  local LOCO, POST = "solarpunk-solar-locomotive", "solarpunk-charging-post"
  local NAME = "[item=" .. POST .. "] Akku leer" -- only the icon counts
  local E, W = defines.direction.east, defines.direction.west
  local CAPACITY = require("numbers").battery
  local state = defines.train_state
  local s, runs, started

  local function put(name, x, y, direction, quality)
    return assert(s.create_entity{name = name, position = {x, y}, direction = direction, quality = quality, force = "player", raise_built = true}, name)
  end

  -- options: other = the locomotive at the west end (default: solar), charge = share, posts = false, power = false,
  -- post = another kind of post, weak = watts of the network, limit = trains the charging stop takes, targets, plain = no interrupt, inside = may interrupt others
  local function line(name, y, options)
    options = options or {}
    for x = -151, 151, 2 do put("straight-rail", x, y, E) end
    local run = {name = name, y = y, stops = {}, visits = {}, path = {}}
    for stop, x in pairs{A = -80, C = 0, B = 110} do
      if not (stop == "C" and options.no_stop) then
        for _, side in pairs{{x + 1, y + 2, E}, {x - 21, y - 2, W}} do
          local built = put("train-stop", side[1], side[2], side[3])
          built.backer_name = name .. stop
          if stop == "C" and options.limit then built.trains_limit = options.limit end
          run.stops[#run.stops + 1] = built
        end
      end
    end
    if options.posts ~= false then -- the train stands from -23 to 1
      put(options.post or POST, -7.5, y - 2.5, nil, options.quality)
      put(options.post or POST, -14.5, y + 2.5)
      if options.power ~= false then
        local source = put("electric-energy-interface", -10, y - 6)
        if options.weak then source.power_production, source.electric_buffer_size = options.weak / 60, options.weak end
        put("substation", -7, y - 6)
      end
    end
    local east = put(LOCO, -92, y, E)
    put("cargo-wagon", -99, y, E)
    local west = put(options.other or LOCO, -106, y, W)
    if options.other then west.insert{name = "coal", count = 20} end
    run.east, run.west, run.train = east, west, east.train
    expect(#run.train.carriages == 3, name, "carriages", #run.train.carriages)
    east.burner.remaining_burning_fuel = CAPACITY * (options.charge or 0.25)
    if not options.other then west.burner.remaining_burning_fuel = CAPACITY * (options.west or 0.9) end
    local wait = {{type = "time", ticks = 60}}
    run.train.schedule = {current = 1, records = {{station = name .. "A", wait_conditions = wait}, {station = name .. "B", wait_conditions = wait}}}
    if not options.plain then
      run.train.get_schedule().add_interrupt
      {
        name = options.name or NAME, inside_interrupt = options.inside,
        targets = options.targets or {{station = name .. "C", wait_conditions = options.wait}},
      }
    end
    run.train.manual_mode = options.manual or false
    runs[name] = run
    return run
  end

  local function charge(loco) return loco.burner.remaining_burning_fuel / CAPACITY end

  -- Notes where every train stops, and for how long.
  local function watch()
    for _, run in pairs(runs) do
      if run.train.valid then
        local at = run.train.state == state.wait_station and run.train.station
        local stop = at and at.backer_name:sub(#run.name + 1) or nil
        if stop and stop ~= run.at then
          run.path[#run.path + 1] = stop
          run.since = game.tick
        elseif run.at and not stop then
          run.stays = run.stays or {}
          run.stays[#run.path] = game.tick - run.since
          run.left = run.left or {}
          run.left[#run.path] = {charge(run.east), run.west.name == LOCO and charge(run.west)}
        end
        run.at = stop
      end
    end
  end
  local function path(run) return table.concat(run.path, " ") end
  local function starts(run, wanted)
    expect(path(run):sub(1, #wanted) == wanted, run.name, "went", path(run), "want", wanted)
  end
  local function route_is_whole(run)
    local records, regular = run.train.get_schedule().get_records(), 0
    for _, record in pairs(records) do if not record.temporary then regular = regular + 1 end end
    expect(regular == 2, run.name, "keeps its route", serpent.line(records))
  end

  -- Watches every tick for so long, with something to do on the way.
  local function run_for(ticks, during)
    return function()
      started = started or game.tick
      watch()
      if during then during(game.tick - started) end
      if game.tick - started < ticks then return 1, true end
      started = nil
      for name, run in pairs(runs) do if run.train.valid then say(name, "went", path(run), "stays", serpent.line(run.stays), "left with", serpent.line(run.left)) end end
      return 1
    end
  end

  local function start(name)
    s, runs = lab_surface(name), {}
    s.request_to_generate_chunks({0, 0}, 6)
    s.force_generate_chunk_requests()
    s.daytime = 0.5 -- night: only the posts charge
  end

  return
  {
    -- One visit, in front of the stop it was on its way to, until the battery is full; the others go on as ever.
    ["recharge-visit"] =
    {
      function()
        start("recharge-visit")
        line("low", -80)
        line("both", -60, {west = 0.2})                       -- both locomotives low: the train waits for both
        line("high", -40, {charge = 0.9})                     -- nothing to do
        line("plain", -20, {plain = true})                    -- no interrupt
        line("other", 0, {name = "Charge"})                   -- an interrupt of the player's own
        line("mixed", 20, {other = "locomotive"})             -- with a coal locomotive at the other end
        line("timed", 40, {wait = {{type = "time", ticks = 120}}}) -- the player's own wait
        line("manual", 60, {manual = true})
        if script.active_mods["space-age"] then -- the quick post's icon counts too, whichever post stands at the stop
          line("quick", 80, {name = "[item=solarpunk-quick-charging-post] low", post = "solarpunk-quick-charging-post"})
          line("quick icon", 100, {name = "[entity=solarpunk-quick-charging-post,quality=rare]"})
        end
        return 1
      end,
      run_for(6000),
      function()
        for _, name in pairs{"low", "both", "mixed", runs.quick and "quick", runs.quick and "quick icon"} do
          local run = runs[name]
          starts(run, "C A B A")
          expect(run.left and run.left[1][1] > 0.98, name, "leaves C full", serpent.line(run.left))
          expect(run.stays and run.stays[1] < 2400, name, "and at once", serpent.line(run.stays))
          route_is_whole(run)
          expect(run.train.get_schedule().get_record_count() == 2, name, "and leaves no visit behind")
        end
        if runs.quick then expect(runs.quick.stays and runs.quick.stays[1] < 660, "a quick post is quick", serpent.line(runs.quick.stays)) end
        expect(runs.both.left and runs.both.left[1][2] > 0.98, "both full", serpent.line(runs.both.left))
        for _, name in pairs{"high", "plain", "other"} do starts(runs[name], "A B A") end
        starts(runs.timed, "C A C B")
        expect(math.abs((runs.timed.stays and runs.timed.stays[1] or 0) - 120) < 5, "the player's own wait counts", serpent.line(runs.timed.stays))
        expect(#runs.manual.path == 0 and runs.manual.train.get_schedule().get_record_count() == 2, "nothing by hand")
        return 1
      end,
    },

    -- A visit that can't be: the train goes on with its work.
    ["recharge-trouble"] =
    {
      function()
        start("recharge-trouble")
        line("nostop", -80, {no_stop = true})
        line("full", -60, {limit = 0})
        line("dark", -40, {power = false})                    -- a post without power: once between two stops, 10 s each
        line("nopost", -20, {posts = false})
        line("lost", 0)                                       -- the stop goes while the train is on its way
        line("closed", 20)                                    -- the stop closes then
        line("empty", 40, {targets = {}})                     -- an interrupt without a stop
        return 1
      end,
      run_for(5000, function()
        for _, name in pairs{"lost", "closed"} do
          local run = runs[name]
          local record = run.train.get_schedule().get_record{schedule_index = run.train.get_schedule().current}
          if not run.done and record and record.station == name .. "C" and run.train.state == state.on_the_path then
            run.done = true
            for _, stop in pairs(run.stops) do
              if stop.backer_name == name .. "C" then
                if name == "lost" then stop.destroy() else stop.trains_limit = 0 end
              end
            end
          end
        end
      end),
      function()
        for _, name in pairs{"nostop", "full", "empty"} do starts(runs[name], "A B A") end
        for _, name in pairs{"dark", "nopost"} do
          local run = runs[name]
          starts(run, "C A C B")
          for i = 1, 3, 2 do expect(run.stays and math.abs((run.stays[i] or 0) - 600) < 10, name, "waits 10 s and leaves", serpent.line(run.stays)) end
          route_is_whole(run)
        end
        expect(runs.lost.done and runs.closed.done, "both were on their way")
        starts(runs.lost, "A B")
        expect(#runs.closed.path >= 2, "a closed stop holds nobody up", path(runs.closed))
        route_is_whole(runs.lost)
        route_is_whole(runs.closed)
        return 1
      end,
    },

    -- Where the posts get next to nothing, a train leaves after two minutes and the 10 seconds that follow.
    ["recharge-weak"] =
    {
      function()
        start("recharge-weak")
        line("weak", 0, {weak = 50000})
        return 1
      end,
      run_for(9800),
      function()
        starts(runs.weak, "C A")
        local stay = runs.weak.stays and runs.weak.stays[1] or 0
        expect(stay > 7200 and stay < 7850, "two minutes", stay)
        expect(runs.weak.left and runs.weak.left[1][1] < 0.9, "with what it got", serpent.line(runs.weak.left))
        return 1
      end,
    },

    -- Trains that share a schedule, other interrupts, a trip of the player's own, and the button in the window.
    ["recharge-schedules"] =
    {
      function()
        start("recharge-schedules")
        local one, two = line("group", -80), line("mate", -60, {charge = 0.9})
        two.train.schedule = one.train.schedule
        for _, stop in pairs(two.stops) do stop.backer_name = "group" .. stop.backer_name:sub(5) end
        two.name = "group"
        one.train.get_schedule().group = "Solar"
        two.train.get_schedule().group = "Solar"
        one.train.manual_mode, two.train.manual_mode = false, false
        -- On its way for another interrupt, which this one may not interrupt, or may.
        for name, inside in pairs{busy = false, inside = true} do
          local run = line(name, inside and -20 or -40, {charge = 0.9, inside = inside})
          local schedule = run.train.get_schedule()
          schedule.add_interrupt{name = "mine", targets = {{station = name .. "B", wait_conditions = {{type = "time", ticks = 60}}}}}
          schedule.activate_interrupt(2)
          run.east.burner.remaining_burning_fuel = CAPACITY * 0.25
        end
        -- The player's own trip, and a visit set off by the player.
        local trip = line("trip", 0, {charge = 0.9})
        trip.train.get_schedule().add_record{station = "tripB", temporary = true, index = {schedule_index = 1}, wait_conditions = {{type = "time", ticks = 60}}}
        trip.train.get_schedule().go_to_station(1)
        trip.east.burner.remaining_burning_fuel = CAPACITY * 0.25
        line("button", 20, {charge = 0.5}).train.get_schedule().activate_interrupt(1)
        -- Two stops in one interrupt.
        line("two", 40, {targets = {{station = "twoC"}, {station = "twoB", wait_conditions = {{type = "time", ticks = 60}}}}})
        return 1
      end,
      run_for(6000),
      function()
        starts(runs.group, "C A B")
        starts(runs.mate, "A B A")
        expect(runs.group.train.get_schedule().group == "Solar" and runs.mate.train.get_schedule().group == "Solar", "still one group")
        route_is_whole(runs.group)
        route_is_whole(runs.mate)
        starts(runs.busy, "B")
        starts(runs.inside, "C B")
        starts(runs.trip, "B")
        starts(runs.button, "C")
        expect(runs.button.left and runs.button.left[1][1] > 0.98, "a visit by the button waits too", serpent.line(runs.button.left))
        starts(runs.two, "C B A B")
        return 1
      end,
    },
  }
end
