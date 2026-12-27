-- Written by factorio-art's examples/lightning-flowers/pack.py. Eight looks: side by side in body, shadow and glow, and a row of frames for each in flash.
-- Three wrecks side by side.
-- `sequence`: which picture is shown when; the first ones are short, for that is when the light runs up the stems.
return
{
  looks = 8,
  body = {file = "body", width = 76, height = 92, shift = {0.015625, -0.515625}},
  shadow = {file = "shadow", width = 116, height = 32, shift = {0.625, 0.03125}},
  glow = {file = "glow", width = 76, height = 92, shift = {0.015625, -0.515625}},
  wreck = {file = "wreck", width = 88, height = 54, shift = {0.015625, 0.046875}},
  wreck_shadow = {file = "wreck_shadow", width = 92, height = 44, shift = {0.109375, 0.0625}},
  flash = {file = "flash", width = 76, height = 92, shift = {0.015625, -0.515625}, frames = 14, ticks = 96, sequence = {1, 2, 3, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 9, 10, 10, 10, 11, 11, 11, 12, 12, 12, 13, 13, 13, 13, 14, 14, 14, 14}},
  light = {color = {1, 0.45, 0.95}, size = 3.5, intensity = 0.22},
}
