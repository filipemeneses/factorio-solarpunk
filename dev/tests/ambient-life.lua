-- Ambient life: butterflies and bees by day over gardens in full bloom and clean air, fireflies at night
-- over gardens and by lanterns, songbirds on wind poles that fly from a passing rover and come back, and
-- songbirds on the timber furniture, a test for each kind (ambient-bench and so on). Birds that rise from healthy woods when
-- a tree is felled by hand or a car passes, and from no others (ambient-woods).
-- Headless runs have no players, so the mod's "watch" stands in for one.

local perches = require("__solarpunk__/scripts/perches")

return function(say, expect, lab_surface)
  local A = {}
  local POLE = "solarpunk-wind-pole"

  local function watch(position) remote.call("solarpunk-ambient-life", "watch", position and A.surface.name, position) end

  -- What is drawn now, by the start of its name.
  local function drawn(prefix)
    local found = {}
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.type == "animation" and object.animation:find("solarpunk-" .. prefix, 1, true) == 1 then found[#found + 1] = object end
    end
    return found
  end
  local function insects() return #drawn("butterfly") + #drawn("bee") end
  local function perched() return #drawn("bird-perched") end
  local function flying() return #drawn("bird-flying") / 2 end -- each with its shadow

  local function lay(name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    A.surface.set_tiles(tiles, true, false, true, true)
  end
  local function build(name, x, y)
    return assert(A.surface.create_entity{name = name, position = {x, y}, force = "player", raise_built = true}, name)
  end
  local function on(names, object)
    local p = object.target.position
    return names[A.surface.get_tile(p.x, p.y).name] or false
  end
  -- Looks at check() every `every` ticks until it is true, for `most` ticks.
  local function wait_for(label, most, every, check)
    local since
    return function()
      since = since or game.tick
      if check() then since = nil return 1 end
      if game.tick - since >= most then expect(false, label) since = nil return 1 end
      return every, true
    end
  end

  local garden = {
    function()
      A.surface = lab_surface("ambient")
      lay("solarpunk-flower-carpet", -40, -24, 0, 24)
      lay("solarpunk-garden-grass", 0, -24, 12, 24)
      A.lamp = build("solarpunk-lamp-post-pole", 24.5, 0.5)
      A.entities = A.surface.count_entities_filtered{}
      watch{0, 0}
      return 1500
    end,
    function()
      local n = insects()
      expect(n >= 5 and n <= 12, "a few butterflies and bees by day", n)
      expect(#drawn("fireflies") == 0, "no fireflies by day")
      for _, kind in pairs({"butterfly", "bee"}) do
        for _, object in pairs(drawn(kind)) do
          expect(on({["solarpunk-flower-carpet"] = true}, object), kind, "only over full bloom")
          expect(object.time_to_live > 0, kind, "leaves again")
        end
      end
      expect(A.surface.count_entities_filtered{} == A.entities, "no entities made")
      say("by day", #drawn("butterfly"), "butterflies", #drawn("bee"), "bees")
      for x = -3, 1 do for y = -2, 2 do A.surface.pollute({x * 32, y * 32}, 100000) end end
      return 2000 -- the last ones may stay 1920 ticks
    end,
    function()
      expect(A.surface.get_pollution{-20, 0} > 60, "dirty air")
      expect(insects() == 0, "none in dirty air", insects())
      A.surface.clear_pollution()
      A.surface.daytime = 0.5
      return 3000
    end,
    function()
      local fireflies, by_lamp = drawn("fireflies"), 0
      expect(insects() == 0, "no butterflies at night")
      expect(#fireflies >= 15 and #fireflies <= 44, "fireflies at night", #fireflies)
      for _, object in pairs(fireflies) do
        local p = object.target.position
        if A.surface.get_tile(p.x, p.y).name:find("^lab") then -- the garden grows meanwhile, so any other tile is one
          expect((p.x - 24.5) ^ 2 + (p.y - 0.5) ^ 2 < 4 ^ 2, "fireflies off the garden keep to the lamp-post", p.x, p.y)
          by_lamp = by_lamp + 1
        end
      end
      say("at night", #fireflies, "fireflies", by_lamp, "by the lamp-post")
      lay("lab-dark-1", -40, -24, 12, 24)
      return 3200
    end,
    wait_for("fireflies by a lamp-post alone", 3000, 60, function()
      local n = #drawn("fireflies")
      return n > 0 and n < 8
    end),
    function()
      A.lamp.destroy()
      build("solarpunk-planter-box", 24, 0)
      return 3200
    end,
    wait_for("fireflies by a planter box", 3000, 60, function() return #drawn("fireflies") > 0 end),
    function()
      -- Another planet's air: nothing, garden or not.
      lay("solarpunk-flower-carpet", -40, -24, 12, 24)
      A.surface.set_property("pressure", 4000)
      return 3200
    end,
    function()
      expect(#drawn("fireflies") == 0, "no fireflies in another planet's air")
      A.surface.daytime = 0
      return 1000
    end,
    function()
      expect(insects() == 0, "no butterflies in another planet's air")
      A.surface.set_property("pressure", 1000)
      return 1000
    end,
    function()
      expect(insects() > 0, "back in Nauvis's air")
      remote.call("solarpunk-ambient-life", "switch", false)
      expect(insects() == 0, "gone at once when switched off")
      return 600
    end,
    function()
      expect(insects() == 0, "none while switched off")
      remote.call("solarpunk-ambient-life", "switch", true)
      return 1000
    end,
    function()
      expect(insects() > 0, "back when switched on")
      rendering.clear("solarpunk") -- another mod or a command may do this
      return 2500
    end,
    function()
      expect(insects() > 0, "new ones after a clear")
      watch(nil)
      return 2000
    end,
    function()
      expect(insects() == 0, "nothing where nobody looks", insects())
      if not script.active_mods["space-age"] then return 1 end
      local platform = game.forces.player.create_space_platform{
        name = "test", planet = "nauvis", starter_pack = "space-platform-starter-pack",
      }
      platform.apply_starter_pack()
      A.surface = platform.surface
      A.surface.set_property("pressure", 1000) -- the platform itself must be what keeps life away
      lay("solarpunk-flower-carpet", -20, -20, 20, 20)
      expect(A.surface.count_tiles_filtered{name = "solarpunk-flower-carpet"} > 1000, "a garden in space")
      watch{0, 0}
      return 1000
    end,
    function()
      expect(insects() + #drawn("fireflies") == 0, "nothing on a space platform")
      return 1
    end,
  }

  local birds = {
    function()
      A.surface = lab_surface("ambient-birds")
      A.poles = {}
      for i = 0, 11 do A.poles[i + 1] = build(POLE, -44 + i * 8, i % 2 * 24 - 12) end
      A.entities = A.surface.count_entities_filtered{}
      watch{0, 0}
      return 600 -- those in view fly in, those out of it are there already
    end,
    function()
      A.before = perched()
      expect(A.before >= 2 and A.before <= 24, "birds sit on poles", A.before)
      expect(A.surface.count_entities_filtered{} == A.entities, "no entities made")
      local inventory = game.create_inventory(1)
      inventory.insert{name = "blueprint"}
      inventory[1].create_blueprint{surface = A.surface, force = "player", area = {{-60, -40}, {60, 40}}}
      for _, entity in pairs(inventory[1].get_blueprint_entities()) do
        expect(entity.name == POLE, "only poles in the blueprint", entity.name)
      end
      inventory.destroy()
      -- A rover beside a pole with birds: at rest it scares nobody. (When it moves, it creeps: only one flock is near.)
      local bird = drawn("bird-perched")[1].target.position
      A.pole = A.surface.find_entities_filtered{name = POLE, position = bird, radius = 5}[1]
      -- A bicycle rolls by, ridden and then not: the birds stay for both.
      A.bicycle = build("solarpunk-bicycle-ridden", A.pole.position.x + 3, A.pole.position.y)
      A.bicycle.orientation = 0
      A.bicycle.set_driver(A.surface.create_entity{name = "character", position = {60, 30}, force = "player"})
      A.bicycle.speed = 0.05
      return 40
    end,
    function()
      expect(A.bicycle.valid and A.bicycle.speed > 0, "the bicycle rolls", A.bicycle.valid and A.bicycle.speed)
      expect(perched() == A.before and flying() == 0, "a passing bicycle scares nobody", perched(), flying())
      A.bicycle.get_driver().destroy()
      A.bicycle.destroy()
      A.bicycle = build("solarpunk-bicycle", A.pole.position.x + 3, A.pole.position.y)
      A.bicycle.speed = 0.05
      return 40
    end,
    function()
      expect(perched() == A.before and flying() == 0, "nor does one rolling by itself", perched(), flying())
      A.bicycle.destroy()
      A.rover = build("solarpunk-solar-rover", A.pole.position.x + 3, A.pole.position.y)
      A.rover.orientation = 0
      return 200
    end,
    function()
      expect(perched() == A.before and flying() == 0, "a parked rover scares nobody", perched(), flying())
      A.rover.speed = 0.03
      return 25
    end,
    function()
      A.away = flying()
      expect(A.away >= 2 and A.away <= 4, "a passing rover puts a flock to flight", A.away)
      expect(perched() == A.before - A.away, "only that flock", perched())
      return 170
    end,
    function()
      expect(flying() == 0, "out of sight", flying())
      A.rover.destroy()
      return 1900
    end,
    function()
      expect(perched() == A.before - A.away, "not back yet", perched())
      return 1
    end,
    wait_for("they fly in again", 4000, 10, function() return flying() > 0 end),
    function() return 260 end,
    function()
      A.after = perched()
      expect(A.after > A.before - A.away and flying() == 0, "and sit again", A.after, flying())
      say("perched", A.before, "scared", A.away, "back to", A.after)
      return 1
    end,
    -- A flock that is scared on its way in turns back, and nothing stays behind.
    function()
      A.rover = build("solarpunk-solar-rover", A.pole.position.x + 3, A.pole.position.y)
      A.rover.orientation = 0
      A.rover.speed = 0.03
      return 200
    end,
    function() A.rover.destroy() return 1 end,
    wait_for("another return", 6000, 10, function() return flying() > 0 end),
    function() return 80 end,
    function()
      A.sitting = perched()
      A.rover = build("solarpunk-solar-rover", A.pole.position.x + 3, A.pole.position.y)
      A.rover.orientation = 0
      A.rover.speed = 0.03
      return 170
    end,
    function()
      expect(flying() == 0 and perched() == A.sitting, "turned back", flying(), perched())
      A.rover.destroy()
      -- Birds leave a pole that goes.
      local bird = drawn("bird-perched")[1].target.position
      A.sitting = perched()
      A.surface.find_entities_filtered{name = POLE, position = bird, radius = 5}[1].destroy()
      return 25
    end,
    function()
      expect(flying() >= 2 and perched() == A.sitting - flying(), "a lost pole's birds fly off", flying(), perched())
      A.surface.daytime = 0.5
      return 200
    end,
    function()
      expect(perched() + flying() == 0, "gone at night", perched(), flying())
      return 6000
    end,
    function()
      expect(perched() + flying() == 0, "all night", perched(), flying())
      A.surface.daytime = 0
      return 400
    end,
    function()
      expect(perched() > 0, "back in the morning", perched())
      -- A train standing beside their pole, then rolling by.
      local bird = drawn("bird-perched")[1].target.position
      local pole = A.surface.find_entities_filtered{name = POLE, position = bird, radius = 5}[1].position
      local x = math.floor((pole.x + 3) / 2) * 2 + 1
      local y = math.floor(pole.y / 2) * 2 + 1
      for i = -8, 8 do build("straight-rail", x, y + i * 2) end
      A.train = build("locomotive", x, y)
      return 100
    end,
    function()
      A.sitting = perched()
      expect(A.train and A.sitting > 0 and flying() == 0, "a standing train scares nobody", A.sitting, flying())
      A.train.train.speed = 0.05
      return 25
    end,
    function()
      expect(flying() >= 2 and perched() == A.sitting - flying(), "a passing train puts a flock to flight", flying(), perched())
      watch(nil)
      return 8000
    end,
    function()
      expect(#drawn("bird") == 0, "nothing where nobody looks", #drawn("bird"))
      return 1
    end,
  }

  -- Birds come to one kind of perch, sit exactly on its spots, fly from someone on foot and from a lost perch.
  -- `extra` gets steps of its own in the middle, with birds sitting on A.perch.
  local function on_perches(kind_name, place, extra)
    local kind = perches.kinds[kind_name]
    local function perch_of(bird)
      local at, found = bird.target.position, nil
      for _, entity in pairs(A.surface.find_entities_filtered{name = kind.names, position = at, radius = 8}) do
        for _, spot in pairs(kind.spots(entity) or {}) do
          local _, lift = perches.picture(kind, spot, 1)
          if math.abs(entity.position.x + spot.x - at.x) < 0.01 and math.abs(entity.position.y + spot.y + lift - at.y) < 0.01 then found = entity end
        end
      end
      return found
    end
    local function sit(label)
      return wait_for(label, 25000, 30, function() return perched() > 0 and flying() == 0 end)
    end
    local function look()
      local seen = drawn("bird-perched")
      for _, bird in pairs(seen) do
        expect(perch_of(bird), kind_name, "a bird sits on a spot of its perch", bird.target.position.x, bird.target.position.y)
        expect(bird.render_layer == kind.layer, "drawn with its perch", bird.render_layer)
        expect(bird.tall == (kind_name == "canopy"), "fades with a canopy when tall entities are hidden, and with nothing else", bird.tall)
      end
      A.perch = perch_of(seen[1])
      A.sitting = #seen
    end
    local function walker(distance)
      local at = A.perch.position
      A.walker = A.surface.create_entity{name = "character", position = {at.x, at.y + distance}, force = "player"}
    end
    local steps =
    {
      function()
        A.surface = lab_surface("ambient-" .. kind_name)
        place()
        A.entities = A.surface.count_entities_filtered{}
        watch{0, 0}
        return 60
      end,
      sit("birds come"),
      function()
        look()
        expect(A.surface.count_entities_filtered{} == A.entities, "no entities made")
        walker(7.5)
        return 60
      end,
      function()
        expect(perched() >= A.sitting, "nobody flies from someone 7.5 tiles away", perched(), A.sitting)
        A.walker.destroy()
        look()
        walker(4)
        return 25
      end,
      function()
        expect(flying() > 0, "they fly from someone on foot")
        for _, bird in pairs(drawn("bird-perched")) do expect(perch_of(bird) ~= A.perch, "all of them") end
        A.walker.destroy()
        return 200
      end,
      sit("others come later"),
      look,
    }
    for _, step in pairs(extra or {}) do steps[#steps + 1] = step end
    steps[#steps + 1] = sit("back before the perch goes")
    steps[#steps + 1] = function() look() A.perch.destroy() return 25 end
    steps[#steps + 1] = function()
      expect(flying() > 0, "a lost perch's birds fly off")
      for _, bird in pairs(drawn("bird-perched")) do expect(perch_of(bird), "nobody sits in the air") end
      remote.call("solarpunk-ambient-life", "switch", false)
      expect(#drawn("bird") == 0, "none when switched off")
      remote.call("solarpunk-ambient-life", "switch", true)
      return 1
    end
    return steps
  end

  local E, S, W, N = defines.direction.east, defines.direction.south, defines.direction.west, defines.direction.north
  local function put(name, x, y, direction)
    return A.surface.create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true}
  end
  local FENCE, GATE = "solarpunk-timber-fence", "solarpunk-timber-fence-gate"

  -- Each wood is out of reach of the others, as birds rise only now and then from the same one.
  local function wood(x, y, gray, stage, across)
    across = across or 5
    for i = 0, across * across - 1 do
      local tree = A.surface.create_entity{name = "tree-0" .. i % 2 + 1, position = {x + (i % across - 2) * 2, y + (math.floor(i / across) - 2) * 2}}
      tree.tree_gray_stage_index, tree.tree_stage_index = gray or 0, stage or 1
    end
  end
  local function tree_at(x, y) return A.surface.find_entities_filtered{type = "tree", position = {x, y}, radius = 6, limit = 1}[1] end
  local function fell(x, y)
    A.player.teleport({x, y + 8}, A.surface)
    expect(A.player.mine_entity(tree_at(x, y), true), "the player fells a tree")
    return flying()
  end
  local function drive(x, y) -- to and fro through a wood
    if not (A.car and A.car.valid) then A.car = build("car", x, y + 7) A.car.orientation = 0.25 end
    A.car.teleport{x, y + 7}
    A.car.speed = 0.1
  end
  local woods = {
    function()
      A.surface, A.player = lab_surface("ambient-woods"), game.players[1]
      if A.player.controller_type == defines.controllers.cutscene then A.player.exit_cutscene() end
      A.player.set_controller{type = defines.controllers.god}
      wood(-90, -90)
      wood(0, -90, 9, 2) -- ill
      wood(90, -90, 0, 1, 2) -- four trees are no wood
      wood(-90, 0)
      wood(0, 0)
      wood(90, 0)
      wood(-90, 90)
      wood(0, 90, 9, 2)
      for i = 0, 24 do A.surface.create_entity{name = "dry-tree", position = {88 + i % 5 * 2, 88 + math.floor(i / 5) * 2}} end
      local function count() return A.surface.count_entities_filtered{type = "corpse", invert = true} end -- a tree leaves its stump
      local entities = count()
      A.up = fell(-90, -90)
      expect(A.up >= 3 and A.up <= 5, "a few birds rise from a healthy wood", A.up)
      expect(count() == entities - 1, "no entities made", count(), entities)
      for _ = 1, 6 do fell(-90, -90) end
      expect(flying() == A.up, "and no more for the next trees", flying())
      expect(perched() == 0, "nobody perches in a wood")
      return 60
    end,
    function()
      for _, bird in pairs(drawn("bird-flying")) do expect(bird.color.a > 0, "seen on the wing") end
      return 140
    end,
    function()
      expect(flying() == 0, "gone out of sight", flying())
      expect(fell(0, -90) == 0, "none from a grey wood")
      expect(fell(90, -90) == 0, "none from a few trees")
      expect(fell(90, 90) == 0, "none from dead trees")
      tree_at(-90, 0).die()
      tree_at(-90, 0).destroy{raise_destroy = true}
      expect(flying() == 0, "none from a tree that burns, or that a machine takes")
      A.surface.daytime = 0.5
      expect(fell(-90, 0) == 0, "none at night")
      A.surface.daytime = 0
      A.surface.set_property("pressure", 4000)
      expect(fell(-90, 0) == 0, "none in another planet's air")
      A.surface.set_property("pressure", 1000)
      remote.call("solarpunk-ambient-life", "switch", false)
      expect(fell(-90, 0) == 0, "none when switched off")
      remote.call("solarpunk-ambient-life", "switch", true)
      expect(fell(-90, 0) > 0, "but then they rise")
      for _, tree in pairs(A.surface.find_entities_filtered{type = "tree", position = {0, -90}, radius = 12}) do
        tree.tree_gray_stage_index, tree.tree_stage_index = 0, 1
      end
      local before = flying()
      expect(fell(0, -90) > before, "they are back in a wood that has healed")
      return 200
    end,
    function()
      -- Something driving by. First nothing does, and then a car that is parked.
      A.player.teleport({0, 0}, A.surface)
      watch{0, 0}
      return 900
    end,
    function()
      expect(flying() == 0, "an undisturbed wood is still", flying())
      drive(0, 0)
      A.car.speed = 0
      return 900
    end,
    function()
      expect(flying() == 0, "a parked car startles nobody", flying())
      A.car.destroy()
      A.car = build("solarpunk-bicycle", 0, 7)
      A.rounds = 0
      return 1
    end,
    function()
      A.rounds = A.rounds + 1
      drive(0, 0)
      expect(flying() == 0, "nor does a bicycle", flying())
      return 20, A.rounds < 40
    end,
    function() A.car.destroy() return 1 end,
    wait_for("a passing car startles them", 4000, 10, function() drive(0, 0) return flying() > 0 end),
    function()
      expect(flying() >= 3 and flying() <= 5, "one flock", flying())
      A.rounds = 0
      return 200
    end,
    function()
      A.rounds = A.rounds + 1
      drive(0, 0)
      expect(flying() == 0, "then the wood is quiet for a while", flying())
      return 20, A.rounds < 100
    end,
    function()
      A.player.teleport({0, 90}, A.surface)
      watch{0, 90}
      A.rounds = 0
      return 1
    end,
    function()
      A.rounds = A.rounds + 1
      drive(0, 90)
      expect(flying() == 0, "a grey wood stays silent when a car passes", flying())
      return 20, A.rounds < 100
    end,
    function()
      -- However many are felled at once, few birds are in the air.
      watch(nil)
      A.car.destroy()
      A.surface = lab_surface("ambient-woods-2")
      for i = 0, 8 do wood(-90 + i % 3 * 90, -90 + math.floor(i / 3) * 90) end
      for i = 0, 8 do fell(-90 + i % 3 * 90, -90 + math.floor(i / 3) * 90) end
      expect(flying() > 7 and flying() <= 12, "a limit on birds in the air", flying())
      return 220
    end,
    function() expect(flying() == 0, "nothing stays behind", flying()) return 1 end,
  }

  -- A train that goes to and fro through a wood.
  local train = {
    function()
      A.surface = lab_surface("ambient-woods-train")
      wood(0, 0)
      for x = -79, 79, 2 do put("straight-rail", x, 7, E) end
      A.train = {put("locomotive", 0, 7, E), put("cargo-wagon", -7, 7, E)}
      expect(A.train[1].train == A.train[2].train, "a train with a wagon")
      watch{0, 0}
      return 900
    end,
    function()
      expect(flying() == 0, "a parked train startles nobody", flying())
      A.way = 1
      return 1
    end,
    -- Birds try random spots, so this takes 2,500 ticks on average and now and then 8,000 (twelve map seeds).
    wait_for("a passing train startles them", 30000, 2, function()
      local x = A.train[1].position.x
      if x > 40 then A.way = -1 elseif x < -30 then A.way = 1 end
      A.train[1].train.speed = 0.4 * A.way
      return flying() > 0
    end),
    function()
      expect(flying() >= 3 and flying() <= 5, "one flock", flying())
      A.train[1].train.speed = 0
      return 200
    end,
    function() expect(flying() == 0, "gone out of sight", flying()) return 1 end,
  }

  local tests = {["ambient-life"] = garden, ["ambient-birds"] = birds, ["ambient-woods"] = woods, ["ambient-woods-train"] = train}
  tests["ambient-pole"] = on_perches("pole", function() for i = 0, 5 do put(POLE, -40 + i * 16, 0) end end)
  tests["ambient-retired"] = on_perches("retired", function()
    for i, machine in ipairs({"boiler", "steam-engine", "heat-exchanger", "steam-turbine", "boiler", "steam-engine"}) do
      put("solarpunk-retired-" .. machine, -44 + i * 13, 0.5, ({N, E, S, W})[i % 4 + 1])
    end
  end, {
    function() A.perch.direction = (A.perch.direction + 4) % 16 return 45 end,
    function() expect(flying() > 0, "a machine that turns loses its birds", flying()) return 200 end,
  })
  tests["ambient-canopy"] = on_perches("canopy", function() for i = 0, 3 do put("solarpunk-timber-canopy", i * 6 + 0.5, 0.5) end end)
  tests["ambient-bench"] = on_perches("bench", function()
    for i, way in pairs({N, E, S, W}) do put("solarpunk-timber-bench" .. ({"", "-glass", "-willow", "-pipes"})[i], -30 + i * 13, 0, way) end
  end, {
    function() A.perch.rotate() return 45 end,
    function() expect(flying() > 0, "a bench that turns loses its birds", flying()) return 200 end,
  })
  -- Birds only take the topmost board of a post, and leave when another goes on top. (A fourth goes below, and they stay.)
  tests["ambient-signpost"] = on_perches("signpost", function()
    for i = 0, 5 do for _ = 0, i % 2 do put("solarpunk-timber-signpost", -40.5 + i * 14, 0.5) end end
  end, {
    function()
      for _, board in pairs(A.surface.find_entities_filtered{type = "display-panel", position = A.perch.position}) do
        expect(board.prototype.selection_priority <= A.perch.prototype.selection_priority, "birds on the topmost board", A.perch.name)
      end
      put("solarpunk-timber-signpost", A.perch.position.x, A.perch.position.y)
      return 45
    end,
    function() expect(flying() > 0, "a post that gets another board loses its birds", flying()) return 200 end,
  })
  tests["ambient-fence"] = on_perches("fence", function()
    for x = -45, 45 do put(FENCE, x + 0.5, 0.5) put("stone-wall", x + 0.5, 20.5) end
    for y = 1, 15 do put(FENCE, 0.5, y + 0.5) end
  end, {
    function() return 6000 end,
    function()
      local all = perched() + flying()
      expect(all >= 1 and all <= 8, "a long fence is no row of birds", all)
      say("on 106 pieces of fence:", all, "birds")
      return 1
    end,
    -- Its neighbours go: the rail a bird may sit on goes with them.
    wait_for("birds on the fence", 25000, 30, function() return perched() > 0 and flying() == 0 end),
    function()
      local at = drawn("bird-perched")[1].target.position
      local piece = A.surface.find_entities_filtered{name = FENCE, position = at, radius = 1.2}
      table.sort(piece, function(a, b)
        return (a.position.x - at.x) ^ 2 + (a.position.y - at.y) ^ 2 < (b.position.x - at.x) ^ 2 + (b.position.y - at.y) ^ 2
      end)
      local middle = piece[1].position
      A.railless = middle.y > 1 -- a fence that runs north has no rail to sit on, and its birds stay on the post
      for _, other in pairs(A.surface.find_entities_filtered{name = FENCE, position = middle, radius = 1.1}) do
        if other ~= piece[1] then other.destroy() end
      end
      return 45
    end,
    function() expect(A.railless or flying() > 0, "a fence that lost its rails loses its birds", flying()) return 200 end,
  })
  tests["ambient-gate"] = on_perches("fence", function()
    for i = 0, 5 do
      local x = -37.5 + i * 15
      put(FENCE, x - 1, 0.5) put(GATE, x, 0.5, E) put(FENCE, x + 1, 0.5)
      put("stone-wall", x - 1, 12.5) put("gate", x, 12.5, E) put("stone-wall", x + 1, 12.5)
    end
  end, {
    function()
      expect(A.perch.type == "gate", "a fence beside a gate stays empty")
      A.perch.request_to_open("player", 60)
      return 14
    end,
    function() expect(flying() > 0, "an opening gate loses its birds", flying()) return 300 end,
  })
  return tests
end
