-- Krastorio 2 (K2), and Krastorio 2 Spaced Out (K2SO), which puts it on top of Space Age. The reasons for every number here
-- are in research/krastorio-2.md.
--
-- Our buildings are copies of the game's, or were given numbers to suit them, before K2 changed those buildings in its
-- data-updates. So a number of ours that was set against one of the game's is set against it again here, when every mod has
-- had its say.

local wind = require("scripts.wind")
local raw = data.raw
local SPACED_OUT = mods["Krastorio2-spaced-out"] ~= nil
local OUR_BAG, BAG = "solarpunk-fertilizer", "kr-fertilizer" -- scripts/bag.lua names the second one too

local function watts(text) return util.parse_energy(text) * 60 end

-- Puts one item in the place of another, in a recipe and in what a recycler gives back of it.
local function swap(recipe, old, new)
  for _, name in pairs({recipe, recipe .. "-recycling"}) do
    local made = raw["recipe"][name] or {}
    for _, parts in pairs({made.ingredients or {}, made.results or {}}) do
      for _, part in pairs(parts) do
        if part.name == old then part.name = new end
      end
    end
  end
end

-- Pollution ---------------------------------------------------------------------------------------

-- K2 turns every smelting furnace into an assembling machine and lets each pollute. Ours burn nothing. That they are assembling
-- machines now has to stay: K2's steel takes two ingredients, which a furnace can't.
for _, name in pairs({"solarpunk-solar-kiln", "solarpunk-solar-furnace", "solarpunk-solar-furnace-two-modules"}) do
  local furnace = raw["assembling-machine"][name] or raw["furnace"][name]
  furnace.energy_source.emissions_per_minute = nil
end

-- Sun ---------------------------------------------------------------------------------------------

local panel = raw["solar-panel"]["solar-panel"].production
raw["electric-energy-interface"]["solarpunk-sunflower-tracker-power"].energy_production = panel
raw["solar-panel"]["solarpunk-sun-lily-power"].production = string.format("%.0fW", 3 * watts(panel)) -- of the three panels in it
raw["solar-panel"]["solarpunk-solar-canopy-power"].production = string.format("%.0fW", 3 * watts(panel))

-- Solar locomotive --------------------------------------------------------------------------------

-- K2 grades its fuels: on coal a locomotive has half its power and 60% of its speed, and all of both only on K2's own Fuel. With
-- two thirds of the power, as without K2, ours overtook even that one once it had all its research, and made it pointless (a race
-- with the user, 2026-12-25). So it starts about as good as a locomotive on coal. All of electric traction, which doubles the
-- power and adds 15% to the speed, takes it to nine tenths of one on Fuel. Its battery and its charging posts follow its power, so
-- it runs as long on a charge, and charges as fast, as it does without K2.
local POWER, SPEED = 0.45, 0.78
local coal, train = raw["locomotive"]["locomotive"], raw["locomotive"]["solarpunk-solar-locomotive"]
local stronger = watts(coal.max_power) * POWER / watts(train.max_power)
train.max_power = string.format("%.0fW", watts(coal.max_power) * POWER)
train.weight, train.braking_force, train.max_speed = coal.weight, coal.braking_force, coal.max_speed * SPEED
for name, item in pairs(raw["item"]) do
  if name:find("^solarpunk%-solar%-locomotive%-charge") or name == "solarpunk-solar-locomotive-flat" then
    item.fuel_value = string.format("%.0fJ", util.parse_energy(item.fuel_value) * stronger)
  end
end
for _, name in pairs({"solarpunk-charging-post-power", "solarpunk-quick-charging-post-power"}) do
  local plug = (raw["electric-energy-interface"][name] or {}).energy_source
  if plug then
    plug.input_flow_limit = string.format("%.0fW", watts(plug.input_flow_limit) * stronger)
    plug.buffer_capacity = string.format("%.0fJ", util.parse_energy(plug.buffer_capacity) * stronger)
  end
end
raw["mod-data"]["solarpunk-solar-locomotive"].data.roof = watts(panel) / 3

-- Biogas ------------------------------------------------------------------------------------------

-- As much energy in the gas as in what it is made of, or a little less: K2's wood holds less, and its petroleum gas burns. The
-- digester and the chemical plant go on at the same pace.
local GAS = util.parse_energy(raw["fluid"]["solarpunk-biogas"].fuel_value)
local digest, refine = raw["recipe"]["solarpunk-biogas-from-wood"], raw["recipe"]["solarpunk-petroleum-gas-from-biogas"]
local gas = math.floor(util.parse_energy(raw["item"]["wood"].fuel_value) / GAS)
digest.energy_required = digest.energy_required * gas / digest.results[1].amount
digest.results[1].amount = gas -- the second result, the fertilizer, keeps its chance
local petroleum = raw["fluid"]["petroleum-gas"].fuel_value
if petroleum then
  local batch, taken = 4, refine.ingredients[1].amount
  refine.results[1].amount = batch
  refine.ingredients[1].amount = math.ceil(batch * util.parse_energy(petroleum) / GAS)
  refine.energy_required = refine.energy_required * refine.ingredients[1].amount / taken
