-- Space Age extras (loaded only when space-age is on): reforestation with the agricultural
-- tower, Gleba biochamber products, spoilage as biogas feedstock, agricultural-science techs.

-- The wind pole's rotor needs air: it can't be built on space platforms, which have no pressure.
-- (Surface conditions need Space Age: base refuses to load an entity that has them.)
data.raw["electric-pole"]["solarpunk-wind-pole"].surface_conditions =
{
  {property = "pressure", min = 10},
}

-- Sun-powered buildings run without fuel, so they need sunlight at least half as strong as Nauvis's.
-- Nauvis (100), Vulcanus (400) and Gleba (50) qualify; Fulgora (20) and Aquilo (1) don't. Like
-- vanilla furnaces they also need air (pressure), which keeps them off space platforms.
-- Planned sun-powered machines should use the same rule.
local function sunlit_conditions()
  return
  {
    {property = "solar-power", min = 50},
    {property = "pressure", min = 10},
  }
end

data.raw["furnace"]["solarpunk-solar-furnace"].surface_conditions = sunlit_conditions()
data.raw["furnace"]["solarpunk-solar-kiln"].surface_conditions = sunlit_conditions()
