-- For a building that looks the same from every side: rotated_sound = require("prototypes.quiet-turn").
-- Such a one must not have the flag "not-rotatable", because the game refuses to turn or flip any blueprint that holds one. Without the flag the R key
-- turns it, which nobody can see, so nobody should hear it either.
return {filename = "__core__/sound/silence-1sec.ogg"}
