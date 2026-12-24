-- What a topiary is clipped into and how far it has withered: see prototypes/base/topiaries.lua.
local topiaries = require("prototypes.base.topiaries")
return require("scripts.choice")(topiaries.shapes, topiaries.stages)
