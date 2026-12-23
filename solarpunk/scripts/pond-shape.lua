-- The shape of a garden pond and how far it has grown: see prototypes/base/ponds.lua.
local ponds = require("prototypes.base.ponds")
return require("scripts.choice")(ponds.shapes, ponds.stages)
