-- Orchard tree: a fruit tree that bears for good, and its fruit, which is eaten, digested or, with Space Age, made into nutrients (DESIGN.md).
--
-- The tree is a crafting machine that needs no power, so the game itself does the growing, the picking, the waiting when it hangs full, and the window in which
-- the player picks its kind: each kind is a recipe. scripts/orchard.lua gives a new tree its years as a sapling, lays blossom and fruit over it, and lets bees in.
-- Art: factorio-art-kit-solarpunk, examples/solarpunk/orchard-tree.

local name = "solarpunk-orchard-tree"
local fruit = "solarpunk-fruit"
local bearing, pollen = "solarpunk-orchard", "solarpunk-orchard-bees"
local icons = "__solarpunk__/graphics/icons/"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local sheets = require(path .. "sheets")
local digest = require("prototypes.base.biogas").digest

local SECONDS, CROP = 600, 15 -- of one crop, and its fruit. Bees double it
local KINDS = require("prototypes.base.orchard-kinds")
local ROWS = {"leaf", "young", "blossom", "fruit-1", "fruit-2", "fruit-3"} -- of a kind's sheet

-- One picture out of a sheet: three trees stand side by side in it.
local function cut(sheet, tree, row)
  local picture = table.deepcopy(sheets[sheet])
  picture.filename, picture.scale = path .. sheet .. ".png", 0.5
  picture.x, picture.y = (tree - 1) * picture.width, ((row or 1) - 1) * picture.height
  if sheet:find("shadow") then picture.draw_as_shadow = true end
  return picture
end

-- What the game draws by itself, so that ghosts, blueprints and windows show it too: a tree in leaf, one picture for each kind, or a sapling. The recipe says which,
-- by a tint that hides the others. Turned, it is another tree of its kind.
local CHANNELS = {"primary", "secondary", "tertiary", "quaternary"}
local SAPLING = #KINDS + 1
local function tint(shown, color)
  local tints = {}
  for i, channel in ipairs(CHANNELS) do tints[channel] = i == shown and (color or {1, 1, 1}) or {0, 0, 0, 0} end
  return tints
end
local function drawn(i, sheet)
  local one = {always_draw = true, render_layer = "object", apply_recipe_tint = CHANNELS[i]}
  for way, tree in pairs({north = 1, east = 2, south = 3, west = 2}) do
    one[way .. "_animation"] = {layers = {cut(sheet .. "-shadow", tree), cut(sheet, tree)}}
  end
  return one
end
local trees = {}
for i, kind in ipairs(KINDS) do trees[i] = drawn(i, kind) end
trees[SAPLING] = drawn(SAPLING, "sapling")

-- What the script lays over that.
for _, kind in ipairs(KINDS) do
  for row = 2, #ROWS do
    for tree = 1, 3 do
      local picture = cut(kind, tree, row)
      if ROWS[row] == "young" then picture = {layers = {cut(kind .. "-shadow", tree, row), picture}} end -- blossom and fruit hardly change a tree's shadow
      picture.type, picture.name = "sprite", name .. "-" .. kind .. "-" .. ROWS[row] .. "-" .. tree
      data:extend({picture})
    end
  end
end

local function crop(kind, i, young)
  return
  {
    type = "recipe",
    name = "solarpunk-orchard-" .. kind .. (young and "-young" or ""),
    icon = icons .. "orchard-" .. kind .. ".png",
    icon_size = 64,
    categories = {bearing},
    enabled = young or false,
    hidden = young,
    hidden_in_factoriopedia = young,
    hide_from_player_crafting = true,
    always_show_made_in = true,
    allow_productivity = true, -- the bees
    allow_quality = false,
    allow_decomposition = false,
    auto_recycle = false,
    energy_required = SECONDS,
    ingredients = {},
    results = {{type = "item", name = fruit, amount = CROP}},
    crafting_machine_tint = tint(young and SAPLING or i, young and sheets[kind .. "-tint"]),
  }
end
for i, kind in ipairs(KINDS) do data:extend({crop(kind, i), crop(kind, i, true)}) end

-- Eaten as the game's fish is, with its sounds, but it heals nothing. scripts/fruit.lua does the rest.
local bite = table.deepcopy(data.raw["capsule"]["raw-fish"].capsule_action)
local effects = bite.attack_parameters.ammo_type.action.action_delivery.target_effects
for i = #effects, 1, -1 do
  if effects[i].type == "damage" then table.remove(effects, i) end
end

