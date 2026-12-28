-- Robots upgrade buildings to another quality: a pond keeps its shape and its lilies, a canopy its vine, a topiary its shape and its
-- health, garden clutter and the figures of every planet their look and side, lightning flowers their look, a planter box its planting, its health and its water, a half-moon how far it is, and a
-- restoration port its pool.
-- What is built anew on an old spot starts afresh. The same for a player who builds the better ones over the old by hand.
return function(say, expect, lab_surface)
  local POND, CANOPY, BOX, PORT = "solarpunk-garden-pond", "solarpunk-timber-canopy", "solarpunk-planter-box", "solarpunk-restoration-port"
  local TOPIARY = "solarpunk-topiary"
  local CLUTTER = "solarpunk-garden-clutter"
  local HALF_MOON = "solarpunk-half-moon"
  local TANK, POOL = "solarpunk-planter-box-water", "solarpunk-restoration-port-pool"
  local AT = {[POND] = {0, 0}, [CANOPY] = {12.5, 0.5}, [BOX] = {-14, 0}, [PORT] = {-10, 14}, [TOPIARY] = {0, -10}, [CLUTTER] = {5.5, -10.5}, [HALF_MOON] = {26, 0}}
  local FLOWERS = "solarpunk-lightning-flowers"
  local figures = {}
  if script.active_mods["space-age"] then
    AT[FLOWERS] = {12.5, -10.5}
    for i, set in ipairs(require("__solarpunk__/prototypes/compat/figure-sets")) do
      figures[set.name], AT[set.name] = set.sides * 2 + 2, {3.5 + 2 * i, -13.5} -- the third look, turned once
    end
  end
  local s, new, before = nil, {}, {}

  local function put(name, at)
    return assert(s.create_entity{name = name, position = at, force = "player", raise_built = true}, name)
  end
  local function speed(value) remote.call("solarpunk-gardens", "set_growth_speed", value) end
  local function greened() return s.count_tiles_filtered{name = "sand-1", invert = true, area = {{18, -8}, {34, 8}}} end
  local function pool() return s.count_tiles_filtered{name = POOL} end

  local function by_robots()
    put("electric-energy-interface", {10, 20})
    put("substation", {6, 20})
    put("roboport", {2, 20}).insert{name = "construction-robot", count = 20} -- one for each: a second way takes too long
    local chest = put("storage-chest", {6.5, 17.5})
    for name in pairs(AT) do
      chest.insert{name = name, count = 1, quality = "legendary"}
      expect(new[name].order_upgrade{target = {name = name, quality = "legendary"}, force = "player"}, name, "can be marked")
    end
  end
  local function by_hand()
    local player = game.players[1]
    if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
    for name, at in pairs(AT) do
      player.teleport({at[1], at[2] + 5}, s)
      if not player.character then player.create_character() end
      player.cursor_stack.set_stack{name = name, count = 1, quality = "legendary"}
      expect(player.can_build_from_cursor{position = at}, name, "can be built over the old one")
      player.build_from_cursor{position = at}
      player.clear_cursor()
    end
  end

  local function steps(order)
    return
    {
      function()
        s = lab_surface("upgrades")
        speed(20) -- lilies and vines in 30 s, the next stages in 90 and 150 s
        before.ground = s.get_tile(AT[PORT][1], AT[PORT][2] - 1).name
        local sand = {}
        for x = 18, 33 do for y = -8, 7 do sand[#sand + 1] = {name = "sand-1", position = {x, y}} end end
        s.set_tiles(sand)
        for name, at in pairs(AT) do new[name] = put(name, at) end
        new[POND].graphics_variation = 9 -- a round one
        new[BOX].graphics_variation = 7 -- the third planting
        new[TOPIARY].graphics_variation = 5 -- a spidertron
        local pollution = game.map_settings.pollution
        pollution.enabled, pollution.diffusion_ratio, pollution.ageing = true, 0, 0 -- so it stays in one chunk
        s.set_pollution(AT[TOPIARY], 135) -- withers it, in a chunk of its own
        new[CLUTTER].graphics_variation = 35 -- a toy locomotive, turned twice
        for name, variation in pairs(figures) do new[name].graphics_variation = variation end
        if new[FLOWERS] then new[FLOWERS].graphics_variation = 6 end -- the sixth bunch
        put("solarpunk-rainwater-collector", {-16.5, -0.5})
        s.find_entity(TANK, AT[BOX]).set_fluid(1, {name = "water", amount = 100})
        return 7200
      end,
      function()
        speed(0)
        for name in pairs(AT) do before[name] = new[name].type == "simple-entity-with-owner" and new[name].graphics_variation end
        order()
        expect(before[POND] == 10 and before[CANOPY] % 4 == 3, "grown", before[POND], before[CANOPY])
        expect(before[TOPIARY] == 7, "a brown spidertron", before[TOPIARY])
        expect(pool() == 6, "a pool under the port", pool())
        expect(greened() == 4, "a half-moon one look on", greened())
        return 1200
      end,
      function()
        for name, at in pairs(AT) do
          local entity = s.find_entity({name = name, quality = "legendary"}, at)
          if not entity then return expect(false, name, "upgraded") end
          new[name] = entity
          if before[name] then expect(entity.graphics_variation == before[name], name, "keeps its look", entity.graphics_variation, "want", before[name]) end
        end
        expect(pool() == 6, "the new port has its pool", pool())
        local tanks = s.find_entities_filtered{name = TANK}
        expect(#tanks == 1 and tanks[1].get_fluid_count() > 50, "one tank, with its water", #tanks, tanks[1] and tanks[1].get_fluid_count())
        speed(20)
        return 1
      end,
      function() return 5700 end, -- 95 s: with what it had grown before, more than 150 s
      function()
        local water = s.find_entity(TANK, AT[BOX]).get_fluid_count()
        expect(water > 50, "the collector still fills the box, which drank 95 since", water)
        local rows = new[BOX].get_tooltip_fields()
        expect(#rows == 1 and rows[1].name[1] == "solarpunk.absorbs-now", "the box still tells what it cleans", #rows)
        expect(new[POND].graphics_variation == 11, "the pond grows on from there", new[POND].graphics_variation)
        expect(greened() == 12, "the half-moon goes on from where it was", greened()) -- 8 at most if it had started anew
        new[POND].destroy()
        new[PORT].destroy()
        local fresh = put(POND, AT[POND])
        expect(fresh.graphics_variation == 1, "a pond on an old spot is bare", fresh.graphics_variation)
        return 60
      end,
      function()
        expect(pool() == 0, "the pool goes with the new port", pool())
        local under = s.get_tile(AT[PORT][1], AT[PORT][2] - 1).name
        expect(under == before.ground, "and leaves the ground there was", under, "want", before.ground)
      end,
    }
  end
  local quality = script.active_mods["quality"]
  return {["upgrades"] = quality and steps(by_robots), ["hand-upgrades"] = quality and steps(by_hand)}
end
