-- The windows where the player picks the look of a retired machine, one for each size: see prototypes/base/retired-looks.lua.
local libs = {}
for i, size in ipairs(require("prototypes.base.retired-looks")) do
  local short = size.name:gsub("^solarpunk%-", "")
  libs[i] = require("scripts.choice-window")
  {
    entity = size.name, window = size.name .. "-window",
    choice = require("scripts.choice")(size.looks, 1),
    -- the game's own machine: its name in the player's language, and its icon, as a window ignores the places of a sprite's layers
    name_of = function(look) return prototypes.entity[look].localised_name end,
    sprite_of = function(look) return "entity/" .. look end,
    windows = short .. "-windows", copied = "copied-" .. short,
  }
end
return libs
