-- Beehives: swarms move in by flowers, honey follows the flowers, neighbours share them, bees stay home at
-- night and in dirty air, and gardens in reach bloom faster.

return function(say, expect, lab_surface)
  local H = {}
  local HIVE, HONEY, WAX = "solarpunk-beehive", "solarpunk-honey", "solarpunk-beeswax"
  local MINUTE = 3600

  local function lay(name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    H.surface.set_tiles(tiles, true, false, true, true)
  end
  local function hive(x, y)
    return assert(H.surface.create_entity{name = HIVE, position = {x, y}, force = "player", raise_built = true})
  end
  local function status(entity)
    local label = entity.custom_status and entity.custom_status.label
    return label and label[1]:gsub("^solarpunk%.beehive%-", ""), label and tonumber(label[2])
  end
  local function expect_status(label, entity, want)
    local got = status(entity)
    expect(got == want, label, "status", got, "want", want)
  end
  local function honey(entity) return entity.get_item_count(HONEY) end
  local function bees()
    local count = 0
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.type == "animation" and object.animation == "solarpunk-bee" then count = count + 1 end
    end
    return count
  end
  -- The pictures of a kind on the hives, such as the weights on their lids: how many, and how many different ones.
  local function pictures(kind)
    local count, kinds, seen = 0, 0, {}
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.type == "sprite" and object.sprite:find(HIVE .. "-" .. kind .. "-", 1, true) then
        count = count + 1
        if not seen[object.sprite] then kinds, seen[object.sprite] = kinds + 1, true end
      end
    end
    return count, kinds
  end
  local function start()
    H.surface = lab_surface("beehive-test")
    H.surface.request_to_generate_chunks({0, 0}, 9)
    H.surface.force_generate_chunk_requests()
    H.surface.show_clouds = false
    remote.call("solarpunk-gardens", "set_growth_speed", 0)
  end

  local work =
  {
    function()
      start()
      expect(not prototypes.recipe[HIVE].enabled, "waits for a garden") -- tested in planter-garden
      local unlocked = false
      for _, effect in pairs(prototypes.technology["lubricant"].effects) do
        unlocked = unlocked or effect.recipe == "solarpunk-lubricant-from-beeswax"
      end
      expect(unlocked, "Lubricant unlocks the beeswax recipe")
      local conditions = prototypes.entity[HIVE].surface_conditions
      if script.active_mods["space-age"] then
        expect(conditions and conditions[1].min == 1000 and conditions[1].max == 1000, "Nauvis only", serpent.line(conditions))
      end

      lay("solarpunk-flower-carpet", -20, -20, 20, 20) -- full: more nectar than one hive can use
      H.full = hive(0, 0)
      lay("solarpunk-flower-carpet", 95, 0, 105, 10) -- 100 tiles, 400 nectar: half
      H.half = hive(100, -3)
      lay("solarpunk-flower-carpet", -105, 0, -95, 10) -- the same, for two hives 4 tiles apart
      H.left, H.right = hive(-102, -3), hive(-98, -3)
      H.bare = hive(0, 100)
      lay("solarpunk-garden-grass", 90, 90, 110, 110) -- a lawn has no flowers
      H.lawn = hive(100, 100)
      lay("solarpunk-flower-carpet", -110, 90, -90, 110)
      H.dirty = hive(-100, 100)
      H.smoke = function() H.surface.pollute({-100, 100}, 5000) end
      H.smoke()
      return 700
    end,
    function()
      expect_status("just built", H.full, "swarm-coming")
      expect_status("no flowers", H.bare, "empty")
      expect_status("lawn", H.lawn, "empty")
      expect_status("dirty air", H.dirty, "empty-dirty-air")
      local lids, kinds = pictures("weight")
      expect(lids == 7 and kinds > 1, "a weight on every lid", lids, kinds)
      local cyan, yellow = pictures("cyan"), pictures("yellow")
      expect(cyan + yellow > 0 and cyan + yellow < 21, "some of the 21 boxes painted, others white", cyan, yellow)
      expect(honey(H.full) == 0 and bees() == 4, "one scout per suitable hive, no honey yet", honey(H.full), bees())
      -- Only honey and beeswax fit.
      local inventory = H.bare.get_inventory(defines.inventory.chest)
      expect(not inventory.can_insert{name = "iron-plate", count = 1}, "iron fits in a hive")
      H.built = game.tick
      return 1
    end,
    function() -- each swarm comes within 4 minutes and a round or two
      for _, entity in pairs{H.full, H.half, H.left, H.right} do
        if status(entity) ~= "foraging" then
          if game.tick - H.built < 5 * MINUTE then return 60, true end
          expect(false, "no swarm after 5 minutes", status(entity))
        end
      end
      say("swarms in after", (game.tick - H.built) / MINUTE, "minutes")
      return 1300 -- for each to count its neighbours
    end,
    function()
      local function rate(entity) return select(2, status(entity)) or -1 end
      expect(rate(H.full) == 1, "rate in full bloom", rate(H.full))
      expect(rate(H.half) == 0.5, "rate with 100 tiles", rate(H.half))
      -- 4 of 26 tiles apart: each has 1 / (1 + 22/26) of the flowers.
      expect(math.abs(rate(H.left) - 0.27) <= 0.011 and rate(H.left) == rate(H.right), "shared", rate(H.left), rate(H.right))
      expect(bees() == 8, "bees drawn", bees())
      for _, name in pairs{"full", "half", "left", "right"} do H[name .. "_was"] = honey(H[name]) end
      H.dirty_until = game.tick
      return 10 * MINUTE
    end,
    function()
      local function made(name) return honey(H[name]) - H[name .. "_was"] end
      say("honey in 10 minutes: full", made("full"), "half", made("half"), "shared", made("left"), made("right"))
      expect(math.abs(made("full") - 10) <= 1, "honey in full bloom", made("full"))
      expect(math.abs(made("half") - 5) <= 1, "honey with half", made("half"))
      expect(math.abs(made("left") + made("right") - 5.4) <= 2, "honey shared", made("left"), made("right"))
      expect_status("still bare", H.bare, "empty")
      return 11 * MINUTE
    end,
    function() -- a beeswax with every 20 honey
      local had, made = H.full.get_item_count(WAX), honey(H.full)
      say("beeswax", had, "with honey", made)
      expect(made >= 20 and had == math.floor(made / 20), "beeswax", had, made)
      -- Night
      H.surface.daytime = 0.5
      return 1300
    end,
    function()
      expect_status("night", H.full, "resting")
      expect(bees() == 0, "bees at night", bees())
      H.night = honey(H.full)
      return 3 * MINUTE
    end,
    function()
      expect(honey(H.full) == H.night, "honey at night", honey(H.full) - H.night)
      H.surface.daytime = 0
      -- A full store stops the honey, not the bees.
      H.full.insert{name = HONEY, count = 50}
      -- Dirty air sends settled bees home, and they come back.
      H.surface.pollute(H.half.position, 5000)
      -- Mined and rebuilt by a clone: the new hive waits for a swarm of its own.
      H.left.destroy{raise_destroy = true}
      H.clone = H.right.clone{position = {-94, -3}}
      return 1300
    end,
    function()
      expect(honey(H.full) == 50, "full store", honey(H.full))
      expect_status("full store", H.full, "full")
      expect_status("smoke", H.half, "dirty-air")
      expect(status(H.clone) == "swarm-coming", "clone", status(H.clone))
      expect(pictures("weight") == 7, "weights after one hive went and one was cloned", (pictures("weight")))
      H.surface.clear_pollution()
      return 1300
    end,
    function()
      expect_status("clean again", H.half, "foraging")
      -- A spoonful of honey heals slowly.
      H.eats = H.surface.create_entity{name = "character", position = {30, 40}, force = "player"}
      H.waits = H.surface.create_entity{name = "character", position = {40, 40}, force = "player"}
      H.eats.health, H.waits.health = 100, 100
      H.surface.create_entity{name = HONEY .. "-sticker", position = H.eats.position, target = H.eats}
      return 300
    end,
    function()
      local healed = H.eats.health - H.waits.health
      say("healed in 5 seconds:", healed)
      expect(math.abs(healed - 20) <= 4, "honey heals", healed)
      return 1
    end,
  }

  -- A beeswax in an empty hive brings the swarm in half a minute. It is kept while no swarm could come.
  local lure =
  {
    function()
      start()
      lay("solarpunk-flower-carpet", -110, -10, -90, 10)
      lay("solarpunk-flower-carpet", 90, -10, 110, 10)
      H.lured, H.plain, H.bare = hive(-100, 0), hive(100, 0), hive(0, 100)
      for _, entity in pairs{H.lured, H.bare} do entity.insert{name = WAX, count = 2} end
      return 1250
    end,
    function()
      expect_status("lured", H.lured, "swarm-lured")
      expect(bees() == 2, "a scout at both hives with flowers", bees())
      expect_status("without wax", H.plain, "swarm-coming")
      expect(H.lured.get_item_count(WAX) == 1, "one wax used", H.lured.get_item_count(WAX))
      expect(H.bare.get_item_count(WAX) == 2, "wax kept without flowers", H.bare.get_item_count(WAX))
      expect_status("no flowers", H.bare, "empty")
      local used = H.lured.force.get_item_production_statistics(H.surface).get_output_count(WAX)
      expect(used == 1, "wax counted as used", used)
      H.surface.daytime = 0.5 -- the lure waits for the morning
      return 1300
    end,
    function()
      expect_status("lured at night", H.lured, "empty-night")
      expect(bees() == 0, "scouts leave at night", bees())
      H.surface.daytime = 0
      return 2450
    end,
    function()
      expect_status("the swarm is in", H.lured, "foraging")
      expect(H.lured.get_item_count(WAX) == 1, "no more wax used", H.lured.get_item_count(WAX))
      expect(status(H.plain) == "swarm-coming", "the other hive still waits", status(H.plain))
      expect(bees() == 3, "two foragers and one scout", bees())
      remote.call("solarpunk-ambient-life", "switch", false)
      return 1250
    end,
    function()
      expect(bees() == 0, "ambient life off hides the scout too", bees())
      expect_status("scouting continues unseen", H.plain, "swarm-coming")
      remote.call("solarpunk-ambient-life", "switch", true)
      return 1
    end,
  }

  -- Eight lawns with a hive and eight without, sown with the same strip of meadow.
  local LAWNS = 8
  local function richer(row)
    local count = 0
    for i = 0, LAWNS - 1 do
      count = count + H.surface.count_tiles_filtered{
        area = {{i * 48 - 192, row}, {i * 48 - 160, row + 32}},
        name = {"solarpunk-flower-meadow", "solarpunk-cottage-garden", "solarpunk-flower-garden"},
      }
    end
    return count
  end
  local pollination =
  {
    function()
      start()
      H.hives = {}
      for i = 0, LAWNS - 1 do
        for _, row in pairs{-64, 32} do
          local x = i * 48 - 192
          lay("solarpunk-garden-grass", x, row, x + 32, row + 32)
          lay("solarpunk-flower-meadow", x + 8, row + 8, x + 24, row + 11)
        end
        H.hives[i + 1] = hive(i * 48 - 176, -48)
      end
      H.from = richer(32)
      H.built = game.tick
      return 60
    end,
    function()
      for _, entity in pairs(H.hives) do
        if status(entity) ~= "foraging" then
          if game.tick - H.built < 5 * MINUTE then return 60, true end
          expect(false, "no swarm after 5 minutes", status(entity))
        end
      end
      remote.call("solarpunk-gardens", "set_growth_speed", 1)
      return 6 * MINUTE
    end,
    function()
      local with, without = richer(-64) - H.from, richer(32) - H.from
      say("tiles bloomed in 6 minutes: with bees", with, "without", without, "ratio", with / without)
      expect(with > 1.2 * without, "bees hurry gardens", with, without)
      return 1
    end,
  }

  -- Lanterns light by themselves at night, with no power in reach, and go out by day.
  local lantern =
  {
    function()
      start()
      local recipe = prototypes.recipe["solarpunk-beeswax-lantern"]
      expect(not recipe.enabled and recipe.products[1].amount == 8, "eight at a time, and they wait for their step", recipe.enabled) -- tested in steps
      local conditions = prototypes.entity["solarpunk-beeswax-lantern"].surface_conditions
      if script.active_mods["space-age"] then
        expect(conditions and conditions[1].min == 10, "not without air", serpent.line(conditions))
      end
      H.lamp = assert(H.surface.create_entity{name = "small-lamp", position = {6, 0}, force = "player"})
      H.lantern = assert(H.surface.create_entity{name = "solarpunk-beeswax-lantern", position = {0, 0}, force = "player", raise_built = true})
      H.surface.freeze_daytime, H.surface.daytime = true, 0.5
      return 120
    end,
    function()
      local working = defines.entity_status.working
      say("at night: lantern status", H.lantern.status, "small lamp without power", H.lamp.status, "working is", working)
      expect(H.lantern.status == working, "lit at night", H.lantern.status)
      expect(H.lamp.status ~= working, "the lamp needs power", H.lamp.status)
      H.surface.daytime = 0
      return 120
    end,
    function()
      expect(H.lantern.status ~= defines.entity_status.working, "out by day", H.lantern.status)
      return 1
    end,
  }

  return {["beeswax-lantern"] = lantern, ["beehive-lure"] = lure, ["beehive"] = work, ["beehive-pollination"] = pollination}
end
