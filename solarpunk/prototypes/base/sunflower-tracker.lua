-- Sunflower tracker: ten glass petals on a tall cone, 60 kW peak like a solar panel. The petals
-- open at first light, sway a little by day and fold shut at night, and a player can walk under
-- them. Where no other tracker shades it, it gives full power from first light to last.
--
-- It takes three entities at one position, and scripts/sunflower-tracker.lua keeps them together:
--   the tracker   a simple-entity-with-owner, whose petals are graphics variations a script can
--                 pick (a solar panel's can't: in 2.1.25 they read nil and ignore writes).
--                 It blocks buildings and cars, but not what walks.
--   -power        a hidden electric-energy-interface with the same 3x3 footprint, which makes all
--                 the power. It joins a network wherever a pole's supply area reaches one of the
--                 tracker's tiles, as a solar panel does.
--   -cone         a hidden obstacle that stops what walks at the foot of the cone.
--
-- Art: factorio-art examples/sunflower-tracker (its -graphics.lua files and
-- sunflower-tracker-frames.lua are copied as they are, but for the mod's name in their paths).

local collision_mask_util = require("collision-mask-util")

local name = "solarpunk-sunflower-tracker"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local art = require(path .. "sunflower-tracker-frames")(require(path .. name .. "-graphics"))
local vanilla = data.raw["solar-panel"]["solar-panel"]
local icon = "__solarpunk__/graphics/icons/sunflower-tracker.png"

local hidden_flags =
{
  "not-on-map", "not-blueprintable", "not-deconstructable", "not-selectable-in-game",
  "not-upgradable", "placeable-off-grid", "not-flammable", "hide-alt-info",
}

local tracker =
{
  type = "simple-entity-with-owner",
  name = name,
  icon = icon,
  icon_size = 64,
  flags = {"placeable-neutral", "player-creation"},
  minable = {mining_time = 0.1, result = name},
  fast_replaceable_group = "solar-panel",
  max_health = vanilla.max_health,
  corpse = name .. "-remnants",
  dying_explosion = vanilla.dying_explosion,
  collision_box = vanilla.collision_box,
  -- As an underground pipe: it blocks buildings, belts and cars, but not characters or biters.
  collision_mask = table.deepcopy(
    collision_mask_util.get_mask(data.raw["pipe-to-ground"]["pipe-to-ground"])),
  selection_box = vanilla.selection_box,
  drawing_box_vertical_extension = 1,
  water_reflection = -- from art/reflection.py
  {
    pictures = {filename = path .. name .. "-reflection.png", priority = "extra-high", variation_count = 1, width = 24, height = 28, shift = {-0.156, 2.188}, scale = 5},
    rotate = false,
    orientation_to_variation = false,
  },
  damaged_trigger_effect = vanilla.damaged_trigger_effect,
  impact_category = vanilla.impact_category,
  random_variation_on_create = false, -- the script picks the petals' pose
}
art.dress(tracker)

local cone =
{
  type = "simple-entity-with-owner",
  name = name .. "-cone",
  localised_name = {"entity-name." .. name},
  icon = icon,
  icon_size = 64,
  hidden = true,
  flags = hidden_flags,
  max_health = 100,
  collision_box = {{-0.5, -0.05}, {0.5, 0.75}}, -- the art's cone stands south of the centre
  -- The train layer stops characters, biters and cars. Buildings don't have it, so a solar panel
  -- can still fast-replace a tracker, which the player layer would prevent.
  collision_mask = {layers = {train = true}},
  allow_copy_paste = false,
  picture = util.empty_sprite(),
}

local remnants = table.deepcopy(data.raw["corpse"]["solar-panel-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"entity-name." .. remnants.name} -- the copy carries the solar panel's
remnants.icon = icon
remnants.icon_size = 64
remnants.icons = nil
remnants.animation = require(path .. name .. "-remnants-graphics").animation

local power =
{
  type = "electric-energy-interface",
  name = name .. "-power",
  localised_name = {"entity-name." .. name}, -- the electric stats list it as the tracker
  icon = icon,
  icon_size = 64,
  hidden = true,
  flags = hidden_flags,
  max_health = 100,
  collision_box = vanilla.collision_box,
  collision_mask = {layers = {}},
  gui_mode = "none",
  allow_copy_paste = false,
  energy_source =
  {
    -- Not "solar": in 2.1.25 an interface refuses that priority. Primary output comes next: a
    -- network draws on solar panels first, then on trackers, then on steam engines.
    type = "electric",
    usage_priority = "primary-output",
    buffer_capacity = "10kJ", -- two ticks of full sun at 4x solar power; the script grows it
    output_flow_limit = "10MW",
    render_no_power_icon = false,
    render_no_network_icon = true,
  },
  energy_production = vanilla.production, -- peak in full sun on Nauvis; the script sets the rate
  energy_usage = "0kW",
}

local item = table.deepcopy(data.raw["item"]["solar-panel"])
item.name = name
item.icon = icon
item.icon_size = 64
item.icons = nil
item.place_result = name
item.order = item.order .. "-s[" .. name .. "]"

-- Recipe confirmed by the user (DESIGN.md): a solar panel, steel for the cone, gears to fold the petals and circuits to
-- tell them when.
local recipe =
{
  type = "recipe",
  name = name,
  enabled = false,
  energy_required = 10,
  ingredients =
  {
    {type = "item", name = "solar-panel", amount = 1},
    {type = "item", name = "steel-plate", amount = 4},
    {type = "item", name = "iron-gear-wheel", amount = 5},
    {type = "item", name = "electronic-circuit", amount = 2},
  },
  results = {{type = "item", name = name, amount = 1}},
}

data:extend({tracker, power, cone, remnants, item, recipe})
