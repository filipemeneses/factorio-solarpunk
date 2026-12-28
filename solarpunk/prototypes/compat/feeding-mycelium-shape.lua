-- What the feeding mycelium's prototypes (prototypes/compat/feeding-mycelium.lua) and its script (scripts/feeding-mycelium.lua) both have to know.
local shape =
{
  NAME = "solarpunk-feeding-mycelium",
  FOOD = "nutrients", -- also the name of the fuel category: whatever burns it is fed
  ROT = "spoilage",
  REACH = 7, -- tiles from the middle of the mound: 6 beyond its sides, a square of 14 by 14
  PACE = 10, -- seconds for a tile of thread
  SHARE = 0.1, -- of what it hands on, for itself
  ROT_FOR_FOOD = 10, -- as in the game's own recipe
  ROT_SPOILT = 0.5, -- and that food is as old as there
  FEW = 4, -- so many machines live on spoilage: mash, jelly, bioflux and nutrients are the smallest farm that feeds itself
  PICTURES = 6, -- of each piece of thread
  CORD = 2, -- threads that feed so many machines are cords
  -- The ways a piece of thread runs from its tile, away from the mound: {name, x, y}. Threads fork forward, so all eight are pictures of their own.
  WAYS = {{"e", 1, 0}, {"se", 1, 1}, {"s", 0, 1}, {"sw", -1, 1}, {"w", -1, 0}, {"nw", -1, -1}, {"n", 0, -1}, {"ne", 1, -1}},
}

-- A tile, counted from the mound's middle, as one number, and which picture its piece has.
function shape.key(x, y) return (y + 32) * 64 + x + 32 end
function shape.picture(k) return k * 5 % shape.PICTURES + 1 end

return shape
