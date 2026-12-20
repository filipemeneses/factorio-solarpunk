-- Space Age extras (loaded only when space-age is on): reforestation with the agricultural
-- tower, Gleba biochamber products, spoilage as biogas feedstock, agricultural-science techs.

-- The wind pole's rotor needs air: it can't be built on space platforms, which have no pressure.
-- (Surface conditions need Space Age: base refuses to load an entity that has them.)
data.raw["electric-pole"]["solarpunk-wind-pole"].surface_conditions =
{
  {property = "pressure", min = 10},
}

-- The sunflower tracker follows the sun across a planet's sky: it can't be built on space
-- platforms, which have no gravity.
data.raw["simple-entity-with-owner"]["solarpunk-sunflower-tracker"].surface_conditions =
{
  {property = "gravity", min = 0.1},
}
