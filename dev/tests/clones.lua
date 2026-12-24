-- Land that another mod copies, posts, trains, gardens and all: `clone_area` and `clone_brush`.
return function(say, expect, lab_surface)
  local LOCO, POST = "solarpunk-solar-locomotive", "solarpunk-charging-post"
  local GRASS = "solarpunk-garden-grass"
  local s, post, loco, copy
  local NEAR, FAR = {{-20, -20}, {20, 20}}, {{30, -20}, {70, 20}} -- FAR is NEAR, 50 tiles east
  local function count(name, area) return s.count_entities_filtered{name = name, area = area} end
  local function put(name, x, y, direction)
    return assert(s.create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true}, name)
  end
  local function garden(x, y)
    local tiles = {}
    for dx = 0, 7 do for dy = 0, 7 do tiles[#tiles + 1] = {name = GRASS, position = {x + dx, y + dy}} end end
    s.set_tiles(tiles)
  end
  local function grass(x, y) return s.count_tiles_filtered{area = {{x, y}, {x + 8, y + 8}}, name = GRASS} end

  return
  {
    -- The pool comes along with the ground, so the clone must learn from the first port what lay below.
    ["cloned-port"] =
    {
      function()
        s = lab_surface("cloned-port")
        local ground = {}
        for x = -8, 7 do for y = -8, 7 do ground[#ground + 1] = {name = "grass-2", position = {x, y}} end end
        s.set_tiles(ground)
        post = put("solarpunk-restoration-port", 0, 0)
        s.clone_area{source_area = {{-8, -8}, {8, 8}}, destination_area = {{42, -8}, {58, 8}}}
        return 60
      end,
      function()
        copy = s.find_entity("solarpunk-restoration-port", {50, 0})
        expect(copy, "the port is cloned")
        expect(s.count_tiles_filtered{name = "solarpunk-restoration-port-pool"} == 12, "two pools")
        copy.destroy()
        return 60
      end,
      function()
        expect(s.count_tiles_filtered{name = "solarpunk-restoration-port-pool"} == 6, "the clone's pool goes with it",
          s.count_tiles_filtered{name = "solarpunk-restoration-port-pool"})
        expect(s.count_tiles_filtered{name = "grass-2", area = {{42, -8}, {58, 8}}} == 256, "and leaves the ground there was",
          s.count_tiles_filtered{name = "grass-2", area = {{42, -8}, {58, 8}}})
        post.destroy()
        return 60
      end,
      function()
        expect(s.count_tiles_filtered{name = "solarpunk-restoration-port-pool"} == 0, "nor does the first leave one")
      end,
    },
    ["cloned-post"] =
    {
      function()
        s = lab_surface("cloned-post")
        s.daytime = 0.5
        for x = -13, 13, 2 do put("straight-rail", x, 1, defines.direction.east) end
        loco = put(LOCO, 0, 1, defines.direction.east)
        post = put(POST, -2.5, 3.5)
        put("electric-energy-interface", -2, 6)
        return 180
      end,
      function()
        expect(count(POST .. "-hum", NEAR) == 1, "the post hums as it charges", count(POST .. "-hum", NEAR))
        s.clone_area{source_area = {{-3, 3}, {-2, 4}}, destination_area = {{47, 3}, {48, 4}}, clone_tiles = false}
        return 60
      end,
      function()
        copy = s.find_entity(POST, {47.5, 3.5})
        expect(copy, "the post is cloned")
        expect(count(POST .. "-power", FAR) == 1, "with one interface", count(POST .. "-power", FAR))
        expect(count(POST .. "-hum", FAR) == 0, "and no hum, as it has no train", count(POST .. "-hum", FAR))
        expect(count(POST .. "-hum", NEAR) == 1, "the first hums on")
        -- The clone works: with a train and power of its own it charges.
        for x = 37, 63, 2 do put("straight-rail", x, 1, defines.direction.east) end
        put("electric-energy-interface", 48, 6)
        loco = put(LOCO, 50, 1, defines.direction.east)
        loco.burner.remaining_burning_fuel = 5e6
        return 240
      end,
      function()
        expect(loco.burner.remaining_burning_fuel > 5.5e6, "the clone charges a train", loco.burner.remaining_burning_fuel)
        expect(count(POST .. "-hum", FAR) == 1, "and hums", count(POST .. "-hum", FAR))
        copy.destroy()
        post.destroy()
        return 30
      end,
      function()
        for _, part in pairs{"-hum", "-power"} do
          expect(count(POST .. part) == 0, "nothing stays of the posts", part, count(POST .. part))
        end
      end,
    },
    ["cloned-garden"] =
    {
      function()
        remote.call("solarpunk-gardens", "set_growth_speed", 100)
        s = lab_surface("cloned-garden")
        garden(0, 0) -- unheard of: set without an event, so it doesn't grow itself
        s.clone_area{source_area = {{0, 0}, {8, 8}}, destination_area = {{40, 0}, {48, 8}}}
        s.clone_area{source_area = {{0, 0}, {8, 8}}, destination_area = {{40, 40}, {48, 48}}, clone_tiles = false}
        local positions = {}
        for x = 0, 7 do for y = 0, 7 do positions[#positions + 1] = {x, y} end end
        s.clone_brush{source_offset = {0, 0}, destination_offset = {-40, -24}, source_positions = positions}
        expect(grass(40, 0) == 64 and grass(-40, -24) == 64, "both copies are laid", grass(40, 0), grass(-40, -24))
        return 1800
      end,
      function()
        expect(grass(0, 0) == 64, "a garden set silently waits", grass(0, 0))
        expect(grass(40, 0) < 64, "a cloned area grows", grass(40, 0))
        expect(grass(-40, -24) < 64, "a cloned brush grows", grass(-40, -24))
        remote.call("solarpunk-gardens", "set_growth_speed", 1)
      end,
    },
  }
end
