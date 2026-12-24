-- Hedge: a clipped garden hedge in three styles, flat, cloud and on stilts. It is there for its look.
--
-- It is a `wall`, which gives it every connection piece. `visual_merge_group` joins the styles to each other and keeps them
-- apart from stone walls and timber fences. Gates join any wall in the engine, so they fit a hedge too.
--
-- Its health is what decides how fast a car must go to break through, and no script is needed for it: a crash does
-- weight * speed^2 / energy_per_hit_point damage (speed in tiles a tick), so with 10 health a car or a solar rover breaks one
-- piece from 27 km/h and a tank from 4. A car meets two or three pieces at once, so rolling it gets through from about 40 to 45.
-- With a foot on the gas it pushes through from any speed, in a second and a half from a standstill (all measured in 2.1.28).
-- Otherwise the hedge stops it, and heals. A bicycle's crashes hurt only the bicycle, and no hedge can stand on rails.
--
-- The game can't change a wall's look, so each style is an entity of its own that costs and gives the one item, and
-- scripts/hedge.lua swaps them.
--
-- PLACEHOLDER ART: vanilla's stone wall under a green tint, another green for each style. The hedge's own art is being made in
-- factorio-art, examples/hedge.

local STYLES = require("scripts.hedge-styles")
local HEDGE = "solarpunk-hedge"

local stone = data.raw["wall"]["stone-wall"]
local tree = data.raw["tree"]["tree-01"]
local wood = data.raw["item"]["wood"]

-- A copy of some pictures with every sheet but the shadows tinted.
local function tinted(pictures, tint)
  local copy = table.deepcopy(pictures)
  local function visit(part)
    if type(part) ~= "table" then return end
    if part.filename and not part.draw_as_shadow then part.tint = tint end
    for _, inner in pairs(part) do visit(inner) end
  end
  visit(copy)
  return copy
end

local function icons(tint) return {{icon = stone.icon, icon_size = stone.icon_size, tint = tint}} end

local function leaves(count)
  return
  {
    {
      type = "create-particle",
      particle_name = "leaf-particle",
      repeat_count = count,
      offset_deviation = {{-0.5, -0.5}, {0.5, 0.5}},
      initial_height = 0.6,
      initial_height_deviation = 0.5,
      initial_vertical_speed = 0.03,
      initial_vertical_speed_deviation = 0.02,
      speed_from_center = 0.03,
      speed_from_center_deviation = 0.02,
      only_when_visible = true,
    },
  }
end

for i, style in ipairs(STYLES) do
  local name = HEDGE .. style.coat
  local remnants = table.deepcopy(data.raw["corpse"]["wall-remnants"])
  remnants.name = name .. "-remnants"
  remnants.localised_name = {"remnant-name", {"entity-name." .. HEDGE}} -- the game's own words
  remnants.icon = nil
  remnants.icons = icons(style.tint)
  remnants.order = remnants.order .. "-s[" .. name .. "]"
  remnants.animation = tinted(remnants.animation, style.tint)

  data:extend({
    {
      type = "wall",
      name = name,
      localised_name = {"entity-name." .. HEDGE},
      localised_description = {"entity-description." .. HEDGE},
      icons = icons(style.tint),
      flags = {"placeable-neutral", "player-creation"},
      minable = {mining_time = 0.1, result = HEDGE},
      placeable_by = {item = HEDGE, count = 1},
      hidden_in_factoriopedia = i > 1,
      fast_replaceable_group = HEDGE,
      max_health = 10,
      healing_per_tick = 0.01, -- whole again in 17 seconds at most
      collision_box = {{-0.29, -0.29}, {0.29, 0.29}},
      selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
      corpse = remnants.name,
      dying_trigger_effect = leaves(12),
      damaged_trigger_effect = table.deepcopy(tree.damaged_trigger_effect),
      mined_sound = table.deepcopy(tree.mined_sound),
      impact_category = "tree",
      visual_merge_group = 751, -- any number no other mod uses; the timber fence has 750
      pictures = tinted(stone.pictures, style.tint),
    },
    remnants,
  })
end

data:extend({
  {
    type = "item",
    name = HEDGE,
    icons = icons(STYLES[1].tint),
    subgroup = "terrain",
    order = "c[landfill]-w[" .. HEDGE .. "]",
    inventory_move_sound = wood.inventory_move_sound,
    pick_sound = wood.pick_sound,
    drop_sound = wood.drop_sound,
    place_result = HEDGE,
    stack_size = 100,
  },
  {
    type = "recipe",
    name = HEDGE,
    enabled = true, -- from the start, like the timber fence
    energy_required = 0.5,
    ingredients = {{type = "item", name = "wood", amount = 2}},
    results = {{type = "item", name = HEDGE, amount = 1}},
  },
  -- R and Shift+R, or whatever the player has set for the game's own rotating.
  {type = "custom-input", name = HEDGE .. "-restyle-run", key_sequence = "", linked_game_control = "rotate"},
  {type = "custom-input", name = HEDGE .. "-restyle-one", key_sequence = "", linked_game_control = "reverse-rotate"},
})
