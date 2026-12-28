-- The lost engineers of the abandoned workshops: the game's own body of a player who died, faded and overgrown, that stays and
-- still holds what they had with them. Players open it like their own. It goes once they have taken all of it, as theirs does.
-- Art: factorio-art, examples/retired-machines-space-base (export.py writes layers.lua and our plants over the game's pictures).
local layers = require("__solarpunk__/graphics/entity/lost-engineer/layers")

for pose, some in pairs(layers) do
  local body = table.deepcopy(data.raw["character-corpse"]["character-corpse"])
  body.name = "solarpunk-lost-engineer-" .. pose
  body.localised_name = {"entity-name.solarpunk-lost-engineer"}
  body.picture = {layers = some}
  body.pictures = nil
  body.armor_picture_mapping = nil
  body.time_to_live = 0
  data:extend({body})
end
