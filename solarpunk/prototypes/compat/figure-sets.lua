-- Figures: for every planet a set of small statues, one tile each, made of what there is too much of there. A set is one item. The player picks one of its looks
-- in a window and turns it with R, as with garden clutter. All sets stand on every planet and on ships, and are only there to look at.
--
-- A new set is a row here, its pictures and its words. Nothing else: prototypes/compat/figures.lua builds the prototypes, prototypes/steps.lua the unlock,
-- scripts/figures.lua the window and the turning, and dev/tests/figures.lua, windows.lua and upgrades.lua try every row there is.
--   Pictures: graphics/entity/NAME/ with LOOK.png and LOOK-shadow.png for each look, all its sides side by side, LOOK-light.png if the set glows, wreck.png, and
--     NAME-graphics.lua, which tells the size of one side and its shift. A wreck's shadow is part of its picture: the game would lay one of its own over the wreck.
--     graphics/gui/figure-LOOK.png for the window, 64 pixels, and graphics/icons/NAME.png without "solarpunk-".
--   Words: the item's name and description, and figure-LOOK for each look. No two sets may share a look's name.
--
-- name: the entity's, the item's and the recipe's
-- looks: in the order of the window; a new one is the first. Saves and blueprints hold their numbers: add more at the end
-- sides: from how many each is drawn, a quarter turn clockwise from the last
-- glows: whether it has pictures of light, which show in the dark
-- stages: for a set that grows: the seconds until each stage. LOOK.png then has a row for each, and LOOK-light.png from the stage that NAME-graphics.lua calls `from`.
--   status is what its window says meanwhile. Optional
-- planet: where it comes from
-- opens: what has to be made first, and what has to be known, as in prototypes/steps.lua. The rule for all sets: 20 of the planet's own ground
-- recipe: what is special about it. It makes one
-- like: a building of the game that sounds and bursts as it does: its type and its name
-- item_like: an item of the game that sounds as it does in the hand
-- entity: what else is special about the entity. Optional
return
{
  {
    name = "solarpunk-lava-figures",
    looks = {"rooster", "camel", "tortoise", "elephant", "dragon", "smith"},
    sides = 4,
    glows = true, -- what only Vulcanus can: the lava in their cracks
    planet = "vulcanus",
    opens = {after = "solarpunk-basalt-paving", count = 20, needs = {"foundry"}, since = "0.22.0"},
    recipe =
    {
      categories = {"metallurgy"},
      energy_required = 4,
      ingredients = {{type = "fluid", name = "lava", amount = 100}, {type = "item", name = "stone", amount = 5}},
    },
    like = {"wall", "stone-wall"},
    item_like = "stone",
    entity = {resistances = {{type = "fire", percent = 100}}},
  },
  {
    name = "solarpunk-grown-figures",
    looks = {"gnome", "hedgehog", "frog", "squirrel", "hare", "pig"},
    sides = 4,
    glows = true,
    stages = {0, 900, 3600}, -- what only Gleba can: they are alive. Buds after 15 minutes, and after an hour the mushrooms that glow
    status = "figure-sprouting",
    planet = "gleba",
    opens = {after = "solarpunk-spore-garden", count = 20, needs = {"jellynut"}, since = "0.23.0"},
    recipe =
    {
      energy_required = 2,
      ingredients = {{type = "item", name = "spoilage", amount = 10}, {type = "item", name = "jelly", amount = 1}},
    },
    like = {"container", "wooden-chest"},
    item_like = "spoilage",
    entity = {impact_category = "tree"},
  },
  {
    name = "solarpunk-scrap-figures",
    looks = {"heron", "owl", "snail", "cat", "whale", "robot"},
    sides = 4,
    planet = "fulgora",
    opens = {after = "solarpunk-scrap-mosaic", count = 20, needs = {"recycling"}, since = "0.24.0"},
    recipe = {energy_required = 1, ingredients = {{type = "item", name = "scrap", amount = 10}}},
    like = {"container", "steel-chest"},
    item_like = "scrap",
  },
  {
    name = "solarpunk-ice-figures",
    looks = {"palm", "snowman", "boat", "seal", "reindeer", "penguin"},
    sides = 4,
    glows = true, -- what only Aquilo can: ice so clear that light runs in its edges
    planet = "aquilo",
    opens = {after = "solarpunk-ice-path", count = 20, needs = {"lithium-processing"}, since = "0.25.0"},
    recipe = {energy_required = 1, ingredients = {{type = "item", name = "ice", amount = 10}}},
    like = {"lamp", "small-lamp"},
    item_like = "ice",
    entity = {dying_explosion = "solarpunk-ice-lantern-explosion"}, -- clear splinters without a lamp's metal
  },
}
