-- The lights that the journey tree is grown with: one kind from each planet. They hang in the garden dome as soon as it has
-- them, and later in the tree's branches at night. This table is the only place that knows their names.
--
-- A light whose item doesn't exist isn't in the recipe, and hangs nowhere (prototypes/final/journey-lights.lua). So a planet's
-- light joins in by itself once it is there under its name.
return
{
  amount = 10, -- of each kind
  -- color: of its glow.
  {planet = "nauvis", item = "solarpunk-beeswax-lantern", color = {1, 0.75, 0.4}},
  {planet = "vulcanus", item = "solarpunk-ember-lantern", color = {1, 0.4, 0.15}},
  {planet = "gleba", item = "solarpunk-mycelium-lamp", color = {0.4, 1, 0.55}},
  {planet = "fulgora", item = "solarpunk-lightning-flowers", color = {0.75, 0.55, 1}},
  {planet = "aquilo", item = "solarpunk-ice-lantern", color = {0.6, 0.85, 1}},
}
