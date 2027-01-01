-- The factory. Written for every release since 0.0.25: what that release does not have is left out.
-- Most of it comes from the old-save test that was run by hand for 0.0.27.
local look = require("look")
local P = "solarpunk-"
local N, E, S, W = defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west
local build = {}

local function fill(s, x0, y0, x1, y1, name, raise)
  local t = {}
  for x = x0, x1 - 1 do for y = y0, y1 - 1 do t[#t + 1] = {name = name, position = {x, y}} end end
  s.set_tiles(t, true, false, true, raise or false)
end

-- Gives nothing where the old release has no such thing, or where it can't stand.
local function put(s, name, x, y, extra)
  if not prototypes.entity[name] then return end
  local d = {name = name, position = {x, y}, force = "player", raise_built = true}
  for k, v in pairs(extra or {}) do d[k] = v end
  local ok, e = pcall(s.create_entity, d)
  return ok and e or nil
end

local function clear(s, r) for _, e in pairs(s.find_entities{{-r, -r}, {r, r}}) do e.destroy() end end

-- All that can be placed or laid, in each direction.
local function one_of_each(s)
  local i = 0
  for name, item in pairs(prototypes.item) do
    if name:find("^solarpunk") then
      local x, y = -240 + i % 24 * 20, -200 + math.floor(i / 24) * 20
      local place, tile = item.place_result, item.place_as_tile_result
      if place or tile then i = i + 1 end
      if place then
        if name:find("lily") then fill(s, x - 5, y - 5, x + 15, y + 15, "water") end
        for k, way in ipairs{N, E, S, W} do
          if k == 1 or place.type == "simple-entity-with-owner" or place.type == "assembling-machine" and k == 2 then
            put(s, place.name, x + (k - 1) % 2 * 8, y + math.floor((k - 1) / 2) * 8, {direction = way})
          end
        end
      elseif tile then fill(s, x, y, x + 6, y + 6, tile.result.name, true) end
    end
  end
  put(s, "electric-energy-interface", 0, -60)
  for x = -250, 250, 17 do for y = -212, -100, 17 do put(s, "substation", x + 12.5, y + 12.5, {raise_built = false}) end end
  for x = -250, 250, 17 do put(s, "substation", x, -64) put(s, "substation", x, -80) end
end

-- A recipe that only one planet allows needs a surface like it. Anywhere else a script can still set it, as no player can, but the game takes it
-- away when it opens the save with another version of the mod (seen in 2.1.28).
local function hall(s, name, recipe)
  local wants
  for _, c in pairs(recipe.surface_conditions or {}) do
    local has = s.get_property(c.property)
    if has < c.min or has > c.max then wants = wants or {} wants[c.property] = c.min end
  end
  if not wants then return s end
  local own = game.create_surface("workshop-" .. name)
  own.generate_with_lab_tiles = true
  for property, value in pairs(wants) do own.set_property(property, value) end
  own.request_to_generate_chunks({0, 0}, 1) own.force_generate_chunk_requests()
  put(own, "electric-energy-interface", 0, -10) put(own, "substation", 0, -6)
  return own
end

-- Every recipe of ours that a vanilla machine or our own workbench can make, under way.
local function workshop()
  local s = game.create_surface("workshop")
  s.generate_with_lab_tiles = true
  s.request_to_generate_chunks({0, 0}, 4) s.force_generate_chunk_requests()
  put(s, "electric-energy-interface", 0, -20)
  for x = -48, 64, 16 do for y = -16, 80, 16 do put(s, "substation", x, y) end end
  storage.workshop = {}
  local i = 0
  for name, recipe in pairs(prototypes.recipe) do
    if name:find("^solarpunk") and not name:find("barrel") and not recipe.hidden then
      local where = hall(s, name, recipe)
      for _, machine in ipairs{"assembling-machine-3", "chemical-plant", "oil-refinery", P .. "retrofit-workbench", "foundry"} do
        local x, y = -44 + i % 12 * 8 + 0.5, -8 + math.floor(i / 12) * 8 + 0.5
        if where ~= s then x, y = 0.5, 0.5 end
        local m = put(where, machine, x, y)
        if m and pcall(m.set_recipe, name) and m.get_recipe() then
          for _, x in pairs(recipe.ingredients) do
            if x.type == "item" then m.insert{name = x.name, count = x.amount * 3} else m.insert_fluid{name = x.name, amount = x.amount * 3} end
          end
          storage.workshop[name] = m
          if where == s then i = i + 1 end
          break
        elseif m then m.destroy() end
      end
    end
  end
end

local function research(force, technology)
  for _, before in pairs(technology.prerequisites) do if not before.researched then research(force, before) end end
  technology.researched = true
end

-- One force for each technology of ours, with only what that needs, and one that has done nothing. The hidden steps of 0.17.0 and
-- later (prototypes/steps.lua) get none: the game stops at 64 forces. The player's force has them all.
-- Since 0.31.0 there are still too many. Then those that another of ours needs go without, as few as will do: that one's force knows them too.
local MOST, LATER = 64, 2 -- forces, and how many more come after these: the newcomer and the veteran
local function forces(s)
  local steps = prototypes.mod_data["solarpunk-steps"]
  local names, needed = {}, {}
  for name, t in pairs(game.forces.player.technologies) do
    local mine = name:find("^solarpunk") ~= nil
    for _, effect in pairs(t.prototype.effects) do
      if effect.type == "unlock-recipe" and effect.recipe:find("^solarpunk") and not effect.recipe:find("barrel") then mine = true end
    end
    if mine and t.enabled and not (steps and t.prototype.hidden) then
      names[#names + 1] = name
      for before in pairs(t.prerequisites) do needed[before] = true end
    end
  end
  local makers = helpers.compare_versions(script.active_mods.solarpunk, "0.22.0") < 0 and 2 or 0
  local over = #names - (MOST - LATER - makers - #game.forces)
  for _, name in ipairs(names) do
    if over > 0 and needed[name] then
      over = over - 1
    else
      local force = game.create_force("knows " .. name)
      research(force, force.technologies[name])
      force.get_item_production_statistics(s).on_flow(P .. "garden-grass", 5)
    end
  end
  game.create_force("newcomer")
  for _, t in pairs(game.forces.player.technologies) do t.researched = true end
  game.forces.player.get_item_production_statistics(s).on_flow(P .. "garden-grass", 5)
end

-- A force that knows everything and made the game's own machines long ago, for steps that a later version adds. Machines make them:
-- the game doesn't count what a script writes into the statistics. The player's force knows as much, but never made any of these.
local function veteran()
  local s, force = game.surfaces.workshop, game.create_force("veteran")
  for _, t in pairs(force.technologies) do t.researched = true end
  put(s, "electric-energy-interface", 0, -46, {force = force}) put(s, "substation", 0, -40, {force = force})
  local ROWS = {-36.5, -32.5, -44.5} -- in reach of the substation
  for i, name in ipairs{"assembling-machine-1", "stone-furnace", "steel-furnace", "electric-furnace", "medium-electric-pole", "big-electric-pole", "solar-panel",
    P .. "planter-box", P .. "timber-canopy", P .. "garden-grass", "rocket-silo", "cargo-landing-pad"} do
    if prototypes.recipe[name] then
      local m = put(s, "assembling-machine-3", -6.5 + (i - 1) % 4 * 4, ROWS[math.ceil(i / 4)], {force = force})
      m.set_recipe(name)
      for _, x in pairs(prototypes.recipe[name].ingredients) do m.insert{name = x.name, count = x.amount} end
    end
  end
end

-- Two forces that made one thing each, as nobody else here: from 0.17.0 to 0.21.2 the gate opened without the boardwalk, and overgrown refined
-- concrete without the grass pavers. Each pair is one technology since 0.22.0, and whoever had one of a pair must keep it. Saves from then on
-- have no such pairs, and need the room: with 0.29.0's technologies these two would go past the game's 64 forces.
local function makers()
  if helpers.compare_versions(script.active_mods.solarpunk, "0.22.0") >= 0 then return end
  local s = game.surfaces.workshop
  for i, maker in ipairs{{"made fences", P .. "timber-fence", 5, {}}, {"made refined concrete", "refined-concrete", 1, {"concrete", P .. "gardening"}}} do
    local force, x = game.create_force(maker[1]), 30 + i * 20
    for _, name in pairs(maker[4]) do if force.technologies[name] then research(force, force.technologies[name]) end end
    if force.recipes[maker[2]] then
      force.recipes[maker[2]].enabled = true
      put(s, "electric-energy-interface", x, -46, {force = force}) put(s, "substation", x, -40, {force = force})
      local m = put(s, "assembling-machine-3", x - 4.5, -40.5, {force = force})
      m.set_recipe(maker[2])
      for _, part in pairs(prototypes.recipe[maker[2]].ingredients) do
        if part.type == "item" then m.insert{name = part.name, count = part.amount * maker[3]} else m.insert_fluid{name = part.name, amount = part.amount * maker[3]} end
      end
    end
  end
end

-- Shuts what the veteran's machines opened, all but what the new steps need. It has made what these steps wait for and researched
-- what comes first, but the game only looks when the next one is made: so it is in a game that had this mod added half way.
local function wait_again()
  local waiting, force = {}, game.forces.veteran
  local steps, made = prototypes.mod_data["solarpunk-steps"], force.get_item_production_statistics("workshop")
  for name in pairs(steps and steps.data or {}) do
    local trigger = prototypes.technology[name].research_trigger
    if name ~= P .. "solar-kiln" and trigger and trigger.type == "craft-item" and made.get_input_count(trigger.item.name) >= trigger.count then
      force.technologies[name].researched = false
      waiting[#waiting + 1] = name
    end
  end
  local more = true
  while more do -- and what comes after those, as in play
    more = false
    for name in pairs(steps and steps.data or {}) do
      local technology = force.technologies[name]
      for before, first in pairs(technology.researched and technology.prerequisites or {}) do
        if steps.data[before] and not first.researched then technology.researched, more = false, true end
      end
    end
  end
  return waiting
end

local function railway(s, e)
  for x = -80, 80, 2 do put(s, "straight-rail", x + 1, -51, {direction = E}) put(s, "straight-rail", x + 1, -41, {direction = E}) end
  e.parked = put(s, P .. "solar-locomotive", 0, -51, {direction = E}) put(s, P .. "charging-post", 0, -54)
  e.mover = put(s, P .. "solar-locomotive", -40, -41, {direction = E}) put(s, P .. "solar-locomotive", -47, -41, {direction = W})
  for x = 42, 50, 4 do put(s, P .. "charging-post", x, -44) end
  for x = -60, 60, 15 do put(s, "substation", x, -58) put(s, "substation", x, -47) end
  put(s, "train-stop", 53, -39, {direction = E}).backer_name = "a"
  put(s, "train-stop", -53, -43, {direction = W}).backer_name = "b"
end

local function desert(s, e)
  e.ports = {}
  for n, x in ipairs{-150, -90, -30} do -- the third stays dry
    fill(s, x - 25, 100, x + 25, 150, n == 2 and "dirt-3" or "sand-2")
    e.ports[n] = put(s, P .. "restoration-port", x, 125)
    put(s, "substation", x + 6, 125) put(s, "electric-energy-interface", x + 6, 131)
  end
  for k = 1, 8 do s.create_entity{name = "dead-grey-trunk", position = {-110 + k * 4, 108}} s.create_entity{name = "dry-tree", position = {-110 + k * 4, 142}} end
  if script.active_mods["space-age"] then e.ports[2].insert{name = "tree-seed", count = 40}
  else e.ports[2].insert{name = "wood", count = 40} e.ports[2].insert{name = P .. "seed-bomb", count = 20} end
end

-- Slime of old nests on the first port's desert, and all round a port on grassland that has nothing to do and rests.
-- Since 0.0.29 ports wash slime away, so that one is saved at work.
local function slime(s, e)
  local patches = {}
  for x = -170, -130, 10 do for y = 105, 145, 10 do patches[#patches + 1] = {name = "enemy-decal", position = {x, y}, amount = 1} end end
  e.resting = put(s, P .. "restoration-port", 200, 165)
  e.resting.insert_fluid{name = "water", amount = 1000}
  storage.washes = helpers.compare_versions(script.active_mods.solarpunk, "0.0.29") >= 0
  put(s, "substation", 206, 165) put(s, "electric-energy-interface", 206, 171)
  for x = 170, 230, 5 do for y = 135, 195, 5 do patches[#patches + 1] = {name = "enemy-decal-transparent", position = {x, y}, amount = 1} end end
  s.create_decoratives{check_collision = false, decoratives = patches}
end

local function garden(s, e)
  e.boxes = {}
  for k = 1, 6 do e.boxes[k] = put(s, P .. "planter-box", 60 + k * 14, 110) end
  put(s, P .. "rainwater-collector", 80, 130) put(s, P .. "planter-box", 82, 130) e.thirsty = put(s, P .. "planter-box", 100, 130)
  e.pond = put(s, P .. "garden-pond", 100, 123) -- up to 0.7.0 only there to look at
  e.sprinkler = put(s, P .. "sprinkler", 130, 130)
  for k = 0, 2 do put(s, P .. "planter-box", 126 + k * 4, 134) end
  put(s, "substation", 134, 128) put(s, "electric-energy-interface", 138, 128)
  fill(s, -30, 0, 30, 40, P .. "flower-carpet", true) fill(s, 30, 0, 45, 40, P .. "garden-grass", true)
  e.hive, e.hive2 = put(s, P .. "beehive", 0, 20), put(s, P .. "beehive", 12, 20)
  e.hive.insert(P .. "beeswax") e.hive2.insert(P .. "beeswax") put(s, P .. "beehive", -200, 60)
  for k = -4, 4 do put(s, P .. "wind-pole", k * 7, -6) end
  for k = 0, 9 do put(s, P .. "timber-bench", -28 + k * 6, 4, {direction = ({N, E, S, W})[k % 4 + 1]}) end
  for k = 0, 20 do if k ~= 10 then put(s, P .. "timber-fence", -20.5 + k, 34.5) end end
  e.gate = put(s, P .. "timber-fence-gate", -10.5, 34.5, {direction = N})
  put(s, P .. "timber-canopy", 22, 12) put(s, P .. "timber-canopy", -22, 26) put(s, P .. "beeswax-lantern", 3, 10) put(s, P .. "lamp-post-pole", -6, 12)
  if remote.interfaces["solarpunk-pets"] then
    for i, animal in pairs{"cat", "dog"} do
      remote.call("solarpunk-pets", "add", "old " .. animal, {animal = animal, coat = "ginger", surface = "nauvis", position = {x = i * 4, y = 16}})
    end
  end
end

local function machines(s, e)
  for k = 0, 5 do put(s, P .. "wind-turbine", -140 + k * 9, 0) put(s, P .. "timber-wind-turbine", -140 + k * 9, 12) put(s, P .. "sunflower-tracker", -140 + k * 4, 30) end
  e.furnace, e.kiln = put(s, P .. "solar-furnace", -140, 40), put(s, P .. "solar-kiln", -140, 50)
  e.furnace.insert{name = "iron-ore", count = 50} e.kiln.insert{name = "stone", count = 50}
  e.digester = put(s, P .. "biogas-digester", 60.5, 20.5) e.digester.insert{name = "wood", count = 50}
  put(s, "substation", 64, 14) put(s, "electric-energy-interface", 68, 12)
  put(s, P .. "biogas-generator", 80, 20).insert_fluid{name = P .. "biogas", amount = 100}
  put(s, "small-electric-pole", 84, 20)
  for k = 0, 5 do put(s, "radar", 90 + k * 4, 20) end
  for x = 87, 103, 8 do put(s, "medium-electric-pole", x, 17) end
  -- vehicles, with stand-ins for players
  local function rider(x, y) return s.create_entity{name = "character", position = {x, y}, force = "player"} end
  e.rover = put(s, P .. "solar-rover", 150, 0) e.rover.set_driver(rider(150, 3)) e.rover.insert{name = "wood", count = 30}
  put(s, P .. "solar-rover", 160, 0).burner.remaining_burning_fuel = 1000
  e.bicycle = put(s, P .. "bicycle-ridden", 150, 20) e.bicycle.set_driver(rider(150, 23)) e.bicycle.insert{name = "wood", count = 5}
  put(s, P .. "bicycle", 160, 20).insert{name = "wood", count = 7} put(s, P .. "bicycle-fallen", 170, 20)
  fill(s, 180, 40, 210, 70, "sand-1")
  if prototypes.item[P .. "soil-sprayer"] then e.gunner = rider(195, 38) e.gunner.insert{name = P .. "soil-sprayer", count = 1} end
end

local function planets(f, e)
  for _, planet in pairs{"aquilo", "vulcanus", "gleba", "fulgora"} do
    local s = game.planets[planet].create_surface() f.unlock_space_location(planet)
    s.request_to_generate_chunks({0, 0}, 2) s.force_generate_chunk_requests() clear(s, 45)
    s.freeze_daytime, s.daytime = true, 0
    fill(s, -30, -30, 30, 30, "refined-concrete")
    for k, n in ipairs{"sunflower-tracker", "solar-kiln", "solar-furnace", "biogas-digester", "biogas-generator", "beeswax-lantern", "timber-fence", "planter-box", "wind-turbine", "wind-pole"} do
      put(s, P .. n, -26 + (k - 1) % 5 * 11, -10 + math.floor((k - 1) / 5) * 12)
    end
    put(s, P .. "timber-fence", -25, 20) put(s, P .. "timber-fence-gate", -24, 20) put(s, P .. "timber-fence", -23, 20)
    if planet == "fulgora" then for x = -24, 24, 12 do put(s, "lightning-collector", x, -20) put(s, "lightning-collector", x, 24) end end
    fill(s, -10, 15, 0, 20, P .. "boardwalk")
  end
  local platform = f.create_space_platform{name = "steam", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
  platform.apply_starter_pack() fill(platform.surface, -14, -14, 15, 15, "space-platform-foundation")
  e.boiler = put(platform.surface, P .. "sun-boiler", -8.5, 8.5) e.boiler.insert_fluid{name = "water", amount = 200}
  if not put(platform.surface, P .. "steam-thruster", -6, 12.5) then put(platform.surface, P .. "steam-thruster", 0, 12.5) end
  if prototypes.entity[P .. "steam-thruster"] then -- the ship above lacks an engine, another is only planned, and there is a blueprint of the first
    local planned = f.create_space_platform{name = "planned", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
    planned.apply_starter_pack() fill(planned.surface, -14, -14, 15, 15, "space-platform-foundation")
    for _, s in pairs{platform.surface, planned.surface} do s.create_entity{name = "entity-ghost", inner_name = P .. "steam-thruster", position = {10, 12.5}, force = f} end
    e.ship, e.planned, e.stock = platform.surface, planned.surface, game.create_inventory(1)
    e.stock[1].set_stack("blueprint")
    e.stock[1].create_blueprint{surface = platform.surface, force = f, area = {{-7, 12}, {1, 15}}}
  end
end

local function setup()
  local s, f, e = game.surfaces.nauvis, game.forces.player, storage.e
  s.request_to_generate_chunks({0, 0}, 9) s.force_generate_chunk_requests() clear(s, 280)
  fill(s, -260, -220, 260, 220, "grass-1") s.destroy_decoratives{}
  s.freeze_daytime, s.daytime, s.peaceful_mode = true, 0, true
  game.map_settings.enemy_expansion.enabled = false
  forces(s) one_of_each(s) workshop() veteran() makers() railway(s, e) desert(s, e) slime(s, e) garden(s, e) machines(s, e)
  -- dirty air over grass and trees, and trees greyed by it in clean air
  for x = -255, -190, 5 do for y = 100, 215, 10 do
    local t = s.create_entity{name = "tree-01", position = {x, y}}
    if t and y < 130 then t.tree_gray_stage_index, t.tree_stage_index = 10, 3 end
  end end
  for x = -250, -210, 32 do s.pollute({x, 205}, 3000) end
  for i, sign in pairs(s.find_entities_filtered{type = "display-panel"}) do if sign.name:find("^solarpunk") then sign.display_panel_text = "Old sign " .. i end end
  e.chest = put(s, "steel-chest", 200, 20) e.chest.insert("blueprint")
  local stack = e.chest.get_inventory(1)[1]
  stack.create_blueprint{surface = s, force = "player", area = {{-31, -8}, {31, 40}}, always_include_tiles = true}
  storage.printed = #stack.get_blueprint_entities()
  put(s, "entity-ghost", 210, 20, {inner_name = P .. "planter-box"}) put(s, "entity-ghost", 215, 20, {inner_name = P .. "timber-bench", direction = E})
  if script.active_mods["space-age"] then planets(f, e) end
  remote.call("solarpunk-ambient-life", "watch", "nauvis", {0, 12})
end

-- Kept going from outside, before and after the update: supplies, and the vehicles.
function build.tend()
  local e, s = storage.e, game.surfaces.nauvis
  if prototypes.entity[P .. "planter-box-water"] then
    for _, box in pairs(e.boxes) do
      local tank = box.valid and s.find_entity(P .. "planter-box-water", box.position)
      if tank then tank.insert_fluid{name = "water", amount = 5} end
    end
  end
  e.digester.clear_fluid(1)
  if e.digester.get_item_count("wood") < 10 then e.digester.insert{name = "wood", count = 20} end
  if e.furnace.get_item_count("iron-ore") < 10 then e.furnace.insert{name = "iron-ore", count = 20} end
  if e.sprinkler then e.sprinkler.insert_fluid{name = "water", amount = 10} end
  for n = 1, 2 do e.ports[n].insert_fluid{name = "water", amount = 50} end
  if e.resting.valid then e.resting.insert_fluid{name = "water", amount = 50} end
  if e.parked.burner.remaining_burning_fuel > 30e6 then e.parked.burner.remaining_burning_fuel = 1e6 end
  e.rover.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.right}
  e.bicycle.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.left}
  e.gate.request_to_open("player", 200)
  if e.gunner and e.gunner.valid then
    e.gunner.shooting_state = {state = defines.shooting.shooting_selected, position = {190 + game.tick / 60 % 10, 48 + game.tick / 600 % 8}}
    if e.gunner.get_item_count(P .. "soil-tonic") < 3 then e.gunner.insert{name = P .. "soil-tonic", count = 5} end
  end
  -- the workshop's goods are taken away, or full machines would stop
  for _, m in pairs(storage.workshop) do
    if m.status == defines.entity_status.full_output then
      m.get_output_inventory().clear()
      for i = 1, table_size(m.get_fluid_contents()) + 1 do
        local ok, fluid = pcall(m.get_fluid, i)
        for _, product in pairs(ok and fluid and m.get_recipe().products or {}) do if product.name == fluid.name then m.clear_fluid(i) end end
      end
    end
  end
  local x = e.mover.position.x
  storage.west, storage.east = math.min(storage.west or x, x), math.max(storage.east or x, x)
end

function build.tick(tick)
  if tick == 0 then return end
  if tick == 1 then return setup() end
  if storage.saved_by then return end
  if tick % 60 == 0 then build.tend() end
  if tick == 100 then
    local train = storage.e.mover.train
    train.schedule = {current = 1, records = {{station = "a", wait_conditions = {{type = "time", ticks = 900}}}, {station = "b", wait_conditions = {{type = "time", ticks = 120}}}}}
    train.manual_mode = false
    storage.e.parked.burner.remaining_burning_fuel = 1e6
  end
  -- counted soon after the workshop started again: the save is written a few ticks later, and a craft that ends in between would look like lost goods
  if tick < 2400 or tick % 60 ~= (storage.restocked and 30 or 20) then return end
  local work = look.work()
  local ready = work.drones > 2 and work.cables > 0 and work.birds > 0 and work.insects > 0 and work.honey > 0 and work.digested > 0
    and (storage.washes or storage.e.resting.disabled_by_script)
  if tick > 20000 then look.say("FAIL not everything came to work in the old version:", serpent.line(work)) storage.saved_by = "none" return end
  if not ready then return end
  if not storage.rang then -- turn the benches and take some poles away: birds in the air are worth saving too
    storage.rang = tick
    for _, bench in pairs(game.surfaces.nauvis.find_entities_filtered{name = P .. "timber-bench"}) do bench.direction = (bench.direction + 4) % 16 end
    for k = -4, 4, 2 do local pole = game.surfaces.nauvis.find_entity(P .. "wind-pole", {k * 7, -6}) if pole then pole.destroy() end end
    return
  end
  -- Machines stand still after three rounds, so the workshop starts again now, to be caught at work.
  if not storage.restocked then
    storage.restocked = tick
    for name, m in pairs(storage.workshop) do
      m.get_output_inventory().clear()
      for _, x in pairs(prototypes.recipe[name].ingredients) do
        if x.type == "item" then m.insert{name = x.name, count = x.amount * 3} else m.insert_fluid{name = x.name, amount = x.amount * 3} end
      end
    end
    return
  end
  storage.waiting = wait_again()
  storage.before = {counts = look.counts(), tiles = look.tiles(), buildings = look.buildings(), forces = look.forces(), workshop = look.workshop(), work = work, slime = look.slime()}
  storage.technologies = {}
  for name in pairs(prototypes.technology) do storage.technologies[name] = true end
  storage.saved_by = script.active_mods.solarpunk
  look.say("saving", serpent.line(work), "buildings", table_size(storage.before.buildings), "recipes", table_size(storage.workshop), "forces", #game.forces, "steps that wait", serpent.line(storage.waiting))
  game.server_save("old")
end

return build
