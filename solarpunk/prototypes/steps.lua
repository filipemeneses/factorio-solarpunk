-- What opens step by step. Each step is a free technology: nothing is researched, something has to be made. The game counts
-- what a force makes, by hand and in machines, also from before the step's prerequisites were there.
--
-- Buildings that do something are shown on the research screen (shown = true), with the game's own message. Paths, fences,
-- hedges, furniture and retired machines are too many for it and only appear in the crafting menu: scripts/steps.lua tells
-- the players, and Factoriopedia says what each waits for.
--
-- A step: {the recipes it opens; the first one names it, after = what has to be made, count = how many of it (1),
--   needs = technologies that come first, was = those that opened all of this until 0.16.0, if other than `needs`: a save
--   from then that has them keeps what it had, since = the version that brought it, if later than 0.17.0: older saves have to
--   earn it, or have already}.
--   A step that waits for what another step opens comes after it by itself. Only one that is shown can't come after one that is
--   not: the research screen would have a hole there. It names what it needs itself.
local STEPS =
{
  -- From the gravel path: what lies and stands along it.
  {"solarpunk-boardwalk", after = "solarpunk-gravel-path", count = 20},
  {"solarpunk-pier", after = "solarpunk-boardwalk", count = 20},
  {"solarpunk-timber-bench", after = "solarpunk-boardwalk", count = 10},
  {"solarpunk-timber-signpost", after = "solarpunk-timber-bench"},
  {"solarpunk-garden-clutter", after = "solarpunk-timber-signpost"},

  -- From the timber fence.
  {"solarpunk-timber-fence-gate", after = "solarpunk-timber-fence", count = 10},
  {"solarpunk-timber-wall", "solarpunk-timber-wall-gate", after = "solarpunk-timber-fence-gate"},

  -- From the planter box: its first water, then its garden (prototypes/base/gardening.lua), then all that grows from there.
  {"solarpunk-rainwater-collector", after = "solarpunk-planter-box", needs = {"steam-power"}, shown = true},
  {"solarpunk-hedge", after = "solarpunk-planter-box"},
  {"solarpunk-hedge-arch", after = "solarpunk-hedge", count = 10},
  {"solarpunk-topiary", after = "solarpunk-hedge", count = 20, needs = {"solarpunk-gardening"}},
  {"solarpunk-beeswax-lantern", after = "solarpunk-beehive", needs = {"solarpunk-beehive"}, was = {}, shown = true},
  {"solarpunk-seed-bomb", after = "solarpunk-sapling", count = 5, needs = {"solarpunk-gardening"}, shown = true},
  {"solarpunk-half-moon", after = "solarpunk-garden-grass", count = 5, needs = {"solarpunk-gardening"}, since = "0.21.0", shown = true},
  {"solarpunk-garden-pond", after = "solarpunk-sprinkler", needs = {"concrete", "solarpunk-gardening"}, shown = true},

  {"solarpunk-living-wall", after = "stone-wall", count = 10, needs = {"stone-wall", "solarpunk-gardening"}, since = "0.23.0", shown = true},

  -- Garden floors.
  {"solarpunk-flagstone-lawn", after = "solarpunk-garden-grass", count = 20, needs = {"solarpunk-gardening"}},
  {"solarpunk-stone-brick-path", after = "solarpunk-flagstone-lawn", count = 20, needs = {"solarpunk-gardening"}},
  {"solarpunk-grass-pavers", after = "concrete", count = 50, needs = {"concrete", "solarpunk-gardening"}, was = {"concrete"}},
  {"solarpunk-hexagon-pavers", after = "solarpunk-grass-pavers", count = 20, needs = {"concrete"}},
  {"solarpunk-overgrown-concrete", after = "concrete", count = 100, needs = {"concrete", "solarpunk-gardening"}, was = {"concrete"}},
  {"solarpunk-overgrown-refined-concrete", after = "refined-concrete", count = 10, needs = {"concrete", "solarpunk-gardening"},
   was = {"concrete"}},

  -- Each after the game's own thing that it is made of, or stands by. The retrofit workbench waits for Lamp too: until the solar
  -- kiln is there it would have nothing to make. The other retrofits (base/retrofits.lua) wait for the old machine and for what they make.
  {"solarpunk-retrofit-workbench", "solarpunk-retrofit-solar-kiln", after = "assembling-machine-1", needs = {"automation", "lamp"},
   since = "0.20.0", shown = true},
  {"solarpunk-wind-pole", after = "big-electric-pole", needs = {"electric-energy-distribution-1"}, shown = true},
  {"solarpunk-lamp-post-pole", "solarpunk-retrofit-lamp-post-pole", after = "medium-electric-pole", needs = {"electric-energy-distribution-1", "lamp"},
   was = {"electric-energy-distribution-1"}, shown = true},
  {"solarpunk-timber-canopy", after = "train-stop", needs = {"railway", "lamp"}, was = {"railway"}, shown = true},
  {"solarpunk-solar-furnace", after = "solarpunk-solar-kiln", needs = {"solar-energy", "lamp"}, was = {"solar-energy"}, shown = true},
  {"solarpunk-retrofit-solar-furnace-from-steel-furnace", after = "steel-furnace",
   needs = {"solarpunk-retrofit-workbench", "solarpunk-solar-furnace"}, since = "0.20.0"},
  {"solarpunk-retrofit-solar-furnace-from-electric-furnace", after = "electric-furnace",
   needs = {"solarpunk-retrofit-workbench", "solarpunk-solar-furnace"}, since = "0.20.0"},
  {"solarpunk-solar-canopy", after = "solarpunk-timber-canopy", needs = {"solar-energy"}, since = "0.21.0", shown = true},
  {"solarpunk-green-bridge", after = "solarpunk-timber-canopy", count = 2, needs = {"solarpunk-gardening"}, since = "0.23.0", shown = true},
  {"solarpunk-sunflower-tracker", after = "solar-panel", needs = {"solar-energy"}, shown = true},
  {"solarpunk-sun-lily", after = "solar-panel", count = 10, needs = {"solar-energy"}, shown = true},
  {"solarpunk-soil-sprayer", "solarpunk-soil-tonic", after = "landfill", needs = {"landfill"}, shown = true},
}
-- On Vulcanus: from the foundry the floor, and what stands along it (compat/vulcanus.lua). On Gleba: from the first jelly the garden, and the arch once a
-- farm has seeds to spare (compat/gleba.lua). On Fulgora: from the first holmium the flowers, and from the first recycler the floor of scrap
-- (compat/fulgora.lua), and from the first supercapacitors the launcher, whose store is made of them (compat/electric-launcher.lua). On
-- Aquilo: with lithium processing the path of its ice, and the lantern once there is wax for a candle (compat/aquilo.lua).
if mods["space-age"] then
  for _, step in ipairs({
    {"solarpunk-basalt-paving", after = "foundry", needs = {"foundry"}, since = "0.22.0"},
    {"solarpunk-ember-lantern", after = "solarpunk-basalt-paving", count = 20, needs = {"foundry"}, since = "0.22.0", shown = true},
    {"solarpunk-ash-hollow", after = "solarpunk-basalt-paving", count = 50, needs = {"calcite-processing", "solarpunk-gardening"}, since = "0.22.0"},
    {"solarpunk-spore-garden", after = "jelly", count = 20, needs = {"jellynut"}, since = "0.23.0", shown = true},
    {"solarpunk-mycelium-lamp", after = "solarpunk-spore-garden", count = 20, needs = {"jellynut"}, since = "0.23.0", shown = true},
    {"solarpunk-root-arch", after = "jellynut-seed", count = 20, needs = {"jellynut"}, since = "0.23.0", shown = true},
    {"solarpunk-lightning-flowers", after = "holmium-plate", count = 10, needs = {"holmium-processing"}, since = "0.24.0", shown = true},
    {"solarpunk-scrap-mosaic", after = "recycler", needs = {"recycling", "concrete"}, since = "0.24.0"},
    {"solarpunk-electric-launcher", "solarpunk-launcher-parcel", after = "supercapacitor", count = 10, needs = {"electromagnetic-plant", "rocket-silo"},
     since = "0.24.0", shown = true},
    {"solarpunk-ice-path", after = "ice", count = 10, needs = {"lithium-processing", "lamp"}, since = "0.25.0"},
    {"solarpunk-ice-lantern", after = "solarpunk-ice-path", count = 20, needs = {"lithium-processing", "solarpunk-beehive"}, since = "0.25.0", shown = true},
  }) do STEPS[#STEPS + 1] = step end
  -- 20 of a planet's own ground open its figures.
  for _, set in ipairs(require("prototypes.compat.figure-sets")) do
    local opens = set.opens
    STEPS[#STEPS + 1] = {set.name, after = opens.after, count = opens.count, needs = opens.needs, since = opens.since}
  end
end
-- A retired machine, after the machine it is made of. `was` is that machine: whoever could make it had the retired one too.
for _, row in ipairs(require("prototypes.base.retired-list")) do
  for _, machine in ipairs(row) do
    local name = "solarpunk-retired-" .. machine
    if data.raw["recipe"][name] then STEPS[#STEPS + 1] = {name, after = machine, was = machine, since = row.since} end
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

local step_of, shown, before = {}, {}, {["solarpunk-beehive"] = {}} -- the beehive has its technology in prototypes/base/gardening.lua
for _, step in ipairs(STEPS) do
  for _, recipe in ipairs(step) do step_of[recipe] = step[1] end
  shown[step[1]] = step.shown
end

for _, step in ipairs(STEPS) do
  local name, count = step[1], step.count or 1
  local recipe = data.raw["recipe"][name]
  local item, made = find(name) or find(recipe.results[1].name), find(step.after) -- a retrofit is a second way to an item
  local title = find(name) and text_of("name", item) or {"recipe-name." .. name}
  local prerequisites = {}
  for _, technology in ipairs(step.needs or {}) do
    if data.raw["technology"][technology] then prerequisites[#prerequisites + 1] = technology end -- another mod may have removed it
  end
  local first = step_of[step.after]
  if first and (shown[first] or not step.shown) then prerequisites[#prerequisites + 1] = first end

  local effects = {}
  for i, recipe in ipairs(step) do
    effects[i] = {type = "unlock-recipe", recipe = recipe}
    recipe = data.raw["recipe"][recipe]
    recipe.enabled = false
    if not step.shown then
      recipe.custom_tooltip_fields = recipe.custom_tooltip_fields or {}
      table.insert(recipe.custom_tooltip_fields,
        {name = {"solarpunk.opens-after"}, value = {"", count .. " × ", text_of("name", made)}, show_in_tooltip = false})
    end
  end

  data:extend({{
    type = "technology",
    name = name,
    localised_name = title,
    localised_description = text_of("description", item),
    icon = step.shown and "__solarpunk__/graphics/technology/" .. name:sub(#"solarpunk-" + 1) .. ".png" or "__core__/graphics/empty.png",
    icon_size = step.shown and 256 or 1,
    hidden = not step.shown,
    hidden_in_factoriopedia = not step.shown,
    prerequisites = prerequisites,
    effects = effects,
    research_trigger = {type = "craft-item", item = step.after, count = count},
  }})
  before[name] = step.since and {since = step.since} or step.was or step.needs or {}
end

data:extend({{type = "mod-data", name = "solarpunk-steps", data = before}}) -- for scripts/steps.lua
