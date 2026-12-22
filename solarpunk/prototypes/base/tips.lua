-- The page "Living land" in the game's Tips and tricks window: how land and trees dry out and heal.
--
-- It is in the list from the start, and the game never suggests it: without a trigger there is no
-- notification. The scene runs the mod's own scripts/land-health.lua, sped up, so it
-- shows the real thing. It doesn't go by the player's map settings: the text says where to find them.

data:extend({
  {
    type = "tips-and-tricks-item-category",
    name = "solarpunk",
    order = "m-[solarpunk]", -- after the game's own
  },
  {
    type = "tips-and-tricks-item",
    name = "solarpunk-living-land",
    tag = "[item=solarpunk-garden-grass]",
    category = "solarpunk",
    order = "a",
    is_title = true,
    starting_status = "unlocked",
    simulation =
    {
      mods = {"solarpunk"},
      init_file = "__solarpunk__/prototypes/base/tips-living-land.lua",
    },
  },
})
