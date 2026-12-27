-- The undergrowth of a pocket forest, which comes up among trees that were planted close together (scripts/pocket-forest.lua):
-- the forest floor, ferns, wood flowers, mushrooms and fallen logs. Decoratives, as the game's own grass is: they cost nothing, nothing collides with
-- them, and whatever is built there takes them away.
--
-- Art: factorio-art, examples/pocket-forest.
local folder = "__solarpunk__/graphics/decorative/pocket-forest/"
local gfx = require(folder .. "pocket-forest-graphics")

local walking = require("__base__.prototypes.tile.tile-sounds").walking

-- name = the box that a thing of its kind keeps free, what it sounds like underfoot (dry leaves as the game's dry bushes, green ones as its
-- crotons), and the layer it is drawn in: above the lawns that the map has grown, which are decoratives too, and below trees, belts and shadows
local KINDS =
{
  ["forest-floor"] = {box = 1, layer = "ground-patch", sound = walking.small_bush},
  ["fern"] = {box = 0.6, sound = walking.plant},
  ["wood-flowers"] = {box = 0.5, sound = walking.plant},
  ["wood-mushrooms"] = {box = 0.4, sound = walking.small_bush},
  ["mossy-log"] = {box = 1, sound = walking.small_bush},
}

for name, kind in pairs(KINDS) do
  local pictures = {}
  for i, picture in ipairs(gfx[name]) do
    pictures[i] = {filename = folder .. name .. ".png", priority = "extra-high", scale = 0.5}
    for k, v in pairs(picture) do pictures[i][k] = v end
  end
  local decorative =
  {
    type = "optimized-decorative",
    name = "solarpunk-" .. name,
    order = "s[solarpunk]-pocket-forest-" .. name,
    render_layer = kind.layer or "ground-patch-higher",
    collision_box = {{-kind.box, -kind.box}, {kind.box, kind.box}},
    grows_through_rail_path = name == "forest-floor", -- leaves blow between the sleepers, but no log lies on the rails
    walking_sound = kind.sound,
    trigger_effect = table.deepcopy(data.raw["optimized-decorative"]["green-hairy-grass"].trigger_effect), -- what flies up when a building or a shot clears it
    pictures = pictures,
  }
  data:extend({decorative})
end
