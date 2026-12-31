-- Everything that other mods and players can do to our buildings, in no order: build, clone, move, turn, upgrade, mine, kill and
-- destroy them, paint them and change their looks, order robots about, change the ground under them, delete chunks and whole surfaces, merge and delete forces.
-- Checks that no script of ours stops the game with an error, and that no hidden part is left without its building. The map's seed sets the order, so
-- `python dev/check.py tests rough-play --seed random` plays another game each time.
return function(say, expect, lab_surface)
  local names, tiles = {}, {}
  for name, item in pairs(prototypes.item) do
    if name:find("^solarpunk%-") then
      if item.place_result then names[#names + 1] = item.place_result.name end
      if item.place_as_tile_result then tiles[#tiles + 1] = item.place_as_tile_result.result.name end
    end
  end
  table.sort(names)
  table.sort(tiles)
  for _, name in pairs{"water", "grass-1", "sand-1", "dirt-1"} do tiles[#tiles + 1] = name end
  local qualities = {}
  for name in pairs(prototypes.quality) do if name ~= "quality-unknown" then qualities[#qualities + 1] = name end end
  table.sort(qualities)
  local ours = {}
  for name in pairs(prototypes.entity) do if name:find("^solarpunk%-") then ours[#ours + 1] = name end end

  local PARTS =
  {
    ["solarpunk-wind-pole-rotor"] = "solarpunk-wind-pole",
    ["solarpunk-charging-post-power"] = "solarpunk-charging-post",
    ["solarpunk-charging-post-hum"] = "solarpunk-charging-post",
    ["solarpunk-quick-charging-post-power"] = "solarpunk-quick-charging-post",
    ["solarpunk-quick-charging-post-hum"] = "solarpunk-quick-charging-post",
    ["solarpunk-sunflower-tracker-power"] = "solarpunk-sunflower-tracker",
    ["solarpunk-sunflower-tracker-cone"] = "solarpunk-sunflower-tracker",
    ["solarpunk-planter-box-water"] = "solarpunk-planter-box",
    ["solarpunk-sun-lily-power"] = "solarpunk-sun-lily",
    ["solarpunk-sun-lily-pole"] = "solarpunk-sun-lily",
    ["solarpunk-journey-tree-gift"] = "solarpunk-journey-tree",
  }
  local random, pick = math.random, function(list) return list[math.random(#list)] end
  local ROUNDS, SIZE = 2500, 40
  local surfaces, counts, round, made = {}, {}, 0, 0
  local function add_surface()
    made = made + 1
    local s = lab_surface("rough-" .. made)
    s.daytime, s.freeze_daytime = random(), false
    s.create_entity{name = "electric-energy-interface", position = {0, 0}, force = "player"}
    s.create_entity{name = "substation", position = {3, 0}, force = "player"}
    surfaces[#surfaces + 1] = s
  end
  local function force() return random(5) == 1 and (game.forces["rough"] or game.create_force("rough")) or game.forces.player end
  local function place() return {random(-SIZE, SIZE), random(-SIZE, SIZE)} end
  local function area(size)
    local p = place()
    return {{p[1], p[2]}, {p[1] + random(size), p[2] + random(size)}}
  end
  local function any(s)
    local found = s.find_entities_filtered{name = names, position = place(), radius = 20}
    return found[1] and pick(found)
  end

  local deeds
  deeds =
  {
    build = function(s)
      for _ = 1, 6 do
        local name = pick(names)
        s.create_entity{name = name, position = place(), direction = random(0, 3) * 4, force = force(), quality = pick(qualities), raise_built = random(8) > 1}
      end
    end,
    ghost = function(s)
      local ghost = s.create_entity{name = "entity-ghost", inner_name = pick(names), position = place(), force = "player", raise_built = true}
      if ghost and random(2) == 1 then ghost.revive{raise_revive = true} end
    end,
    ground = function(s)
      local a, name, list = area(12), pick(tiles), {}
      for x = a[1][1], a[2][1] do for y = a[1][2], a[2][2] do list[#list + 1] = {name = name, position = {x, y}} end end
      s.set_tiles(list, true, random(2) == 1, true, random(2) == 1)
    end,
    clone = function(s)
      local a, to = area(25), place()
      local other = pick(surfaces)
      if other == s and math.abs(to[1] - a[1][1]) <= 36 and math.abs(to[2] - a[1][2]) <= 36 then return end -- the game refuses an overlap, of buildings at the edge too
      s.clone_area{source_area = a, destination_area = {to, {to[1] + a[2][1] - a[1][1], to[2] + a[2][2] - a[1][2]}}, destination_surface = other,
        clear_destination_entities = random(2) == 1, expand_map = random(4) == 1}
    end,
    move = function(s)
      local e = any(s)
      if e then e.teleport(place(), random(4) == 1 and e.type == "car" and pick(surfaces) or nil, true) end
    end,
    turn = function(s) local e = any(s) if e and e.supports_direction then e.rotate{by_player = nil, raise_event = true} end end,
    upgrade = function(s)
      local e = any(s)
      if e then s.create_entity{name = e.name, position = e.position, direction = e.direction, force = e.force, quality = pick(qualities), fast_replace = true, raise_built = true} end
    end,
    orders = function(s)
      local e = any(s)
      if not e then return end
      if random(2) == 1 then
        e.order_upgrade{target = {name = e.name, quality = pick(qualities)}, force = e.force}
        return
      end
      e.order_deconstruction(e.force)
      if random(2) == 1 then e.cancel_deconstruction(e.force) end
    end,
    paint = function(s)
      for _, e in pairs(s.find_entities_filtered{type = {"wall", "gate", "entity-ghost"}, area = area(12)}) do
        if e.valid then remote.call("solarpunk-paint-brush", "paint", e, random(4) > 1 and pick{"red", "blue", "white"} or nil) end
      end
    end,
    look = function(s)
      for _, e in pairs(s.find_entities_filtered{type = {"simple-entity-with-owner", "entity-ghost"}, area = area(25)}) do
        if e.valid and remote.call("solarpunk-bench-look", "get", e) then remote.call("solarpunk-bench-look", "set", e, random(6)) end
      end
    end,
    mine = function(s)
      local e, inventory = any(s), game.create_inventory(50)
      if e then e.mine{inventory = inventory, force = true, raise_destroyed = random(2) == 1} end
      inventory.destroy()
    end,
    kill = function(s) local e = any(s) if e and e.destructible and e.health then e.die() end end,
    destroy = function(s) local e = any(s) if e then e.destroy{raise_destroy = random(2) == 1} end end,
    force = function(s) local e = any(s) if e then e.force = force() end end,
    smoke = function(s) s.pollute(place(), random(2000)) end,
    parts = function(s) -- a mod that clears an area takes hidden parts too
      for _, e in pairs(s.find_entities_filtered{name = ours, area = area(8)}) do if e.valid then e.destroy() end end
    end,
    chunk = function(s) if random(6) == 1 then s.delete_chunk{random(-1, 1), random(-1, 1)} s.request_to_generate_chunks({0, 0}, 3) end end,
    clear = function(s) if random(25) == 1 then s.clear() s.request_to_generate_chunks({0, 0}, 3) end end,
    surface = function(s)
      if random(20) > 1 then return end
      if #surfaces > 2 then
        local i = random(#surfaces)
        game.delete_surface(surfaces[i])
        table.remove(surfaces, i)
      end
      add_surface()
    end,
    forces = function()
      if random(10) == 1 and game.forces["rough"] then game.merge_forces("rough", "player") end
    end,
    fluid = function(s)
      local e = any(s)
      if e and e.type == "assembling-machine" then e.insert_fluid{name = "water", amount = 200} end
    end,
  }
  local kinds = {}
  for kind in pairs(deeds) do kinds[#kinds + 1] = kind end
  table.sort(kinds)

  return {["rough-play"] = {
    function()
      for _ = 1, 3 do add_surface() end
      return 5
    end,
    function()
      round = round + 1
      surfaces[#surfaces].daytime = random()
      for _ = 1, 3 do
        local s, kind = pick(surfaces), random(3) == 1 and "build" or pick(kinds)
        if s.valid then
          counts[kind] = (counts[kind] or 0) + 1
          deeds[kind](s)
        end
      end
      return random(12), round < ROUNDS
    end,
    function()
      say("deeds:", serpent.line(counts))
      return 1200
    end,
    function() -- no hidden part, and no pool, without its building
      for name, owner in pairs(PARTS) do
        for _, s in pairs(prototypes.entity[name] and surfaces or {}) do -- some only exist with Space Age
          for _, part in pairs(s.valid and s.find_entities_filtered{name = name} or {}) do
            local at = {position = part.position, radius = 0.1} -- several may share a place, as a script may build on top of another
            at.name = owner
            local owners = s.count_entities_filtered(at)
            at.name = name
            expect(owners >= s.count_entities_filtered(at), "a stray part:", name, serpent.line(part.position), owners)
          end
        end
      end
      for _, foot in pairs{"", "-stone", "-grown"} do -- the legs of an arch stand beside its middle
        local arch = "solarpunk-hedge-arch" .. foot
        for _, side in pairs{"west", "east", "north", "south"} do
          for _, s in pairs(surfaces) do
            for _, leg in pairs(s.valid and s.find_entities_filtered{name = arch .. "-leg-" .. side} or {}) do
              expect(s.count_entities_filtered{name = arch, position = leg.position, radius = 1.6} > 0, "a stray leg:", leg.name, serpent.line(leg.position))
            end
          end
        end
      end
      for _, s in pairs(surfaces) do
        for _, tile in pairs(s.valid and s.find_tiles_filtered{name = "solarpunk-restoration-port-pool"} or {}) do
          expect(s.count_entities_filtered{name = "solarpunk-restoration-port", position = {tile.position.x + 0.5, tile.position.y + 0.5}, radius = 4} > 0,
            "a stray pool", serpent.line(tile.position))
        end
      end
      return 1
    end,
    function()
      for _, s in pairs(surfaces) do if s.valid then game.delete_surface(s) end end
      return 600
    end,
    function() expect(round == ROUNDS, "played to the end") end,
  }}
end
