-- Quality and the beehive: each quality makes honey and beeswax by its usual multiplier, a hive that robots upgrade
-- keeps its bees and what it holds, and one built where a hive stood long ago waits for a swarm of its own.
return function(say, expect, lab_surface)
  local HIVE, HONEY, WAX = "solarpunk-beehive", "solarpunk-honey", "solarpunk-beeswax"
  local MINUTE = 3600
  local Q = {hives = {}, had = {}}

  local function build(x, quality)
    return assert(Q.surface.create_entity{name = HIVE, position = {x, 0}, quality = quality, force = "player", raise_built = true})
  end
  local function garden(x) -- 200 tiles of flower carpet, exactly what a hive can use
    local tiles = {}
    for dx = -5, 4 do for y = -10, 9 do tiles[#tiles + 1] = {name = "solarpunk-flower-carpet", position = {x + dx, y}} end end
    Q.surface.set_tiles(tiles, true, false, true, true)
  end
  local function status(hive)
    local label = hive.custom_status.label
    return label[1]:gsub("^solarpunk%.beehive%-", ""), tonumber(label[2])
  end
  local function bees(hive)
    local count = 0
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.type == "animation" and object.animation == "solarpunk-bee" and object.target.entity == hive then count = count + 1 end
    end
    return count
  end

  local steps =
  {
    function()
      Q.surface = lab_surface("beehive-quality")
      Q.surface.request_to_generate_chunks({120, 0}, 7)
      Q.surface.force_generate_chunk_requests()
      remote.call("solarpunk-gardens", "set_growth_speed", 0)
      local x = 0
      for _, quality in pairs{"normal", "uncommon", "rare", "epic", "legendary"} do
        garden(x)
        Q.hives[quality] = build(x, quality)
        Q.hives[quality].insert{name = WAX, count = 1} -- brings the swarm sooner
        x = x + 60
      end
      return 2 * MINUTE
    end,
    function()
      for quality, hive in pairs(Q.hives) do
        local want = prototypes.quality[quality].default_multiplier
        local now, rate = status(hive)
        expect(now == "foraging" and math.abs(rate - want) < 0.001, quality, "status", now, rate, "want", want)
        expect(hive.get_item_count(WAX) == 0, quality, "lured by its wax", hive.get_item_count(WAX))
        Q.had[quality] = hive.get_item_count(HONEY)
      end
      Q.hives.legendary.get_inventory(defines.inventory.chest).remove{name = HONEY, count = 50}
      Q.had.legendary = 0
      Q.from = game.tick
      return 15 * MINUTE -- a legendary hive fills up in 20
    end,
    function()
      local minutes = (game.tick - Q.from) / MINUTE
      for quality, hive in pairs(Q.hives) do
        local made, want = hive.get_item_count(HONEY) - Q.had[quality], minutes * prototypes.quality[quality].default_multiplier
        say(quality, "made", made, "honey and", hive.get_item_count(WAX), "beeswax in", minutes, "minutes")
        expect(math.abs(made - want) <= 1.5, quality, "honey", made, "want", want)
        expect(hive.get_item_count(WAX) == math.floor(hive.get_item_count(HONEY) / 20) or quality == "legendary", quality, "beeswax", hive.get_item_count(WAX))
      end
      expect(Q.hives.legendary.get_item_count(WAX) >= 1, "legendary beeswax", Q.hives.legendary.get_item_count(WAX))

      -- Robots upgrade the normal hive.
      Q.old = Q.hives.normal
      Q.honey, Q.wax = Q.old.get_item_count(HONEY), Q.old.get_item_count(WAX)
      Q.surface.create_entity{name = "electric-energy-interface", position = {10, 0}, force = "player"}
      Q.surface.create_entity{name = "substation", position = {9, 4}, force = "player"}
      Q.surface.create_entity{name = "roboport", position = {10, 8}, force = "player"}.insert{name = "construction-robot", count = 2}
      Q.surface.create_entity{name = "storage-chest", position = {13, 3}, force = "player"}.insert{name = HIVE, count = 1, quality = "legendary"}
      expect(Q.old.order_upgrade{target = {name = HIVE, quality = "legendary"}, force = "player"}, "a hive can be marked for an upgrade")
      Q.until_tick = game.tick + MINUTE
      -- One built where a hive stood a while ago.
      Q.hives.rare.destroy{raise_destroy = true}
      Q.gone = game.tick
      return 1
    end,
    function() -- each tick, to see the new hive before its first visit
      if Q.old.valid and game.tick < Q.until_tick then return 1, true end
      local new = Q.surface.find_entity({name = HIVE, quality = "legendary"}, {0, 0})
      if not new then return expect(false, "robots upgrade the hive") end
      local now, rate = status(new)
      expect(now == "foraging" and rate == 2.5, "upgraded, its bees stay and work faster", now, rate)
      expect(bees(new) == 2, "bees round the upgraded hive", bees(new))
      expect(math.abs(new.get_item_count(HONEY) - Q.honey) <= 1 and new.get_item_count(WAX) == Q.wax, "it keeps its honey and wax", new.get_item_count(HONEY), new.get_item_count(WAX))
      Q.new = new
      return 1300
    end,
    function()
      local now, rate = status(Q.new)
      expect(now == "foraging" and rate == 2.5, "still so after its first visits", now, rate)
      Q.again = build(120, "rare")
      return 1
    end,
    function()
      expect(status(Q.again) == "empty" and bees(Q.again) == 0, "a hive on an old spot is empty", (status(Q.again)))
      return 1
    end,
  }
  return {["beehive-quality"] = script.active_mods["quality"] and steps or nil}
end
