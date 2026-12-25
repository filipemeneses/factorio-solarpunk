-- Sapling: what a tree is until someone plants it. The game never lets a tree or a plant into a blueprint
-- or be a ghost, whatever its flags (tested in 2.1.28), but a sapling can do both. The moment it is
-- built, by hand or by a robot, scripts/sapling.lua puts the tree in its place.
--
-- The kind of tree is a name in the ghost's tag, solarpunk_tree. The graphics variation shows the same
-- kind, but only for the eye. The pictures, and the ground it grows on, have to wait for other mods'
-- trees and tiles: prototypes/final/sapling.lua, in data-final-fixes.
--
-- It costs the 4 wood a felled tree gives, so replanting never makes wood out of nothing. Unlocked by
-- Gardening. With Space Age that recipe has a name of its own, and Tree seeding adds one with tree seeds
-- (prototypes/compat/space-age.lua).

local name = "solarpunk-sapling"
local icon = "__solarpunk__/graphics/icons/sapling.png"
local wood = data.raw["item"]["wood"]

data:extend({
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    -- Not "not-rotatable": a blueprint holding such an entity can't be turned at all.
    flags = {"placeable-neutral", "placeable-player", "placeable-off-grid", "player-creation", "not-upgradable"},
    minable = {mining_time = 0.1, result = name},
    max_health = 50,
    collision_box = {{-0.4, -0.4}, {0.4, 0.4}}, -- a tree's
    selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
    drawing_box_vertical_extension = 1.8,
    impact_category = "tree",
    build_sound = {filename = "__core__/sound/build-organic.ogg", volume = 0.7, aggregation = {max_count = 3, remove = true}},
    render_layer = "object",
    random_variation_on_create = false,
    picture = {filename = icon, size = 64, scale = 0.5},
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-t[" .. name .. "]",
    inventory_move_sound = wood.inventory_move_sound,
    pick_sound = wood.pick_sound,
    drop_sound = wood.drop_sound,
    place_result = name,
    stack_size = 50,
  },
  {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = 2,
    ingredients =
    {
      {type = "item", name = "wood", amount = 4},
      {type = "item", name = "solarpunk-garden-grass", amount = 1},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
