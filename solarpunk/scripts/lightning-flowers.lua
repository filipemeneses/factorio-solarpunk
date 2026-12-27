-- Lightning flowers light up when a bolt falls close by. The lightning's own rings find them (prototypes/final/lightning.lua) and raise one event for each flower and
-- each ring that reaches it, the innermost ring first. The game itself waits, plays and ends each flash.
--
-- A flower that has flashed rests for REST ticks. That makes one flash of a bolt whose three rings all reach it, and above all it keeps the flowers beside a
-- lightning collector calm: it draws every bolt of a wide land, and without the rest they flickered all night with up to ten flashes on top of each other.
local built = require("scripts.built")
local upgrade = require("scripts.upgrade")

local FLOWERS = "solarpunk-lightning-flowers"
local REST = 240 -- twice as long as a flash

-- An upgrade to another quality keeps the look that chance once gave.
upgrade.remember(FLOWERS, function(flower) return flower.graphics_variation end)
local events = built.events(FLOWERS, function(flower)
  local look = upgrade.taken(flower)
  if look then flower.graphics_variation = look end
end)

local rung_at -- only counts within the tick, so it needs no saving

events[FLOWERS .. "-struck"] = function(event)
  local flower = event.target_entity
  if not (flower and flower.valid) then return end
  local number, now = flower.unit_number, event.tick
  -- When each flower last flashed: in the present span of REST ticks and in the one before it. What is older is dropped whole, so nothing has to be tidied up.
  local lit = storage.flowers_lit
  if not lit or now - lit.since >= REST then
    lit = {since = now, new = {}, old = lit and now - lit.since < 2 * REST and lit.new or {}}
    storage.flowers_lit = lit
  end
  local last = lit.new[number] or lit.old[number]
  if last and now - last < REST then return end
  lit.new[number] = now
  flower.surface.create_entity{name = FLOWERS .. "-flash-" .. flower.graphics_variation .. "-" .. event.effect_id, position = flower.position}
  if rung_at ~= now then -- one faint ring of glass for a bolt
    rung_at = now
    flower.surface.play_sound{path = FLOWERS .. "-ring", position = flower.position}
  end
end

return {events = events}
