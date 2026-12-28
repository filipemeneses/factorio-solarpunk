-- Looking back: what a journey remembers, who is asked and when, the film from its first to its last tick, and that afterwards
-- everything is as it was: the body, the seat, the hand, the zoom, the work in hand. Nothing can press keys here, so the script
-- is told of them, and nobody sees a picture: only places, order, times and texts are checked.

local BENCH, TREE, BOX, TURBINE = "solarpunk-timber-bench", "solarpunk-journey-tree", "solarpunk-planter-box", "solarpunk-wind-turbine"
local FILM, BODY = defines.controllers.cutscene, defines.controllers.character
local FADE, STAY, RETURN = 24, 150, 210

return function(say, expect, lab_surface)
  local C = {}

  local function call(name, ...) return remote.call("solarpunk-look-back", name, ...) end
  local function state() return call("state", C.player.index) end
  local function press() call("press", C.player.index) end
  local function part(name) return C.player.gui.screen["solarpunk-look-back-" .. name] end
  local function put(name, x, y, direction, surface)
    return (surface or C.surface).create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true}
      or error("can't place " .. name)
  end
  local function kinds()
    local list = {}
    for i, scene in ipairs(call("journey", "player")) do list[i] = scene.kind .. (scene.first and "" or "-later") end
    return table.concat(list, " ")
  end
  local function title() return part("words").children[1].caption end
  local function near(a, b, by) return math.abs(a.x - b.x) <= by and math.abs(a.y - b.y) <= by end
  local function sit() remote.call("solarpunk-timber-bench", "sit", C.player, C.bench) end
  local function sit_anew()
    C.player.set_driving(false, true)
    C.player.teleport(C.stood)
    sit()
  end
  local function dusk(on) -- frozen clocks count as dusk, so this one runs
    C.surface.freeze_daytime = false
    C.surface.daytime = on and (C.surface.dusk + 0.01) or 0
  end

  local function setting()
    local player = game.players[1]
    if player.controller_type == FILM then player.exit_cutscene() end
    C.player = player
    C.surface = lab_surface("look-back")
    C.surface.request_to_generate_chunks({0, 0}, 9)
    C.surface.force_generate_chunk_requests()
    C.tree = put(TREE, 0.5, 0.5)
    C.bench = put(BENCH, 0, 6.5, defines.direction.south)
    C.stood = {x = 0, y = 9}
    player.teleport(C.stood, C.surface)
    expect(not state().watches, "nobody is watched while nobody sits")
  end

  local function figures() -- those on the bench: the butterflies over the gardens are animations
    local list = {}
    for _, drawn in ipairs(rendering.get_all_objects("solarpunk")) do if drawn.type == "sprite" then list[#list + 1] = drawn end end
    return list
  end

  -- The daylight of a scene: a light that only the one in the film sees. Nothing else may make a place brighter, as its hour is everybody's.
  local function daylights()
    local list = {}
    for _, drawn in ipairs(rendering.get_all_objects("solarpunk")) do
      if drawn.type == "light" and drawn.sprite == "solarpunk-look-back-day" then list[#list + 1] = drawn end
    end
    return list
  end
  -- Every surface's clock, and what else makes its days. Afterwards each clock must have gone on as it does by itself.
  local function clocks()
    local list = {}
    for _, surface in pairs(game.surfaces) do
      list[surface.index] = {surface = surface, tick = game.tick, at = surface.daytime, rules = serpent.line{surface.freeze_daytime, surface.always_day,
        surface.ticks_per_day, surface.dusk, surface.dawn, surface.evening, surface.morning, surface.min_brightness, surface.brightness_visual_weights,
        surface.solar_power_multiplier}}
    end
    return list
  end
  local function clocks_went_on(before, label)
    local count = 0
    for index, now in pairs(clocks()) do
      local was = before[index]
      if was then
        local surface = now.surface
        local hour = surface.freeze_daytime and was.at or (was.at + (now.tick - was.tick) / surface.ticks_per_day) % 1
        local off = math.abs(now.at - hour)
        expect(math.min(off, 1 - off) < 1e-4, label, surface.name, "has another hour than without the film", now.at, hour)
        expect(now.rules == was.rules, label, surface.name, "has other days", now.rules, was.rules)
        count = count + 1
      end
    end
    return count
  end

  -- What must be the same before and after a film.
  local function now()
    local player = C.player
    local stack = player.cursor_stack
    return {
      controller = player.controller_type, body = player.character and player.character.unit_number, vehicle = player.vehicle and player.vehicle.name,
      hand = stack and stack.valid_for_read and stack.name .. stack.count, zoom = math.floor(player.zoom * 1000 + 0.5),
      plates = player.get_item_count("iron-plate") - (stack and stack.valid_for_read and stack.count or 0), surface = player.surface.name,
      at = player.position.x .. " " .. player.position.y, figures = #figures(),
    }
  end
  local function same(label)
    local after = now()
    for key, value in pairs(C.before) do expect(after[key] == value, label, key, value, "became", after[key]) end
    expect(#daylights() == 0, label, "daylight is left", #daylights())
    for _, name in pairs({"window", "shade", "top", "bottom", "words", "skip"}) do expect(not part(name), label, "left on the screen:", name) end
  end

  -- The rest of the mod goes on meanwhile: a cat on the same planet runs after somebody. Its script works on every tick, as the film does.
  local function cat() return remote.call("solarpunk-pets", "get", "look-back") end
  local function call_cat()
    if not C.friend then
      C.friend = C.surface.create_entity{name = "character", position = {30, 20}, force = "player"}
      remote.call("solarpunk-pets", "add", "look-back",
        {animal = "cat", coat = "ginger", surface = C.surface.name, position = {x = 29, y = 21}, leader = C.friend})
    end
    C.cat_x = cat().x
    C.friend.teleport({C.cat_x < 38 and 46 or 30, 20})
  end
  local function cat_came(label) expect(math.abs(cat().x - C.cat_x) > 5, label, "the cat runs", C.cat_x, cat().x) end

  -- Runs a film to its end and notes, for every scene, when it came, where the camera went and what it said.
  local function watch()
    local film = state().film
    if film then
      local tick, at = game.tick, C.player.position
      C.seen = C.seen or {}
      local window = part("window")
      local away = window and window.visible
      if away then at = window.position end
      local last = C.seen[#C.seen]
      if film.at > 0 and (not last or last.at ~= film.at) then
        last = {at = film.at, from = at, since = tick, title = title(), away = away and window.surface_index, dark = part("shade").visible}
        C.seen[#C.seen + 1] = last
        -- Its daylight.
        local scene, day = film.scenes[film.at], daylights()
        if scene and scene.surface and scene.surface.valid then -- a deleted one comes as nothing
          expect(#day == 1 and day[1].surface == scene.surface and near(day[1].target.position, scene, 0.1), "scene", film.at, "is shown by day", #day)
          expect(day[1] and #day[1].players == 1 and day[1].players[1] == C.player, "scene", film.at, "is brighter for one player only")
        else
          expect(#day == 0, "no daylight on", serpent.line(last.title), #day)
        end
      end
      if last then
        last.to, last.till = at, tick
        last.bright = last.bright or not part("shade").visible
      end
      C.end_zoom, C.end_at, C.ends = C.player.zoom, C.player.position, film.ends
      return 1, true
    end
    C.ended = game.tick
    return 1
  end

  local base =
  {
    function()
      setting()
      dusk(true)
      sit()
      return 61
    end,
    function()
      expect(C.player.vehicle, "seated")
      expect(state().watches and not state().asked, "a journey with nothing in it isn't offered", serpent.line(state()))
      C.player.set_driving(false, true)
      return 31
    end,
    function()
      expect(not state().watches, "nor once they got up")
      C.box = put(BOX, -60, -60)
      C.other_box = put(BOX, -50, -60)
      C.turbine = put(TURBINE, 80.5, 40.5)
      return 1
    end,
    function()
      C.far_box = put(BOX, 60, -100)
      expect(kinds() == "garden turbine", "remembers", kinds())
      C.elsewhere = put(BENCH, 40, 40.5, defines.direction.south)
      C.player.teleport({40, 43})
      remote.call("solarpunk-timber-bench", "sit", C.player, C.elsewhere)
      return 40
    end,
    function()
      expect(C.player.vehicle and not state().watches, "a bench without the tree is only a bench")
      C.player.set_driving(false, true)
      C.player.teleport(C.stood)
      dusk(false)
      return 2
    end,
    function()
      C.player.insert{name = "iron-plate", count = 300}
      C.player.begin_crafting{recipe = "iron-gear-wheel", count = 100}
      C.player.cursor_stack.set_stack{name = "copper-plate", count = 7}
      C.player.zoom = 1.3
      sit()
      return 61
    end,
    function()
      expect(not state().asked and not part("question"), "nobody is asked at noon")
      press()
      expect(not state().film, "and the key does nothing")
      dusk(true)
      return 61
    end,
    function()
      expect(state().asked and part("question"), "asked at dusk")
      C.surface.daytime = (C.surface.evening + C.surface.morning) / 2
      return 61
    end,
    function()
      expect(not state().asked and not part("question"), "no longer at night")
      dusk(true)
      return 61
    end,
    function()
      C.player.set_controller{type = defines.controllers.remote, surface = C.surface, position = {50, 0}}
      return 31
    end,
    function()
      expect(not state().asked and not part("question"), "nor while they look at the map")
      press()
      expect(not state().film and C.player.controller_type == defines.controllers.remote, "and the key does nothing there")
      C.player.exit_remote_view()
      C.player.zoom = 1.3
      return 31
    end,
    function()
      expect(C.player.controller_type == BODY, "nobody is put into a film without the key")
      C.before, C.seen, C.began, C.crafting = now(), nil, game.tick, C.player.crafting_queue[1].count
      press()
      expect(C.player.controller_type == FILM and state().film and not part("question"), "the key starts it")
      expect(not part("window"), "no window where all is on one planet")
      call_cat()
      return 1
    end,
    watch,
    function()
      local seen, n = C.seen, #C.seen
      expect(n == 3, "scenes", n)
      cat_came("during a film")
      expect(C.ended - C.began == FADE + 2 * 300 + STAY + RETURN + 2 or math.abs(C.ended - C.began - (FADE + 2 * 300 + STAY + RETURN)) <= 3,
        "lasts", C.ended - C.began)
      for i, want in ipairs({{"garden", C.box, 300}, {"turbine", C.turbine, 300}, {"home", C.tree, STAY + RETURN}}) do
        local scene = seen[i]
        expect(scene.title[1] == "solarpunk.look-back-" .. want[1], "scene", i, serpent.line(scene.title))
        expect(near(scene.from, want[2].position, 6), "scene", i, "begins at its place", serpent.line(scene.from), serpent.line(want[2].position))
        expect(math.abs(scene.till - scene.since + 1 - want[3]) <= 3, "scene", i, "lasts", scene.till - scene.since + 1)
        expect(scene.dark and scene.bright, "scene", i, "comes out of the dark")
        if i < 3 then expect(near(scene.to, want[2].position, 6), "scene", i, "ends at its place", serpent.line(scene.to)) end
      end
      expect(near(C.end_at, C.player.position, 0.1) and math.abs(C.end_zoom - 1.3) < 0.01, "ends at the bench as it was seen from there",
        serpent.line(C.end_at), C.end_zoom)
      expect(C.player.crafting_queue[1].count < C.crafting, "the hands went on working", C.crafting, C.player.crafting_queue[1].count)
      C.before.figures = nil
      C.before.plates = nil
      same("after the film")
      return 61
    end,
    function()
      expect(not state().asked and not part("question"), "left in peace after a film")
      dusk(false)
      return 31
    end,
    function()
      dusk(true)
      return 61
    end,

    -- Again, and skipped. The first garden is gone by now, and the one beside it is not another.
    function()
      expect(state().asked, "asked again the next evening")
      C.box.destroy()
      C.other_box.destroy()
      C.colour = {}
      for i, drawn in ipairs(figures()) do C.colour[i] = serpent.line(drawn.color) end
      press()
      return FADE + 15
    end,
    function()
      expect(title()[1] == "solarpunk.look-back-turbine", "what came first is shown first", serpent.line(title()))
      return 300
    end,
    function()
      expect(title()[1] == "solarpunk.look-back-garden-later", "the oldest garden left takes the place of the first", serpent.line(title()))
      expect(near(C.player.position, C.far_box.position, 7), "and that is where the camera is", serpent.line(C.player.position))
      local drawn = figures()
      expect(#drawn == #C.colour, "the figure stays on the bench", #drawn, #C.colour)
      for i, one in ipairs(drawn) do expect(serpent.line(one.color) == C.colour[i], "in its colour", serpent.line(one.color), C.colour[i]) end
      expect(#daylights() == 1, "by day until then", #daylights())
      press()
      expect(C.player.controller_type == BODY, "the key ends it at once")
      same("skipped")
      sit_anew()
      return 1
    end,

    -- Harm to the bench: the film ends, and they stand where they stood.
    function()
      expect(C.player.vehicle, "seated anew")
      return 61
    end,
    function()
      press()
      return 100
    end,
    function()
      expect(state().film, "the film runs")
      C.bench.damage(3, "enemy", "physical")
      return 1
    end,
    function()
      expect(C.player.controller_type == BODY and not C.player.vehicle, "an attack ends film and rest")
      expect(near(C.player.position, C.stood, 0.6), "back where they stood", serpent.line(C.player.position))
      expect(not part("shade") and math.abs(C.player.zoom - 1.3) < 0.01, "nothing left of it")
      sit()
      return 61
    end,

    -- Somebody takes the bench away.
    function()
      press()
      return 60
    end,
    function()
      expect(state().film, "the film runs again")
      C.bench.destroy()
      return 12
    end,
    function()
      expect(C.player.controller_type == BODY and not C.player.vehicle and not part("shade"), "no bench, no film")
      expect(near(C.player.position, C.stood, 0.6), "and back where they stood", serpent.line(C.player.position))
      C.bench = put(BENCH, 0, 6.5, defines.direction.south)
      sit()
      return 61
    end,

    -- The tree goes while they are being asked.
    function()
      expect(state().asked, "asked at the new bench")
      C.tree.destroy()
      press()
      expect(not state().film, "no tree, no film")
      return 31
    end,
    function()
      expect(not part("question") and not state().watches and C.player.vehicle, "the question goes, the seat stays")
      call_cat()
      return 300
    end,
    function()
      cat_came("after a film")
      C.tree = put(TREE, 0.5, 0.5)
      C.player.set_driving(false, true)
      return 12
    end,
    function()
      sit()
      return 61
    end,

    -- The worst: death in the middle of it.
    function()
      press()
      return 60
    end,
    function()
      expect(state().film, "a last film")
      C.player.character.destructible = true
      return 1
    end,
  }
  base[#base] = function()
    expect(state().film, "a last film")
    local body = C.player.cutscene_character
    body.destructible = true
    body.die()
    return 5
  end
  base[#base + 1] = function()
    expect(C.player.controller_type ~= FILM and not state().film and not part("shade"), "nobody stays in a film without a body", C.player.controller_type)
    expect(C.player.ticks_to_respawn, "and they come back as after any death")
    return 660
  end
  base[#base + 1] = function()
    expect(C.player.character and not state().watches, "and they live on")
    return 1
  end

  local tests = {["look-back"] = base}
  if not script.active_mods["space-age"] then return tests end

  -- Planets and ships. ----------------------------------------------------------------------------

  tests["look-back-planets"] =
  {
    function()
      setting()
      dusk(true)
      put(BOX, -60, -60)
      C.vulcanus, C.gleba = game.planets.vulcanus.create_surface(), game.planets.gleba.create_surface()
      for _, surface in pairs({C.vulcanus, C.gleba}) do
        surface.request_to_generate_chunks({0, 0}, 3)
        surface.force_generate_chunk_requests()
      end
      C.ship = game.forces.player.create_space_platform{name = "Aurora", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      return 2
    end,
    function()
      C.ship.apply_starter_pack()
      C.scrap = game.forces.player.create_space_platform{name = "Scrap", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      C.scrap.apply_starter_pack()
      C.player.set_controller{type = defines.controllers.remote, surface = C.gleba, position = {0, 0}}
      return 2
    end,
    function()
      C.player.exit_remote_view()
      expect(kinds() == "garden ship", "to look at a planet is no landing", kinds())
      C.player.teleport({12, 7}, C.vulcanus)
      return 5
    end,
    function()
      C.player.teleport({40, 40}, C.vulcanus)
      C.player.teleport(C.stood, C.surface)
      return 5
    end,
    function()
      C.player.teleport({-20, 3}, C.vulcanus)
      return 1
    end,
    function()
      C.player.teleport(C.stood, C.surface)
      expect(C.player.enter_space_platform(C.ship), "aboard")
      return 60
    end,
    function() -- down in a pod
      C.player.leave_space_platform() -- out of the hub
      local pod = assert(C.ship.hub.create_cargo_pod(), "no pod")
      pod.cargo_pod_destination = {type = defines.cargo_destination.surface, surface = C.gleba, position = {30, -20}, land_at_exact_position = true}
      pod.set_passenger(C.player)
      C.pod = pod
      C.waited = game.tick
      return 10
    end,
    function()
      local down = C.player.physical_surface == C.gleba and not C.player.cargo_pod
      if not down and game.tick < C.waited + 6000 then return 10, true end
      expect(down, "a pod came down on Gleba", C.player.physical_surface.name)
      C.player.exit_remote_view() -- of the ship
      C.player.teleport(C.stood, C.surface)
      C.ship.space_location = "solar-system-edge"
      C.ship.paused = true
      return 5
    end,
    function()
      C.ship.paused = false
      return 5
    end,
    function()
      local scenes = call("journey", "player")
      expect(kinds() == "garden ship landing landing edge", "the whole journey in its order", kinds())
      expect(scenes[3] and scenes[3].surface == C.vulcanus and near(scenes[3], {x = 12, y = 7}, 1), "the first steps, not the later ones",
        serpent.line(scenes[3], {nocode = true}))
      expect(scenes[4] and scenes[4].surface == C.gleba and near(scenes[4], {x = 30, y = -20}, 6), "where the pod came down",
        scenes[4] and scenes[4].x, scenes[4] and scenes[4].y)
      expect(scenes[2] and scenes[2].name == "Aurora" and scenes[5] and scenes[5].name == "Aurora", "the ship's name")

      -- With a garden dome aboard, the edge is where the tree grew.
      local tiles, ship = {}, C.ship.surface
      for x = 14, 26 do for y = -6, 6 do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end end
      ship.set_tiles(tiles)
      local dome = assert(ship.create_entity{name = "solarpunk-garden-dome", position = {20.5, 0.5}, force = "player", raise_built = true}, "no dome")
      scenes = call("journey", "player")
      C.dome = dome.position
      expect(#scenes == 5 and near(scenes[5], dome.position, 0.1), "the edge looks at the dome", scenes[5] and scenes[5].x, scenes[5] and scenes[5].y)
      expect(not near(scenes[2], dome.position, 5), "the first ship at its middle", scenes[2].x, scenes[2].y)
      C.player.zoom = 1.1
      sit()
      return 61
    end,
    function()
      -- Night on one planet, and a clock that stands still on the other.
      C.vulcanus.daytime, C.gleba.daytime, C.gleba.freeze_daytime = 0.45, 0.5, true
      C.before, C.seen, C.began, C.clocks = now(), nil, game.tick, clocks()
      press()
      expect(part("window"), "a window for other places")
      return 1
    end,
    watch,
    function()
      local want = {{"garden"}, {"ship", C.ship.surface}, {"landing", C.vulcanus}, {"landing", C.gleba}, {"edge", C.ship.surface}, {"home"}}
      expect(#C.seen == #want, "scenes", #C.seen)
      for i, scene in ipairs(C.seen) do
        local where = want[i][2]
        expect(scene.title[1] == "solarpunk.look-back-" .. want[i][1], "scene", i, serpent.line(scene.title))
        expect((scene.away or nil) == (where and where.index), "scene", i, "on its surface", scene.away, where and where.index)
        if where then expect(not near(scene.from, scene.to, 3), "scene", i, "moves", serpent.line(scene.from), serpent.line(scene.to)) end
      end
      expect(near(C.seen[5].to, C.dome, 1.5), "the edge ends on the dome", serpent.line(C.seen[5].to))
      expect(math.abs(C.ended - C.began - (FADE + 5 * 300 + STAY + RETURN)) <= 3, "lasts", C.ended - C.began)
      same("after the journey")
      expect(clocks_went_on(C.clocks, "after the journey") >= 5, "all clocks looked at")

      -- A planet deleted during a film, the ship scrapped before it.
      C.ship.destroy(1)
      return 31
    end,
    function()
      expect(not C.ship.valid or C.ship.scheduled_for_deletion > 0, "the ship is scrapped")
      expect(kinds() == "garden ship-later landing landing", "without it", kinds())
      sit_anew()
      return 61
    end,
    function()
      C.player.zoom = 1.1
      C.before = now()
      press()
      return FADE + 600 + 100
    end,
    function()
      expect(title()[1] == "solarpunk.look-back-landing" and part("window").visible, "on Vulcanus")
      game.delete_surface(C.gleba)
      game.delete_surface(C.vulcanus)
      return 40
    end,
    function()
      expect(state().film, "the film goes on")
      return 300
    end,
    function()
      expect(part("shade").visible and title() == "" and not part("window").visible, "dark where a planet was", serpent.line(title()))
      return 1
    end,
    watch,
    function()
      same("after a planet went")
      expect(kinds() == "garden ship-later", "what is gone is left out", kinds())
      return 1
    end,

    -- A game from before the mod remembered anything.
    function()
      C.vulcanus = game.planets.vulcanus.create_surface()
      C.vulcanus.request_to_generate_chunks({0, 0}, 3)
      C.vulcanus.force_generate_chunk_requests()
      return 2
    end,
    function()
      local at = C.vulcanus.find_non_colliding_position("steel-chest", {20, 20}, 60, 1)
      local chest = put("steel-chest", at.x, at.y, nil, C.vulcanus)
      call("look_anew")
      local scenes = call("journey", "player")
      expect(#scenes == 3 and scenes[1].kind == "garden", "from before", kinds())
      for _, scene in pairs(scenes) do
        expect(not scene.tick, "without the hour", scene.kind, scene.tick)
        if scene.kind == "landing" then expect(near(scene, chest.position, 1), "a landing where something was built") end
      end
      return 1
    end,
  }
  return tests
end
