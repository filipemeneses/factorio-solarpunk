-- Lightning flowers light up when a bolt falls close by. The lightning's own rings find them (prototypes/final/lightning.lua) and raise one event for each flower and
-- each ring that reaches it, the innermost ring first. There is no list of flowers, nothing is stored, and the game itself waits, plays and ends each flash.
local FLOWERS = "solarpunk-lightning-flowers"
local RINGS = #require("prototypes.compat.lightning-rings")

local ring_of = {} -- by effect
for ring = 1, RINGS do ring_of[FLOWERS .. "-" .. ring] = ring end

-- The flowers lit in this tick. It only counts within the tick, so it needs no saving.
local lit, lit_at = {}, nil

return
{
  events =
  {
    [defines.events.on_script_trigger_effect] = function(event)
      local ring = ring_of[event.effect_id]
      local flower = ring and event.target_entity
      if not (flower and flower.valid) then return end
      if lit_at ~= event.tick then
        lit, lit_at = {}, event.tick
        flower.surface.play_sound{path = FLOWERS .. "-ring", position = flower.position}
      end
      local number = flower.unit_number
      if lit[number] then return end
      lit[number] = true
      flower.surface.create_entity{name = FLOWERS .. "-flash-" .. flower.graphics_variation .. "-" .. ring, position = flower.position}
    end,
  },
}
