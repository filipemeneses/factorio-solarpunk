-- Garden clutter: there from the start, one tile, a picture for each side of each look. R and Shift+R turn a piece, ghosts too,
-- and a new look keeps the side. Ghosts, blueprints and clones keep both. Its window is in windows.lua, and an upgrade to
-- another quality in upgrades.lua. (There are no keys here: the script is loaded a second time and told of them.)

local clutter = require("__solarpunk__/scripts/garden-clutter")
local look = require("__solarpunk__/scripts/clutter-look")
local looks = require("__solarpunk__/prototypes/base/clutter-looks")
local NAME = "solarpunk-garden-clutter"

return function(say, expect, lab_surface)
  local surface

  local function place(x, y, variation)
    local piece = surface.create_entity{name = NAME, position = {x, y}, force = "player", raise_built = true}
    if variation then piece.graphics_variation = variation end
    return piece
  end
  local function shows(entity, name, side, what)
    local got, turned = look.names[look.get(entity)], look.get_look(entity)
    expect(got == name and turned == side, what, "should show", name, side, "but shows", got, turned)
  end

  return {["garden-clutter"] =
  {
    function()
      surface = lab_surface("garden-clutter")
      expect(not game.forces.player.recipes[NAME].enabled, "waits for its step") -- tested in steps
      expect(#prototypes.entity[NAME].items_to_place_this == 1, "placed by its item")
      expect(#look.names == 19, "nineteen looks", #look.names)

      shows(place(0.5, 0.5), "can", 1, "a new one")
      expect(surface.can_place_entity{name = NAME, position = {1.5, 0.5}, force = "player"}, "one fits right beside another")
      expect(not surface.can_place_entity{name = "wooden-chest", position = {0.5, 0.5}, force = "player"}, "nothing fits on it")
      expect(not surface.can_place_entity{name = "character", position = {0.5, 0.5}, force = "player"}, "nobody walks through it")
      expect(surface.can_place_entity{name = "character", position = {2, 0.5}, force = "player"}, "nor is anyone kept from the next tile")

      -- the game has a picture for each side of each look, and for no more
      local last = #looks.names * looks.sides
      local piece = place(0.5, 4.5, last)
      shows(piece, "chess", 4, "the last picture")
      piece.graphics_variation = last + 1
      expect(piece.graphics_variation == 1, "no picture after the last: the game starts over", piece.graphics_variation)
      piece.graphics_variation = last
      look.set(piece, #looks.names + 1)
      shows(piece, "chess", 4, "no look after the last, so it")
      look.set(piece, 2)
      shows(piece, "barrow", 4, "a new look keeps the side, so it")

      -- a clone, a blueprint, a ghost and what is built of it
      shows(piece.clone{position = {4.5, 4.5}}, "barrow", 4, "a clone")
      local inventory = game.create_inventory(1)
      inventory.insert("blueprint")
      inventory[1].create_blueprint{surface = surface, force = "player", area = {{0, 4}, {1, 5}}}
      expect(inventory[1].get_blueprint_entity_count() == 1, "one piece in the blueprint", inventory[1].get_blueprint_entity_count())
      local ghost = inventory[1].build_blueprint{surface = surface, force = "player", position = {10.5, 4.5}}[1]
      inventory.destroy()
      shows(ghost, "barrow", 4, "a ghost")
      local _, built = ghost.revive{raise_revive = true}
      shows(built, "barrow", 4, "one built from a blueprint")

      piece.die()
      expect(surface.count_entities_filtered{name = NAME .. "-remnants"} == 1, "remnants")
      return 1
    end,

    function()
      local player = game.players[1]
      expect(player, "a player") if not player then return end
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
      player.teleport({30.5, 3.5}, surface)
      if not player.character then player.create_character() end
      player.clear_cursor()
      local function press(entity, key)
        player.selected = entity
        expect(player.selected == entity, "selected")
        clutter.events[NAME .. "-" .. key]{player_index = player.index}
      end

      local toy = place(30.5, 0.5)
      look.set(toy, 9)
      for _, side in ipairs({2, 3, 4, 1}) do
        press(toy, "turn")
        shows(toy, "toy", side, "after R it")
      end
      press(toy, "turn-back")
      shows(toy, "toy", 4, "after Shift+R it")

      local ghost = surface.create_entity{name = "entity-ghost", inner_name = NAME, position = {32.5, 0.5}, force = "player"}
      press(ghost, "turn")
      shows(ghost, "can", 2, "a ghost turns too, so it")

      -- With something else in the hand, R is for that. With more clutter it is not.
      player.cursor_stack.set_stack{name = "wooden-chest", count = 1}
      press(toy, "turn")
      shows(toy, "toy", 4, "with a chest in the hand it")
      player.cursor_stack.set_stack{name = NAME, count = 1}
      press(toy, "turn")
      shows(toy, "toy", 1, "with clutter in the hand it")
      player.clear_cursor()

      local theirs = surface.create_entity{name = NAME, position = {28.5, 0.5}, force = "enemy", raise_built = true}
      press(theirs, "turn")
      shows(theirs, "can", 1, "someone else's")
      local far = place(60.5, 0.5)
      press(far, "turn")
      shows(far, "can", 1, "one out of reach")

      if script.active_mods["space-age"] then
        for pressure, allowed in pairs({[0] = false, [300] = false, [800] = true, [1000] = true}) do
          surface.set_property("pressure", pressure)
          expect(surface.can_place_entity{name = NAME, position = {-30.5, 0.5}, force = "player"} == allowed, "at", pressure, "hPa")
        end
      end
      return 1
    end,
  }}
end
