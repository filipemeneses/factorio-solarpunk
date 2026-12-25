-- What K2 does to the game's own buildings (prototypes/updates/base and convert-furnaces-to-assemblers.lua there).
local raw = data.raw

raw["solar-panel"]["solar-panel"].production = "100kW"
local accumulator = raw["accumulator"]["accumulator"].energy_source
accumulator.buffer_capacity, accumulator.input_flow_limit, accumulator.output_flow_limit = "10MJ", "600kW", "600kW"

local locomotive = raw["locomotive"]["locomotive"]
locomotive.max_health, locomotive.braking_force, locomotive.weight, locomotive.max_speed, locomotive.max_power = 1000, 30, 10000, 1.0185, "2MW"
locomotive.energy_source.effectivity = 1
raw["cargo-wagon"]["cargo-wagon"].weight, raw["fluid-wagon"]["fluid-wagon"].weight = 2000, 2000

local fluids = raw["fluid"]
fluids["steam"].heat_capacity, fluids["steam"].max_temperature, fluids["water"].heat_capacity = "0.5kJ", 975, "5kJ"
fluids["petroleum-gas"].fuel_value, fluids["petroleum-gas"].emissions_multiplier = "900kJ", 1.25
raw["boiler"]["boiler"].energy_consumption = "1.5MW"
local engine = raw["generator"]["steam-engine"]
engine.fluid_usage_per_tick, engine.max_power_output, engine.maximum_temperature = 1 / 6, "0.75MW", 165
raw["boiler"]["heat-exchanger"].energy_consumption, raw["boiler"]["heat-exchanger"].target_temperature = "50MW", 415
raw["item"]["wood"].fuel_value = "1.25MJ"

-- Steel takes coke too, which a furnace's one slot can't hold; lamps are of glass.
local steel = raw["recipe"]["steel-plate"]
steel.energy_required, steel.results[1].amount = 16, 5
steel.ingredients = {{type = "item", name = "iron-plate", amount = 10}, {type = "item", name = "kr-coke", amount = 2}}
table.insert(raw["technology"]["steel-processing"].effects, {type = "unlock-recipe", recipe = "kr-coke"})
for _, ingredient in pairs(raw["recipe"]["small-lamp"].ingredients) do
  if ingredient.name == "electronic-circuit" then ingredient.name = "kr-glass" end
end
table.insert(raw["technology"]["lamp"].prerequisites or {}, "kr-stone-processing")

local smelters = {}
for name, furnace in pairs(raw["furnace"]) do
  for _, category in pairs(furnace.crafting_categories) do
    if category == "smelting" then smelters[#smelters + 1] = name end
  end
end
for _, name in pairs(smelters) do
  local machine = table.deepcopy(raw["furnace"][name])
  machine.type, machine.source_inventory_size, machine.result_inventory_size = "assembling-machine", nil, nil
  machine.energy_source.emissions_per_minute, machine.energy_usage = {pollution = 2}, "0.2MW"
  raw["furnace"][name] = nil
  data:extend({machine})
end
