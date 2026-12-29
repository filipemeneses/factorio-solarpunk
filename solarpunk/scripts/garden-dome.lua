-- What hangs and grows in the garden domes on ships (prototypes/compat/garden-dome.lua): bare earth, the sapling, each planet's
-- lights as soon as the dome has all it needs of them, and the tree in a few stages while it grows, until it is taken out.
--
-- The game can't show a machine's ingredients or its progress in its picture, so this draws them. Each dome is looked at once
-- a second, and drawn only when something changed.
local built = require("scripts.built")
local domes = require("scripts.dome-look")
local lights = require("prototypes.base.journey-lights")
local own_turn = require("scripts.own-turn")
local queue = require("scripts.queue")
local right_place = require("scripts.right-place")

local NAME, TREE, SAPLING = "solarpunk-garden-dome", "solarpunk-journey-tree", "solarpunk-sapling"
local UPDATE_TICKS, TURN = 20, 13 -- see scripts/own-turn.lua
local ROUND = 60
local LAST = 2.3 -- seconds before it is done: the tree comes into flower while its lamps still burn

-- storage.garden_domes: a queue of {dome, drawn = {[what] = a drawing}, items = how many were in it, tree = the sprite of
-- what grows in it, coming = the stage that is just coming into view, locked = whether its tree waits for the research}, by the
-- dome's unit number. A dome outside of space has none.

-- Draws `sprite` in the dome in place of what was drawn as `what`, or nothing.
local function draw(record, what, sprite, layer)
  local old = record.drawn[what]
  if old and old.valid then
    if old.sprite == sprite then return end
    old.destroy()
  end
  record.drawn[what] = sprite and rendering.draw_sprite
  {
    sprite = sprite, surface = record.dome.surface, target = record.dome, render_layer = layer,
  } or nil
end

-- What grows in the dome: its sprite, and its stage if it has begun.
local function tree_in(dome, input)
  local stage
  if dome.is_crafting() then
    local progress = dome.crafting_progress
    stage = math.min(1 + math.floor(progress * (domes.stages - 1)), domes.stages - 1)
    -- Only near the end it asks how long is left: that is slower than all the rest.
    if progress > 0.95 and (1 - progress) * dome.get_recipe().energy / dome.crafting_speed < LAST then stage = domes.stages end
  elseif dome.get_output_inventory().get_item_count(TREE) > 0 then
    stage = domes.stages
  end
  if stage then return domes.growing(stage), stage end
  return input.get_item_count(SAPLING) > 0 and domes.sapling or nil
end

-- The game holds back the recipes that wait for research, but not the one that a machine is made for. So the script holds the tree
-- back: it stops as soon as it has begun, and goes on once it is researched. Until it has begun nothing is switched off, so that
-- the dome's own status can tell what is missing.
local function hold_back(record, growing)
  local dome = record.dome
  local locked = growing and not dome.force.recipes[TREE].enabled
  if locked == record.locked then return end
  record.locked = locked
  dome.disabled_by_script = locked
  dome.custom_status = locked and {diode = defines.entity_status_diode.yellow, label = {"solarpunk.garden-dome-locked"}} or nil
end

local function visit(record)
  local dome = record.dome
  if not dome.valid then return false end
  hold_back(record, dome.is_crafting())
  local input = dome.get_inventory(defines.inventory.crafter_input)
  local tree, stage = tree_in(dome, input)
  local items = input.get_item_count()
  if tree == record.tree and items == record.items then return end
  if stage and record.tree and tree ~= record.tree and stage ~= record.coming and dome.is_crafting() then
    dome.surface.create_entity{name = domes.appears(stage), position = dome.position}
    record.coming = stage -- and next time it stands there
    return
  end
  record.tree, record.items, record.coming = tree, items, nil
  draw(record, "tree", tree, domes.tree_layer)
  -- They hang there from the first sapling to the grown tree, though the game takes them out of the dome as it starts to grow.
  local hung = tree ~= nil and tree ~= domes.sapling
  for _, light in ipairs(lights) do
    if prototypes.item[light.item] then
      draw(record, light.planet, (hung or input.get_item_count(light.item) >= lights.amount) and domes.light(light.planet) or nil, domes.light_layer)
    end
  end
end

local function add(dome)
  if storage.garden_domes.index[dome.unit_number] then return end
  if not right_place(dome) then -- a script built it: the game lets nobody else do it
    dome.disabled_by_script = true
    dome.custom_status = {diode = defines.entity_status_diode.red, label = {"solarpunk.garden-dome-wrong-place"}}
    return
  end
  local record = {dome = dome, drawn = {}}
  queue.add(storage.garden_domes, dome.unit_number, record)
  visit(record)
end

-- Afresh: a mod may have come or gone, and with it a planet's light.
local function rebuild()
  for _, record in pairs(storage.garden_domes and storage.garden_domes.list or {}) do
    for _, drawing in pairs(record.drawn) do if drawing.valid then drawing.destroy() end end
  end
  storage.garden_domes = queue.new()
  if not prototypes.entity[NAME] then return end -- only with Space Age
  for _, surface in pairs(game.surfaces) do
    for _, dome in pairs(surface.find_entities_filtered{name = NAME}) do add(dome) end
  end
end

local function found(dome) if storage.garden_domes then add(dome) else rebuild() end end

local events = built.events(NAME, found)

-- The dome's created_effect: it also reports the domes another mod builds without telling anyone.
events[defines.events.on_script_trigger_effect] = function(event)
  local dome = event.effect_id == NAME and event.target_entity
  if dome and dome.valid then found(dome) end
end

return
{
  on_init = rebuild,
  on_configuration_changed = rebuild,
  events = events,
  on_nth_tick = own_turn.add(UPDATE_TICKS, TURN, function(event)
    local all = storage.garden_domes
    if not (all and all.list[1]) then return end
    queue.step(all, queue.part(all, math.floor(event.tick / UPDATE_TICKS), ROUND / UPDATE_TICKS), visit)
  end),
}
