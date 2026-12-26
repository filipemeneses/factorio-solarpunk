-- A thrown bag of fertilizer feeds the garden plot it lands on (scripts/garden-growth.lua). A bag that
-- would do nothing there is not used up: it goes back to whoever threw it, with a word on why.

local gardens = require("scripts.garden-growth")

local BAG = require("scripts.bag")
local NAME = "solarpunk-fertilizer" -- of what a bag does where it lands

local function give_back(event, surface, reason)
  local bag = {name = BAG, count = 1, quality = event.quality}
  local thrower = event.cause_entity or event.source_entity
  local inserted = 0
  if thrower and thrower.valid and thrower.type == "character" then
    inserted = thrower.insert(bag)
    if thrower.player then
      thrower.player.create_local_flying_text{
        text = {"solarpunk.fertilizer-" .. reason}, surface = surface, position = event.target_position}
    end
  end
  if inserted == 0 then
    surface.spill_item_stack{position = event.target_position, stack = bag, enable_looted = true}
  end
end

return {events = {[defines.events.on_script_trigger_effect] = function(event)
  if event.effect_id ~= NAME then return end
  local surface = game.surfaces[event.surface_index]
  if not (surface and event.target_position) then return end
  local reason = gardens.feed(surface, event.target_position)
  if reason then give_back(event, surface, reason) end
end}}
