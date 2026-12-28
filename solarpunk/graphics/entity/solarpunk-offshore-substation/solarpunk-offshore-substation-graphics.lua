-- STAND-IN: the game's substation, larger. factorio-art's examples/offshore-substation will take its place.
local base = data.raw["electric-pole"]["substation"]
local pictures = table.deepcopy(base.pictures)
for _, layer in pairs(pictures.layers) do
  layer.scale, layer.direction_count = layer.scale * 2.4, 1
  layer.shift = {layer.shift[1] * 2.4, layer.shift[2] * 2.4}
end
return
{
  pictures = pictures,
  connection_points = {{wire = {copper = {0, -6.4}, red = {1.6, -6.1}, green = {-1.6, -6.1}}, shadow = {copper = {10.2, 0.6}, red = {11.3, 0.7}, green = {9.3, 0.6}}}},
  water_reflection = table.deepcopy(base.water_reflection),
  remnants = table.deepcopy(data.raw["corpse"]["substation-remnants"].animation),
}
