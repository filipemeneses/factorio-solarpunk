-- The green bridge stands on two hidden solid ends (scripts/hidden-parts.lua). See prototypes/base/green-bridge.lua for why.
--
-- The game doesn't know of the ends when the bridge is placed, so a bridge that a player sets down with an end on a rail or a machine goes back into
-- their inventory. Robots and scripts build it as it was asked for. The game turns a standing one only halfway round, onto the same ends.
local built = require("scripts.built")
local hidden_parts = require("scripts.hidden-parts")
local shape = require("prototypes.base.green-bridge-shape")

local BRIDGE = "solarpunk-green-bridge"
local END = BRIDGE .. "-end-"
local ENDS = {END .. "west", END .. "east", END .. "north", END .. "south"}
local AT = (shape.LONG - shape.RAMP) / 2 -- from the middle of the bridge to that of each end

local function places(bridge)
  local x, y, way = bridge.position.x, bridge.position.y, bridge.direction
  if way == defines.direction.east or way == defines.direction.west then return {{ENDS[3], x, y - AT}, {ENDS[4], x, y + AT}} end
  return {{ENDS[1], x - AT, y}, {ENDS[2], x + AT, y}}
end

-- Do only people stand in the way of this end? They are moved aside when it is put there.
local function only_people(surface, name, x, y)
  local one = prototypes.entity[name]
  local box, layers = one.collision_box, one.collision_mask.layers
  local area = {{x + box.left_top.x, y + box.left_top.y}, {x + box.right_bottom.x, y + box.right_bottom.y}}
  local people = 0
  for _, thing in pairs(surface.find_entities_filtered{area = area, collision_mask = layers}) do
    if thing.type ~= "character" then return false end
    people = people + 1
  end
  return people > 0 and surface.count_tiles_filtered{area = area, collision_mask = layers, limit = 1} == 0
end

-- Is there something where an end would stand? The ends of a bridge that this one has just replaced don't count.
local function blocked(bridge)
  local surface = bridge.surface
  for _, place in pairs(places(bridge)) do
    local at = {place[2], place[3]}
    for _, old in pairs(surface.find_entities_filtered{name = ENDS, position = at}) do old.destroy() end
    if not surface.can_place_entity{name = place[1], position = at, force = bridge.force} and not only_people(surface, place[1], place[2], place[3]) then return true end
  end
end

-- Before the ends are put there: a bridge that goes back never gets any.
built.events(BRIDGE, function(bridge, event)
  local player = event.name == defines.events.on_built_entity and game.get_player(event.player_index)
  if not player or not blocked(bridge) then return end
  player.create_local_flying_text{text = {"solarpunk.bridge-blocked"}, position = bridge.position}
  player.play_sound{path = "utility/cannot_build"}
  player.mine_entity(bridge, true)
end)

return hidden_parts("green_bridges", {BRIDGE}, ENDS, places)
