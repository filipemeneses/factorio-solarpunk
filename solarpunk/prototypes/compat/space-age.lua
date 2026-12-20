-- Space Age extras (loaded only when space-age is on): reforestation with the agricultural
-- tower, Gleba biochamber products, spoilage as biogas feedstock, agricultural-science techs.

-- The wind pole's rotor needs air: it can't be built on space platforms, which have no pressure.
-- (Surface conditions need Space Age: base refuses to load an entity that has them.)
data.raw["electric-pole"]["solarpunk-wind-pole"].surface_conditions =
{
  {property = "pressure", min = 10},
}
