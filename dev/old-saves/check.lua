-- What must hold when today's mod opens the save, and after it has run on. t: ticks since it was first opened.
local P = "solarpunk-"
local AGAIN = 600 -- dev/check.py saves here with today's mod, and goes on from that save, as a player would

-- What updates are known to do, and why that is no fault.
local LOSES_FLUID = -- the engine empties machines with a fixed recipe on any change of version
{
  [P .. "restoration-port"] = true, [P .. "rainwater-collector"] = true, [P .. "sprinkler"] = true,
}
-- Until 0.0.25 everyone could make these from the start. Now they wait for Gardening, unless the force has made garden grass.
local WAITS_FOR_GARDENING = {[P .. "garden-grass"] = true, [P .. "seed-bomb"] = true}
-- The end of the journey, in a save from before 0.26.0: the first ship is the oldest that still flies, a dome aboard it grows a tree with
-- whatever engines it has, and whoever sits under a tree gets a film of what the mod found.
local TREE, DOME, BENCH = "solarpunk-journey-tree", "solarpunk-garden-dome", "solarpunk-timber-bench"
local ending = {}
function ending.begin(expect, e)
  -- These saves were made without a player, and the mod only looks for the ships of forces that have any.
  if helpers.compare_versions(storage.saved_by, "0.22.0") < 0 then remote.call("solarpunk-journey", "look_anew") end
  local first
  for _, place in pairs(remote.call("solarpunk-journey", "of", "player")) do if place.kind == "ship" then first = place end end
  if e.ship then
    expect(first and first.surface == e.ship and first.first, "the first ship is", first and first.name)
    local tiles = {}
    for x = 16, 40 do for y = -14, 14 do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end end
    e.ship.set_tiles(tiles)
    local dome = e.ship.create_entity{name = DOME, position = {24.5, 0.5}, force = "player", raise_built = true}
    e.ship.create_entity{name = "electric-energy-interface", position = {34, 0}, force = "player"}
    e.ship.create_entity{name = "substation", position = {31, 0}, force = "player"}
    game.forces.player.recipes[TREE].enabled = true
    for _, part in pairs(prototypes.recipe[TREE].ingredients) do
      if part.type == "fluid" then dome.set_fluid(1, {name = part.name, amount = part.amount}) else dome.insert{name = part.name, count = part.amount} end
    end
    storage.dome = dome
  end
  local evening, player = game.create_surface("evening", {width = 64, height = 64}), game.connected_players[1]
  evening.generate_with_lab_tiles = true
  evening.request_to_generate_chunks({0, 0}, 1)
  evening.force_generate_chunk_requests()
  evening.freeze_daytime = true
  evening.create_entity{name = TREE, position = {0.5, 0.5}, force = "player", raise_built = true}
  storage.bench = evening.create_entity{name = BENCH, position = {0, 6.5}, direction = defines.direction.south, force = "player", raise_built = true}
  if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
  player.teleport({0, 9}, evening)
  if not player.character then player.create_character() end