local wild = data.raw["tree"]["tree-01"]
local leaves, branches = table.deepcopy(wild.variations[1].leaf_generation), table.deepcopy(wild.variations[1].branch_generation)
leaves.repeat_count, leaves.offset_deviation = 35, {{-1, -1}, {1, 1}}

data:extend({
  {type = "recipe-category", name = bearing},
  {
    type = "assembling-machine",
    name = name,
    icon = icons .. "orchard-tree.png",
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.5, result = name},
    max_health = 100,
    healing_per_tick = 0.01,
    corpse = "tree-01-stump",
    mined_sound = wild.mined_sound,
    damaged_trigger_effect = table.deepcopy(wild.damaged_trigger_effect),
    dying_trigger_effect = {leaves, branches},
    impact_category = "tree",
    build_sound = table.deepcopy(data.raw["simple-entity-with-owner"]["solarpunk-sapling"].build_sound),
    collision_box = {{-1.3, -1.3}, {1.3, 1.3}},
    collision_mask = {layers = {object = true, water_tile = true, meltable = true}}, -- nothing can be built under it, but one walks there: only its trunk stops people
    selection_box = {{-1.5, -1.5}, {1.5, 1.5}},
    drawing_box_vertical_extension = 2.4,
    crafting_categories = {bearing},
    crafting_speed = 1,
    energy_usage = "1W",
    energy_source = {type = "void"},
    allowed_effects = {"productivity"},
    effect_receiver = {uses_module_effects = false, uses_beacon_effects = true, uses_surface_effects = false},
    show_recipe_icon = false,
    show_recipe_icon_on_map = false,
    fluid_boxes = {{production_type = "input", volume = 1, pipe_connections = {}}}, -- it holds nothing and joins nothing: the game turns only machines that have one
    graphics_set =
    {
      recipe_not_set_tint = tint(1),
      default_recipe_tint = tint(1),
      working_visualisations = trees,
      water_reflection = table.deepcopy(wild.variations[1].water_reflection),
    },
  },
  {
    -- The trunk, which people and cars run into (scripts/hidden-parts.lua). It is a beacon too, that reaches no further than its own tree: the bees'.
    type = "beacon",
    name = name .. "-trunk",
    localised_name = {"solarpunk.orchard-bees-name"},
    icon = icons .. "beehive.png",
    icon_size = 64,
    flags =
    {
      "placeable-neutral", "not-on-map", "not-blueprintable", "not-deconstructable", "not-repairable", "not-upgradable",
      "not-in-kill-statistics", "hide-alt-info",
    },
    hidden = true,
    hidden_in_factoriopedia = true,
    selectable_in_game = false,
    max_health = 150,
    healing_per_tick = 0.1,
    collision_box = {{-0.35, -0.35}, {0.35, 0.35}},
    collision_mask = {layers = {player = true}},
    selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
    impact_category = "tree",
    energy_usage = "1W",
    energy_source = {type = "void"},
    supply_area_distance = 0,
    distribution_effectivity = 1,
    module_slots = 1,
    allowed_effects = {"productivity"},
    allowed_module_categories = {pollen},
  },
  {type = "module-category", name = pollen},
  {
    type = "module",
    name = pollen,
    localised_name = {"solarpunk.orchard-bees-name"},
    icon = icons .. "beehive.png",
    icon_size = 64,
    hidden = true,
    hidden_in_factoriopedia = true,
    category = pollen,
    tier = 1,
    stack_size = 1,
    effect = {productivity = 1}, -- twice the fruit
  },
  {
    type = "item",
    name = name,
    icon = icons .. "orchard-tree.png",
    icon_size = 64,
    place_result = name,
    stack_size = 50,
  },
  {
    type = "recipe",
    name = name,
    enabled = false, -- prototypes/steps.lua opens it
    energy_required = 2,
    ingredients = {{type = "item", name = "solarpunk-sapling", amount = 2}}, -- the roots of one and a twig of the other
    results = {{type = "item", name = name, amount = 1}},
  },
  {
    type = "capsule",
    name = fruit,
    icon = icons .. "orchard-fruit.png",
    icon_size = 64,
    capsule_action = bite,
    stack_size = 50,
    weight = 1000, -- grams, as the fruit of Gleba
    custom_tooltip_fields = {{name = {"solarpunk.fruit-eaten"}, value = {"solarpunk.fruit-help", "50", "10"}}}, -- scripts/fruit.lua
  },
  digest(fruit, icons .. "orchard-fruit.png", 5),
})
table.insert(data.raw["technology"]["solarpunk-biogas"].effects, 5, {type = "unlock-recipe", recipe = "solarpunk-biogas-from-" .. fruit})
