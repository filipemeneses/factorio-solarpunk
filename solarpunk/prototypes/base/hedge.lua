-- Hedge: a clipped garden hedge in three shapes, flat, cloud and on stilts, each on one of three feet: a rusty steel trough, a
-- stone kerb, or grown in. It is there for its look.
--
-- It is a `wall`, which gives it every connection piece. `visual_merge_group` joins the looks to each other and keeps them
-- apart from stone walls and timber fences. Gates join any wall in the engine, so they fit a hedge too.
--
-- Its health is what decides how fast a car must go to break through, and no script is needed for it: a crash does
-- weight * speed^2 / energy_per_hit_point damage (speed in tiles a tick), so with 10 health a car or a solar rover breaks one
-- piece from 27 km/h and a tank from 4. A car meets two or three pieces at once, so rolling it gets through from about 40 to 45.
-- With a foot on the gas it pushes through from any speed, in a second and a half from a standstill (all measured in 2.1.28).
-- Otherwise the hedge stops it, and heals. A bicycle's crashes hurt only the bicycle, and no hedge can stand on rails.
--
-- The game can't change a wall's look, so each look is an entity of its own that costs and gives the one item, and
-- scripts/hedge.lua swaps them.
--
-- Art: factorio-art, examples/hedge. All looks' pieces join, so any may stand beside any.

local STYLES = require("scripts.hedge-styles")
local HEDGE = "solarpunk-hedge"

local tree = data.raw["tree"]["tree-01"]
local wood = data.raw["item"]["wood"]

local FOLDER = "__solarpunk__/graphics/entity/solarpunk-hedge/"
local SHEETS = require("graphics.entity.solarpunk-hedge.hedge-sheets")

-- How a look's sheets begin: with its shape and its foot. PLACEHOLDER: until those are drawn, with the shape alone.
local function art(look)
  local shape = STYLES.shapes[look.shape].name
  local whole = shape .. "-" .. STYLES.feet[look.foot].name
  return SHEETS[whole .. "-single"] and whole or shape
end

-- A sheet's variations lie side by side.
local function sprite(key, shadow)
  local sheet = SHEETS[key]
  return
  {
    filename = FOLDER .. key .. ".png",
    width = sheet.width,
    height = sheet.height,
    variation_count = sheet.count,
    line_length = sheet.count,
    shift = sheet.shift,
    scale = 0.5,
    draw_as_shadow = shadow,
  }
end

local function pictures(look)
  local style = art(look)
  local all = {filling = sprite(style .. "-filling")}
  for _, piece in pairs({"single", "straight_vertical", "straight_horizontal", "corner_right_down", "corner_left_down", "t_up", "ending_right", "ending_left"}) do
    local key = style .. "-" .. piece:gsub("_", "-")
    all[piece] = {layers = {sprite(key), sprite(key .. "-shadow", true)}}
  end
  return all
end

local function clippings()
  local all = {}
  for i = 1, SHEETS["clippings"].count do
    local layers = {}
    for k, key in ipairs({"clippings", "clippings-shadow"}) do
      local part = sprite(key, k == 2)
      part.variation_count, part.line_length, part.direction_count = nil, 1, 1
      part.x = (i - 1) * part.width
      layers[k] = part
    end
    all[i] = {layers = layers}
  end
  return all
end

local function icons(look) return {{icon = FOLDER .. "icon-" .. art(look) .. ".png", icon_size = 64}} end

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

local remnants = table.deepcopy(data.raw["corpse"]["wall-remnants"]) -- the same for every look
remnants.name = HEDGE .. "-remnants"
remnants.localised_name = {"remnant-name", {"entity-name." .. HEDGE}} -- the game's own words
remnants.icon = nil
remnants.icons = icons(STYLES.looks[1])
remnants.order = remnants.order .. "-s[" .. HEDGE .. "]"
remnants.animation = clippings()
data:extend({remnants})

for i, look in ipairs(STYLES.looks) do
  data:extend({
    {
      type = "wall",
      name = look.name,
      localised_name = {"entity-name." .. HEDGE},
      localised_description = {"entity-description." .. HEDGE},
      icons = icons(look),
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
      pictures = pictures(look),
    },
  })
end

data:extend({
  {
    type = "item",
    name = HEDGE,
    icons = icons(STYLES.looks[1]),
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
  -- The foot has keys of its own, which nothing in the game uses.
  {type = "custom-input", name = HEDGE .. "-foot-run", key_sequence = "N", order = "a"},
  {type = "custom-input", name = HEDGE .. "-foot-one", key_sequence = "SHIFT + N", order = "b"},
})
