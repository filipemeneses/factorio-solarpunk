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
  strides = {cat = {walk = 0.485, run = 2.16}, dog = {walk = 0.58, run = 2.44}},
  steps = {walk = 16, run = 8}, -- pictures in a stride
  naps = {8, 1, 2}, -- the ways an animal can lie curled up: north-west, north and north-east
  -- As for birds (scripts/perches.lua): a pet on a bench aims at the ground before it, with a picture this many tiles higher.
  lifts = {0.35, 0.75, 1.15},
  -- Vehicles a pet rides on: the bicycle's rear rack, the rover's bed and the back of the car. The user wants no others. In tiles from the vehicle's middle as it is drawn:
  --   back: how far behind it the pet sits; side: how far off centre the picture is; seats: to the right of the middle
  --   front: how far to the south it is sorted, so that nothing of the vehicle covers it: the rider does on a bicycle, the bed never does
  --   lift: how high the seat is drawn over the spot the pet is sorted by; high: the seat over the ground, for the shadow
  rides =
  {
    ["solarpunk-bicycle-ridden"] = {clip = "rack", back = 0.64, side = -0.42, lift = 0.20, front = 0, high = 0.62, seats = {0}},
    ["solarpunk-solar-rover"] = {clip = "bed", back = 0.90, side = 0, lift = 1.33, front = 0.9, high = 0.60, seats = {-0.32, 0.32}},
    ["car"] = {clip = "car", back = 0.68, side = 0, lift = 1.33, front = 0.88, high = 0.60, seats = {-0.25, 0.25}}, -- the game's own; only the pet is drawn, the car stays as it is
  },
}
