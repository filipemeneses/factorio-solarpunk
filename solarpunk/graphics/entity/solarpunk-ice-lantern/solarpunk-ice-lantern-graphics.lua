-- Written by factorio-art's examples/ice-lantern/pack.py.
-- All that shines is in picture_off: the game multiplies picture_on by the light's colour, which turns amber into red.
-- The flame stretches without a script and without an animation: the game fades a still in and out behind a half open place in the body. The chance is drawn anew
-- for every breath of every lantern, so neighbours never move in step. The first in the list lies lowest.
-- Returns what the lamp takes over, and the picture of its remains.
return function(path)
  local function picture(name, width, height, x, y, more)
    local sprite = {filename = path .. name .. ".png", priority = "high", width = width, height = height, scale = 0.5, shift = util.by_pixel(x, y)}
    for key, value in pairs(more or {}) do sprite[key] = value end
    return sprite
  end
  local function behind(visualisation, ...)
    visualisation.render_layer, visualisation.can_lay_on_the_ground, visualisation.animation = "object", false, picture(...)
    return visualisation
  end
  return
  {
    picture_off = {layers =
    {
      picture("lantern", 60, 60, 2, -6),
      picture("shadow", 78, 44, 6, 0, {draw_as_shadow = true}),
      picture("light", 60, 60, 2, -6, {draw_as_light = true}),
    }},
    picture_on = util.empty_sprite(),
    stateless_visualisation =
    {
      behind({count = 1}, "flame", 24, 44, 0.5, -7.5),
      behind({count = 2, period = 170, particle_tick_offset = 85, probability = 0.55, fade_in_progress_duration = 0.5, fade_out_progress_duration = 0.5}, "reach", 22, 40, 0.5, -7.5),
    },
  }, picture("wreck", 110, 60, 3.5, 2)
end
