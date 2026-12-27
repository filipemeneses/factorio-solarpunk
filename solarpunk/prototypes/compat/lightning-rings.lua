-- How far round a bolt the lightning flowers light up, from the inside out: `radius` in tiles, then after how many ticks they begin, by how many more
-- chance may put it off, and how bright they are. Used by the prototypes; the scripts only need how many there are.
return
{
  {radius = 2, delay = 0, chance = 5, strength = 1},
  {radius = 4, delay = 7, chance = 8, strength = 0.8},
  {radius = 6, delay = 15, chance = 12, strength = 0.55},
}
