-- Trees in blueprints. The game leaves trees out, and so do we until a player switches them on among the shortcuts.
-- From then on a sapling goes into that player's blueprints and copies for each tree of the area
-- (prototypes/base/sapling.lua), with the tree's name in its tag. Off by default, because one sapling without room
-- stops a plain paste as a whole: on concrete, or among other trees, where the same buildings alone would fit.
--
-- The switch also works on the copy in the hand, both ways. storage.copies remembers the trees of each player's
-- last copy for that.
--
-- The game says nothing when an area holds only trees. scripts/tree-drag.lua notices it for the copy tool, and lights up
-- the trees during the drag.
--
-- A tree in paving goes in as a sapling that can stand there (solarpunk-sapling-in-paving, prototypes/final/sapling.lua): the game
-- makes no blueprint in which a floor lies under one that can't.
--
-- All of this waits until the force can make saplings: ghosts nobody can fill would only be in the way.

local tree_drag = require("scripts.tree-drag")

local NAME, IN_PAVING, TAG = "solarpunk-sapling", "solarpunk-sapling-in-paving", "solarpunk_tree"
local SWITCH = "solarpunk-trees-in-blueprints"
local COPY, CUT = "copy-paste-tool", "cut-paste-tool"

-- Floors that go into blueprints and take no sapling: [tile's name] = true. Only what players build can be mined again.
local paving = {}
for name, tile in pairs(prototypes.tile) do
  if tile.mineable_properties.minable and not tile.collision_mask.layers["solarpunk-takes-saplings"] then paving[name] = true end
end

local function is_paved(tile)
  if paving[tile.name] then return true end
  if tile.has_tile_ghost() then
    for _, ghost in pairs(tile.get_tile_ghosts()) do
      if paving[ghost.ghost_name] then return true end
    end
  end
  return false
end

-- Whether a sapling at this place would stand in paving, built or planned, if only with its edge.
local reach = prototypes.entity[NAME].collision_box.right_bottom.x
local function in_paving(surface, position)
  local right, bottom = math.floor(position.x + reach), math.floor(position.y + reach)
  for x = math.floor(position.x - reach), right do
    for y = math.floor(position.y - reach), bottom do
      if is_paved(surface.get_tile(x, y)) then return true end
    end
  end
  return false
end

-- A sapling for each tree of an area, where the tree stands on the map.
local function saplings_for(surface, area)
  local saplings = {}
  for _, tree in pairs(tree_drag.trees(surface, area)) do
    local variation = tree_drag.variation(tree)
    if variation then
      local position = tree.position
      local name = in_paving(surface, position) and IN_PAVING or NAME
      saplings[#saplings + 1] = {name = name, position = position, variation = variation, tags = {[TAG] = tree.name}}
    end
  end
  return saplings
end

-- Adds them to a list of blueprint entities, at the end and under numbers not taken yet: wires go by number.
local function add_saplings(entities, saplings)
  local number = 0
  for _, entity in pairs(entities) do number = math.max(number, entity.entity_number) end
  for i, sapling in ipairs(saplings) do
    sapling.entity_number = number + i
    entities[#entities + 1] = sapling
  end
end

-- From places on the map to places in a blueprint.
local function move(saplings, ox, oy)
  for _, sapling in ipairs(saplings) do sapling.position = {x = sapling.position.x - ox, y = sapling.position.y - oy} end
end

-- A blueprint's entities in two lists: all that are no saplings, and the saplings, ghosts that were copied among them.
local function split(entities)
  local others, saplings = {}, {}
  for _, entity in ipairs(entities) do
    local list = (entity.name == NAME or entity.name == IN_PAVING) and saplings or others
    list[#list + 1] = entity
  end
  return others, saplings
end

-- What a copy is known by, whether its trees are in it or not: a blueprint has no name or number that lasts.
local function mark(blueprint, others)
  local first, last = others[1], others[#others]
  if not first then return "floor " .. #(blueprint.get_blueprint_tiles() or {}) end
  return table.concat({#others, first.name, first.position.x, first.position.y, last.name, last.position.x, last.position.y}, " ")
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

-- Puts the trees of an area in a blueprint, if `take`. Gives their number. New entities go last, so the game's
-- mapping, and what other mods know by number, stay right. The trees are remembered for the switch of the player with
-- this index, taken or not: as it is made, the game doesn't tell a passing copy from a blueprint to keep.
--
-- Trees come first: reading a blueprint of 10,000 things takes 20 ms, and most have no trees. get_mapping gives the
-- game's mapping, a list as long as the blueprint.
local function capture(blueprint, surface, area, get_mapping, take, index)
  local trees = saplings_for(surface, area)
  if not trees[1] then return 0 end
  local entities = blueprint.get_blueprint_entities() or {}
  local ox, oy = origin(entities, get_mapping())
  if not ox then return 0 end
  move(trees, ox, oy)
  if index then
    local others, saplings = split(entities)
    for _, tree in ipairs(trees) do saplings[#saplings + 1] = tree end
    storage.copies = storage.copies or {}
    storage.copies[index] = {mark = mark(blueprint, others), saplings = saplings}
  end
  if not take then return 0 end
  add_saplings(entities, trees)
  blueprint.set_blueprint_entities(entities, false)
  return #trees
end

local function forget(index)
  if storage.copies then storage.copies[index] = nil end
end

-- The switch on the copy in the hand: its trees go, or those of the last copy come back. Only a passing copy, never
-- a blueprint the player keeps. It goes to the clipboard as well, or the next paste would bring the old one.
local function change_hand(player, take)
  local stack = player.cursor_stack
  if not (stack and stack.valid_for_read and stack.is_blueprint and player.cursor_stack_temporary) then return end
  local others, saplings = split(stack.get_blueprint_entities() or {})
  local of = mark(stack, others)
  if take then
    local copy = storage.copies and storage.copies[player.index]
    if not copy or copy.mark ~= of then return end
    add_saplings(others, copy.saplings)
  else
    if not saplings[1] or of == "floor 0" then return end -- nothing but trees: a copy of nothing is no use
    storage.copies = storage.copies or {}
    storage.copies[player.index] = {mark = of, saplings = saplings}
  end
  stack.set_blueprint_entities(others, false)
  local inventory = game.create_inventory(1)
  inventory[1].set_stack(stack)
  player.add_to_clipboard(inventory[1]) -- this takes what it is given, and would empty the hand
  inventory.destroy()
end

-- The trees of an area and nothing else, to the clipboard and into the hand, as a copy does.
local function copy_trees(player, surface, area)
  if not (surface.valid and tree_drag.has_saplings(player.force)) then return end
  local entities, saplings = {}, saplings_for(surface, area)
  if not saplings[1] then return end
  add_saplings(entities, saplings)
  local inventory = game.create_inventory(1)
  inventory.insert("blueprint")
  inventory[1].set_blueprint_entities(entities, false)
  player.add_to_clipboard(inventory[1])
  inventory.destroy()
  player.activate_paste()
end

-- A cut leaves the trees where they are, so they don't come along. Its event looks like a copy's, and the
-- hand already holds the new blueprint by then, but the game reports the hand's change only afterwards.
-- storage.cutting = {[player index] = true} while the hand holds the cut tool.
--
-- A drag that ends with the copy tool still in the hand took nothing: there were only trees.
local function on_hand_changed(event)
  local index = event.player_index
  local player = game.get_player(index)
  local stack = player.cursor_stack
  local name = stack and stack.valid_for_read and stack.name
  local cutting = name == CUT or nil
  if cutting then storage.cutting = storage.cutting or {} end
  if storage.cutting then storage.cutting[index] = cutting end
  local surface, area = tree_drag.finish(index)
  if surface and name == COPY then copy_trees(player, surface, area) end
end

local function on_setup(event)
  local player = game.get_player(event.player_index)
  forget(event.player_index)
  tree_drag.finish(event.player_index)
  if not tree_drag.has_saplings(player.force) then return end
  if storage.cutting and storage.cutting[event.player_index] then return end
  local stack = event.stack
  local blueprint = stack and stack.valid_for_read and stack.is_blueprint and stack or event.record
  if not (blueprint and blueprint.valid) then return end
  capture(blueprint, event.surface, event.area, function() return event.mapping.get() end,
    player.is_shortcut_toggled(SWITCH), event.player_index)
end

local function press(player)
  local take = not player.is_shortcut_toggled(SWITCH)
  player.set_shortcut_toggled(SWITCH, take)
  tree_drag.follow(player.index, take)
  change_hand(player, take)
end

local function on_shortcut(event)
  if event.prototype_name == SWITCH then press(game.get_player(event.player_index)) end
end

return {
  -- For tests, which have no mouse, and for the scene in Tips and tricks.
  add_remote_interface = function()
    remote.add_interface("solarpunk-tree-blueprints", {
      capture = function(blueprint, surface, area, mapping, take, index)
        return capture(blueprint, surface, area, function() return mapping end, take, index)
      end,
      press = function(index) press(game.get_player(index)) end,
      drag = tree_drag.change,
    })
  end,
  -- The mod may have been gone for a while: its switch and our memory of it have to agree.
  on_configuration_changed = function()
    for index, player in pairs(game.players) do tree_drag.follow(index, player.is_shortcut_toggled(SWITCH)) end
  end,
  events = {
    [defines.events.on_player_setup_blueprint] = on_setup,
    [defines.events.on_player_cursor_stack_changed] = on_hand_changed,
    [defines.events.on_lua_shortcut] = on_shortcut,
    [defines.events.on_player_removed] = function(event)
      forget(event.player_index)
      tree_drag.follow(event.player_index, false)
    end,
  },
}
