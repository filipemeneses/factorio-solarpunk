-- Written by factorio-art, examples/daisugi-grove/pack_grey.py. Read by the prototype and the script.
return
{
  trees = {{-2.2, 2.0}, {-2.5, -0.5}, {-2.0, -2.5}, {0.1, -2.7}, {2.2, -2.4}, {2.5, -0.3}}, -- from the middle of the grove, in the order they are cut
  poles = 5, -- on each tree, cut one after another
  pictures = 60, -- of a tree, from its first cut round to the next
  headings = 120, -- pictures of the arm in one turn, clockwise from the shed
  turns = {14, 18, 19, 16, 13, 42, 43, 39, 35, 35, 56, 55, 52, 51, 54, 67, 64, 61, 62, 66, 76, 73, 71, 74, 77, 90, 86, 87, 94, 94}, -- the arm's heading at each pole
  reach = 26, -- pictures of the arm fetching a pole
  sawn = 16, -- the picture of those from which the pole is in the claw
  strip = 56, -- pictures of the arm stripping it into the shed
  front = 3.4, -- the arm is drawn over all the trees, and under what stands south of the grove
}
