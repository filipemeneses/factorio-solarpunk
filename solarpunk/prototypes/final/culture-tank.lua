-- For every quality there is by now: a better tank is sturdier and must not eat faster, as better crafting machines work faster; and what a culture of each does.
local shape = require("prototypes.compat.culture-tank-shape")

local speeds, values = {}, {}
for name, quality in pairs(data.raw["quality"]) do
  speeds[name] = 1
  values[name] = {"solarpunk.culture-speed-value", string.format("%.4g", 100 * shape.SPEED * (1 + shape.BETTER * quality.level))}
end
data.raw["assembling-machine"][shape.NAME].crafting_speed_quality_multiplier = speeds
data.raw["module"][shape.CULTURE].custom_tooltip_fields =
{
  {name = {"solarpunk.culture-speed"}, value = values["normal"], quality_header = "quality-tooltip.increases", quality_values = values},
}
