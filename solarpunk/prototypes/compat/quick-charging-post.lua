-- Quick charging post: a charging post with a bank of Fulgora's supercapacitors, for trains that don't stop for long. It fills
-- an empty solar locomotive in 10 seconds instead of 40 (the user, 2026-12-31). Everything else is as at the charging post, which it is made
-- of: one train a post, the same supply area and wires, and no power drawn without a train.
--
-- 4 MW is what the game asks for (measured, 2026-12-31): four wagons are loaded with ore in 6.5 seconds, and in that time 4 MW gives back
-- what 2000 tiles take. At 8 MW those trains made not one trip more.
--
-- With another quality it reaches further, as every pole, and charges at the same pace: a train at 8 MW gains nothing, so it would only promise more.
local OLD, name = "solarpunk-charging-post", "solarpunk-quick-charging-post"

require("prototypes.base.charging-post")
{
  name = name, icon = "quick-charging-post", sound = "charging-post", hum = "quick-charging-post", -- the same plug, so the same clicks
  power = "4MW", buffer = "800kJ",
  wires =
  {
    wire = {copper = {0.30, -2.436}, red = {-0.30, -2.436}, green = {-0.27, -2.213}},
    shadow = {copper = {2.91, -0.33}, red = {2.31, -0.33}, green = {2.076, -0.32}},
  },
  reflection = {width = 16, height = 24, shift = {-0.156, 1.406}},
  volumes = {charging = 0.56, plug = 0.5, unplug = 0.5},
}

-- One goes over the other in place, by hand or with an upgrade planner that says so, and keeps its wires. The charging post has no next
-- upgrade: a planner without rules leaves the posts alone, and whoever wants supercapacitors spent on them says it.
for _, post in pairs({OLD, name}) do data.raw["electric-pole"][post].fast_replaceable_group = OLD end

-- Made on the retrofit workbench alone. It is the item's own recipe, not a second way to it as those of base/retrofits.lua: so a recycler gives a
-- quarter of the post and of the supercapacitors back.
data:extend({{
  type = "recipe",
  name = name,
  categories = {"solarpunk-retrofitting"},
  enabled = false, -- prototypes/steps.lua opens it
  energy_required = 2,
  ingredients =
  {
    {type = "item", name = OLD, amount = 1},
    {type = "item", name = "supercapacitor", amount = 5},
  },
  results = {{type = "item", name = name, amount = 1}},
}})

-- The page about charging trains tells of it as well.
local page = data.raw["tips-and-tricks-item"]["solarpunk-charging-trains"]
page.localised_description = {"", {"tips-and-tricks-item-description.solarpunk-charging-trains"}, "\n", {"solarpunk.quick-charging-tip"}}
