-- The daisugi grove: thirty poles on six trees that each keep their own height, cut in turn by the harvester arm, and
-- wait without loss. The pictures are read through the game's rendering list, so nothing of the script's own is trusted.
-- daisugi-grove runs one whole round and two cuts; -Ticks 130000. daisugi-grove-turned: groves that face all four ways, and turning one at work.

return function(say, expect, lab_surface)
  local util = require("util")
  local layout = require("__solarpunk__/prototypes/base/daisugi-layout")
  local G = {}
  local NAME, CUT, POLES, WOOD = "solarpunk-daisugi-grove", 60 * 60, #layout.poles, require("numbers").cut
  local STACK = require("numbers").stack

  local function place(name, x, y, more)
    local new = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do new[k] = v end
    return assert(G.surface.create_entity(new), name)
  end
  local function water(x, y)
    place("infinity-pipe", x, y).set_infinity_pipe_filter{name = "water", percentage = 1, mode = "at-least"}
  end
  local function power(x, y)
    place("electric-energy-interface", x, y)
    place("medium-electric-pole", x + 1.5, y - 1.5)
  end

  -- Where a grove's trees and poles belong. Turned, one tree makes room for the inlet and has the seventh place.
  local WAYS = {[defines.direction.north] = "north", [defines.direction.east] = "east", [defines.direction.south] = "south", [defines.direction.west] = "west"}
  local MOVED = {east = 2, south = 4, west = 6}
  local function belongs(machine)
    local trees, poles = util.copy(layout.trees), util.copy(layout.poles)
    local moved = MOVED[WAYS[machine.direction]]
    for tree, at in ipairs(trees) do at.place = tree end
    if moved then
      trees[moved] = {layout.moved.tree[1], layout.moved.tree[2], place = 7}
      for k, at in ipairs(layout.moved.poles) do poles[(moved - 1) * layout.on_tree + k] = at end
    end
    return trees, poles
  end
  -- What is drawn for a grove: the poles' pictures in cutting order, the arm, and how many pictures there are in all.
  local function drawn(machine)
    local poles, arm, count = {}, nil, 0
    local trees_at, poles_at = belongs(machine)
    local trunks = 0
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      local target = object.type == "animation" and object.target
      if target and target.entity == machine then
        count = count + 1
        if object.animation:find(NAME .. "-pole-", 1, true) then
          for i, at in pairs(poles_at) do
            local offset = target.offset
            if math.abs((offset.x or offset[1]) - at[1]) < 0.002 and math.abs((offset.y or offset[2]) - at[2]) < 0.002 then
              expect(not poles[i] and object.animation == NAME .. "-pole-" .. at[3], "the right pole", i, object.animation)
              poles[i] = object.animation_offset
            end
          end
        elseif object.animation:find(NAME .. "-stool-", 1, true) then
          for _, at in pairs(trees_at) do
            local offset = target.offset
            if object.animation == NAME .. "-stool-" .. at.place and math.abs((offset.x or offset[1]) - at[1]) < 0.002
              and math.abs((offset.y or offset[2]) - at[2] + layout.behind) < 0.002 then trunks = trunks + 1 end
          end
        else arm = object end
      end
    end
    expect(trunks == #layout.trees, "trunks in their places", trunks)
    return poles, arm, count
  end
  -- Pole i was cut last when the count of cuts was i, i + POLES and so on. From then on it grows evenly until its next cut.
  local function stages(label, machine, cuts, progress)
    local poles, arm, count = drawn(machine)
    expect(count == #layout.trees + POLES + 1 and arm, label, "pictures", count)
    for i = 1, POLES do
      local off = poles[i] and (cuts + progress - i) % POLES / POLES * layout.stages - poles[i]
      expect(off and off > -1 and off < 1.1 and poles[i] >= 0 and poles[i] <= layout.stages, label, "pole", i, "picture", poles[i], "off by", off)
    end
    say(label, "poles", table.concat(poles, " "), "arm", arm and arm.animation)
  end
  -- Between two looks the grove may only change by single small steps, but for the pole that was cut.
  local function calm(label, before, after, cut_pole, steps)
    local moved = 0
    for i = 1, POLES do
      if i ~= cut_pole and before[i] ~= after[i] then
        moved = moved + 1
        expect(after[i] - before[i] == 1, label, "pole", i, "jumps from", before[i], "to", after[i])
      end
    end
    expect(moved <= steps, label, "poles that grew", moved, "at most", steps)
  end
  local function resting(arm) return arm.animation == NAME .. "-rest" and arm.animation_speed == 0 and arm.animation_offset == 0 end
  local function wood(machine) return machine.get_output_inventory().get_item_count("wood") end

  local cut = 0
  local steps =
  {
    function()
      G.surface = lab_surface("daisugi")
      expect(not game.forces.player.recipes[NAME].enabled, "its recipe waits for the gardens")
      for _, key in pairs{"cut", "strip", "turn-1", "turn-6"} do expect(helpers.is_valid_sound_path(NAME .. "-" .. key), "sound", key) end
      local rules = prototypes.entity[NAME].surface_conditions
      expect((rules ~= nil and rules[1].min == 400) == (script.active_mods["space-age"] ~= nil), "neither on Aquilo nor in space")
      G.good, G.dry, G.dark, G.full = place(NAME, 0.5, 0.5), place(NAME, 20.5, 0.5), place(NAME, 0.5, 20.5), place(NAME, 20.5, 20.5)
      water(0.5, 4.5) water(0.5, 24.5) water(20.5, 24.5)
      power(5, 1) power(25, 1) power(25, 21)
      stages("built", G.good, 0, 0)
      return 5 * 60
    end,
    function()
      expect(G.good.status == defines.entity_status.working, "the good one works", G.good.status)
      expect(G.dry.status ~= defines.entity_status.working, "the dry one waits", G.dry.status)
      expect(G.dark.status == defines.entity_status.no_power, "the dark one has no power", G.dark.status)
      G.start = game.tick - math.floor(G.good.crafting_progress * CUT + 0.5)
      return G.start + CUT / 2 - game.tick
    end,
    function()
      stages("half way", G.good, 0, G.good.crafting_progress)
      return G.start + CUT - 60 - game.tick
    end,
    -- A whole round of poles, and two more. For each: just before, as the arm turns, with the pole in the claw, after.
    function()
      local trees, arm = drawn(G.good)
      expect(G.good.products_finished == cut, "cuts", G.good.products_finished, "want", cut)
      expect(resting(arm), "the arm rests before a cut")
      G.tree, G.pole = math.floor(cut % POLES / layout.on_tree) + 1, cut % POLES + 1
      G.standing, G.last = trees[G.pole], trees
      expect(G.standing >= layout.stages - 1, "pole", G.pole, "is full grown", G.standing)
      G.wood = wood(G.good)
      return 60 + 61
    end,
    function()
      local trees, arm = drawn(G.good)
      expect(arm.animation == NAME .. "-turn" or arm.animation == NAME .. "-reach-" .. G.tree, "the arm goes to pole", G.pole, arm.animation)
      expect(arm.animation_speed > 0, "the arm moves", cut + 1)
      -- It may have taken its last step of growth in the second before the cut.
      expect(trees[G.pole] >= G.standing and trees[G.pole] <= layout.stages, "the pole stands until it is sawn", trees[G.pole], G.standing)
      calm("two seconds of cut " .. cut + 1, G.last, trees, G.pole, 4)
      G.last = trees
      return 10, false
    end,
    function()
      local trees, arm = drawn(G.good)
      if not arm.animation:find("loaded") then
        if arm.animation == NAME .. "-reach-" .. G.tree then
          -- The picture on screen: it must be one of this very pole's.
          local first, at = (G.pole - 1) % layout.on_tree * layout.reach, (arm.animation_offset + game.tick * arm.animation_speed) % (layout.on_tree * layout.reach)
          expect(at >= first - 0.01 and at < first + layout.reach, "pictures of pole", G.pole, at, first)
          expect((trees[G.pole] <= 1) == (at >= first + layout.sawn - 0.01), "the pole goes as it is sawn", G.pole, at)
          G.saw = true
        end
        calm("cut " .. cut + 1, G.last, trees, G.pole, 2)
        G.last = trees
        G.looks = (G.looks or 0) + 1
        if G.looks < 40 then return 10, true end
      end
      expect(G.saw, "it fetched pole", G.pole)
      expect(arm.animation == NAME .. "-turn-loaded", "it carries it back", arm.animation)
      expect(trees[G.pole] <= 1, "the pole is gone from the tree", trees[G.pole])
      G.saw, G.looks = nil, nil
      return 160 + 360 + 30
    end,
    function()
      cut = cut + 1
      expect(wood(G.good) == G.wood + WOOD and G.good.products_finished == cut, "the wood of a cut", G.wood, wood(G.good))
      stages("cut " .. cut, G.good, cut, G.good.crafting_progress)
      local _, arm = drawn(G.good)
      expect(resting(arm), "the arm rests again", arm.animation)
      G.good.get_output_inventory().clear()
      return G.start + (cut + 1) * CUT - 60 - game.tick, false
    end,
  }
  local each = {steps[4], steps[5], steps[6], steps[7]}
  for _ = 2, POLES + 2 do for _, step in ipairs(each) do steps[#steps + 1] = step end end
  steps[#steps + 1] = function()
    stages("dry", G.dry, 0, 0)
    stages("dark", G.dark, 0, 0)
    -- The full one was never emptied. It stops when its wood is in the way, and goes on when it is taken.
    say("never emptied: wood", wood(G.full), "cuts", G.full.products_finished, "status", G.full.status)
    expect(wood(G.full) == WOOD * G.full.products_finished, "it kept all its wood")
    -- One short of a stack: there is no room for a whole pole.
    G.full.get_output_inventory().clear()
    G.full.get_output_inventory().insert{name = "wood", count = STACK - 1}
    G.stuck = G.full.products_finished
    return CUT + 600
  end
  steps[#steps + 1] = function()
    expect(G.full.status == defines.entity_status.full_output, "no room for wood", G.full.status)
    G.held = {drawn(G.full)}
    return 600
  end
  steps[#steps + 1] = function()
    local trees = drawn(G.full)
    for i = 1, POLES do expect(trees[i] == G.held[1][i], "trees wait", i, trees[i], G.held[1][i]) end
    expect(G.full.products_finished <= G.stuck + 1, "no more cuts", G.full.products_finished, G.stuck)
    say("one short of a stack: wood", wood(G.full), "cuts since", G.full.products_finished - G.stuck)
    expect(wood(G.full) == STACK - 1 + WOOD * (G.full.products_finished - G.stuck), "no wood is lost", wood(G.full))
    G.at = G.full.products_finished
    G.full.get_output_inventory().clear()
    return 900 -- the arm fetches the pole that waited
  end
  steps[#steps + 1] = function()
    stages("room again", G.full, G.full.products_finished, G.full.crafting_progress)
    -- Another mod clears every drawing; a grove is mined; one is cloned.
    rendering.clear("solarpunk")
    G.dry.destroy()
    G.copy = G.good.clone{position = {40.5, 0.5}}
    return 120
  end
  steps[#steps + 1] = function()
    stages("drawn again", G.good, G.good.products_finished, G.good.crafting_progress)
    stages("copy", G.copy, G.copy.products_finished, G.copy.crafting_progress)
    return 1
  end

  -- Turned -----------------------------------------------------------------------------------------
  local T = {}
  local INLET = {north = {0, 4}, east = {-4, 0}, south = {0, -4}, west = {4, 0}} -- the tile outside where the water comes from
  local ORDER = {"turn", "reach", "back", "turn-loaded", "strip", "rest"}
  -- The arm's clip, and for the pictures of a tree which one: "reach", 7.
  local function clip(machine)
    local _, arm = drawn(machine)
    local key = arm.animation:sub(#NAME + 2)
    local tree = tonumber(key:match("%d$"))
    return tree and key:sub(1, -3) or key, tree, arm
  end
  local function grove(x, y, way, mirrored)
    G.surface = T.surface
    local machine = place(NAME, x, y, {direction = defines.direction[way]})
    machine.mirroring = mirrored or false
    return machine
  end
  local function all_drawn(label, machine)
    local poles, _, count = drawn(machine)
    expect(count == #layout.trees + POLES + 1, label, "pictures", count)
    for i = 1, POLES do expect(poles[i], label, "pole", i, "is missing") end
    return poles
  end
  -- Lets a grove cut pole i now: the script goes by the count of finished cuts.
  local function cut_now(machine, i) machine.products_finished = i end

  local turned =
  {
    function() -- built facing each way, and mirrored: water comes from the one side where the inlet is
      T.surface = lab_surface("daisugi-turned")
      T.cases = {}
      for i, way in ipairs({"north", "east", "south", "west"}) do
        for _, mirrored in ipairs({false, true}) do
          local x, y = i * 20 - 49.5, mirrored and 20.5 or 0.5
          local machine = grove(x, y, way, mirrored)
          expect(machine.direction == defines.direction[way] and machine.mirroring == mirrored, "a grove faces", way)
          for _, at in pairs(INLET) do water(x + at[1], y + at[2]) end
          power(x + 4.5, y + 3.5)
          local joined = {}
          for _, pipe in pairs(machine.get_fluid_box_pipe_connections(1)) do
            if pipe.target then joined[#joined + 1] = pipe.target.position.x - x .. " " .. pipe.target.position.y - y end
          end
          expect(#joined == 1 and joined[1] == INLET[way][1] .. " " .. INLET[way][2], way, mirrored and "mirrored" or "", "joins a pipe at", table.concat(joined, ", "))
          all_drawn("built " .. way, machine)
          T.cases[#T.cases + 1] = {way = way, machine = machine, tree = MOVED[way] or 2, seen = {}}
        end
      end
      return 120
    end,
    function() -- each cuts a pole of the tree that moves
      for _, case in ipairs(T.cases) do
        local machine = case.machine
        expect(machine.status == defines.entity_status.working and machine.get_fluid_count("water") > 0, case.way, "works", machine.status)
        case.pole = (case.tree - 1) * layout.on_tree + 1
        case.place = case.way == "north" and 2 or 7
        machine.products_finished = case.pole - 1
      end
      return 90 -- the arm goes to the pole before, which the jump in the count has "cut"
    end,
    function()
      local busy = false
      for _, case in ipairs(T.cases) do busy = busy or clip(case.machine) ~= "rest" end
      if busy then return 60, true end
      for _, case in ipairs(T.cases) do
        case.wood = wood(case.machine)
        case.machine.crafting_progress = 0.99
      end
      T.looks = 0
      return 10
    end,
    function() -- one real cut, from start to end
      T.looks = T.looks + 1
      for _, case in ipairs(T.cases) do
        local key, tree, arm = clip(case.machine)
        local seen, trees = case.seen, drawn(case.machine)
        if (key ~= "rest" or #seen > 0) and seen[#seen] ~= key then seen[#seen + 1] = key end
        if tree then expect(tree == case.place, case.way, "the arm works at place", tree, "want", case.place) end
        if key == "reach" then
          local first, at = (case.pole - 1) % layout.on_tree * layout.reach, (arm.animation_offset + game.tick * arm.animation_speed) % (layout.on_tree * layout.reach)
          expect(at >= first - 0.01 and at < first + layout.reach, case.way, "pictures of pole", case.pole, at, first)
          expect((trees[case.pole] <= 1) == (at >= first + layout.sawn - 0.01), case.way, "the pole goes as it is sawn", at)
        end
      end
      if T.looks < 150 then return 10, true end
      for _, case in ipairs(T.cases) do
        expect(table.concat(case.seen, " ") == table.concat(ORDER, " "), case.way, "the arm's work:", table.concat(case.seen, " "))
        expect(case.machine.products_finished == case.pole and wood(case.machine) == case.wood + WOOD, case.way, "gives its wood")
        stages("turned " .. case.way, case.machine, case.pole, case.machine.crafting_progress)
        case.machine.destroy()
      end
      -- Now three that are turned while the arm is at work on a tree. They have no water, so nothing but the arm moves.
      T.moved, T.stays, T.sawn, T.script = grove(-29.5, 40.5, "north"), grove(-9.5, 40.5, "north"), grove(10.5, 40.5, "north"), grove(30.5, 40.5, "north")
      cut_now(T.moved, 6) cut_now(T.stays, 1) cut_now(T.sawn, 6)
      return 130
    end,
    function()
      if clip(T.moved) ~= "reach" or clip(T.stays) ~= "reach" then return 1, true end
      local player = game.players[1]
      local before = all_drawn("before", T.moved)
      expect(before[6] > 1, "the pole stands", before[6])
      expect(T.moved.rotate{by_player = player} and T.moved.direction == defines.direction.east, "the R key turns a grove")
      local after = all_drawn("turned at work", T.moved)
      for i = 1, POLES do expect(after[i] == before[i], "pole", i, "keeps its height", before[i], after[i]) end
      expect(clip(T.moved) == "turn", "the arm sets out anew, as its tree went elsewhere", clip(T.moved))

      local _, _, arm = clip(T.stays)
      local was = {arm.animation, arm.animation_speed, arm.animation_offset}
      T.stays.rotate{by_player = player}
      all_drawn("turned beside its tree", T.stays)
      _, _, arm = clip(T.stays)
      expect(arm.animation == was[1] and arm.animation_speed == was[2] and arm.animation_offset == was[3], "the arm works on, as its tree stands where it stood", arm.animation)

      T.script.direction = defines.direction.south -- no event tells of this
      T.at = game.tick
      return 1
    end,
    function()
      local key, tree = clip(T.sawn)
      if key ~= "back" and key ~= "turn-loaded" then return 1, true end
      expect(key ~= "back" or tree == 2, "it carries the pole of tree 2", tree)
      T.sawn.rotate{by_player = game.players[1]}
      all_drawn("turned with the pole in the claw", T.sawn)
      local _, arm = drawn(T.sawn)
      expect(resting(arm), "the pole is cut, so the arm rests", arm.animation)
      return math.max(1, T.at + 62 - game.tick)
    end,
    function()
      all_drawn("turned by a script", T.script)
      T.seen = {}
      return 1
    end,
    function()
      local key, tree = clip(T.moved)
      T.seen[key .. (tree or "")] = true
      if key ~= "rest" then return 5, true end
      expect(T.seen.reach7 and T.seen.back7 and T.seen.strip and not T.seen.reach2, "it cut the pole at its new place")
      local trees = drawn(T.moved)
      expect(trees[6] <= 1, "and the pole is gone", trees[6])
      -- All the way round, and it stands as it was built.
      for _, way in ipairs({"south", "west", "north"}) do
        T.moved.rotate{by_player = game.players[1]}
        expect(T.moved.direction == defines.direction[way], "it faces", way)
        all_drawn("round to " .. way, T.moved)
      end
      -- A copy keeps the way it faces, and so does the next quality's.
      T.copy = T.script.clone{position = {30.5, 60.5}}
      expect(T.copy.direction == defines.direction.south, "a copy faces the same way")
      all_drawn("copy", T.copy)
      -- Another mod clears every drawing of one that is turned.
      rendering.clear("solarpunk")
      return 62
    end,
    function()
      all_drawn("drawn again", T.script)
      all_drawn("drawn again", T.moved)
      return 1
    end,
  }
  return {["daisugi-grove"] = steps, ["daisugi-grove-turned"] = turned}
end
