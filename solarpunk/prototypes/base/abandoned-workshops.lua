-- The solar panel of an abandoned workshop: the game's own, under another name. The game's achievements go by the name, and
-- count a panel that belongs to nobody too: with the game's own in a ruin, every new map would give "Solar power" at the start,
-- and nobody could launch a rocket without solar panels ("Steam all the way") any more.
--
-- Mined, it is a solar panel like any other, and a blueprint of it asks for one.
local panel = table.deepcopy(data.raw["solar-panel"]["solar-panel"])
panel.name = "solarpunk-old-solar-panel"
panel.next_upgrade = nil
panel.localised_name = {"entity-name.solar-panel"}
panel.placeable_by = {item = "solar-panel", count = 1}
panel.hidden = true
panel.hidden_in_factoriopedia = true
data:extend({panel})
