-- Written by factorio-art, examples/hollow-and-moon/pack.py. One picture for each plant, in this order: vine, fern, ohia, broom, tajinaste, sandwort.
return function(path)
  return {pictures =
  {
    {layers =
    {
      {filename = path .. "vine-shadow.png", width = 198, height = 200, shift = {0.171875, -0.015625}, scale = 0.5, draw_as_shadow = true},
      {filename = path .. "vine.png", width = 202, height = 216, shift = {0.046875, -0.109375}, scale = 0.5},
    }},
    {layers =
    {
      {filename = path .. "fern-shadow.png", width = 200, height = 200, shift = {0.140625, -0.015625}, scale = 0.5, draw_as_shadow = true},
      {filename = path .. "fern.png", width = 206, height = 214, shift = {0, -0.109375}, scale = 0.5},
    }},
    {layers =
    {
      {filename = path .. "ohia-shadow.png", width = 194, height = 198, shift = {0.0625, 0}, scale = 0.5, draw_as_shadow = true},
      {filename = path .. "ohia.png", width = 206, height = 212, shift = {0.015625, -0.09375}, scale = 0.5},
    }},
    {layers =
    {
      {filename = path .. "broom-shadow.png", width = 200, height = 198, shift = {0.0625, 0.015625}, scale = 0.5, draw_as_shadow = true},
      {filename = path .. "broom.png", width = 204, height = 220, shift = {0.015625, -0.15625}, scale = 0.5},
    }},
    {layers =
    {
      {filename = path .. "tajinaste-shadow.png", width = 196, height = 196, shift = {0.09375, -0.015625}, scale = 0.5, draw_as_shadow = true},
      {filename = path .. "tajinaste.png", width = 196, height = 212, shift = {0.03125, -0.140625}, scale = 0.5},
    }},
    {layers =
    {
      {filename = path .. "sandwort-shadow.png", width = 204, height = 200, shift = {0.109375, -0.015625}, scale = 0.5, draw_as_shadow = true},
      {filename = path .. "sandwort.png", width = 206, height = 218, shift = {0.015625, -0.15625}, scale = 0.5},
    }},
  }}
end
