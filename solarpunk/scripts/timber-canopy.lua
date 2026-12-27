-- Vines climb the timber canopy (scripts/growing.lua). A new one is bare but for a young plant at the foot of its post. In clean air
-- the vine is up on the roof after about 10 minutes, along some beams after 30, and along most of them, in flower, after 2 hours. It
-- never starts again when the canopy's quality changes.
local built = require("scripts.built")
local growing = require("scripts.growing")
local upgrade = require("scripts.upgrade")
local vines = require("scripts.canopy-vines")

local CANOPY = "solarpunk-timber-canopy"
local OLD_LOOK = 3 -- the stage every canopy had before 0.7.0, when none grew

growing.kind({CANOPY},
{
  stages = {0, 600, 1800, 7200},
  status = "vines-growing",
  get = vines.get_look,
  set = function(canopy, stage)
    vines.set_look(canopy, stage)
    return canopy
  end,
})

upgrade.remember(CANOPY, function(canopy) return {variation = canopy.graphics_variation, seconds = growing.seconds(canopy)} end)

return
{
  -- Canopies from before the vines grew: their picture number was the vine, 1 to 4, and they keep their look.
  on_configuration_changed = function()
    if storage.canopies then return end
    for _, surface in pairs(game.surfaces) do
      for _, canopy in pairs(surface.find_entities_filtered{name = CANOPY}) do
        canopy.graphics_variation = (math.min(canopy.graphics_variation, #vines.names) - 1) * vines.stages + OLD_LOOK
        growing.add(canopy)
      end
    end
  end,
  events = built.events(CANOPY, function(canopy, event)
    -- The game picks the vine, and a stage with it. A blueprint also remembers the growth of the canopy it copied.
    local old = upgrade.taken(canopy)
    if old then
      canopy.graphics_variation = old.variation
    elseif event.name ~= defines.events.on_entity_cloned then
      vines.set_look(canopy, 1)
    end
    growing.add(canopy, old and old.seconds)
  end),
}
