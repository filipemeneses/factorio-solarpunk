-- The game's "Toggle visibility of tall entities": while it is on, timber canopies and wind turbines can't be pointed at, so
-- what stands under them can, and a player's planners pass over them. With it off nothing changes. That their
-- prototypes are marked is checked in data-final-fixes.lua, and that birds on a canopy fade with it in
-- ambient-canopy. How it looks shows only in the game's window: take_screenshot ignores the mode.

local CANOPY, POST = "solarpunk-timber-canopy", "solarpunk-charging-post"
local TALL = {[CANOPY] = {0.5, 0.5}, ["solarpunk-wind-turbine"] = {10.5, 0.5}, ["solarpunk-timber-wind-turbine"] = {16.5, 0.5}, ["solarpunk-wind-turbine-2"] = {23, 1}}
local AREA = {{-3, -4}, {27, 5}}

return function(say, expect, lab_surface)
  local s, player, inventory
  local built = {}

  local function put(name, at)
    return assert(s.create_entity{name = name, position = at, force = "player", raise_built = true}, name)
  end
  local function hide(on) player.game_view_settings.hide_tall_entities = on end
  local function pointed_at(at)
    player.selected = nil
    player.update_selected_entity(at)
    return player.selected and player.selected.name
  end
  local function count(filter)
    filter.area = AREA
    return s.count_entities_filtered(filter)
  end

  return {["tall-entities"] =
  {
    function()
      s = lab_surface("tall-entities")
      player = game.players[1]
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
      player.set_controller{type = defines.controllers.god}
      player.teleport({12, 6}, s)
      for name, at in pairs(TALL) do built[name] = put(name, at) end
      built[POST] = put(POST, {-1, -1})
      return 2
    end,
    function()
      for _, on in ipairs({false, true, false}) do
        hide(on)
        for name, at in pairs(TALL) do
          expect((pointed_at(at) == name) == not on, name, on and "can't be pointed at" or "can be pointed at", pointed_at(at))
        end
        expect(pointed_at(built[POST].position) == POST, "the post under the roof can always be pointed at", on)
      end

      -- With the mode off everything treats them as ever.
      inventory = game.create_inventory(3)
      inventory.insert("blueprint")
      local blueprint = inventory[1]
      blueprint.create_blueprint{surface = s, force = "player", area = AREA}
      expect(blueprint.get_blueprint_entity_count() == 5, "all five in a blueprint", blueprint.get_blueprint_entity_count())
      local ghosts = blueprint.build_blueprint{surface = s, force = "player", position = {12, 40}}
      expect(#ghosts == 5, "and built from it", #ghosts)
      for _, ghost in pairs(ghosts) do
        local _, copy = ghost.revive{raise_revive = true}
        expect(copy and copy.valid, "a ghost becomes a building")
      end
      player.cursor_stack.set_stack("deconstruction-planner")
      s.deconstruct_area{area = AREA, force = "player", player = player, item = player.cursor_stack}
      expect(count{to_be_deconstructed = true} == 5, "the deconstruction planner marks all five", count{to_be_deconstructed = true})
      s.cancel_deconstruct_area{area = AREA, force = "player", player = player}
      expect(count{to_be_deconstructed = true} == 0, "and takes it back", count{to_be_deconstructed = true})

      -- With it on, a player's planners pass over them, as over the game's elevated rails. Measured with real drags
      -- of all three in 2.1.28; of the calls a script can make, only this one minds the mode.
      if script.feature_flags.quality then -- the base game has nothing to upgrade them to
        inventory.insert("upgrade-planner")
        local planner, i = inventory[2], 0
        for name in pairs(TALL) do
          i = i + 1
          planner.set_mapper(i, "from", {type = "entity", name = name, quality = "normal", comparator = "="})
          planner.set_mapper(i, "to", {type = "entity", name = name, quality = "rare"})
        end
        for _, on in ipairs({true, false}) do
          hide(on)
          s.upgrade_area{area = AREA, force = "player", player = player, item = planner}
          expect(count{to_be_upgraded = true} == (on and 0 or 4), "the upgrade planner", on and "passes over them" or "marks all four", count{to_be_upgraded = true})
        end
        for name in pairs(TALL) do built[name].cancel_upgrade("player") end
      end
      inventory.destroy()

      -- By hand they can be built with the mode on, and mined once it is off again.
      hide(true)
      player.cursor_stack.set_stack{name = CANOPY, count = 1}
      local at = {0.5, 20.5}
      player.teleport({0.5, 24}, s)
      expect(player.can_build_from_cursor{position = at}, "a canopy can be built with the mode on")
      player.build_from_cursor{position = at}
      expect(s.find_entity(CANOPY, at), "and stands")
      player.clear_cursor()
      hide(false)
      for name in pairs(TALL) do
        expect(player.mine_entity(built[name], true), name, "is mined")
        expect(player.get_item_count(name) >= 1, name, "comes back as an item", player.get_item_count(name))
      end
      return 1
    end,
  }}
end
