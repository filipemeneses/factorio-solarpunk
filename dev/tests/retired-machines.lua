-- Retired machines, every one in prototypes/base/retired-list.lua: made of the machine itself and wood as soon as that machine can
-- be, as big as it, and turning where it turns. Their pictures are in dev/check.py art.

local rows = require("__solarpunk__/prototypes/base/retired-list")
local perches = require("__solarpunk__/scripts/perches")
local TURN = {["boiler"] = true, ["heat-exchanger"] = true, ["steam-engine"] = true, ["steam-turbine"] = true, ["big-mining-drill"] = true}
local SPACE_AGE = {["heating-tower"] = true, ["electromagnetic-plant"] = true, ["big-mining-drill"] = true, ["foundry"] = true}

return function(say, expect, lab_surface)
  local function unlockers(recipe)
    local names = {}
    for name, technology in pairs(prototypes.technology) do
      for _, effect in pairs(technology.effects) do
        if effect.type == "unlock-recipe" and effect.recipe == recipe then names[#names + 1] = name end
      end
    end
    table.sort(names)
    return table.concat(names, " ")
  end

  return {["retired-machines"] = {
    function()
      local surface, force, count = lab_surface("retired-machines"), game.forces.player, 0
      local player = game.players[1]
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
      player.teleport({0, 0}, surface)
      if not player.character then player.create_character() end
      for _, row in ipairs(rows) do
        for _, machine in ipairs(row) do
          local name = "solarpunk-retired-" .. machine
          local real, ours, recipe = prototypes.entity[machine], prototypes.entity[name], prototypes.recipe[name]
          if SPACE_AGE[machine] and not script.active_mods["space-age"] then
            expect(not ours and not recipe, name, "stays away without Space Age")
          else
            count = count + 1
            expect(ours and recipe, name, "exists")
            expect(ours.tile_width == real.tile_width and ours.tile_height == real.tile_height, name, "is as big as the machine", ours.tile_width, ours.tile_height)
            expect(ours.group.name == "solarpunk-retired-machines" and recipe.group.name == ours.group.name, name, "is in its tab", recipe.group.name)
            local parts = recipe.ingredients
            local takes = {}
            for _, part in pairs(parts) do takes[part.name] = part.amount end
            expect(#parts == 2 and takes[machine] == 1 and takes["wood"] == 5, name, "takes the machine and 5 wood")
            expect(recipe.enabled == prototypes.recipe[machine].enabled and unlockers(name) == unlockers(machine), name, "comes with the machine:", unlockers(name))

            -- built by hand, turned, mined, and kept by a blueprint
            local at = {x = 0.5 * (real.tile_width % 2), y = 6 + 0.5 * (real.tile_height % 2)}
            for _, side in ipairs(TURN[machine] and {"north", "east", "south", "west"} or {"north"}) do
              local way = defines.direction[side]
              local spot = at
              if way % 8 ~= 0 then spot = {x = 0.5 * (real.tile_height % 2), y = 6 + 0.5 * (real.tile_width % 2)} end
              player.cursor_stack.set_stack{name = name, count = 1}
              expect(player.can_build_from_cursor{position = spot, direction = way}, "can build", name, side)
              player.build_from_cursor{position = spot, direction = way}
              local one = surface.find_entities_filtered{name = name}[1]
              expect(one and one.direction == way, name, "stands facing", side, one and one.direction)
              local spots, look = perches.kinds.retired.spots(one)
              expect(spots and #spots > 0 and look == side, name, "has room for birds", side, look)
              for _, spot in pairs(spots or {}) do
                local _, lift = perches.picture(perches.kinds.retired, spot, 1)
                expect(lift and spot.height, name, "draws a bird on each spot before it", spot.y)
              end
              local stack = game.create_inventory(1)
              stack.insert("blueprint")
              stack[1].create_blueprint{surface = surface, force = force, area = {{-4, 2}, {5, 11}}}
              expect(stack[1].get_blueprint_entity_count() == 1, "a blueprint holds", name)
              local ghost = stack[1].build_blueprint{surface = surface, force = force, position = {30, 6}, raise_built = true}[1]
              expect(ghost and ghost.ghost_name == name and ghost.direction == way, "and turns its ghost", side)
              if ghost then ghost.destroy() end
              stack.destroy()
              expect(player.mine_entity(one, true) and player.remove_item{name = name, count = 1} == 1, name, "is mined back")
            end
            player.cursor_stack.clear()

            local one = surface.create_entity{name = name, position = at, force = force}
            one.die()
            for _, left in pairs(surface.find_entities_filtered{area = {{-8, -2}, {9, 15}}}) do if left ~= player.character then left.destroy() end end
          end
        end
      end
      expect(count == (script.active_mods["space-age"] and 34 or 30), "machines:", count)
      say(count, "retired machines")
    end,
  }}
end
