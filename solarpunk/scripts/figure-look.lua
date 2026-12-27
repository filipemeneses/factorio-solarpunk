-- The look of a scrap figure and the side it shows: see prototypes/compat/figure-looks.lua.
local looks = require("prototypes.compat.figure-looks")
return require("scripts.choice")(looks.names, looks.sides)