end

-- Daisugi grove: 40% of what K2's greenhouse grows on the same 7x7, for a fifth of its power. That it needs no seeds is all it has
-- over the greenhouse, so it is there as early (the user, 2026-12-25): it comes right after the rainwater collector, and is
-- built of iron beams, as the greenhouse, instead of steel.
local grove, collector = "solarpunk-daisugi-grove", "solarpunk-rainwater-collector"
raw["recipe"]["solarpunk-daisugi-cutting"].results[1].amount = 16
swap(grove, "steel-plate", "kr-iron-beam")
raw["technology"][grove].prerequisites = {collector}

-- Steam -------------------------------------------------------------------------------------------

-- K2's steam holds two and a half times the heat, so a sun boiler with a steam engine gave far more than solar panels do. It
-- makes two thirds of the steam, and the steam thruster pushes as hard with two thirds as much.
local boiling, thruster = raw["recipe"]["solarpunk-sun-boiling"], (raw["thruster"] or {})["solarpunk-steam-thruster"]
if boiling and thruster then
  boiling.energy_required = boiling.energy_required * 3 / 2 -- scripts/sun-boiler.lua reads it back
  local early = raw["thruster"]["solarpunk-steam-thruster-early"]
  for _, performance in pairs({thruster.min_performance, thruster.max_performance, early.min_performance, early.max_performance}) do
    performance.fluid_usage = performance.fluid_usage * 2 / 3
    performance.effectivity = performance.effectivity * 3 / 2
  end
end

-- Glass and fertilizer ----------------------------------------------------------------------------

-- The lenses are of K2's glass, instead of the copper of their mounts, also when an old furnace is rebuilt.
if raw["item"]["kr-glass"] then
  for _, name in pairs({"solarpunk-solar-kiln", "solarpunk-solar-furnace", "solarpunk-retrofit-solar-kiln",
    "solarpunk-retrofit-solar-furnace-from-steel-furnace", "solarpunk-retrofit-solar-furnace-from-electric-furnace"}) do
    swap(name, "copper-plate", "kr-glass")
  end
end

-- There is one fertilizer, K2's: two of them felt like the same thing (the user, 2026-12-25). Digesters make it and restoration
-- ports take it. It can be thrown at a garden as ours, which only a capsule can, so K2's item becomes one. Ours is hidden, but
-- stays for games that had some before K2.
local ours, bag = raw["capsule"][OUR_BAG], raw["item"][BAG]
raw["item"][BAG] = nil
bag.type, bag.capsule_action, bag.radius_color = "capsule", table.deepcopy(ours.capsule_action), ours.radius_color
bag.localised_description = {"", bag.localised_description or {"item-description." .. BAG}, "\n", {"item-description." .. OUR_BAG}}
data:extend({bag})
ours.hidden = true
for name in pairs(raw["recipe"]) do
  if name:find("^solarpunk%-") and name ~= OUR_BAG .. "-recycling" then swap(name, OUR_BAG, BAG) end
end

-- What comes first --------------------------------------------------------------------------------

-- K2's engines need neither steel nor pipes to be researched, so what we have behind Fluid handling and Landfill could be there
-- before what it is made of.
for name, first in pairs({["solarpunk-biogas"] = "steel-processing", ["solarpunk-hot-springs"] = "steel-processing", ["solarpunk-soil-sprayer"] = "steam-power"}) do
  table.insert(raw["technology"][name].prerequisites, first)
end

-- Names and texts ---------------------------------------------------------------------------------

-- K2 has a Wind turbine of its own.
local function call(name, new, ...)
  for _, kind in pairs({...}) do raw[kind][name].localised_name = new end
  local recycling = raw["recipe"][name .. "-recycling"]
  if recycling then recycling.localised_name = {"recipe-name.recycling", new} end
end
for ours, steel in pairs({["solarpunk-wind-turbine"] = "solarpunk-steel-wind-turbine", ["solarpunk-wind-turbine-2"] = "solarpunk-steel-wind-turbine-2"}) do
  call(ours, {"entity-name." .. steel}, "electric-energy-interface", "item", "recipe", "technology")
  call(ours .. "-remnants", {"entity-name." .. steel .. "-remnants"}, "corpse")
end