end
function ending.sit(expect) remote.call("solarpunk-timber-bench", "sit", game.connected_players[1], storage.bench) end
function ending.press(expect)
  local player = game.connected_players[1]
  expect(remote.call("solarpunk-look-back", "state", player.index).asked, "an old save has nothing to look back at")
  remote.call("solarpunk-look-back", "press", player.index)
  local film = remote.call("solarpunk-look-back", "state", player.index).film
  expect(film and #film.scenes >= 2, "no film of an old save")
  for _, scene in pairs(film and film.scenes or {}) do
    expect(not scene.tick or helpers.compare_versions(storage.saved_by, "0.22.0") >= 0, "the film knows an hour that nobody wrote down:", scene.kind)
  end
  storage.film_ends = film and film.ends
end
function ending.over(expect)
  local player = game.connected_players[1]
  expect(storage.film_ends and game.tick > storage.film_ends and not remote.call("solarpunk-look-back", "state", player.index).film, "the film of an old save hasn't ended")
  expect(player.controller_type == defines.controllers.character and player.vehicle, "after the film nobody sits on the bench")
  if storage.dome then expect(storage.dome.is_crafting() and storage.dome.crafting_progress > 0.05, "no tree grows aboard an old ship:", storage.dome.crafting_progress, storage.dome.status) end
end

-- Until 0.7.0 a canopy's variation was its vine, 1 to 4. Now each vine has four stages, and old ones keep their look, the third.
local function old_canopy(variation) return (variation - 1) * 4 + 3 end
-- Until 0.19.0 the wave that rocks the sun lilies ran wrong from north to south. Each lily gets its place in the new one. Releases
-- from before there were any lack the file, and load this one too when they build their save.
local _, swell = pcall(require, "__solarpunk__.prototypes.base.swell")
-- Until 0.12.0 solar furnaces had two module slots. Each is swapped for one with a single slot, so it gets a new number.
local SWAPPED = P .. "solar-furnace"
-- Until 0.25.0 steam thrusters had a fifth of the push they have now. Those that stand keep it, under another name.
local ENGINE = "steam-thruster"
local NEVER_MADE_GRASS = {newcomer = true, enemy = true, neutral = true, veteran = true, ["made fences"] = true, ["made refined concrete"] = true}

local function waits(force, recipe) return NEVER_MADE_GRASS[force] and storage.saved_by == "0.0.25" and WAITS_FOR_GARDENING[recipe] end

local function made(force, item)
  local count = 0
  for _, s in pairs(game.surfaces) do
    local statistics = force.get_item_production_statistics(s)
    for quality in pairs(prototypes.quality) do count = count + statistics.get_input_count{name = item, quality = quality} end
  end
  return count
end

return function(t, look)
  local before, e = storage.before, storage.e
  local function expect(ok, ...)
    storage.checks = (storage.checks or 0) + 1
    if ok then return end
    storage.failed = (storage.failed or 0) + 1
    if storage.failed <= 40 then look.say("FAIL", ...) end
  end
  local function none_fewer(when, was, now)
    for k, v in pairs(was) do expect((now[k] or 0) >= v, when .. ":", k, "was", v, "is", now[k] or 0) end
  end
  local function knowledge(when)
    local now = look.forces()
    for name, force in pairs(before.forces) do
      for kind, list in pairs(force) do for k in pairs(list) do
        -- Since 0.22.0 five technologies open several things that had a step each. What counts is that all of those stay open.
        if kind == "techs" and not prototypes.technology[k] and prototypes.recipe[k] then goto continue end
        if (prototypes.recipe[k] or prototypes.technology[k]) and not waits(name, k) then expect(now[name][kind][k], when .. ":", name, "lost", kind, k) end
        if k:find("^solarpunk") then expect(prototypes.recipe[k] or prototypes.technology[k], when .. ": no longer exists:", k) end
        ::continue::
      end end
      -- Since 0.22.0 Gardening gives saplings with Space Age too: whoever has it gets them, without researching it again.
      local from_wood = game.forces[name].recipes[P .. "sapling-from-wood"]
      expect(not from_wood or from_wood.enabled == game.forces[name].technologies[P .. "gardening"].researched, when .. ":", name, "and saplings from wood")
    end
    -- Since 0.22.0 the mod remembers a force's first places. In an older save it looks once, and doesn't know the hours.
    local places = {}
    for _, place in pairs(remote.call("solarpunk-journey", "of", "player")) do places[place.kind] = place end
    for _, kind in pairs{"garden", "turbine"} do
      expect(places[kind], when .. ": doesn't know the first", kind)
      expect(places[kind] and (not places[kind].tick or helpers.compare_versions(storage.saved_by, "0.22.0") >= 0), when .. ": knows the hour of the first", kind)
    end
  end

  -- A free step that is newer than the save is open for whoever has made what it waits for, however long ago, and for nobody else. In saves
  -- from before 0.17.0, which had no steps, the technologies of that time open those that have any (prototypes/steps.lua). What costs science
  -- is open for whoever had some of what it opens, and for nobody else.
  local function steps(when)
    local open, stepless = {}, helpers.compare_versions(storage.saved_by, "0.17.0") < 0
    for name, was in pairs(prototypes.mod_data["solarpunk-steps"].data) do
      local technology = prototypes.technology[name]
      local trigger = technology.research_trigger
      if not storage.technologies[name] and trigger and trigger.type == "craft-item" then
        for _, force in pairs(game.forces) do
          local due = made(force, trigger.item.name) >= trigger.count
          for _, first in pairs(force.technologies[name].prerequisites) do due = due and first.researched end
          local is = force.technologies[name].researched
          expect(is or not due, when .. ":", name, "is still shut for", force.name)
          expect(due or not is or stepless and not was.since, when .. ":", name, "opened early for", force.name)
          if is then open[force.name] = (open[force.name] or 0) + 1 end
        end
      end
    end
    look.say(when .. ":", "new steps that are open", serpent.line(open))
    local given = {}
    for name, technology in pairs(prototypes.technology) do
      if name:find("^solarpunk") and #technology.research_unit_ingredients > 0 then
        for _, force in pairs(game.forces) do
          local had, was = false, before.forces[force.name]
          for _, effect in pairs(technology.effects) do had = had or effect.type == "unlock-recipe" and effect.recipe:find("^solarpunk") and was.recipes[effect.recipe] and not waits(force.name, effect.recipe) end
          local is = force.technologies[name].researched
          expect(is or not had, when .. ":", name, "was lost by", force.name)
          expect(had or stepless or not is or was.techs[name], when .. ":", name, "was given to", force.name, "for nothing")
          if is and not was.techs[name] then given[force.name] = (given[force.name] or 0) + 1 end
        end
      end
    end
    look.say(when .. ":", "technologies kept under another name", serpent.line(given))
    -- One that the save already had waits for the next thing made, as it did: no update opens a heap of them at once.
    expect(stepless or #storage.waiting > 0, when .. ": no older step waits")
    for _, name in pairs(storage.waiting) do expect(not (prototypes.technology[name] and game.forces.veteran.technologies[name].researched), when .. ":", name, "waited, and the update opened it") end
    for _, force in pairs(game.forces) do -- what an update adds to a step that was open already
      for name, technology in pairs(force.technologies) do
        for _, effect in pairs(technology.researched and name:find("^solarpunk") and technology.prototype.effects or {}) do
          if effect.type == "unlock-recipe" then expect(force.recipes[effect.recipe].enabled, when .. ":", name, "is open for", force.name, "without", effect.recipe) end
        end
      end
    end
  end

  if t == 0 then
    look.say("saved by", storage.saved_by, "opened by", script.active_mods.solarpunk)
    if helpers.compare_versions(storage.saved_by, "0.25.0") < 0 then
      for _, was in pairs(before.buildings) do if was.name:match("/(.*)") == P .. ENGINE then was.name = was.name .. "-early" end end
      local counts = {}
      for name, count in pairs(before.counts) do counts[name:match("/(.*)") == P .. ENGINE and name .. "-early" or name] = count end
      before.counts = counts
    end
    none_fewer("on opening", before.counts, look.counts())
    none_fewer("on opening", before.tiles, look.tiles())
    local now = look.buildings()
    local swapped = {}
    for id, is in pairs(now) do if not before.buildings[id] and is.name:match("/(.*)") == SWAPPED then swapped[#swapped + 1] = id end end
    if not e.furnace.valid then e.furnace = game.surfaces.nauvis.find_entities_filtered{name = SWAPPED, position = {-140, 40}, radius = 2}[1] end
    local rocks = {} -- the variation each lily should have, by its number
    if helpers.compare_versions(storage.saved_by, "0.19.0") < 0 then
      for _, s in pairs(game.surfaces) do for _, lily in pairs(s.find_entities_filtered{name = P .. "sun-lily"}) do rocks[lily.unit_number] = swell.variation(lily.position) end end
    end
    for id, was in pairs(before.buildings) do
      local is = now[id]
      if not is and was.name:match("/(.*)") == SWAPPED then
        for k, other in pairs(swapped) do
          if now[other].name == was.name and now[other].items == was.items and now[other].direction == was.direction then is, swapped[k] = now[other], nil break end
        end
      end
      expect(is, "on opening: gone:", was.name)
      if was.name:find(P .. "timber-canopy", 1, true) and helpers.compare_versions(storage.saved_by, "0.7.0") < 0 then was.variation = old_canopy(was.variation) end
      if rocks[id] then was.variation = rocks[id] end
      for _, key in pairs(is and {"name", "direction", "variation", "items", "text"} or {}) do expect(is[key] == was[key], "on opening:", was.name, key, "was", was[key], "is", is[key]) end
      if is and not LOSES_FLUID[was.name:match("/(.*)")] then
        for fluid, amount in pairs(was.fluids) do expect((is.fluids[fluid] or 0) > amount * 0.95 - 5, "on opening:", was.name, "had", amount, fluid, "has", is.fluids[fluid] or 0) end
      end
    end
    knowledge("on opening")
    steps("on opening")
    -- Rovers from before 0.15.0 had no sprayer.
    local slot = e.rover.valid and e.rover.get_inventory(defines.inventory.car_ammo)
    expect(slot and #slot == 1 and slot.can_insert{name = P .. "soil-tonic"}, "on opening: the rover has no sprayer")
    expect(e.rover.valid and e.rover.get_driver() and e.rover.get_item_count("wood") == 30, "on opening: the rover lost its driver or its cargo")
    local charge = e.rover.valid and e.rover.burner.remaining_burning_fuel or 0
    look.say("the rover's charge", charge)
    expect(charge > 1e6, "on opening: the rover lost its charge", charge)
    if slot then
      slot.insert{name = P .. "soil-tonic", count = 1}
      e.rover.get_driver().shooting_state = {state = defines.shooting.shooting_selected, position = {e.rover.position.x, e.rover.position.y + 8}}
    end
    if storage.washes then expect(before.slime.desert > 0 and before.slime.rest > 0 and before.slime.rest < 169, "on opening: a port half way through the slime", serpent.line(before.slime))
    else expect(e.resting.disabled_by_script and before.slime.desert == 25 and before.slime.rest == 169, "on opening: a port at rest among slime", serpent.line(before.slime)) end
    for name, m in pairs(storage.workshop) do expect(m.valid and m.get_recipe() and m.get_recipe().name == name, "on opening: a machine forgot its recipe", name) end
    if e.planned and helpers.compare_versions(storage.saved_by, "0.25.0") < 0 then
      local early = ENGINE .. "-early"
      local function ghosts(s, name) return s.count_entities_filtered{ghost_name = P .. name} end
      expect(ghosts(e.ship, early) == 1 and ghosts(e.ship, ENGINE) == 0, "on opening: the engine a ship lacks is another than the one it has")
      expect(ghosts(e.planned, early) == 0 and ghosts(e.planned, ENGINE) == 1, "on opening: a ship that is only planned gets an early engine")
      local engines, inside = 0, e.stock[1].get_blueprint_entities() or {}
      for _, one in pairs(inside) do if one.name == P .. early then engines = engines + 1 end end
      expect(engines == 1, "on opening: the blueprint of an old ship holds", serpent.line(inside))
      e.stock[1].build_blueprint{surface = e.planned, force = "player", position = {-4, 12.5}, raise_built = true}
      expect(ghosts(e.planned, early) == 0 and ghosts(e.planned, ENGINE) == 2, "on opening: a ship built from an old blueprint gets early engines")
    end
  elseif t == 60 then steps("after 1 s")
  elseif t == AGAIN then
    expect(e.rover.get_inventory(defines.inventory.car_ammo).get_item_count() == 0 or e.rover.get_inventory(defines.inventory.car_ammo)[1].ammo < 300, "after 10 s: the old rover sprays no tonic")
    game.server_save("again")
  elseif t == 5400 then
    local work = look.work()
    look.say("players", #game.players, "connected", #game.connected_players) look.say("before", serpent.line(before.work)) look.say("after 90 s", serpent.line(work))
    for _, key in pairs{"flights", "honey", "digested", "furnaces"} do expect(work[key] > before.work[key], "after 90 s: no more", key) end
    for _, key in pairs{"drones", "cables", "birds", "insects", "steam"} do if before.work[key] then expect(work[key] > 0, "after 90 s: no", key) end end
    expect(work.garden >= before.work.garden, "after 90 s: less garden")
    knowledge("after 90 s")
    if e.pond then
      local says = e.thirsty.custom_status.label[1]
      expect(says ~= "solarpunk.planter-needs-water" and says ~= "solarpunk.planter-no-water-yet", "after 90 s: the old pond waters no box:", says)
    end
    for _, box in pairs(game.surfaces.nauvis.find_entities_filtered{name = P .. "planter-box"}) do
      expect(#box.get_tooltip_fields() > 0, "after 90 s: an old planter box doesn't tell what it cleans", box.position)
    end
    storage.west, storage.east = nil, nil
    -- the blueprint made in the old version
    local s, stack = game.surfaces.nauvis, e.chest.get_inventory(1)[1]
    for _, tile in pairs{"grass-1"} do local tiles = {} for x = -40, 59 do for y = 160, 214 do tiles[#tiles + 1] = {name = tile, position = {x, y}} end end s.set_tiles(tiles) end
    local made = 0
    for _, ghost in pairs(stack.build_blueprint{surface = s, force = "player", position = {10, 188}, build_mode = defines.build_mode.forced}) do
      if ghost.valid and ghost.type == "entity-ghost" and select(2, ghost.silent_revive{raise_revive = true}) then made = made + 1 end
    end
    expect(made == storage.printed, "the old blueprint built", made, "of", storage.printed)
    for _, surface in pairs(game.surfaces) do surface.freeze_daytime, surface.daytime = true, 0.5 end
  elseif t == 7200 then
    expect(look.work().fireflies > 0, "at night: no fireflies")
    for _, surface in pairs(game.surfaces) do surface.daytime = 0 end
    remote.call("solarpunk-ambient-life", "watch", nil)
    ending.begin(expect, e)
  elseif t == 7260 then ending.sit(expect)
  elseif t == 7360 then ending.press(expect)
  elseif t == 10900 then ending.over(expect)
  elseif t == 11000 then
    expect(storage.west < -30 and storage.east > 30, "the train no longer goes to and fro:", storage.west, storage.east)
    none_fewer("after 3 minutes", before.counts, look.counts())
    local slime = look.slime()
    look.say("slime left", serpent.line(slime), "of", serpent.line(before.slime))
    expect(slime.desert < before.slime.desert, "after 3 minutes: a port at work washed no slime away")
    expect(slime.rest < before.slime.rest, "after 3 minutes: a port at rest never noticed the slime")
    for name, was in pairs(before.workshop) do
      if was.busy then expect(storage.workshop[name].products_finished > was.made, "after 3 minutes: never finished", name, "of which", was.made, "were made:", look.status(storage.workshop[name])) end
    end
    -- take everything away: what then is still there belongs to nothing
    storage.cleared = true
    -- --test-save plays with a player of its own, who draws insects and a stray: off to where nothing lives
    for _, player in pairs(game.players) do
      player.set_controller{type = defines.controllers.god}
      player.teleport({0, 0}, "workshop")
      remote.call("solarpunk-pets", "remove", player.index)
    end
    for _, animal in pairs{"cat", "dog"} do remote.call("solarpunk-pets", "remove", "old " .. animal) end
    for _, vehicle in pairs{e.rover, e.bicycle} do local driver = vehicle.valid and vehicle.get_driver() if driver then driver.destroy() end end
    -- the neutral ones are an abandoned workshop's, on land that was explored since; its solar panel and its dead are only hidden from lists
    for _, s in pairs(game.surfaces) do for _, x in pairs(s.find_entities_filtered{force = {"player", "neutral"}}) do
      if x.valid and x.name:find("^solarpunk") and prototypes.entity[x.name].mineable_properties.minable and (not x.prototype.hidden or x.type == "car" or x.type == "character-corpse" or x.name == P .. "old-solar-panel") then x.destroy{raise_destroy = true}
      elseif x.valid and x.name == "character" then x.destroy() end
    end end
  elseif t == 13400 then
    local on, loose = look.drawn()
    for what, list in pairs{["a drawing on"] = on, ["a drawing"] = loose, ["an entity"] = look.counts()} do
      for k, n in pairs(list) do expect(false, "all was taken away, but there is still", what, k, n) end
    end
    look.say(storage.failed and "FAILED" or "PASS", "old-saves (" .. storage.checks .. " checks, " .. (storage.failed or 0) .. " failed)")
    script.finish_test(not storage.failed)
  end
end
