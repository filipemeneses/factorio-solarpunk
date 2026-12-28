-- STAND-IN: the whale-fin turbine, larger. factorio-art's examples/offshore-wind-turbine will take its place.
local graphics = table.deepcopy(require("__solarpunk__/graphics/entity/solarpunk-wind-turbine-2/solarpunk-wind-turbine-2-graphics"))
for _, layer in pairs(graphics.animation.layers) do
  layer.scale = layer.scale * 1.7
  if layer.shift then layer.shift = {layer.shift[1] * 1.7, layer.shift[2] * 1.7} end
end
return graphics
