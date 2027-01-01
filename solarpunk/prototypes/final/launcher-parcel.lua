-- A launcher's parcel costs what a rocket costs for the same weight, whatever other mods have made of the rocket by now. Electricity stands in for four fifths of the fuel.
local FUEL, KEPT = "rocket-fuel", 0.2

local silo, launcher = data.raw["rocket-silo"]["rocket-silo"], data.raw["rocket-silo"]["solarpunk-electric-launcher"]
local parcel = data.raw["recipe"]["solarpunk-launcher-parcel"]
local part = silo and data.raw["recipe"][silo.fixed_recipe or "rocket-part"]
if not (part and part.ingredients) then return end

local lift = silo.lift_weight or 1000 * kg -- the engine's own default
local made = part.results and part.results[1] and part.results[1].amount or 1
local share = launcher.lift_weight / lift * silo.rocket_parts_required / made
local ingredients = {}
for _, one in ipairs(part.ingredients) do
  if one.type ~= "fluid" then -- it has no pipes
    ingredients[#ingredients + 1] = {type = "item", name = one.name, amount = math.max(1, math.ceil(one.amount * share * (one.name == FUEL and KEPT or 1) - 1e-6))}
  end
end
if #ingredients > 0 then parcel.ingredients = ingredients end

-- Research that gets more rocket parts out of the same things, as the game's endless one does, gets as many more parcels out of them.
parcel.maximum_productivity = part.maximum_productivity
for _, technology in pairs(data.raw["technology"]) do
  for _, effect in pairs(table.deepcopy(technology.effects or {})) do -- a copy, as the list grows
    if effect.type == "change-recipe-productivity" and effect.recipe == part.name then
      effect.recipe = parcel.name
      technology.effects[#technology.effects + 1] = effect
    end
  end
end
