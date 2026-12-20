-- Space Age extras (loaded only when space-age is on): reforestation with the agricultural
-- tower, Gleba biochamber products, spoilage as biogas feedstock, agricultural-science techs.

-- The wind pole's rotor needs air: it can't be built on space platforms, which have no pressure.
-- (Surface conditions need Space Age: base refuses to load an entity that has them.)
data.raw["electric-pole"]["solarpunk-wind-pole"].surface_conditions =
{
  {property = "pressure", min = 10},
}

-- The wind turbines need air too, and more of it: 400 hPa keeps them out of space and off Aquilo
-- (300 hPa), so they need no frozen art. Nauvis has 1000, Fulgora 800, Gleba 2000, Vulcanus 4000.
for _, name in pairs({"solarpunk-wind-turbine", "solarpunk-wind-turbine-2"}) do
  data.raw["electric-energy-interface"][name].surface_conditions =
  {
    {property = "pressure", min = 400},
  }
end