-- Texts that show our fertilizer, or tell a number changed above, have a second version for K2, whose key ends in "-krastorio"
-- (locale/*/krastorio.cfg, made by dev/krastorio_texts.py). Another part of the mod may have put a text together from
-- several, so only the piece that differs is swapped.
local RETOLD =
{
  {"assembling-machine", "entity", "solarpunk-daisugi-grove"},
  {"electric-pole", "entity", "solarpunk-charging-post"},
  {"electric-pole", "entity", "solarpunk-quick-charging-post"},
  {"technology", "entity", "solarpunk-quick-charging-post"}, -- it tells what the post does
  {"assembling-machine", "entity", "solarpunk-sun-boiler"},
  {"thruster", "entity", "solarpunk-steam-thruster"},
  {"tips-and-tricks-item", "tips-and-tricks-item", "solarpunk-gardens-in-bloom"},
  {"tips-and-tricks-item", "tips-and-tricks-item", "solarpunk-greening-the-desert"},
  {"tips-and-tricks-item", "tips-and-tricks-item", "solarpunk-charging-trains"},
}
local function retell(text, key)
  if type(text) ~= "table" then return text end
  local told = {}
  for i, part in ipairs(text) do told[i] = retell(part, key) end
  if text[1] == key then told[1] = key .. "-krastorio" end
  return told
end
for _, row in ipairs(RETOLD) do
  local piece = (raw[row[1]] or {})[row[3]]
  local key = row[2] .. "-description." .. row[3]
  if piece then piece.localised_description = retell(piece.localised_description or {key}, key) end
end

if not SPACED_OUT then return end

-- Saplings, with K2SO -----------------------------------------------------------------------------

-- It hides Space Age's tree seeding and gives tree seeds early, with its greenhouse. So saplings come with Gardening again, as
-- they do without Space Age, and seed bombs after them. The recipes stay as they are, so Gardening brings the seeds as well:
-- otherwise it would need the greenhouse first.
local technologies = raw["technology"]
local seeding = technologies["tree-seeding"]
if seeding and seeding.hidden then
  for i = #seeding.effects, 1, -1 do
    if seeding.effects[i].recipe == "solarpunk-sapling" then
      local effects = technologies["solarpunk-gardening"].effects
      effects[#effects + 1] = {type = "unlock-recipe", recipe = "tree-seed"}
      effects[#effects + 1] = table.remove(seeding.effects, i)
    end
  end
  local bomb = technologies["solarpunk-seed-bomb"] -- as without Space Age: prototypes/steps.lua
  bomb.prerequisites = {"solarpunk-gardening", "logistic-science-pack"}
  bomb.unit = {count = 50, time = 30, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}}}
  raw["mod-data"]["solarpunk-steps"].data["solarpunk-seed-bomb"].was = {"solarpunk-gardening"}
  local tree = technologies["solarpunk-journey-tree"].prerequisites -- Gardening comes before it anyway, with its dome
  for i = #tree, 1, -1 do if tree[i] == "tree-seeding" then table.remove(tree, i) end end
end

-- Wind, with K2SO ---------------------------------------------------------------------------------

-- It gives every planet a wind, which its own turbine follows. Ours follow the square root of that, chosen by the user on
-- 2026-12-25: both agree on which planet is windy, and ours never outdo everything else.
local SPEED = "rubia-wind-speed"
local property = raw["surface-property"][SPEED]
if not property then return end

local winds = {}
for name, planet in pairs(raw["planet"]) do
  winds[name] = wind.from_speed((planet.surface_properties or {})[SPEED] or property.default_value, property.default_value)
end
raw["mod-data"]["solarpunk-winds"].data = winds

-- Room for more than full wind, or what is above it would be lost without a word. The wind pole has it already.
local TURBINES = {"solarpunk-wind-turbine", "solarpunk-timber-wind-turbine", "solarpunk-wind-turbine-2", "solarpunk-offshore-wind-turbine"}
for _, name in pairs(TURBINES) do
  local source = raw["electric-energy-interface"][name].energy_source
  source.output_flow_limit = string.format("%.0fW", watts(source.output_flow_limit) * wind.MOST)
  source.buffer_capacity = string.format("%.0fJ", util.parse_energy(source.buffer_capacity) * wind.MOST)
end

-- Nothing that lives by the wind stands where there is none, as K2SO's own turbine doesn't. And the texts tell of these winds.
local function follow(kind, name, text, ...)
  local piece = raw[kind][name]
  piece.surface_conditions = piece.surface_conditions or {}
  table.insert(piece.surface_conditions, {property = SPEED, min = 1})
  local said = {"solarpunk." .. text .. "-krastorio"}
  for _, planet in ipairs({...}) do said[#said + 1] = string.format("%.0f", (winds[planet] or 1) * 100) end
  piece.localised_description = {"", {"entity-description." .. name}, " ", said}
end
for _, name in pairs(TURBINES) do follow("electric-energy-interface", name, "wind-by-planet-turbine", "gleba", "fulgora", "vulcanus") end
-- The one at sea stands on Nauvis and Gleba only.
raw["electric-energy-interface"]["solarpunk-offshore-wind-turbine"].localised_description =
  {"", {"entity-description.solarpunk-offshore-wind-turbine"}, " ", {"solarpunk.wind-by-planet-sea", string.format("%.0f", (winds.gleba or 1) * 100)}}
follow("electric-pole", "solarpunk-wind-pole", "wind-by-planet-pole", "gleba", "fulgora", "aquilo", "vulcanus")
follow("constant-combinator", "solarpunk-weather-vane", "wind-by-planet-vane", "gleba", "fulgora", "vulcanus")
