-- The quick charging post (prototypes/compat/quick-charging-post.lua): how fast it charges and what it draws, what its gauge says where the network is
-- weak, that trains take it before an ordinary post, and that one goes over the other in place, with its wires and with a train on it.
return function(say, expect, lab_surface)
  local LOCO, POST, QUICK = "solarpunk-solar-locomotive", "solarpunk-charging-post", "solarpunk-quick-charging-post"
  if not script.active_mods["space-age"] then
    return {["quick-post-missing"] = {function() -- without Space Age there is none, and nothing of it
      for _, kind in pairs({"entity", "item", "recipe", "technology"}) do
        for name in pairs(prototypes[kind]) do expect(not name:find("quick-charging-post", 1, true), kind, name, "is there") end
      end
      return 1
    end}}
  end
  local N = require("numbers")
  local EAST, FULL, QUICK_WATTS = defines.direction.east, N.battery, 4 * N.post -- both posts follow the battery with Krastorio 2
  local COPPER, RED, GREEN = defines.wire_connector_id.pole_copper, defines.wire_connector_id.circuit_red, defines.wire_connector_id.circuit_green
  local s
  local T = {}

  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    return assert(s.create_entity(spec), name)
  end
  -- A piece of rail with a locomotive that waits for a schedule. Its sockets are 2.7 tiles west of its middle.
  local function train(y, share)
    for x = -15, 15, 2 do put("straight-rail", x, y, {direction = EAST}) end
    local loco = put(LOCO, 0, y, {direction = EAST})
    loco.burner.remaining_burning_fuel = FULL * share
    loco.train.manual_mode = false
    return loco
  end
  local function network(y, watts)
    local source = put("electric-energy-interface", -4, y + 7)
    if watts then source.power_production, source.electric_buffer_size = watts / 60, math.max(watts / 60, 1) end
    put("substation", -1, y + 6)
    return source
  end
  local function charge(loco) return loco.burner.remaining_burning_fuel end
  local function gauge(post) -- how many bars, and its blinking
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.type == "sprite" and object.target.entity == post and object.sprite:find(post.name .. "-gauge-", 1, true) then
        return tonumber(object.sprite:match("%d$")), object.blink_interval
      end
    end
  end
  local function plugged(loco)
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.type == "sprite" and object.target.entity == loco then return true end
    end
    return false
  end
  local function claw(post) -- "ready", "working" or nothing, how many, and the picture it is on
    local what, many, picture = nil, 0, nil
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      local name = object.type == "sprite" and object.sprite or object.type == "animation" and object.animation
      name = name and object.target.entity == post and name
      name = name and (name:match("%-(ready)$") or name:match("%-(working)$"))
      if name then
        what, many = name, many + 1
        if name == "working" then picture = (game.tick * object.animation_speed / 2 + object.animation_offset) % 30 end
      end
    end
    return what, many, picture
  end
  local function lit(post) -- the light of cans that hold something
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.type == "sprite" and object.sprite == post.name .. "-lit" and object.target.entity == post then return true end
    end
    return false
  end
  local function drawn()
    local all, lines = 0, 0
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.surface == s then all, lines = all + 1, lines + (object.type == "line" and 1 or 0) end
    end
    return all, lines
  end
  local function count(name) return s.count_entities_filtered{name = name} end
  local function interface(post) return s.find_entity(post.name .. "-power", post.position) end
  local function start(name)
    s = lab_surface(name)
    s.daytime = 0.5 -- night: only the posts charge
    T = {}
  end

  local tests =
  {
    ["quick-post"] =
    {
      function()
        start("quick-post")
        T.strong, T.weak, T.dark = train(1, 0.02), train(21, 0.2), train(41, 0.2)
        network(1)
        network(21, QUICK_WATTS * 0.3)
        T.strong_post, T.weak_post, T.dark_post = put(QUICK, -2.5, 3.5), put(QUICK, -2.5, 23.5), put(QUICK, -2.5, 43.5)
        T.free = put(QUICK, 5.5, 3.5) -- its area starts at the nose of the train, past the sockets
        local pole, old = prototypes.entity[QUICK], prototypes.entity[POST]
        expect(pole.get_supply_area_distance() == old.get_supply_area_distance() and pole.get_max_wire_distance() == old.get_max_wire_distance(), "it is as good a pole")
        return 100 -- the plug has been in for a second, and what the posts held is spent
      end,
      function()
        T.at = {charge(T.strong), charge(T.weak), charge(T.dark)}
        T.tick = game.tick
        return 300
      end,
      function()
        local watts = {}
        for i, loco in ipairs({T.strong, T.weak, T.dark}) do watts[i] = (charge(loco) - T.at[i]) / 5 end
        say("MW: strong", watts[1] / 1e6, "weak", watts[2] / 1e6, "dark", watts[3] / 1e6)
        expect(math.abs(watts[1] / QUICK_WATTS - 1) < 0.03, "charges at full power", watts[1])
        expect(math.abs(watts[2] / QUICK_WATTS / 0.3 - 1) < 0.1, "takes what a weak network gives", watts[2])
        expect(watts[3] == 0, "no power, no charge", watts[3])
        local _, fast = gauge(T.strong_post)
        local _, slow = gauge(T.weak_post)
        expect(fast == 15 and slow == 30 and not gauge(T.dark_post), "the gauge tells them apart", fast, slow, gauge(T.dark_post))
        expect(math.abs(interface(T.free).energy / (QUICK_WATTS / 5) - 1) < 0.01, "a free post is full and draws nothing", interface(T.free).energy)
        expect(count(QUICK .. "-hum") == 2 and count(POST .. "-hum") == 0, "two hum", count(QUICK .. "-hum"))
        local _, lines = drawn()
        expect(lines == 3 * 54, "three cables", lines)
        return 1
      end,
      function() -- until it is full
        if charge(T.strong) < FULL and game.tick - T.tick < 1200 then return 1, true end
        local seconds = (game.tick - T.tick) / 60
        say("the rest of an empty battery takes", seconds, "s after the first", 64 / 60)
        expect(seconds > 7.8 and seconds < 9.2, "full in ten seconds", seconds)
        return 20
      end,
      function()
        local bars, blink = gauge(T.strong_post)
        expect(bars == 4 and blink == 0, "four steady bars when it is full", bars, blink)
        expect(count(QUICK .. "-hum") == 1, "and no hum", count(QUICK .. "-hum"))
        for _, post in pairs({T.strong_post, T.weak_post, T.dark_post}) do post.destroy() end
        T.free.die()
        return 30
      end,
      function()
        local all = drawn()
        expect(all == 0 and count(QUICK .. "-hum") == 0 and count(QUICK .. "-power") == 0, "nothing is left", all, count(QUICK .. "-hum"), count(QUICK .. "-power"))
        expect(s.count_entities_filtered{type = "corpse", name = QUICK .. "-remnants"} == 1, "but the wreck of one that was shot")
        return 1
      end,
    },

    -- The claw strikes while power flows, from its first picture on, and is held up otherwise. Never two pictures at once. The cans are lit
    -- while they hold something.
    ["quick-post-claw"] =
    {
      function()
        start("quick-post-claw")
        T.post, T.old = put(QUICK, -2.5, 3.5), put(POST, -2.5, 23.5)
        T.dark_loco, T.dark_post = train(41, 0.2), put(QUICK, -2.5, 43.5)
        T.source = network(1)
        network(21)
        return 70 -- a waiting post is visited once a second
      end,
      function()
        expect(claw(T.post) == "ready" and select(2, claw(T.post)) == 1, "held up while it waits", claw(T.post))
        expect(claw(T.dark_post) == "ready", "and where a train gets no power", claw(T.dark_post))
        expect(lit(T.post) and not lit(T.dark_post) and not lit(T.old), "lit where there is power", lit(T.post), lit(T.dark_post), lit(T.old))
        T.loco, T.old_loco, T.seen, T.tick = train(1, 0.9), train(21, 0.9), {}, game.tick
        return 1
      end,
      function() -- until it is full, and a second more
        local what, many, picture = claw(T.post)
        local hum = s.count_entities_filtered{name = QUICK .. "-hum", position = T.post.position} == 1
        if many > 1 then T.two = true end
        if hum ~= (what == "working") or hum and lit(T.post) then T.apart = true end
        if what ~= T.last then
          T.seen[#T.seen + 1] = what or "none"
          if what == "working" then T.first = picture end
          T.last = what
        end
        if charge(T.loco) < FULL then T.full = game.tick end
        if game.tick - T.full < 60 and game.tick - T.tick < 1200 then return 1, true end
        expect(table.concat(T.seen, " ") == "ready working ready", "up, at work, up", table.concat(T.seen, " "))
        expect(T.first and T.first <= 1, "it begins with the blow", T.first)
        expect(not T.two and not T.apart, "one picture at a time, and the blows go with the hum", T.two, T.apart)
        expect(claw(T.old) == nil, "the ordinary post has none", claw(T.old))
        expect(claw(T.dark_post) == "ready" and not lit(T.dark_post), "without power it never falls", claw(T.dark_post))
        expect(lit(T.post), "full again, and lit")
        T.loco.destroy()
        return 5
      end,
      function()
        expect(claw(T.post) == "ready", "up while the hose swings back", claw(T.post))
        return 60
      end,
      function()
        expect(claw(T.post) == "ready" and select(2, claw(T.post)) == 1, "and with the hose on its hook", claw(T.post))
        T.source.destroy()
        s.find_entity(QUICK .. "-power", T.post.position).energy = 0
        return 70
      end,
      function()
        expect(not lit(T.post), "dark when the power fails")
        return 1
      end,
    },

    -- Both in reach: the quick one, wherever it stands and whichever was there first. A second train gets the other.
    ["quick-post-choice"] =
    {
      function()
        start("quick-post-choice")
        T.quick, T.locos = {}, {}
        for i, order in ipairs({{POST, QUICK}, {QUICK, POST}}) do
          for j, place in ipairs({{-2.5, -0.5}, {-0.5, -2.5}}) do -- which of the two is nearer
            local y = (i * 2 + j) * 20 - 59
            for k, name in ipairs(order) do
              local post = put(name, name == QUICK and place[1] or place[2], y + (k == 1 and 2.5 or -2.5))
              if name == QUICK then T.quick[#T.quick + 1] = post end
            end
            network(y)
            T.locos[#T.locos + 1] = train(y, 0.3)
          end
        end
        -- Two locomotives, one post of each kind.
        T.first, T.second = train(81, 0.3), nil
        T.second = put(LOCO, -9, 81, {direction = defines.direction.west})
        T.second.burner.remaining_burning_fuel = FULL * 0.3
        T.first.train.manual_mode = false
        network(81)
        T.one, T.other = put(QUICK, -4.5, 83.5), put(POST, -4.5, 78.5)
        return 200
      end,
      function()
        for i, post in ipairs(T.quick) do
          expect(gauge(post) and plugged(T.locos[i]), "train", i, "is not at the quick post")
        end
        expect(gauge(T.one) and gauge(T.other) and plugged(T.first) and plugged(T.second), "both locomotives have a post", gauge(T.one), gauge(T.other))
        return 1
      end,
    },
  }

  -- Everything that a post of the player's stop has, and that the train charges on.
  local function stop(y)
    local at = {post = put(POST, -2.5, y + 2.5), loco = train(y, 0.1), west = put("medium-electric-pole", -8.5, y + 3.5), east = put("medium-electric-pole", 4.5, y + 3.5), y = y}
    for _, wire in pairs({COPPER, RED, GREEN}) do
      for _, pole in pairs({at.west, at.east}) do pole.get_wire_connector(wire, true).disconnect_all() end
      at.post.get_wire_connector(wire, true).disconnect_all()
      at.west.get_wire_connector(wire, true).connect_to(at.post.get_wire_connector(wire, true))
    end
    at.post.get_wire_connector(COPPER, true).connect_to(at.east.get_wire_connector(COPPER, true))
    at.source = put("electric-energy-interface", -10, y + 5)
    return at
  end
  local function whole(at, name, what)
    local post = s.find_entities_filtered{name = {POST, QUICK}, area = {{-5, at.y}, {0, at.y + 4}}}
    expect(#post == 1 and post[1].name == name, what, "one post, the new one", #post, post[1] and post[1].name)
    post = post[1]
    if not post then return end
    for wire, wanted in pairs({[COPPER] = 2, [RED] = 1, [GREEN] = 1}) do
      expect(post.get_wire_connector(wire, true).connection_count == wanted, what, "wire", wire, post.get_wire_connector(wire, true).connection_count, "not", wanted)
    end
    local near = {{-4, at.y}, {-1, at.y + 4}}
    for _, kind in pairs({POST, QUICK}) do
      local powers = s.count_entities_filtered{name = kind .. "-power", area = near}
      expect(powers == (kind == name and 1 or 0), what, "interfaces of", kind, powers)
      expect(s.count_entities_filtered{name = kind .. "-hum", area = near} == (kind == name and 1 or 0), what, "hums of", kind)
    end
    expect(plugged(at.loco), what, "the train is plugged in")
    at.post = post
  end
  local function rate(at) local before = at.before at.before = charge(at.loco) return (at.before - before) / 2 end

  tests["quick-post-in-place"] =
  {
    function()
      start("quick-post-in-place")
      T.hand, T.robots, T.script = stop(1), stop(21), stop(41)
      put("roboport", -20, 21).insert{name = "construction-robot", count = 5}
      T.chest = put("storage-chest", -17.5, 25.5)
      T.chest.insert{name = QUICK, count = 2}
      put("substation", -14, 25)
      put("electric-energy-interface", -14, 29)
      return 100
    end,
    function()
      for _, at in pairs({T.hand, T.robots, T.script}) do whole(at, POST, "at first,") end
      expect(prototypes.entity[POST].next_upgrade == nil, "a planner without rules would change them all")
      local player = game.players[1]
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
      player.teleport({-2.5, 7}, s)
      if not player.character then player.create_character() end
      player.cursor_stack.set_stack{name = QUICK, count = 1}
      expect(player.can_build_from_cursor{position = {-2.5, 3.5}}, "it can be built over the old one")
      player.build_from_cursor{position = {-2.5, 3.5}}
      player.clear_cursor()
      expect(player.get_main_inventory().get_item_count(POST) == 1, "the old one comes back", player.get_main_inventory().get_item_count(POST))
      local planner = game.create_inventory(1)
      planner.insert("upgrade-planner")
      planner[1].set_mapper(1, "from", {type = "entity", name = POST})
      planner[1].set_mapper(1, "to", {type = "entity", name = QUICK})
      s.upgrade_area{area = {{-5, 20}, {0, 26}}, force = "player", item = planner[1]}
      planner.destroy()
      local new = s.create_entity{name = QUICK, position = T.script.post.position, force = "player", fast_replace = true, raise_built = true, spill = false}
      expect(new and not T.script.post.valid, "and by a script")
      return 900
    end,
    function()
      for _, at in pairs({T.hand, T.robots, T.script}) do at.loco.burner.remaining_burning_fuel = FULL * 0.1 end
      return 60
    end,
    function()
      for name, at in pairs({hand = T.hand, robots = T.robots, script = T.script}) do
        whole(at, QUICK, name)
        at.before = charge(at.loco)
      end
      return 120
    end,
    function()
      for name, at in pairs({hand = T.hand, robots = T.robots, script = T.script}) do
        local watts = rate(at)
        expect(math.abs(watts / QUICK_WATTS - 1) < 0.05, name, "charges as a quick one", watts)
      end
      expect(T.chest.get_item_count(POST) == 1 and T.chest.get_item_count(QUICK) == 1, "the robots bring the old one", T.chest.get_item_count(POST), T.chest.get_item_count(QUICK))
      -- And back again, and to a better one.
      s.create_entity{name = POST, position = T.script.post.position, force = "player", fast_replace = true, raise_built = true, spill = false}
      s.create_entity{name = QUICK, position = T.hand.post.position, quality = "legendary", force = "player", fast_replace = true, raise_built = true, spill = false}
      for _, at in pairs({T.script, T.hand}) do at.loco.burner.remaining_burning_fuel = FULL * 0.1 end
      return 180
    end,
    function()
      whole(T.script, POST, "back again,")
      whole(T.hand, QUICK, "a legendary one,")
      expect(T.hand.post.quality.name == "legendary", "its quality", T.hand.post.quality.name)
      for _, at in pairs({T.script, T.hand}) do at.before = charge(at.loco) end
      return 120
    end,
    function()
      local old, better = rate(T.script), rate(T.hand)
      expect(math.abs(old / N.post - 1) < 0.05, "an ordinary one again", old)
      expect(math.abs(better / QUICK_WATTS - 1) < 0.05, "quality changes nothing of its pace", better)
      for _, at in pairs({T.script, T.hand, T.robots}) do at.post.destroy() end
      return 60
    end,
    function()
      local all = drawn()
      expect(all == 0 and count(QUICK .. "-power") + count(POST .. "-power") + count(QUICK .. "-hum") + count(POST .. "-hum") == 0, "nothing is left", all)
      return 1
    end,
  }

  return tests
end
