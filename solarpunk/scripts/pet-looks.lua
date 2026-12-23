-- What a pet can look like. Saves hold the names, so new ones can go anywhere. The game tints the coat's own picture layer.
return
{
  animals = {"cat", "dog"},
  coats = {"ginger", "cream", "tan", "brown", "black", "grey", "slate", "white"},
  tints =
  {
    ginger = {0.78, 0.47, 0.25}, cream = {0.90, 0.76, 0.55}, tan = {0.72, 0.54, 0.35}, brown = {0.45, 0.31, 0.21},
    black = {0.215, 0.20, 0.195}, grey = {0.60, 0.62, 0.63}, slate = {0.41, 0.47, 0.56}, white = {0.97, 0.95, 0.92},
  },
  -- Tiles on the ground for one round of the legs, as the pictures were made (factorio-art examples/pets).
  strides = {cat = {walk = 0.43, run = 2.16}, dog = {walk = 0.55, run = 2.44}},
  naps = {8, 1, 2}, -- the ways an animal can lie curled up: north-west, north and north-east
  -- As for birds (scripts/perches.lua): a pet on a bench aims at the ground before it, with a picture this many tiles higher.
  lifts = {0.35, 0.75, 1.15},
}
