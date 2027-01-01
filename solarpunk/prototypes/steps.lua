-- How our things open: as the game's own do (the user, 2026-12-28; DESIGN.md).
--
-- What helps the factory costs science, about as much as the game's nearest neighbour. What is only nice to look at costs a little, and what belongs
-- together opens together. Free is what comes with a new place: the first hot spring
-- (prototypes/base/hot-springs.lua), the first thing made of a planet's own ground. All of that is on the research screen. Only the
-- retired machines aren't, as they are too many: each opens once its machine has been made, and scripts/steps.lua tells the players.
--
-- A technology: {name, opens = its recipes, if not only the one it is named after, needs = technologies that come first, cost = {rounds, seconds, packs},
--   words = true if it has a name and a text of its own, instead of those of its first item,
--   was = the technologies that opened all of this until 0.16.0, none for what was there from the start,
--   start = the version until which some of it was there from the start: a save from before has the technology,
--   kept = what opened some of it from 0.17.0 to 0.21.2, where the game itself can't tell (migrations/solarpunk-0.22.0.json): `needs`, and `count` of `after` made}.
--   A save that had any of it by then keeps it, and gets the rest of the technology with it: scripts/steps.lua. A technology without `was` is newer.
local PACKS = {r = "automation", g = "logistic", b = "chemical", p = "production", y = "utility", w = "space", V = "metallurgic", G = "agricultural", F = "electromagnetic", A = "cryogenic"}
local TECHNOLOGIES =
{
  -- Of wood: red science.
  {"solarpunk-timberwork", words = true, needs = {"automation-science-pack"}, cost = {10, 10, "r"},
   opens = {"solarpunk-boardwalk", "solarpunk-pier", "solarpunk-timber-fence-gate", "solarpunk-timber-wall", "solarpunk-timber-wall-gate"},
   was = {}, kept = {after = "solarpunk-timber-fence", count = 10}},
  {"solarpunk-garden-furniture", words = true, needs = {"solarpunk-timberwork"}, cost = {10, 10, "r"},
   opens = {"solarpunk-timber-bench", "solarpunk-timber-signpost", "solarpunk-garden-clutter"}, was = {}},

  -- The planter box with what it takes to grow a garden, then all that grows from there. Whoever makes red science has a pump and pipes
  -- already, so the sprinkler can be a box's first water. The collector is for where no lake is near.
  {"solarpunk-gardening", words = true, needs = {"automation-science-pack"}, cost = {10, 10, "r"}, start = "0.28.0",
   opens = {"solarpunk-planter-box", "solarpunk-sprinkler", "solarpunk-garden-grass", "solarpunk-sapling"}},
  {"solarpunk-rainwater-collector", needs = {"solarpunk-gardening"}, cost = {10, 10, "r"}, was = {"steam-power"}},
  {"solarpunk-hedges", words = true, needs = {"solarpunk-gardening"}, cost = {20, 10, "r"},
   opens = {"solarpunk-hedge", "solarpunk-hedge-arch", "solarpunk-topiary"}, was = {}},
  {"solarpunk-garden-paths", words = true, needs = {"solarpunk-gardening"}, cost = {20, 10, "r"},
   opens = {"solarpunk-flagstone-lawn", "solarpunk-stone-brick-path"}, was = {"solarpunk-gardening"}},
  {"solarpunk-half-moon", needs = {"solarpunk-gardening"}, cost = {25, 10, "r"}},
  {"solarpunk-living-wall", needs = {"stone-wall", "solarpunk-gardening"}, cost = {25, 10, "r"}},
  {"solarpunk-beehive", needs = {"solarpunk-gardening"}, cost = {20, 10, "r"}, was = {}},
  {"solarpunk-beeswax-lantern", needs = {"solarpunk-beehive"}, cost = {10, 15, "r"}, was = {}},
  {"solarpunk-orchard", words = true, needs = {"solarpunk-gardening"}, cost = {20, 10, "r"},
   opens = {"solarpunk-orchard-tree", "solarpunk-orchard-apple", "solarpunk-orchard-orange", "solarpunk-orchard-pear"}},
  {"solarpunk-daisugi-grove", words = true, needs = {"solarpunk-gardening", "steel-processing"}, cost = {50, 10, "r"}}, -- it is built of steel
  {"solarpunk-overgrown-paving", words = true, needs = {"concrete", "solarpunk-gardening"}, cost = {50, 30, "rg"},
   opens = {"solarpunk-grass-pavers", "solarpunk-hexagon-pavers", "solarpunk-overgrown-concrete", "solarpunk-overgrown-refined-concrete"},
   was = {"concrete"}, kept = {needs = {"concrete", "solarpunk-gardening"}, after = "refined-concrete", count = 10}},
  {"solarpunk-garden-pond", needs = {"concrete", "solarpunk-gardening"}, cost = {50, 30, "rg"}, was = {"concrete", "solarpunk-gardening"}},
  {"solarpunk-seed-bomb", needs = {"solarpunk-gardening", "logistic-science-pack"}, cost = {50, 30, "rg"}, was = {"solarpunk-gardening"}}, -- with Space Age another: compat/space-age.lua
  {"solarpunk-soil-sprayer", opens = {"solarpunk-soil-sprayer", "solarpunk-soil-tonic"}, needs = {"landfill"}, cost = {50, 30, "rg"}, was = {"landfill"}},

  -- Sunlight. The retrofits (base/retrofits.lua) come with what they make: they need the workbench and the old machine anyway.
  {"solarpunk-solar-kiln", needs = {"lamp"}, cost = {25, 10, "r"}, was = {"lamp"}, kept = {needs = {"lamp"}}},
  {"solarpunk-retrofit-workbench", opens = {"solarpunk-retrofit-workbench", "solarpunk-retrofit-solar-kiln"}, needs = {"automation", "solarpunk-solar-kiln"},
   cost = {25, 10, "r"}},
  {"solarpunk-solar-furnace", needs = {"solar-energy", "solarpunk-solar-kiln"}, cost = {100, 30, "rg"}, was = {"solar-energy"},
   opens = {"solarpunk-solar-furnace", "solarpunk-retrofit-solar-furnace-from-steel-furnace", "solarpunk-retrofit-solar-furnace-from-electric-furnace"}},
  {"solarpunk-sunflower-tracker", needs = {"solar-energy"}, cost = {50, 30, "rg"}, was = {"solar-energy"}}, -- half of its neighbours: it saves little (the user)
  {"solarpunk-sun-lily", needs = {"solar-energy"}, cost = {100, 30, "rg"}, was = {"solar-energy"}},
  -- The turbine and the substation together, as neither is any use alone. In ore it asks for twice what nuclear power does. With Space Age it
  -- comes after Gleba and Fulgora too: compat/space-age.lua.
  {"solarpunk-offshore-wind", words = true, needs = {"solarpunk-wind-turbine-2", "production-science-pack", "utility-science-pack"}, cost = {300, 60, "rgbpy"},
   opens = {"solarpunk-offshore-wind-turbine", "solarpunk-offshore-substation"}},

  -- Posts and what they carry.
  {"solarpunk-wind-pole", needs = {"electric-energy-distribution-1"}, cost = {75, 30, "rg"}, was = {"electric-energy-distribution-1"}},
  {"solarpunk-lamp-post-pole", opens = {"solarpunk-lamp-post-pole", "solarpunk-retrofit-lamp-post-pole"}, needs = {"electric-energy-distribution-1", "lamp"},
   cost = {50, 30, "rg"}, was = {"electric-energy-distribution-1"}},
  {"solarpunk-timber-canopy", needs = {"railway", "lamp"}, cost = {50, 30, "rg"}, was = {"railway"}},
  {"solarpunk-solar-canopy", needs = {"solarpunk-timber-canopy", "solar-energy"}, cost = {100, 30, "rg"}},
  {"solarpunk-green-bridge", needs = {"solarpunk-timber-canopy", "solarpunk-gardening"}, cost = {50, 30, "rg"}},
}
-- A free step: {the recipe it opens, after = what has to be made, count = how many of it (1), needs = technologies that come first,
--   since = the version that brought it: a save from before gets it if it has made enough already, shown = true if it is on the research screen,
--   was = the machine a retired one is made of, if it isn't newer: until 0.16.0 whoever could make it had the retired one too}.
local STEPS = {}
if mods["space-age"] then
  for _, technology in ipairs({
    -- Vulcanus: from the first foundry the floor of its lava. With its science pack the foundry that runs on sunlight
    -- (compat/solar-foundry.lua), and what is cast to stand along the floor (compat/vulcanus.lua, compat/figures.lua).
    {"solarpunk-solar-foundry", opens = {"solarpunk-solar-foundry", "solarpunk-retrofit-solar-foundry"}, needs = {"metallurgic-science-pack"}, cost = {200, 60, "rgbwV"}},
    {"solarpunk-lava-casting", words = true, needs = {"metallurgic-science-pack", "solarpunk-basalt-paving", "solarpunk-gardening"}, cost = {50, 60, "rgbwV"},
     opens = {"solarpunk-ember-lantern", "solarpunk-ash-hollow", "solarpunk-lava-figures"}},
    -- Gleba: from the first jelly its garden, and with its science pack what is grown to stand in it (compat/gleba.lua, compat/figures.lua).
    {"solarpunk-fungus-growing", words = true, needs = {"agricultural-science-pack", "solarpunk-spore-garden"}, cost = {50, 60, "rgbwG"},
     opens = {"solarpunk-mycelium-lamp", "solarpunk-root-arch", "solarpunk-grown-figures"}},
    {"solarpunk-feeding-mycelium", needs = {"agricultural-science-pack", "solarpunk-spore-garden"}, cost = {200, 60, "rgbwG"}}, -- compat/feeding-mycelium.lua
    {"solarpunk-fruit-nutrients", words = true, needs = {"solarpunk-orchard", "agricultural-science-pack"}, cost = {100, 60, "rgbwG"}, opens = {"solarpunk-nutrients-from-fruit"}}, -- compat/orchard.lua
    {"solarpunk-culture-tank", needs = {"agricultural-science-pack", "bacteria-cultivation", "carbon-fiber"}, cost = {500, 60, "rgbwG"},
     opens = {"solarpunk-culture-tank", "solarpunk-mine-culture", "solarpunk-mine-culture-division"}}, -- compat/culture-tank.lua
    -- Fulgora: from the first holmium its flowers. With its science pack what is made of scrap (compat/fulgora.lua, compat/figures.lua), and the launcher
    -- with the parcel it throws (compat/electric-launcher.lua).
    {"solarpunk-scrap-art", words = true, needs = {"electromagnetic-science-pack", "concrete"}, cost = {50, 60, "rgbwF"},
     opens = {"solarpunk-scrap-mosaic", "solarpunk-scrap-figures"}},
    {"solarpunk-electric-launcher", opens = {"solarpunk-electric-launcher", "solarpunk-launcher-parcel"}, needs = {"electromagnetic-science-pack", "rocket-silo"},
     cost = {500, 60, "rgbwF"}},
    {"solarpunk-quick-charging-post", needs = {"electromagnetic-science-pack", "solarpunk-solar-locomotive", "solarpunk-retrofit-workbench"},
     cost = {200, 60, "rgbwF"}}, -- compat/quick-charging-post.lua
    -- Aquilo: from the first ice the path that is sawn from it. With its science pack what is carved to stand along it (compat/aquilo.lua, compat/figures.lua),
    -- once there is wax for a candle.
    {"solarpunk-ice-carving", words = true, needs = {"cryogenic-science-pack", "solarpunk-ice-path", "solarpunk-beehive"}, cost = {50, 60, "rgbwA"},
     opens = {"solarpunk-ice-lantern", "solarpunk-ice-figures"}},
  }) do TECHNOLOGIES[#TECHNOLOGIES + 1] = technology end
  for _, step in ipairs({
    {"solarpunk-basalt-paving", after = "foundry", needs = {"foundry"}, since = "0.22.0", shown = true},
    {"solarpunk-spore-garden", after = "jelly", count = 20, needs = {"jellynut"}, since = "0.23.0", shown = true},
    {"solarpunk-lightning-flowers", after = "holmium-plate", count = 10, needs = {"holmium-processing"}, since = "0.24.0", shown = true},
    {"solarpunk-ice-path", after = "ice", count = 10, needs = {"lithium-processing", "lamp"}, since = "0.25.0", shown = true},
  }) do STEPS[#STEPS + 1] = step end
end
for _, row in ipairs(require("prototypes.base.retired-list")) do
  for _, machine in ipairs(row) do
    local name = "solarpunk-retired-" .. machine
    if data.raw["recipe"][name] then STEPS[#STEPS + 1] = {name, after = machine, was = not row.since and machine or nil, since = row.since} end
  end
end

local function find(name)
  for kind in pairs(defines.prototypes.item) do
    local item = data.raw[kind] and data.raw[kind][name]
    if item then return item end
  end
end

-- An item is called after what it places, unless it has a name of its own.
local function text_of(what, item)
  local name = item.place_result or item.place_as_tile and item.place_as_tile.result or item.name
  return item["localised_" .. what] or
    {"?", {"item-" .. what .. "." .. item.name}, {"entity-" .. what .. "." .. name}, {"tile-" .. what .. "." .. name}, ""}
end

local function there(technologies) -- another mod may have removed some of the game's
  local names = {}
  for _, name in ipairs(technologies or {}) do
    if name:find("^solarpunk%-") or data.raw["technology"][name] then names[#names + 1] = name end
  end
  return names
end

local function picture(name) return "__solarpunk__/graphics/technology/" .. name:sub(#"solarpunk-" + 1) .. ".png" end

local before = {} -- what an older save has a right to, for scripts/steps.lua

for _, step in ipairs(STEPS) do
  local name, count = step[1], step.count or 1
  local recipe, item, made = data.raw["recipe"][name], find(name), find(step.after)
  recipe.enabled = false
  if not step.shown then
    recipe.custom_tooltip_fields = recipe.custom_tooltip_fields or {}
    table.insert(recipe.custom_tooltip_fields,
      {name = {"solarpunk.opens-after"}, value = {"", count .. " × ", text_of("name", made)}, show_in_tooltip = false})
  end
  data:extend({{
    type = "technology",
    name = name,
    localised_name = text_of("name", item),
    localised_description = text_of("description", item),
    icon = step.shown and picture(name) or "__core__/graphics/empty.png",
    icon_size = step.shown and 256 or 1,
    hidden = not step.shown,
    hidden_in_factoriopedia = not step.shown,
    prerequisites = there(step.needs),
    effects = {{type = "unlock-recipe", recipe = name}},
    research_trigger = {type = "craft-item", item = step.after, count = count},
  }})
  before[name] = {was = step.was, since = step.since}
end

for _, technology in ipairs(TECHNOLOGIES) do
  local name = technology[1]
  local item = not technology.words and find(name)
  local effects, ingredients = {}, {}
  for i, recipe in ipairs(technology.opens or {name}) do
    effects[i] = {type = "unlock-recipe", recipe = recipe}
    data.raw["recipe"][recipe].enabled = false
  end
  for letter in technology.cost[3]:gmatch(".") do ingredients[#ingredients + 1] = {PACKS[letter] .. "-science-pack", 1} end
  data:extend({{
    type = "technology",
    name = name,
    localised_name = item and text_of("name", item) or nil,
    localised_description = item and text_of("description", item) or nil,
    icon = picture(name),
    icon_size = 256,
    prerequisites = there(technology.needs),
    effects = effects,
    unit = {count = technology.cost[1], time = technology.cost[2], ingredients = ingredients},
  }})
  if technology.was or technology.kept or technology.start then before[name] = {was = technology.was, kept = technology.kept, start = technology.start} end
end

data:extend({{type = "mod-data", name = "solarpunk-steps", data = before}}) -- for scripts/steps.lua
