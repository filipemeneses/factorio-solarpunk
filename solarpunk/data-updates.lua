-- What has to wait for other mods' data-updates. New prototypes belong in data.lua.

if mods["elevated-rails"] then
  require("prototypes.compat.elevated-rails")
end

require("prototypes.final.journey-lights") -- by now every planet's light is there

-- The timber pier goes wherever landfill does.
data.raw.item["solarpunk-pier"].place_as_tile.tile_condition =
  table.deepcopy(data.raw.item["landfill"].place_as_tile.tile_condition)
