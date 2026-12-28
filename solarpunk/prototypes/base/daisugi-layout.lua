-- Written by factorio-art, examples/daisugi-grove/pack_grove.py. Read by the prototype and the script.
return
{
  trees = {{-2.2, 2.0}, {-2.5, -0.5}, {-2.0, -2.5}, {0.1, -2.7}, {2.2, -2.4}, {2.5, -0.3}}, -- the old trunks, from the middle of the grove
  -- The poles in the order they are cut, tree after tree: from the middle of the grove, and which of the poles' sheets.
  poles =
  {
    {-2.735, 2.006, 1},
    {-2.440, 2.489, 3},
    {-1.813, 2.400, 5},
    {-1.544, 1.991, 2},
    {-2.269, 1.575, 4},
    {-2.866, -0.867, 2},
    {-3.045, -0.271, 4},
    {-2.405, -0.058, 1},
    {-1.868, -0.552, 3},
    {-2.254, -0.781, 5},
    {-2.444, -2.185, 3},
    {-1.613, -2.210, 5},
    {-1.406, -2.441, 2},
    {-1.892, -2.829, 4},
    {-2.552, -2.715, 1},
    {0.626, -2.810, 4},
    {0.102, -3.145, 1},
    {-0.396, -2.823, 3},
    {-0.351, -2.360, 5},
    {0.466, -2.299, 2},
    {1.639, -2.581, 5},
    {1.748, -2.117, 2},
    {2.295, -2.008, 4},
    {2.817, -2.482, 1},
    {2.387, -2.791, 3},
    {2.428, -0.646, 1},
    {1.997, -0.382, 3},
    {2.152, -0.010, 5},
    {2.843, 0.145, 2},
    {3.041, -0.485, 4},
  },
  -- In a grove that is turned the water comes in where a tree stands. That tree then has this place in the south, where the inlet of the others is.
  moved =
  {
    from = {east = 2, south = 4, west = 6}, -- which tree it is, by where the grove faces
    tree = {-0.6, 2.12},
    poles = {{-0.211, 2.313, 2}, {-0.132, 1.954, 4}, {-0.786, 1.911, 1}, {-1.152, 2.007, 3}, {-0.890, 2.469, 5}},
  },
  on_tree = 5, -- poles on each tree
  kinds = 5, -- different poles
  stages = 60, -- pictures of a pole's growth, after an empty first one
  turns = {15, 38, 53, 63, 74, 89, 6}, -- the picture of the turning arm at each tree, the last at the moved one
  turn = 90, -- pictures of the arm turning, clockwise from the shed
  reach = 26, -- pictures of it unfolding to a pole, cutting it and lifting it off
  sawn = 20, -- the picture of those from which the pole is off the tree
  back = 8, -- pictures of it folding again with a pole
  strip = 72, -- pictures of stripping it into the shed
  height = 0.7071, -- a pole's sheet is drawn from its foot, which is one tile up: this far on the screen
  behind = 0.6, -- the old trunks are sorted as if they stood this much further back, behind all their poles
  front = 3.4, -- the arm is drawn over all the trees, and under what stands south of the grove
}
