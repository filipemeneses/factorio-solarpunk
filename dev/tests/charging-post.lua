-- A charging post keeps charging when robots upgrade it to another quality, and when something of another mod that is no
-- entity, but has the post's number, is destroyed.
return function(say, expect, lab_surface)
  local LOCO, POST = "solarpunk-solar-locomotive", "solarpunk-charging-post"
  local POWER = POST .. "-power"
  local EAST = defines.direction.east
  local FULL = {-2.5, 3.5}
  local s, loco

  local function put(name, x, y, direction)
    return assert(s.create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true}, name)
  end
  local function interfaces() return s.count_entities_filtered{name = POWER} end
  local function flat() loco.burner.remaining_burning_fuel = 5e6 end
  local function charge() return loco.burner.remaining_burning_fuel end

  local function start(name)
    s = lab_surface(name)
    s.daytime = 0.5 -- night: only the post charges
    for x = -13, 13, 2 do put("straight-rail", x, 1, EAST) end
    loco = put(LOCO, 0, 1, EAST)
    put("electric-energy-interface", -2, 7)
    put("substation", 2, 7)
    return put(POST, FULL[1], FULL[2])
  end

  return
  {
    ["post-upgrade"] = script.active_mods["quality"] and
    {
      function()
        local post = start("post-upgrade")
        put("roboport", 8, 8).insert{name = "construction-robot", count = 5}
        put("storage-chest", 5.5, 5.5).insert{name = POST, count = 1, quality = "legendary"}
        expect(post.order_upgrade{target = {name = POST, quality = "legendary"}, force = "player"}, "can be marked")
        return 900
      end,
      function()
        expect(s.find_entity({name = POST, quality = "legendary"}, FULL), "upgraded")
        expect(interfaces() == 1, "one interface", interfaces())
        flat()
        return 600
      end,
      function()
        say("charge after 10 s", charge())
        expect(charge() > 6e6, "it still charges", charge())
        s.find_entity({name = POST, quality = "legendary"}, FULL).destroy()
        return 60
      end,
      function() expect(interfaces() == 0, "and leaves nothing behind", interfaces()) end,
    } or nil,

    ["post-number"] =
    {
      function()
        start("post-number").destroy()
        return 60
      end,
      function()
        -- Drawings are numbered apart from entities: a post with a number no drawing has had yet.
        local function draw() return rendering.draw_circle{color = {1, 1, 1}, radius = 0.1, target = {0, 0}, surface = s} end
        local first = draw()
        local last = first.id
        first.destroy()
        local chests = 0
        local post
        repeat
          if post then post.destroy() end
          for _ = 1, 100 do put("wooden-chest", 20.5, 20.5).destroy() end
          chests = chests + 100
          post = put(POST, FULL[1], FULL[2])
        until post.unit_number > last + 50 or chests > 1e5
        local same
        repeat
          if same then same.destroy() end
          same = draw()
        until same.id >= post.unit_number
        expect(same.id == post.unit_number, "a drawing with the post's number", same.id, post.unit_number)
        script.register_on_object_destroyed(same)
        same.destroy()
        return 60
      end,
      function()
        expect(interfaces() == 1, "the post keeps its interface", interfaces())
        flat()
        return 600
      end,
      function() expect(charge() > 6e6, "it still charges", charge()) end,
    },
  }
end
