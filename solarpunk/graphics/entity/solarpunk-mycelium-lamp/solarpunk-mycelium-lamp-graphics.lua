-- Written by factorio-art's examples/spore-garden/pack.py.
-- What shines by night is a layer of light, green where the mushroom is: it colours the lamp's own picture and nothing else.
-- Returns the lamp's fields, and what its wreck shows.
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
      picture("lamp", 50, 60, 0, -5.5),
      picture("shadow", 74, 38, 6.5, 0, {draw_as_shadow = true}),
      picture("light", 46, 52, -0.5, -6, {draw_as_light = true}),
    }},
  },
  {layers =
  {
    picture("wreck", 54, 40, 1, -1.5, {direction_count = 1}),
    picture("wreck-shadow", 54, 34, 1.5, 0.5, {direction_count = 1, draw_as_shadow = true}),
  }}
end
