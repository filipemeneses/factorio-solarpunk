-- The figures of every planet, each set there is (prototypes/compat/figure-sets.lua): where they stand, a picture for each side of each look, R and Shift+R, ghosts, blueprints
-- and clones, what is left of one, that they take no lightning, and how a set that lives grows. Their windows are in windows.lua, their upgrade to another quality in upgrades.lua, their unlocks in
-- steps.lua. (There are no keys here: the scripts are loaded a second time and told of them.)
return function(say, expect, lab_surface)
  if not script.active_mods["space-age"] then return {} end
  local sets = require("__solarpunk__/prototypes/compat/figure-sets")
  local MANUAL = defines.build_check_type.manual
  local press = {} -- by the name of the key
  for _, library in ipairs(require("__solarpunk__/scripts/figures")) do
    for event, run in pairs(library.events) do if type(event) == "string" then press[event] = run end end
  end
  local look_of = {}
  for _, set in ipairs(sets) do look_of[set.name] = require("__solarpunk__/scripts/choice")(set.looks, set.sides) end
  local s, player, chests, grown

  local function fill(on, name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    on.set_tiles(tiles, true, true, true, true)
  end
  local function planet(name, chunks)
    local on = game.planets[name].surface or game.planets[name].create_surface()
    on.request_to_generate_chunks({0, 0}, chunks)
    on.force_generate_chunk_requests()
    local reach = chunks * 32
    for _, e in pairs(on.find_entities{{-reach, -reach}, {reach, reach}}) do if e.type ~= "character" then e.destroy() end end
    return on
  end
  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for key, value in pairs(more or {}) do spec[key] = value end
    return assert(s.create_entity(spec), name)
  end
  local function shows(entity, set, index, side, what)
    local look = look_of[set.name]
    local got, turned = look.get(entity), look.get_look(entity)
    expect(got == index and turned == side, set.name, what, "should show", set.looks[index], side, "but shows", set.looks[got], turned)
  end
  local function turn(entity, set, key)
    player.selected = entity
    expect(player.selected == entity, "selected")
    press[set.name .. "-" .. key]{player_index = player.index}
  end

  -- One set, in a row of its own.
  local function try(set, y)
    local name, look, last = set.name, look_of[set.name], #set.looks * set.sides * (set.stages and #set.stages or 1)
    player.teleport({0.5, y + 3.5}, s)
    expect(#prototypes.entity[name].items_to_place_this == 1, name, "is placed by its item")
    expect(not game.forces.player.recipes[name].enabled, name, "waits for its step")

    local figure = put(name, 0.5, y)
    shows(figure, set, 1, 1, "a new one")
    expect(s.can_place_entity{name = name, position = {1.5, y}, force = "player"}, name, "one fits right beside another")
    expect(not s.can_place_entity{name = "wooden-chest", position = {0.5, y}, force = "player"}, name, "nothing fits on it")
    figure.graphics_variation = last
    shows(figure, set, #set.looks, set.sides, "the last picture")
    figure.graphics_variation = last + 1
    expect(figure.graphics_variation == 1, name, "no picture after the last: the game starts over", figure.graphics_variation)
    look.set(figure, 3)
    look.set_look(figure, 4)
    look.set(figure, 2)
    shows(figure, set, 2, 4, "a new look keeps the side, so it")

    shows(figure.clone{position = {4.5, y}}, set, 2, 4, "a clone")
    local inventory = game.create_inventory(1)
    inventory.insert("blueprint")
    inventory[1].create_blueprint{surface = s, force = "player", area = {{0, y - 0.5}, {1, y + 0.5}}}
    local ghost = inventory[1].build_blueprint{surface = s, force = "player", position = {-3.5, y}}[1]
    inventory.destroy()
    shows(ghost, set, 2, 4, "a ghost")
    turn(ghost, set, "turn")
    shows(ghost, set, 2, 1, "a ghost after R")
    local _, built = ghost.revive{raise_revive = true}
    shows(built, set, 2, 1, "one built from it")

    turn(figure, set, "turn")
    shows(figure, set, 2, 1, "after R it")
    turn(figure, set, "turn-back")
    shows(figure, set, 2, 4, "after Shift+R it")
    player.cursor_stack.set_stack{name = "wooden-chest", count = 1}
    turn(figure, set, "turn")
    shows(figure, set, 2, 4, "with a chest in the hand it")
    player.cursor_stack.set_stack{name = name, count = 1}
    turn(figure, set, "turn")
    shows(figure, set, 2, 1, "with another in the hand it")
    player.clear_cursor()
    local theirs = put(name, 2.5, y, {force = "enemy"})
    turn(theirs, set, "turn")
    shows(theirs, set, 1, 1, "someone else's")
    local other = sets[1].name ~= name and sets[1] or sets[2]
    if other then
      press[other.name .. "-turn"]{player_index = player.index}
      shows(theirs, set, 1, 1, "the key of another set does nothing, so it")
    end

    figure.die()
    expect(s.count_entities_filtered{name = name .. "-remnants"} == 1, name, "leaves remnants")
  end

  return {figures = {
    function()
      local seen = {}
      for _, set in ipairs(sets) do
        expect(#set.looks == 6 and set.sides == 4, set.name, "has six looks and four sides", #set.looks, set.sides)
        for _, look in ipairs(set.looks) do
          expect(not seen[look], look, "is in two sets:", set.name, seen[look])
          seen[look] = set.name
        end
      end
      -- Where they stand.
      for name in pairs(game.planets) do
        local on = planet(name, 1)
        fill(on, name == "aquilo" and "concrete" or "landfill", -8, -8, 8, 8)
        for _, set in ipairs(sets) do
          expect(on.can_place_entity{name = set.name, position = {5.5, 5.5}, force = "player", build_check_type = MANUAL}, set.name, "stands on", name)
        end
      end
      local ship = game.forces.player.create_space_platform{name = "Test", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      ship.apply_starter_pack()
      fill(ship.surface, "space-platform-foundation", 10, 10, 14, 14)
      for _, set in ipairs(sets) do
        expect(ship.surface.can_place_entity{name = set.name, position = {11.5, 11.5}, force = "player", build_check_type = MANUAL}, set.name, "stands on a ship")
      end

      s, player = lab_surface("figures"), game.players[1]
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
      player.teleport({0.5, 3.5}, s)
      if not player.character then player.create_character() end
      player.clear_cursor()
      for i, set in ipairs(sets) do try(set, i * 10 + 0.5) end

      -- A storm over wooden chests, each beside a row of figures. If these drew lightning, half of the chests would be left.
      s = planet("fulgora", 3)
      fill(s, "fulgoran-rock", -96, -96, 96, 96)
      chests = {}
      for x = -80, 80, 20 do for y = -80, 80, 20 do
        chests[#chests + 1] = put("wooden-chest", x + 0.5, y + 0.5)
        for i = 1, 10 do put(sets[i % #sets + 1].name, x - 5 + i + 0.5, y + 3.5) end
      end end
      s.freeze_daytime, s.daytime = true, 0.5
      return 3600
    end,
    function()
      local burnt, left = 0, 0
      for _, chest in pairs(chests) do if not chest.valid then burnt = burnt + 1 end end
      for _, set in ipairs(sets) do left = left + s.count_entities_filtered{name = set.name} end
      say(#sets, "sets,", burnt, "of", #chests, "chests struck")
      expect(burnt >= 58, "figures take no bolts from chests: struck", burnt)
      expect(left == 10 * #chests, "no figure is lost", left)
    end,
  },
  -- A set that grows: in any air, whatever look it has and way it faces, and only once. What is built from a blueprint is new.
  ["figure-growth"] = {
    function()
      s, player = lab_surface("figure-growth"), game.players[1]
      remote.call("solarpunk-gardens", "set_growth_speed", 20)
      game.map_settings.pollution.enabled = true
      for i, set in ipairs(sets) do
        if set.stages then
          local look, y = look_of[set.name], i * 10 + 0.5
          expect(set.stages[2] == 900 and set.stages[3] == 3600 and #set.stages == 3, set.name, "grows in 15 minutes and an hour", serpent.line(set.stages))
          grown = {set = set, look = look, y = y, new = put(set.name, 0.5, y), turned = put(set.name, 2.5, y)}
          look.set(grown.turned, 5)
          look.set_look(grown.turned, 3)
          s.pollute({0.5, y}, 10000)
        end
      end
      return 2700 - 60
    end,
    function()
      local set, look = grown.set, grown.look
      expect(look.get_stage(grown.new) == 1, "nothing shows before its time")
      expect(grown.new.custom_status.label[1] == "solarpunk." .. set.status, "its window says that it grows", serpent.line(grown.new.custom_status.label))
      return 420
    end,
    function()
      local set, look, y = grown.set, grown.look, grown.y
      expect(look.get_stage(grown.new) == 2 and look.get_stage(grown.turned) == 2, "buds after 15 minutes", grown.new.graphics_variation, grown.turned.graphics_variation)
      shows(grown.new, set, 1, 1, "with buds a new one")
      shows(grown.turned, set, 5, 3, "with buds one that was changed")
      look.set(grown.turned, 6)
      look.set_look(grown.turned, 4)
      shows(grown.turned, set, 6, 4, "changed once more, it")
      expect(look.get_stage(grown.turned) == 2, "another look keeps the buds", look.get_stage(grown.turned))
      grown.clone = grown.turned.clone{position = {4.5, y}}
      expect(look.get_stage(grown.clone) == 2, "a clone keeps them too", look.get_stage(grown.clone))
      local inventory = game.create_inventory(1)
      inventory.insert("blueprint")
      inventory[1].create_blueprint{surface = s, force = "player", area = {{2, y - 0.5}, {3, y + 0.5}}}
      local ghost = inventory[1].build_blueprint{surface = s, force = "player", position = {-3.5, y}}[1]
      inventory.destroy()
      local _, built = ghost.revive{raise_revive = true}
      grown.built = built
      shows(built, set, 6, 4, "one built from a blueprint")
      expect(look.get_stage(built) == 1, "which begins anew", look.get_stage(built))
      return 10800 - 3060 + 420
    end,
    function()
      local set, look = grown.set, grown.look
      for _, one in pairs{"new", "turned", "clone"} do expect(look.get_stage(grown[one]) == 3, one, "has mushrooms after an hour", look.get_stage(grown[one])) end
      expect(look.get_stage(grown.built) == 2, "the one built later has buds", look.get_stage(grown.built))
      shows(grown.turned, set, 6, 4, "with mushrooms it")
      expect(grown.new.custom_status.label[1] == "solarpunk.pond-grown", "its window says that it is grown", serpent.line(grown.new.custom_status.label))
      grown.new.die()
      grown.built.destroy()
      return 3000
    end,
    function()
      expect(grown.look.get_stage(grown.turned) == 3, "nothing comes after the mushrooms")
      remote.call("solarpunk-gardens", "set_growth_speed", 1)
    end,
  }}
end
