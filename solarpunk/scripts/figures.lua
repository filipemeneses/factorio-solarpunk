-- The figures of every planet, set by set (prototypes/compat/figure-sets.lua): the window where the player picks a look, and R, which turns a figure as it turns garden
-- clutter. A set that lives also grows, with the canopies and the root arches (scripts/growing.lua). Returns their libraries for control.lua.
local choices, window, turned = require("scripts.choice"), require("scripts.choice-window"), require("scripts.turned-looks")
local growing = require("scripts.growing")

-- A blueprint shows a figure as it was copied, but what is built of it is new. A better one goes on where the old one was.
local function growth(set, look)
  growing.kind({set.name},
  {
    stages = set.stages, status = set.status, any_air = true, get = look.get_stage,
    set = function(figure, stage)
      look.set_stage(figure, stage)
      return figure
    end,
  })
  return
  {
    seconds = growing.seconds,
    built = function(figure, event, old)
      local cloned = event.name == defines.events.on_entity_cloned
      if not old and not cloned then look.set_stage(figure, 1) end
      growing.add(figure, old and old.seconds or cloned and growing.seconds(event.source) or nil)
    end,
  }
end

local libraries = {}
for _, set in ipairs(require("prototypes.compat.figure-sets")) do
  local name, look = set.name, choices(set.looks, set.sides)
  libraries[#libraries + 1] = turned(name, look, set.sides, "entity-build/" .. set.like[2], set.stages and growth(set, look))
  libraries[#libraries + 1] = window
  {
    entity = name, window = name .. "-window", choice = look, prefix = "figure-", windows = name .. "-windows", copied = name .. "-copied",
  }
end
return libraries
