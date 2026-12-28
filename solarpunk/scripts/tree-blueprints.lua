-- Trees in blueprints. The game leaves trees out, so when a player makes a blueprint or copies an area, a
-- sapling goes in for each tree there (prototypes/base/sapling.lua), with the tree's name in its tag.
--
-- The game says nothing when the area holds only trees, so those have a tool of their own, which copies the
-- trees and nothing else. A switch among the shortcuts leaves trees out of blueprints.
--
-- All of this waits until the force can make saplings: ghosts nobody can fill would only be in the way.

local NAME, TAG = "solarpunk-sapling", "solarpunk_tree"
local TOOL, LEAVE_OUT = "solarpunk-tree-copier", "solarpunk-leave-trees-out"
local CUT = "cut-paste-tool"
local TYPES = {"tree", "plant"}

local function has_saplings(force)
  for _, name in pairs({NAME, NAME .. "-from-wood"}) do -- the second only with Space Age; another mod may have removed either
    local recipe = force.recipes[name]
    if recipe and recipe.enabled then return true end
  end
  return false
end

-- A sapling for each of these trees, where the tree stands on the map.
local function saplings_for(trees)
  local kinds, saplings = prototypes.mod_data["solarpunk-sapling-variations"].data, {}
  for _, tree in pairs(trees) do
    local name = tree.name
    local variation = kinds[name]
    if variation and not tree.to_be_deconstructed() then
      saplings[#saplings + 1] = {name = NAME, position = tree.position, variation = variation, tags = {[TAG] = name}}
    end
  end
  return saplings
end

-- Adds them to a list of blueprint entities. ox and oy: where the blueprint's own origin lies on the map.
local function add_saplings(entities, saplings, ox, oy)
  local number = #entities
  for _, sapling in ipairs(saplings) do
    local p = sapling.position
    number = number + 1
    sapling.entity_number, sapling.position = number, {p.x - ox, p.y - oy}
    entities[number] = sapling
  end
end

-- The blueprint's origin on the map, from any of its entities that is still what the game mapped it to:
-- a mod before this one may have changed the list. With floors alone nothing is mapped, and the game keeps
-- map positions.
local function origin(entities, mapping)
  for number, source in pairs(mapping) do
    local entity = entities[number]
    if entity and source.valid then
      local name = source.type == "entity-ghost" and source.ghost_name or source.name
      if name == entity.name then
        return source.position.x - entity.position.x, source.position.y - entity.position.y
      end
    end
  end
  if not entities[1] then return 0, 0 end
end

-- Puts the trees of an area in a blueprint. New entities go last, so the game's mapping, and what other mods
-- know by number, stay right.
--
-- Trees come first: reading a blueprint of 10,000 things takes 20 ms, and most have no trees. get_mapping gives the
-- game's mapping, a list as long as the blueprint.
local function capture(blueprint, surface, area, get_mapping)
  local saplings = saplings_for(surface.find_entities_filtered{area = area, type = TYPES})
  if not saplings[1] then return 0 end
  local entities = blueprint.get_blueprint_entities() or {}
  local ox, oy = origin(entities, get_mapping())
  if not ox then return 0 end
  add_saplings(entities, saplings, ox, oy)
  blueprint.set_blueprint_entities(entities, false)
  return #saplings
end

-- A cut leaves the trees where they are, so they don't come along. Its event looks like a copy's, and the
-- hand already holds the new blueprint by then, but the game reports the hand's change only afterwards.
-- storage.cutting = {[player index] = true} while the hand holds the cut tool.
local function on_hand_changed(event)
  local stack = game.get_player(event.player_index).cursor_stack
  local cutting = stack and stack.valid_for_read and stack.name == CUT or nil
  if cutting then storage.cutting = storage.cutting or {} end
  if storage.cutting then storage.cutting[event.player_index] = cutting end
end

local function on_setup(event)
  local player = game.get_player(event.player_index)
  if not has_saplings(player.force) or player.is_shortcut_toggled(LEAVE_OUT) then return end
  if storage.cutting and storage.cutting[event.player_index] then return end
  local stack = event.stack
  local blueprint = stack and stack.valid_for_read and stack.is_blueprint and stack or event.record
  if not (blueprint and blueprint.valid) then return end
  capture(blueprint, event.surface, event.area, function() return event.mapping.get() end)
end

-- The tool's trees go to the clipboard and into the hand, as a copy does.
local function on_selected(event)
  if event.item ~= TOOL then return end
  local player = game.get_player(event.player_index)
  if not has_saplings(player.force) then return end
  local entities, saplings = {}, saplings_for(event.entities)
  if not saplings[1] then return end
  add_saplings(entities, saplings, 0, 0)
  local inventory = game.create_inventory(1)
  inventory.insert("blueprint")
  inventory[1].set_blueprint_entities(entities, false)
  player.add_to_clipboard(inventory[1])
  inventory.destroy()
  player.activate_paste()
end

local function on_shortcut(event)
  if event.prototype_name ~= LEAVE_OUT then return end
  local player = game.get_player(event.player_index)
  player.set_shortcut_toggled(LEAVE_OUT, not player.is_shortcut_toggled(LEAVE_OUT))
end

return {
  -- For tests, which have no mouse.
  add_remote_interface = function()
    remote.add_interface("solarpunk-tree-blueprints", {
      capture = function(blueprint, surface, area, mapping)
        return capture(blueprint, surface, area, function() return mapping end)
      end,
    })
  end,
  events = {
    [defines.events.on_player_setup_blueprint] = on_setup,
    [defines.events.on_player_cursor_stack_changed] = on_hand_changed,
    [defines.events.on_player_selected_area] = on_selected,
    [defines.events.on_player_alt_selected_area] = on_selected,
    [defines.events.on_lua_shortcut] = on_shortcut,
  },
}
