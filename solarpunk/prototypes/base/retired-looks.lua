-- Retired machines: old machines of the game that no longer work, planted. One item for each size, whose look the player picks.
-- Used by the prototypes and by the scripts.
--
-- To add a look: put its name at the END of its size's `looks`, as saves and blueprints keep its number, and its layers in
-- graphics/entity/NAME/looks-graphics.lua. The name must be that of the game's machine, whose name and icon the window shows.
-- To add a size: one more entry here. The prototype, the window, the texts and the tests follow from it.
--
--   name: of the entity, the item and the recipe
--   tiles: its sides, in tiles. No machine is ever drawn at another size than its own
--   box: half the sides of its collision box
--   cost: what the recipe takes
--   icons: the item's icon
return
{
  {
    name = "solarpunk-retired-machine-2x2",
    tiles = {2, 2},
    box = {0.7, 0.7}, -- as the game's furnaces: a player can walk between two of them
    looks = {"stone-furnace", "steel-furnace", "burner-mining-drill", "gun-turret", "laser-turret", "accumulator"},
    cost =
    {
      {type = "item", name = "stone-furnace", amount = 1},
      {type = "item", name = "wood", amount = 5},
    },
    icons = -- the plants, on the furnace's own picture
    {
      {icon = "__core__/graphics/empty.png", icon_size = 1, scale = 32},
      {icon = "__base__/graphics/entity/stone-furnace/stone-furnace.png", icon_size = 146, scale = 0.225, shift = {-0.225, 1.35}},
      {icon = "__solarpunk__/graphics/icons/retired-machine-2x2.png", icon_size = 160, scale = 0.225},
    },
  },
}
