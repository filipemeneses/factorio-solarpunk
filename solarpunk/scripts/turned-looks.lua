-- A decoration with many looks, each drawn from several sides. Look and side are both held in the graphics variation (scripts/choice.lua), so the game can't
-- turn it: R and Shift+R do, for the piece pointed at, built or a ghost, from the map too. A new look keeps the side, and an upgrade to another quality keeps both.
--
-- name: the entity's and its item's. The prototype adds the custom inputs NAME-turn and NAME-turn-back
-- look: from scripts/choice.lua
-- sides: from how many each look is drawn
-- sound: what turning it sounds like
-- growth: for one that also grows. seconds(entity) = how long it has, kept in an upgrade; built(entity, event, old) = what to do with a new one, where `old`
--   is what was kept of the one whose place it took: {variation, seconds}. Optional
local built = require("scripts.built")
local upgrade = require("scripts.upgrade")

local function name_of(held)
  local name = held and held.name
  return type(name) == "userdata" and name.name or name -- a ghost in the hand has a prototype for its name
end

return function(name, look, sides, sound, growth)
  -- Whether the hand is empty or holds more of it. R turns anything else that is in it.
  local function hand_is_free(player)
    if player.is_cursor_empty() then return true end
    local stack = player.cursor_stack
    if stack and stack.valid_for_read then return stack.name == name end
    return name_of(player.cursor_ghost) == name
  end

  local function turn(event, by)
    local player = game.get_player(event.player_index)
    local entity = player.selected
    if not entity or (entity.type == "entity-ghost" and entity.ghost_name or entity.name) ~= name then return end
    if entity.force ~= player.force or not hand_is_free(player) then return end
    if player.controller_type ~= defines.controllers.remote and not player.can_reach_entity(entity) then return end
    look.set_look(entity, (look.get_look(entity) - 1 + by) % sides + 1)
    player.play_sound{path = sound, volume_modifier = 0.5}
  end

  upgrade.remember(name, function(entity) return {variation = entity.graphics_variation, seconds = growth and growth.seconds(entity)} end)

  local events = built.events(name, function(entity, event)
    local old = upgrade.taken(entity)
    if old then entity.graphics_variation = old.variation end
    if growth then growth.built(entity, event, old) end
  end)

  events[name .. "-turn"] = function(event) turn(event, 1) end
  events[name .. "-turn-back"] = function(event) turn(event, -1) end

  return {events = events}
end
