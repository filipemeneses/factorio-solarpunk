-- Stand-in pictures.
return function(path)
  local shift = util.by_pixel(0, -10)
  return
  {
    picture_off = {layers =
    {
      {filename = path .. "lantern.png", priority = "high", width = 64, height = 104, scale = 0.5, shift = shift},
      {filename = path .. "shadow.png", priority = "high", width = 128, height = 72, scale = 0.5, shift = util.by_pixel(16, -2), draw_as_shadow = true},
    }},
    picture_on = {filename = path .. "glow.png", priority = "high", width = 64, height = 104, scale = 0.5, shift = shift, draw_as_glow = true, blend_mode = "additive"},
  }
end
