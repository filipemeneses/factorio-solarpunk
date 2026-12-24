-- The slime of old nests: the restoration port washes it away on sand and on grass, patch by patch, and leaves what
-- belongs to a nest that still stands. Used by control.lua, which passes its helpers.
return function(say, expect)
  local PORT = "solarpunk-restoration-port"
  local SLIME = {"enemy-decal", "enemy-decal-transparent", "worms-decal", "shroom-decal", "lichen-decal", "muddy-stump"}
  local WILD = {"light-mud-decal", "dark-mud-decal", "red-croton", "red-pita"} -- spawned by nests, but also found in the wild
  local BARE = {"sand-1", "dry-dirt", "dirt-1", "dirt-2", "dirt-3", "dirt-4", "dirt-5", "dirt-6", "dirt-7"}
  local NESTS = {"biter-spawner", "spitter-spawner", "small-worm-turret", "behemoth-worm-turret"}
  local S, P = nil, {}

  local function put(name, x, y, extra)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(extra or {}) do spec[k] = v end
    return S.create_entity(spec) or error("can't place " .. name)
  end
  local function fill(x0, y0, x1, y1, name)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    S.set_tiles(tiles)
  end
  -- A nest with its slime, as the game itself lays it.
  local function nest(name, x, y) return put(name, x, y, {force = "enemy", spawn_decorations = true}) end
  local function kill(entity)
    entity.die("player")
    for _, body in pairs(S.find_entities_filtered{type = "corpse"}) do body.destroy() end
  end
  local function patches(d, names)
    local list = {}
    for _, patch in pairs(S.find_decoratives_filtered{area = {{d.x - 60, -60}, {d.x + 60, 60}}, name = names or SLIME}) do
      list[#list + 1] = {x = patch.position.x - d.x, y = patch.position.y, name = patch.decorative.name}
    end
    return list
  end
  local function build(key, x, ground)
    S.request_to_generate_chunks({x, 0}, 3)
    S.force_generate_chunk_requests()
    for _, e in pairs(S.find_entities({{x - 90, -90}, {x + 90, 90}})) do if e.type ~= "character" then e.destroy() end end
    fill(x - 80, -80, x + 80, 80, "grass-1")
    if ground then fill(x - 15, -15, x + 15, 15, ground) end
    S.destroy_decoratives{area = {{x - 90, -90}, {x + 90, 90}}}
    put("electric-energy-interface", x, -8)
    put("substation", x + 3, -5)
    local d = {x = x, port = put(PORT, x, 0)}
    put("infinity-pipe", x - 2.5, -0.5).set_infinity_pipe_filter{name = "water", percentage = 1}
    P[key] = d
    return d
  end
  local function resting(d) return d.port.disabled_by_script end
  local function near(x, y, nx, ny, far) return (x + 0.5 - nx) ^ 2 + (y + 0.5 - ny) ^ 2 <= far * far end

  local steps = {
    function()
      S = game.surfaces[1]
      S.freeze_daytime = true
      game.map_settings.enemy_expansion.enabled = false
      game.forces.enemy.set_cease_fire("player", true)
      game.forces.player.set_cease_fire("enemy", true)
      -- What stays when a nest dies: all of it. And the list has every kind that nests spawn and nature doesn't.
      local known = {}
      for _, names in pairs{SLIME, WILD} do for _, name in pairs(names) do known[name] = true end end
      for _, name in pairs(NESTS) do
        for _, effect in pairs(prototypes.entity[name].spawn_decoration) do
          expect(known[effect.decorative], name .. " leaves something we don't know", effect.decorative)
        end
      end
      local d = build("grass", 0)
      for i, name in ipairs(NESTS) do
        local entity = nest(name, d.x + ({10, 10, -8, -8})[i], ({9, -10, 9, -10})[i])
        local before = #patches(d)
        expect(before > 0, name .. " lays slime")
        kill(entity)
        expect(#patches(d) == before, "and its slime stays when it dies", before, #patches(d))
      end
      -- Floors, gardens and water, with slime beside and under them.
      fill(d.x + 8, 4, d.x + 12, 8, "concrete")
      fill(d.x + 14, 4, d.x + 18, 8, "solarpunk-garden-grass")
      fill(d.x - 14, 4, d.x - 10, 8, "water")
      S.create_decoratives{check_collision = false, decoratives = {{name = "enemy-decal", position = {d.x + 9, 5}, amount = 1}}}
      d.wild, d.slime = #patches(d, WILD), #patches(d)
      expect(d.wild > 0, "mud and plants that also grow wild")

      d = build("sand", 200, "sand-1")
      kill(nest("biter-spawner", d.x + 8, 8))
      kill(nest("medium-worm-turret", d.x - 8, 8))
      d.slime = #patches(d)

      -- One nest and one worm stand, with slime of dead ones near them and far away.
      d = build("living", 400)
      d.nest, d.worm = nest("biter-spawner", d.x + 25, 0), nest("big-worm-turret", d.x - 25, 0)
      kill(nest("spitter-spawner", d.x + 25, 8))
      d.kept = {}
      for i, patch in pairs(patches(d)) do d.kept[i] = patch end
      kill(nest("spitter-spawner", d.x, 25))
      d.slime = #patches(d)

      build("rested", 600)
      for _, one in pairs(P) do one.before, one.most = #patches(one), 0 end
      return 1
    end,
    function()
      local done = true
      for _, d in pairs(P) do
        local now = #patches(d)
        d.most, d.before = math.max(d.most, d.before - now), now
        done = done and resting(d)
      end
      return 5, not done and game.tick < 40000
    end,
    function()
      for key, d in pairs(P) do
        say(key .. ":", d.port.products_finished, "flights,", d.slime or 0, "patches of slime, at most", d.most, "at once,", #patches(d), "left")
        expect(resting(d), key .. ": rests when done")
      end
      expect(#patches(P.grass) == 0, "slime on grass is gone", serpent.line(patches(P.grass)))
      -- A port also crafts while it looks round, so the one with no work tells how many crafts that is.
      local flights = P.grass.port.products_finished - P.rested.port.products_finished
      expect(flights > 5 and flights <= P.grass.slime, "no more flights than patches, as one may take several", flights, P.grass.slime)
      expect(P.grass.most <= P.grass.slime / 4, "not all at once", P.grass.most, P.grass.slime)
      expect(#patches(P.grass, WILD) == P.grass.wild, "mud and plants stay on grass", #patches(P.grass, WILD), P.grass.wild)
      local x = P.grass.x
      for name, left in pairs{concrete = 8, ["solarpunk-garden-grass"] = 14, water = -14} do
        expect(S.count_tiles_filtered{area = {{x + left, 4}, {x + left + 4, 8}}, name = name} == 16, name .. " stays")
      end
      expect(S.count_tiles_filtered{area = {{x - 60, -60}, {x + 60, 60}}, name = "grass-1"} >= 120 * 120 - 48 - 6, "and so does the grass itself")
      expect(#patches(P.sand) == 0, "slime on sand is gone", serpent.line(patches(P.sand)))
      expect(S.count_tiles_filtered{area = {{P.sand.x - 20, -20}, {P.sand.x + 20, 20}}, name = BARE} == 0, "and the sand is green")
      local d, wrong = P.living, 0
      for _, patch in pairs(patches(d)) do
        if not near(patch.x, patch.y, 25, 0, 18) and not near(patch.x, patch.y, -25, 0, 18) then wrong = wrong + 1 end
      end
      expect(d.nest.valid and d.worm.valid, "the nest and the worm still stand")
      expect(wrong == 0, "slime far from them is gone", wrong)
      local there = {}
      for _, patch in pairs(patches(d)) do there[patch.name .. patch.x .. ":" .. patch.y] = true end
      for _, patch in pairs(d.kept) do
        if near(patch.x, patch.y, 25, 0, 14.6) or near(patch.x, patch.y, -25, 0, 14.6) then
          expect(there[patch.name .. patch.x .. ":" .. patch.y], "slime near them stays", patch.name, patch.x, patch.y)
        end
      end
      -- Now the last nests die, and slime comes to a port at rest.
      kill(d.nest) kill(d.worm)
      kill(nest("biter-spawner", P.rested.x + 12, 0))
      P.since, P.rested.woke = game.tick, nil
      return 60
    end,
    function()
      if #patches(P.rested) == 0 and not P.rested.took then P.rested.took = game.tick - P.since end
      if #patches(P.living) == 0 and not P.living.took then P.living.took = game.tick - P.since end
      return 60, not (P.rested.took and P.living.took and resting(P.rested) and resting(P.living)) and game.tick < P.since + 70000
    end,
    function()
      say("woken ports were done after", (P.rested.took or 0) / 3600, "and", (P.living.took or 0) / 3600, "minutes")
      expect(P.rested.took, "a resting port notices slime")
      expect(P.living.took, "and the slime of a nest that has died since", #patches(P.living))
      expect(resting(P.rested) and resting(P.living), "and rests again")
      return 1
    end,
  }
  return {["nest-slime"] = steps}
end
