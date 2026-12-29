-- The journey tree grows at home and gives (prototypes/base/journey-tree.lua).
--
-- It takes root for half an hour, and gives in full from its first flowers on. After that only its looks grow. Every tree
-- gives the same or nothing, as the game weakens beacons by how many there are, and not by how much each adds.
--
-- In air that isn't clean (scripts/clean-air.lua) it closes its flowers and gives nothing until the air is clean again. Then
-- its gift is gone altogether, not switched off: prototypes/base/journey-tree.lua says why. Its growth slows down as a
-- garden's does (scripts/garden-air.lua).
--
-- The air can turn at any time, so every tree stays in the queue, and each is looked at once in ROUND ticks. Its growth is
-- in seconds of clean air. It goes with the tree when it is moved, in a tag of the item.
local built = require("scripts.built")
local clean_air_limit = require("scripts.clean-air")
local garden_air = require("scripts.garden-air")
local look = require("scripts.journey-look")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")
local right_place = require("scripts.right-place")
local upgrade = require("scripts.upgrade")

local TREE = "solarpunk-journey-tree"
local GIFT, BLOSSOM = TREE .. "-gift", "solarpunk-journey-blossom"
-- Seen and heard once, when it begins to give, grows, or closes. Light gathers first, and OPENS says when it is time for the flowers.
local BLOOM, RISE, OPENS, OPENING, CLOSING = TREE .. "-bloom-", TREE .. "-rise-", TREE .. "-opens", TREE .. "-opening", TREE .. "-closing"
local GROWN = "solarpunk_grown" -- the item's tag, in seconds
local SPEED = "solarpunk-garden-growth-speed"
local FULL = look.stages[#look.stages]
local UPDATE_TICKS, TURN = 30, 6 -- see scripts/own-turn.lua
local ROUND = 600

-- storage.journey_trees: a queue of {tree, tick = last looked at, grown = seconds, gift = its beacon while it gives, told = its
-- status, smoke = the pollution that it told, opening = the look that it gets when the light in its crowns is at its peak}, by
-- the tree's unit number. A tree where it can't live has none, as it does nothing there.

local gift_text
local function in_bloom()
  if not gift_text then
    local gain = prototypes.item[BLOSSOM].module_effects.productivity
    gift_text = {"solarpunk.journey-tree-blooming", string.format("%.0f", gain * 100), tostring(prototypes.entity[GIFT].get_supply_area_distance())}
  end
  return gift_text
end

-- `told` tells two statuses apart, so that the same one isn't written again.
local function tell(record, told, light, label)
  if record.told == told then return end
  record.told = told
  record.tree.custom_status = {diode = defines.entity_status_diode[light], label = label}
end

local function take_gift(record)
  local gift = record.gift
  if gift and gift.valid then gift.destroy() end
  record.gift = nil
end

local function give(record)
  if record.gift and record.gift.valid then return end
  local tree = record.tree
  -- Always a normal one: a better tree gives no more.
  local gift = tree.surface.create_entity{name = GIFT, position = tree.position, force = tree.force, create_build_effect_smoke = false}
  if not gift then return end
  gift.destructible = false
  gift.get_module_inventory().insert(BLOSSOM)
  record.gift = gift
end

local function open(record)
  local tree = record.tree
  tree.graphics_variation = record.opening
  record.opening = nil
  tree.surface.create_entity{name = OPENING, position = tree.position}
end

local function visit(record)
  local tree, tick = record.tree, game.tick
  if not tree.valid then return false end
  local air, pollution = garden_air(tree.surface, tree.position)
  local clean = air == 1

  local pace = settings.global[SPEED].value
  if pace == 0 then pace = 1 end -- the setting is for the looks of gardens, and must not keep a tree from ever giving
  local grown = math.min(record.grown + (tick - record.tick) / 60 * air * pace, FULL)
  record.tick, record.grown = tick, grown
  local stage = look.stage_after(grown)
  local flowers = stage >= look.first_flowers

  local variation = look.variation(stage, clean)
  if tree.graphics_variation ~= variation then
    if not (flowers and clean) then
      record.opening = nil
      tree.graphics_variation = variation
      if record.gift then tree.surface.play_sound{path = CLOSING, position = tree.position} end
    elseif record.opening then -- since the last round: nobody told it to
      record.opening = variation
      open(record)
    else
      record.opening = variation
      tree.surface.create_entity{name = BLOOM .. stage, position = tree.position}
      local shown = tree.graphics_variation -- light already rises in a tree with open flowers, and a young one shows none
      local size = look.stage_of(shown)
      if size >= look.first_flowers and shown == look.variation(size, false) then tree.surface.create_entity{name = RISE .. size, position = tree.position} end
    end
  end
  if flowers and clean then give(record) else take_gift(record) end

  if flowers and clean then
    tell(record, "blooming", "green", in_bloom())
  elseif flowers then
    -- Writing a status takes longer than all the rest, and the smoke never stands still: only when it has changed a good deal.
    if record.told ~= "resting" or math.abs(pollution - record.smoke) > record.smoke * 0.1 then
      record.told, record.smoke = nil, pollution
      local here, limit = string.format("%.0f", math.ceil(pollution)), string.format("%.0f", clean_air_limit())
      tell(record, "resting", "yellow", {"solarpunk.journey-tree-resting", here, limit})
    end
  elseif air == 0 then
    tell(record, "stopped", "yellow", {"solarpunk.planter-dirty-air"})
  else
    local minutes = math.ceil((look.stages[look.first_flowers] - grown) / (air * pace) / 60)
    local key = clean and "journey-tree-rooting" or "journey-tree-rooting-slowly"
    tell(record, key .. minutes, clean and "green" or "yellow", {"solarpunk." .. key, tostring(minutes)})
  end
end

-- `shown`: how it looked, if it was here already. A grown tree that is planted comes with closed flowers, and opens here.
local function add(tree, grown, shown)
  if not right_place(tree) then
    tree.graphics_variation = look.variation(look.stage_after(grown), false)
    tree.custom_status = {diode = defines.entity_status_diode.red, label = {"solarpunk.journey-tree-wrong-place"}}
    return
  end
  storage.journey_trees = storage.journey_trees or queue.new()
  tree.graphics_variation = shown or look.variation(look.stage_after(grown), false)
  local record = {tree = tree, tick = game.tick, grown = grown}
  queue.add(storage.journey_trees, tree.unit_number, record)
  script.register_on_object_destroyed(tree)
  visit(record)
end

local function record_of(tree)
  local trees = storage.journey_trees
  local at = trees and trees.index[tree.unit_number]
  return at and trees.list[at]
end

-- The growth of the tree that this one was, before it was moved: from the item in the player's hand or the robot's.
local function moved(event)
  if event.stack and event.stack.valid_for_read and event.stack.is_item_with_tags then return event.stack.get_tag(GROWN) end
  local used = event.consumed_items
  for i = 1, used and #used or 0 do
    if used[i].valid_for_read and used[i].name == TREE and used[i].get_tag(GROWN) then return used[i].get_tag(GROWN) end
  end
  return event.tags and event.tags[GROWN]
end

upgrade.remember(TREE, function(tree)
  local record = record_of(tree)
  return {grown = record and record.grown, shown = tree.graphics_variation}
end)

-- The item remembers how far the tree has grown, and says so.
local function on_mined(event)
  if event.entity.name ~= TREE then return end
  local record = record_of(event.entity)
  if not record or record.grown < 60 then return end -- as good as new
  for i = 1, #event.buffer do
    local stack = event.buffer[i]
    if stack.valid_for_read and stack.name == TREE then
      stack.set_tag(GROWN, record.grown)
      stack.custom_description =
        {"", {"entity-description." .. TREE}, "\n", {"solarpunk.journey-tree-keeps-growth", string.format("%.0f", math.floor(record.grown / FULL * 100))}}
    end
  end
end

local events = built.events({TREE, GIFT}, function(entity, event)
  local cloned = event.name == defines.events.on_entity_cloned
  if entity.name == GIFT then
    if cloned then entity.destroy() end -- the cloned tree gets its own
    return
  end
  local old = upgrade.taken(entity)
  local source = cloned and event.source.valid and record_of(event.source)
  add(entity, old and old.grown or source and source.grown or moved(event) or 0, old and old.shown or source and entity.graphics_variation or nil)
end)

events[defines.events.on_player_mined_entity] = on_mined
events[defines.events.on_robot_mined_entity] = on_mined

-- However the tree went, its gift goes with it. The queue drops the rest on its next round.
events[defines.events.on_object_destroyed] = function(event)
  local trees = storage.journey_trees
  local at = trees and event.type == defines.target_type.entity and trees.index[event.useful_id]
  if at then take_gift(trees.list[at]) end
end

-- Another mod moved the tree: it gives where it is now.
events[defines.events.script_raised_teleported] = function(event)
  local record = event.entity.name == TREE and record_of(event.entity)
  if not record then return end
  take_gift(record)
  visit(record)
end

-- The light in its crowns is at its peak.
events[defines.events.on_script_trigger_effect] = function(event)
  if event.effect_id ~= OPENS then return end
  local surface, position = game.get_surface(event.surface_index), event.source_position
  local tree = surface and position and surface.find_entity(TREE, position)
  local record = tree and record_of(tree)
  if record and record.opening then open(record) end
end

local function start() storage.journey_trees = storage.journey_trees or queue.new() end

local mined = {{filter = "name", name = TREE}}

return
{
  on_init = start,
  on_configuration_changed = start,
  events = events,
  wants = {[defines.events.on_player_mined_entity] = mined, [defines.events.on_robot_mined_entity] = mined},
  on_nth_tick = own_turn.add(UPDATE_TICKS, TURN, function(event)
    local trees = storage.journey_trees
    if not (trees and trees.list[1]) then return end
    queue.step(trees, queue.part(trees, math.floor(event.tick / UPDATE_TICKS), ROUND / UPDATE_TICKS), visit)
  end),
}
