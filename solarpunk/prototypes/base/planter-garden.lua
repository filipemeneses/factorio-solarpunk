-- What a planter box needs and grows, and what a sprinkler, a garden pond and the soil sprayer give. Used by the prototypes and by the scripts.
return
{
  connection = "solarpunk-planter-box", -- the kind of water connection boxes and collectors share, and pipes lack
  drinks = 1,       -- water a second
  absorbs = 0.5,    -- pollution a minute, by a green box
  chunk_absorbs = 8, -- pollution a minute, by all the boxes in one chunk together
  reach = 6,        -- tiles from the box's middle that its garden fills
  unlock_tiles = 50, -- of garden grown round planter boxes earn the Gardening technology
  hive_tiles = 100, -- and these the beehive, and
  grove_tiles = 200, -- these the Daisugi grove, all counted from the first tile
  sprinkles = 5,    -- water a second that a sprinkler rains, however many boxes stand in it
  rain = 6.5,       -- tiles from a sprinkler to the middle of the boxes it reaches
  pond_reach = 8,   -- tiles from a pond's middle to the middle of the boxes it waters and the garden tiles it hurries
  pond_growth = 1.5, -- times as fast as a garden grows by itself
  soak = 300,       -- seconds that a box sprayed through and through goes without other water
  soak_steps = 30,  -- drops of the soil sprayer that takes: a second of spraying
}
