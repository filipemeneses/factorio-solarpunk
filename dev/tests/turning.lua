-- Turning. The game refuses to turn any blueprint that holds a "not-rotatable" entity, so whatever looks the same from every side must not
-- be one: each of them is copied, turned and built here. And the rainwater collector's pipes really turn: which halves of its sides they stand
-- at, and that planter boxes beside it drink whichever way it faces.
return function(say, expect, lab_surface)
  local COLLECTOR, BOX = "solarpunk-rainwater-collector", "solarpunk-planter-box"
  local WAYS = {"north", "east", "south", "west"}
  local S, C = nil, {}

  -- They have one picture and a front, or pipes that are painted on.
  local FIXED =
  {
    ["solarpunk-garden-pond"] = true, ["solarpunk-restoration-port"] = true, ["solarpunk-sun-boiler"] = true,
    ["solarpunk-sun-lily"] = true, ["solarpunk-steam-thruster"] = true, -- as the game's own thruster
    ["solarpunk-garden-dome"] = true, -- its water pipes are painted on, north and south
  }

  -- Where a collector's pipes stand, as in its picture: which half of each side.
  local STAND =
  {
    north = "east high, north left, south left, west high", east = "east high, north right, south right, west high",
    south = "east low, north right, south right, west low", west = "east low, north left, south left, west low",
  }
  local MIRRORED = {north = "east", east = "south", south = "west", west = "north"} -- the picture that prototypes/base/rainwater-collector.lua takes

  -- The halves of a collector's sides where something with this name is joined to it.
  local function joined(collector, name)
    local spots, at = {}, collector.position
    for _, pipe in pairs(collector.get_fluid_box_pipe_connections(1)) do
      local other = pipe.target
      if other and other.name == name then
        local x, y = pipe.position.x - at.x, pipe.position.y - at.y
        local out_x, out_y = pipe.target_position.x - at.x, pipe.target_position.y - at.y
        if math.abs(out_x) > math.abs(out_y) then spots[#spots + 1] = (out_x < 0 and "west" or "east") .. (y < 0 and " high" or " low")
        else spots[#spots + 1] = (out_y < 0 and "north" or "south") .. (x < 0 and " left" or " right") end
      end
    end
    table.sort(spots)
    return table.concat(spots, ", ")
  end

  return {turning = {
    function()
      S = lab_surface("turning")
      S.request_to_generate_chunks({0, 0}, 5)
      S.force_generate_chunk_requests()
      local inventory, tried = game.create_inventory(1), 0
      for name, entity in pairs(prototypes.get_entity_filtered{{filter = "flag", flag = "not-rotatable"}}) do
        local box = entity.collision_box
        local square = math.abs((box.right_bottom.x - box.left_top.x) - (box.right_bottom.y - box.left_top.y)) < 0.01
        if name:find("^solarpunk") and not entity.hidden and not entity.hidden_in_factoriopedia then
          expect(FIXED[name] or not square, name, "stops every blueprint it is in from being turned")
        end
      end
      for _, name in ipairs({"sprinkler", "garden-clutter", "solar-canopy", "timber-canopy", "planter-box", "topiary", "rainwater-collector", "daisugi-grove",
        "retired-stone-furnace", "lava-figures", "journey-tree"}) do
        name = "solarpunk-" .. name
        if prototypes.entity[name] then
          local built = S.create_entity{name = name, position = {0, 0}, force = "player", raise_built = true}
          local paper = inventory[1]
          paper.set_stack("blueprint")
          paper.create_blueprint{surface = S, force = "player", area = {{-6, -6}, {6, 6}}}
          for _, way in ipairs(WAYS) do
            local ghosts = paper.build_blueprint{surface = S, force = "player", position = {40, 40}, direction = defines.direction[way], build_mode = defines.build_mode.forced}
            expect(#ghosts == 1, name, "in a blueprint turned", way, "gives", #ghosts, "ghosts")
            for _, ghost in pairs(ghosts) do
              local _, revived = ghost.revive{raise_revive = true}
              expect(revived and revived.name == name, name, way, "is built from its ghost")
              if revived then revived.destroy{raise_destroy = true} end
            end
            tried = tried + 1
          end
          built.destroy{raise_destroy = true}
        end
      end
      expect(tried >= 32, "only", tried, "tried")
      inventory.destroy()
    end,
    function() -- a pipe at each half of each side
      for i, way in ipairs(WAYS) do
        for _, mirrored in ipairs({false, true}) do
          local x, y = -60 + i * 16, mirrored and -40 or -60
          local function put(name, dx, dy) return S.create_entity{name = name, position = {x + dx, y + dy}, force = "player", raise_built = true} end
          local collector = S.create_entity{name = COLLECTOR, position = {x, y}, direction = defines.direction[way], force = "player", raise_built = true}
          collector.mirroring = mirrored
          expect(collector.direction == defines.direction[way] and collector.mirroring == mirrored, "a collector faces", way)
          local pipes = {}
          for _, half in ipairs({-0.5, 0.5}) do
            for _, side in ipairs({-1.5, 1.5}) do pipes[#pipes + 1], pipes[#pipes + 2] = put("pipe", side, half), put("pipe", half, side) end
          end
          local stands = joined(collector, "pipe")
          expect(stands == STAND[mirrored and MIRRORED[way] or way], way, mirrored and "mirrored" or "", "has its pipes at", stands)
          for _, pipe in pairs(pipes) do pipe.destroy() end
          C[#C + 1] = {way = way .. (mirrored and " mirrored" or ""), collector = collector, boxes = {put(BOX, 0, -2), put(BOX, 2, 0), put(BOX, 0, 2), put(BOX, -2, 0)}}
        end
      end
      return 600
    end,
    function()
      -- A box is joined at one half of each side, and drinks there.
      local function watered(case, when)
        expect(#case.collector.get_fluid_box_neighbours(1) == 4, case.way, "waters", #case.collector.get_fluid_box_neighbours(1), "of 4 boxes", when)
        for i, box in ipairs(case.boxes) do
          local tank = S.find_entity(BOX .. "-water", box.position)
          expect(tank and tank.get_fluid_count("water") > 0, case.way, "box", i, "is dry", when)
        end
      end
      for _, case in ipairs(C) do
        watered(case, "as built")
        local before = case.collector.direction
        expect(case.collector.rotate() and case.collector.direction ~= before, "the R key turns the collector")
        for _, box in ipairs(case.boxes) do S.find_entity(BOX .. "-water", box.position).clear_fluid_inside() end
      end
      return 600
    end,
    function()
      for _, case in ipairs(C) do
        for i, box in ipairs(case.boxes) do
          local tank = S.find_entity(BOX .. "-water", box.position)
          expect(tank.get_fluid_count("water") > 0, case.way, "box", i, "is dry after the R key")
        end
      end
      -- Two boxes side by side share their water by one joint, as ever.
      local one, two = S.create_entity{name = BOX, position = {60, 60}, force = "player", raise_built = true}, S.create_entity{name = BOX, position = {62, 60}, force = "player", raise_built = true}
      local tank = S.find_entity(BOX .. "-water", one.position)
      expect(two.valid and #tank.get_fluid_box_neighbours(1) == 1, "two boxes are joined", #tank.get_fluid_box_neighbours(1), "times")
    end,
  }}
end
