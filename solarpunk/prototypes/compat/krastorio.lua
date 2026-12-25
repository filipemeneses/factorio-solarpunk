-- Krastorio 2 (K2), and Krastorio 2 Spaced Out (K2SO), which puts it on top of Space Age. The reasons for every number here
-- are in research/krastorio-2.md.
--
-- Our buildings are copies of the game's, or were given numbers to suit them, before K2 changed those buildings in its
-- data-updates. So a number of ours that was set against one of the game's is set against it again here, when every mod has
-- had its say.

local wind = require("scripts.wind")
local raw = data.raw
local SPACED_OUT = mods["Krastorio2-spaced-out"] ~= nil
local FERTILIZER = "solarpunk-fertilizer"

local function watts(text) return util.parse_energy(text) * 60 end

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

-- Solar locomotive --------------------------------------------------------------------------------

-- It has two thirds of a locomotive's power, whatever a locomotive has. Its battery and its charging post grow with that, so it
-- runs as long on a charge, and charges as fast, as it does without K2.
local coal, train = raw["locomotive"]["locomotive"], raw["locomotive"]["solarpunk-solar-locomotive"]
local stronger = watts(coal.max_power) / 600000
train.max_power = string.format("%.0fW", watts(train.max_power) * stronger)
train.weight, train.braking_force, train.max_speed = coal.weight, coal.braking_force, coal.max_speed
for name, item in pairs(raw["item"]) do
  if name:find("^solarpunk%-solar%-locomotive%-charge") or name == "solarpunk-solar-locomotive-flat" then
    item.fuel_value = string.format("%.0fJ", util.parse_energy(item.fuel_value) * stronger)
  end
end
local plug = raw["electric-energy-interface"]["solarpunk-charging-post-power"].energy_source
plug.input_flow_limit = string.format("%.0fW", watts(plug.input_flow_limit) * stronger)
plug.buffer_capacity = string.format("%.0fJ", util.parse_energy(plug.buffer_capacity) * stronger)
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

-- Daisugi grove: 40% of what K2's greenhouse grows on the same 7x7, for a fifth of its power.
raw["recipe"]["solarpunk-daisugi-cutting"].results[1].amount = 16

-- Steam -------------------------------------------------------------------------------------------

-- K2's steam holds two and a half times the heat, so a sun boiler with a steam engine gave far more than solar panels do. It
-- makes two thirds of the steam, and the steam thruster pushes as hard with two thirds as much.
local boiling, thruster = raw["recipe"]["solarpunk-sun-boiling"], (raw["thruster"] or {})["solarpunk-steam-thruster"]
if boiling and thruster then
  boiling.energy_required = boiling.energy_required * 3 / 2 -- scripts/sun-boiler.lua reads it back
  for _, performance in pairs({thruster.min_performance, thruster.max_performance}) do
    performance.fluid_usage = performance.fluid_usage * 2 / 3
    performance.effectivity = performance.effectivity * 3 / 2
  end
end

-- Glass and compost -------------------------------------------------------------------------------

-- The lenses are of K2's glass, instead of the copper of their mounts. A recycler gives that back too.
if raw["item"]["kr-glass"] then
  for _, name in pairs({"solarpunk-solar-kiln", "solarpunk-solar-furnace"}) do
    local recycling = raw["recipe"][name .. "-recycling"]
    for _, parts in pairs({raw["recipe"][name].ingredients, recycling and recycling.results}) do
      for _, part in pairs(parts) do
        if part.name == "copper-plate" then part.name = "kr-glass" end
      end
    end
  end
end

-- Our fertilizer is called compost beside K2's own, and K2's greenhouse takes either.
local growing = raw["recipe"]["kr-wood-with-fertilizer"]
if growing then
  local composted = table.deepcopy(growing)
  composted.name = "solarpunk-wood-with-compost"
  composted.localised_name = {"recipe-name.solarpunk-wood-with-compost"}
  composted.order = "a[wood-with-fertilizer]-s[compost]"
  composted.icon = nil
  composted.icons =
  {
    {icon = "__base__/graphics/icons/wood.png", icon_size = 64},
    {icon = "__solarpunk__/graphics/icons/fertilizer.png", icon_size = 64, scale = 0.25, shift = {-8, -8}},
  }
  for _, ingredient in pairs(composted.ingredients) do
    if ingredient.name == "kr-fertilizer" then ingredient.name = FERTILIZER end
  end
  data:extend({composted})
  table.insert(raw["technology"]["solarpunk-biogas"].effects, {type = "unlock-recipe", recipe = composted.name})
end

-- What comes first --------------------------------------------------------------------------------

-- K2's engines need neither steel nor pipes to be researched, so what we have behind Fluid handling and Landfill could be there
-- before what it is made of.
for name, first in pairs({["solarpunk-biogas"] = "steel-processing", ["solarpunk-hot-springs"] = "steel-processing", ["solarpunk-soil-sprayer"] = "steam-power"}) do
  table.insert(raw["technology"][name].prerequisites, first)
end

-- Names and texts ---------------------------------------------------------------------------------

-- K2 has a Wind turbine and a Fertilizer of its own.
local function call(name, new, ...)
  for _, kind in pairs({...}) do raw[kind][name].localised_name = new end
  local recycling = raw["recipe"][name .. "-recycling"]
  if recycling then recycling.localised_name = {"recipe-name.recycling", new} end
end
call(FERTILIZER, {"item-name.solarpunk-compost"}, "capsule")
for ours, steel in pairs({["solarpunk-wind-turbine"] = "solarpunk-steel-wind-turbine", ["solarpunk-wind-turbine-2"] = "solarpunk-steel-wind-turbine-2"}) do
  call(ours, {"entity-name." .. steel}, "electric-energy-interface", "item", "recipe", "technology")
  call(ours .. "-remnants", {"entity-name." .. steel .. "-remnants"}, "corpse")
end

-- Texts that name the fertilizer, or tell a number changed above, have a second version for K2, whose key ends in "-krastorio"
-- (locale/*/krastorio.cfg, made by dev/krastorio_texts.py). Another part of the mod may have put a text together from
-- several, so only the piece that differs is swapped.
local RETOLD =
{
  {"furnace", "entity", "solarpunk-biogas-digester"},
  {"technology", "technology", "solarpunk-biogas"},
  {"assembling-machine", "entity", "solarpunk-restoration-port"},
  {"assembling-machine", "entity", "solarpunk-daisugi-grove"},
  {"electric-pole", "entity", "solarpunk-charging-post"},
  {"assembling-machine", "entity", "solarpunk-sun-boiler"},
  {"thruster", "entity", "solarpunk-steam-thruster"},
  {"recipe", "recipe", "solarpunk-restoration-flight"},
  {"recipe", "recipe", "solarpunk-replanting-flight"},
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
  technologies["solarpunk-seed-bomb"].prerequisites = {"solarpunk-gardening"}
  raw["mod-data"]["solarpunk-steps"].data["solarpunk-seed-bomb"] = {"solarpunk-gardening"}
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
local TURBINES = {"solarpunk-wind-turbine", "solarpunk-timber-wind-turbine", "solarpunk-wind-turbine-2"}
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
follow("electric-pole", "solarpunk-wind-pole", "wind-by-planet-pole", "gleba", "fulgora", "aquilo", "vulcanus")
follow("constant-combinator", "solarpunk-weather-vane", "wind-by-planet-vane", "gleba", "fulgora", "vulcanus")
