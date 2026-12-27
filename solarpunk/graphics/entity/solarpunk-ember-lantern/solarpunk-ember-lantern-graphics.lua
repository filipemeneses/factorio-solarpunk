-- Written by factorio-art's examples/basalt-and-ember/export_lantern.py.
-- All that glows is in picture_off: the game multiplies picture_on by the light's colour, which turns amber into red. So picture_on holds only
-- the glow on the ground, in white, and takes the colour of the light by itself.
-- The heart breathes without a script and without an animation: the game fades stills in and out behind a window in the body. The chance is
-- drawn anew for every breath of every lantern, so neighbours never breathe in step.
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
      picture("lantern", 48, 66, 0.5, -7.5),
      picture("shadow", 128, 86, 0, -0.5, {draw_as_shadow = true}),
      picture("light", 36, 62, -1, -6.5, {draw_as_light = true}),
    }},
    picture_on = picture("ground", 60, 86, -1, 0.5, {draw_as_glow = true, blend_mode = "additive"}),
    stateless_visualisation =
    {
      behind({count = 1}, "heart", 22, 54, 0.5, -7),
      behind({count = 2, period = 300, particle_tick_offset = 150, probability = 0.6, fade_in_progress_duration = 0.5, fade_out_progress_duration = 0.5}, "breath-1", 22, 40, 0.5, -3),
      behind({count = 2, period = 390, particle_tick_offset = 195, probability = 0.6, fade_in_progress_duration = 0.5, fade_out_progress_duration = 0.5}, "breath-2", 18, 32, -0.5, -12.5),
    },
  }
end
