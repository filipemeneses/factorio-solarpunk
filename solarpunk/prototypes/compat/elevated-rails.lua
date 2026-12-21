-- Elevated Rails gives vanilla's trains their ramp wheels and elevated sounds in its own data-updates, after
-- the solar locomotive was copied from the locomotive, so copy those here.

local vanilla = data.raw["locomotive"]["locomotive"]
local train = data.raw["locomotive"]["solarpunk-solar-locomotive"]
for _, key in pairs({"wheels", "elevated_rail_sound", "drive_over_elevated_tie_trigger"}) do
  train[key] = table.deepcopy(vanilla[key])
end
