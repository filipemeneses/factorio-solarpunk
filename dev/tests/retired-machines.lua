-- Retired machines, every size in prototypes/base/retired-looks.lua: made as soon as what they are made of, each new one with a look of its own,
-- and a look that blueprints, ghosts and clones keep. Their windows are in windows.lua, their pictures in dev/check.py art.

local sizes = require("__solarpunk__/prototypes/base/retired-looks")
local new_choice = require("__solarpunk__/scripts/choice")

return function(say, expect, lab_surface)
  local surface, force

  local function check(size, row)
    local name, looks = size.name, #size.looks
    local choice = new_choice(size.looks, 1)
    local proto = prototypes.entity[name]
    expect(proto.tile_width == size.tiles[1] and proto.tile_height == size.tiles[2], name, "takes", proto.tile_width, "by", proto.tile_height)
    if size.technology then
      expect(not force.recipes[name].enabled, name, "waits for", size.technology)
      force.technologies[size.technology].researched = true
    end
    expect(force.recipes[name].enabled, name, "can be made", size.technology and "after " .. size.technology or "from the start")
    for _, look in ipairs(size.looks) do
      expect(prototypes.entity[look], look, "is a machine of the game")
    end
    local function place(x) return surface.create_entity{name = name, position = {x, row}, force = force, raise_built = true} end

    -- a player's own hand, forty times: all looks must turn up
    local player, seen, count = game.players[1], {}, 0
    if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
    player.teleport({0, row - 6}, surface)
    if not player.character then player.create_character() end
    player.cheat_mode = false
    local mine = size.tiles[1] + 1
    for i = 1, 40 do
      player.cursor_stack.set_stack{name = name, count = 1}
      local at = {x = (i % 2 == 0 and 1 or -1) * mine, y = row}
      expect(player.can_build_from_cursor{position = at}, "can build", name)
      player.build_from_cursor{position = at}
      local one = surface.find_entities_filtered{name = name, position = at, radius = 1}[1]
      expect(one, name, "is built by hand")
      if not one then break end
      local look = choice.get(one)
      if not seen[look] then seen[look], count = true, count + 1 end
      one.destroy()
    end
    player.cursor_stack.clear()
    expect(count >= math.min(looks, 4), name, "starts with random looks:", count, "of", looks)

    -- each look stays through a blueprint, a ghost brought to life and a clone
    for i in ipairs(size.looks) do
      local x = (i - 1) * mine * 2 - 20
      local one = place(x)
      choice.set(one, i)
      expect(one.graphics_variation == i, name, "takes look", i, one.graphics_variation)
      local copy = one.clone{position = {x, row + 10}}
      expect(copy and choice.get(copy) == i, "a clone keeps look", i)

      local stack = game.create_inventory(1)
      stack.insert("blueprint")
      stack[1].create_blueprint{surface = surface, force = force, area = {{x - 1, row - 1}, {x + 1, row + 1}}}
      expect(stack[1].get_blueprint_entity_count() == 1, "the blueprint holds it")
      local ghost = stack[1].build_blueprint{surface = surface, force = force, position = {x, row + 20}, raise_built = true}[1]
      expect(ghost and choice.get(ghost) == i, "a ghost keeps look", i, ghost and ghost.graphics_variation)
      local other = i % looks + 1
      choice.set(ghost, other)
      local _, built = ghost.revive{raise_revive = true}
      expect(built and choice.get(built) == other, "a look picked on the ghost is built", other, built and built.graphics_variation)
      stack.destroy()
    end
    local one = place(0)
    local before = choice.get(one)
    choice.set(one, looks + 1)
    expect(choice.get(one) == before, "there is no look", looks + 1)

    -- a destroyed one leaves a ghost with its look
    choice.set(one, looks)
    force.technologies["construction-robotics"].researched = true
    local at = one.position
    one.die()
    local ghost = surface.find_entities_filtered{ghost_name = name, position = at, radius = 1}[1]
    expect(ghost and choice.get(ghost) == looks, "its ghost keeps the look", ghost and ghost.graphics_variation)
    say(name, looks, "looks,", count, "seen on forty new ones")
  end

  return {["retired-machines"] = {
    function()
      surface, force = lab_surface("retired-machines"), game.forces.player
      for i, size in ipairs(sizes) do check(size, (i - 1) * 40 - 60) end
    end,
  }}
end
