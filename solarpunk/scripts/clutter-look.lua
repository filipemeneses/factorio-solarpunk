-- The look of garden clutter and the side it shows: see prototypes/base/clutter-looks.lua.
local looks = require("prototypes.base.clutter-looks")
return require("scripts.choice")(looks.names, looks.sides)
