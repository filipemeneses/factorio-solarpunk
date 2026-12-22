-- Written by factorio-art, examples/daisugi-grove/pack_grove.py. Read by the prototype and the script.
return
{
  trees = {{-2.2, 2.0}, {-2.5, -0.5}, {-2.0, -2.5}, {0.1, -2.7}, {2.2, -2.4}, {2.5, -0.3}}, -- from the middle of the grove, in the order they are cut
  poles = 5, -- on each tree, cut one after another
  turns = {16, 39, 54, 64, 74, 90}, -- the picture of the turning arm at each tree
  turn = 91, -- pictures of the arm turning, clockwise from the shed
  unfold = 8, -- pictures of it reaching out to a tree, and as many coming back with a pole
  reach = 12, -- pictures at each pole
  sawn = 8, -- the picture of those from which the pole is off the tree
  strip = 72, -- pictures of stripping it into the shed
  front = 3.4, -- the arm is drawn over all the trees, and under what stands south of the grove
}
