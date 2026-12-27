-- STAND-IN sizes. Eight looks: side by side in body, shadow and glow, and a row of frames for each in flash.
return
{
  looks = 8,
  body = {file = "body", width = 64, height = 96, shift = {0, -0.6}},
  shadow = {file = "shadow", width = 64, height = 96, shift = {0, -0.6}},
  glow = {file = "glow", width = 64, height = 96, shift = {0, -0.6}},
  flash = {file = "flash", width = 64, height = 96, shift = {0, -0.6}, frames = 12, ticks = 96},
  light = {color = {1, 0.75, 0.95}, size = 7, intensity = 0.5},
}
