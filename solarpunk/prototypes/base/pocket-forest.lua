-- The undergrowth of a pocket forest, which comes up among trees that were planted close together (scripts/pocket-forest.lua):
-- the forest floor, ferns, wood flowers, mushrooms and fallen logs. Decoratives, as the game's own grass is: they cost nothing, nothing collides with
-- them, and whatever is built there takes them away.
--
-- Art: factorio-art, examples/pocket-forest.
local folder = "__solarpunk__/graphics/decorative/pocket-forest/"
local gfx = require(folder .. "pocket-forest-graphics")

-- name = the box that a thing of its kind keeps free, and how the game draws it
local KINDS =
{
  ["forest-floor"] = {box = 1, extra = {render_layer = "decals", tile_layer = 255}},
  ["fern"] = {box = 0.6},
  ["wood-flowers"] = {box = 0.5},
  ["wood-mushrooms"] = {box = 0.4},
  ["mossy-log"] = {box = 1},
}
local walking = data.raw["optimized-decorative"]["green-hairy-grass"].walking_sound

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
    collision_box = {{-kind.box, -kind.box}, {kind.box, kind.box}},
    grows_through_rail_path = true,
    walking_sound = walking,
    trigger_effect = table.deepcopy(data.raw["optimized-decorative"]["green-hairy-grass"].trigger_effect), -- what flies up when a building or a shot clears it
    pictures = pictures,
  }
  for k, v in pairs(kind.extra or {}) do decorative[k] = v end
  data:extend({decorative})
end
