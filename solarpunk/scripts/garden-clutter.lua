-- Garden clutter turns with R, and back with Shift+R: the piece pointed at, built or a ghost, from the map too. The game
-- can't turn it, as look and side are both held in the graphics variation. A new look keeps the side, and an upgrade to
-- another quality keeps both.
local built = require("scripts.built")
local look = require("scripts.clutter-look")
local upgrade = require("scripts.upgrade")

local CLUTTER = "solarpunk-garden-clutter"
local SIDES = require("prototypes.base.clutter-looks").sides

local function name_of(held)
  local name = held and held.name
  return type(name) == "userdata" and name.name or name -- a ghost in the hand has a prototype for its name
end

-- Whether the hand is empty or holds more clutter. R turns anything else that is in it.
local function hand_is_free(player)
  if player.is_cursor_empty() then return true end
  local stack = player.cursor_stack
  if stack and stack.valid_for_read then return stack.name == CLUTTER end
  return name_of(player.cursor_ghost) == CLUTTER
end

local function turn(event, by)
  local player = game.get_player(event.player_index)
  local entity = player.selected
  if not entity or (entity.type == "entity-ghost" and entity.ghost_name or entity.name) ~= CLUTTER then return end
  if entity.force ~= player.force or not hand_is_free(player) then return end
  if player.controller_type ~= defines.controllers.remote and not player.can_reach_entity(entity) then return end
  look.set_look(entity, (look.get_look(entity) - 1 + by) % SIDES + 1)
  player.play_sound{path = "entity-build/wooden-chest", volume_modifier = 0.5}
end

upgrade.remember(CLUTTER, function(entity) return entity.graphics_variation end)

local events = built.events(CLUTTER, function(entity)
  local old = upgrade.taken(entity)
  if old then entity.graphics_variation = old end
end)

events[CLUTTER .. "-turn"] = function(event) turn(event, 1) end
events[CLUTTER .. "-turn-back"] = function(event) turn(event, -1) end

return {events = events}
