-- Stand-in
return function(path)
  local function picture(name, width, height, x, y, more)
    local sprite = {filename = path .. name .. ".png", priority = "high", width = width, height = height, scale = 0.5, shift = util.by_pixel(x, y)}
    for key, value in pairs(more or {}) do sprite[key] = value end
    return sprite
  end
  return
  {
    picture_off = {layers =
    {
      picture("lantern", 64, 80, 0, -10),
      picture("shadow", 96, 48, 10, 2, {draw_as_shadow = true}),
      picture("light", 64, 80, 0, -10, {draw_as_light = true}),
    }},
    picture_on = util.empty_sprite(),
  }
end
