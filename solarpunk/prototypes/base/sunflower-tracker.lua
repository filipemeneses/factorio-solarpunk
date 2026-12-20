-- Sunflower tracker: a square solar panel head on a slewing post, with a few sunflowers at its
-- foot. It turns with the sun from east to west, so it gives full power from first light to last
-- where the sun is clear. 60 kW peak, like a solar panel.
--
-- The tracker is a simple-entity-with-owner: its head poses are graphics variations, which a
-- script can pick (a solar panel's can't: in 2.1.25 they read nil and ignore writes). A hidden
-- electric-energy-interface at the same position, with the tracker's 3x3 footprint, makes all its
-- power, so it joins a network wherever a pole's supply area reaches one of the tracker's tiles,
-- as a solar panel does. scripts/sunflower-tracker.lua sets both once a second.
--
-- Art: placeholder (the vanilla solar panel in every pose) until factorio-art's
-- examples/sunflower-tracker lands.

local unlock = require("prototypes.unlock")

local name = "solarpunk-sunflower-tracker"
local vanilla = data.raw["solar-panel"]["solar-panel"]
local icon = vanilla.icon -- placeholder

-- Head poses, shared with the script through mod-data. Variations 1..sweep_frames + 1 turn the
-- head from east to west through the day; the rest swing it back east at night.
local frames = 48
local sweep_frames = 24

local pictures = {}
for i = 1, frames do
  pictures[i] = table.deepcopy(vanilla.picture) -- placeholder: the same pose in every frame
end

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
  corpse = vanilla.corpse,
  dying_explosion = vanilla.dying_explosion,
  collision_box = vanilla.collision_box,
  selection_box = vanilla.selection_box,
  damaged_trigger_effect = vanilla.damaged_trigger_effect,
  impact_category = vanilla.impact_category,
  pictures = pictures,
  random_variation_on_create = false, -- the script picks the pose
}

local power =
{
  type = "electric-energy-interface",
  name = name .. "-power",
  localised_name = {"entity-name." .. name}, -- the electric stats list it as the tracker
  icon = icon,
  icon_size = 64,
  hidden = true,
  flags =
  {
    "not-on-map", "not-blueprintable", "not-deconstructable", "not-selectable-in-game",
    "not-upgradable", "placeable-off-grid", "not-flammable", "hide-alt-info",
  },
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

local shared =
{
  type = "mod-data",
  name = name,
  data_type = "solarpunk.sunflower-tracker",
  data = {frames = frames, sweep_frames = sweep_frames},
}

local item = table.deepcopy(data.raw["item"]["solar-panel"])
item.name = name
item.icon = icon
item.icon_size = 64
item.icons = nil
item.place_result = name
item.order = item.order .. "-s[" .. name .. "]"

-- Placeholder recipe: a solar panel, a steel post, gears for the slewing drive and circuits to
-- follow the sun.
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

data:extend({tracker, power, shared, item, recipe})
unlock("solar-energy", name)
