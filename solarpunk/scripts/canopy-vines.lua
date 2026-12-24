-- Which of the four vines a timber canopy has, and how far it has climbed, held in the entity's graphics variation:
-- four stages for each vine. Used by the prototype too.
local STAGES = 4
local vines = require("scripts.choice")({"1", "2", "3", "4"}, STAGES)
vines.stages = STAGES
return vines
