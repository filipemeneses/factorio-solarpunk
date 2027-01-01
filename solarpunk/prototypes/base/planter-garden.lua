-- What a planter box needs and grows, and what a sprinkler, a garden pond and the soil sprayer give. Used by the prototypes and by the scripts.
return
{
  connection = "solarpunk-planter-box", -- the kind of water connection boxes and collectors share, and pipes lack
  -- And those by which only collectors join, at the other half of a box's side. Two, so that boxes side by side, one's east on the other's
  -- west, never face the same kind: they are joined once already.
  turned = {north = "solarpunk-planter-box-turned-1", west = "solarpunk-planter-box-turned-1", south = "solarpunk-planter-box-turned-2", east = "solarpunk-planter-box-turned-2"},
  drinks = 1,       -- water a second
  absorbs = 0.5,    -- pollution a minute, by a green box
  chunk_absorbs = 8, -- pollution a minute, by all the boxes in one chunk together
  reach = 6,        -- tiles from the box's middle that its garden fills
  sprinkles = 5,    -- water a second that a sprinkler rains, however many boxes stand in it
  rain = 6.5,       -- tiles from a sprinkler to the middle of the boxes it reaches
  pond_reach = 8,   -- tiles from a pond's middle to the middle of the boxes it waters and the garden tiles it hurries
  pond_growth = 1.5, -- times as fast as a garden grows by itself
  soak = 300,       -- seconds that a box sprayed through and through goes without other water
  soak_steps = 30,  -- drops of the soil sprayer that takes: a second of spraying
  hardy_packs = 100, -- of each science pack for the first level of Hardy plants, and so many more for each later one than for the one before
  hardier = 0.5,     -- how much dirtier the air may be with each level, in parts of the clean air limit
}
