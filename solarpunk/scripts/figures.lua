-- The figures of every planet, set by set (prototypes/compat/figure-sets.lua): the window where the player picks a look, and R, which turns a figure as it turns garden
-- clutter. Returns their libraries for control.lua.
local choices, window, turned = require("scripts.choice"), require("scripts.choice-window"), require("scripts.turned-looks")

local libraries = {}
for _, set in ipairs(require("prototypes.compat.figure-sets")) do
  local name, look = set.name, choices(set.looks, set.sides)
  libraries[#libraries + 1] = turned(name, look, set.sides, "entity-build/" .. set.like[2])
  libraries[#libraries + 1] = window
  {
    entity = name, window = name .. "-window", choice = look, prefix = "figure-", windows = name .. "-windows", copied = name .. "-copied",
  }
end
return libraries
