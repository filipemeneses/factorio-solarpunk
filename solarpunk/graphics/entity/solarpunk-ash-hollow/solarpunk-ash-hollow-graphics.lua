-- Stand-in pictures.
return function(path)
  local pictures = {}
  for i = 1, 5 do
    pictures[i] = {layers =
    {
      {filename = path .. "shadow.png", width = 256, height = 256, scale = 0.5, draw_as_shadow = true},
      {filename = path .. "hollow.png", width = 144, height = 144, scale = 0.5, tint = {1, 1 - i * 0.1, 1 - i * 0.1}},
    }}
  end
  return {pictures = pictures}
end
