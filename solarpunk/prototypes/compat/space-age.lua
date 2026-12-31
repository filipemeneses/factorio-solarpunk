-- Space Age extras (loaded only when space-age is on): reforestation with the agricultural
-- tower, Gleba biochamber products, spoilage as biogas feedstock, agricultural-science techs.

-- The wind pole's rotor needs air: it can't be built on space platforms, which have no pressure.
-- (Surface conditions need Space Age: base refuses to load an entity that has them.)
data.raw["electric-pole"]["solarpunk-wind-pole"].surface_conditions =
{
  {property = "pressure", min = 10},
}

-- The sunflower tracker lives by a planet's day and night: it can't be built on space platforms,
-- which have no gravity. It never freezes on Aquilo, like solar panels: the game can't freeze its
-- entity types, even with a heating_energy.
data.raw["simple-entity-with-owner"]["solarpunk-sunflower-tracker"].surface_conditions =
{
  {property = "gravity", min = 0.1},
}

-- The weather vane goes where the wind turbines do.
data.raw["constant-combinator"]["solarpunk-weather-vane"].surface_conditions = {{property = "pressure", min = 400}}

-- The wind turbines need air too, and more of it: 400 hPa keeps them out of space and off Aquilo
-- (300 hPa), so they need no frozen art. Nauvis has 1000, Fulgora 800, Gleba 2000, Vulcanus 4000.
for _, name in pairs({"solarpunk-wind-turbine", "solarpunk-timber-wind-turbine", "solarpunk-wind-turbine-2"}) do
  data.raw["electric-energy-interface"][name].surface_conditions =
  {
    {property = "pressure", min = 400},
  }
end

-- The wind is weaker on some planets, and the texts of what follows it say by how much.
local planet_winds = require("scripts.wind").PLANETS
local function tell_wind(kind, name, text, ...)
  local said = {"solarpunk." .. text}
  for _, planet in ipairs({...}) do said[#said + 1] = string.format("%.0f", planet_winds[planet] * 100) end
  data.raw[kind][name].localised_description = {"", {"entity-description." .. name}, " ", said}
end
for _, name in pairs({"solarpunk-wind-turbine", "solarpunk-timber-wind-turbine", "solarpunk-wind-turbine-2"}) do
  tell_wind("electric-energy-interface", name, "wind-by-planet-turbine", "gleba", "fulgora")
end
tell_wind("electric-energy-interface", "solarpunk-offshore-wind-turbine", "wind-by-planet-sea", "gleba")
tell_wind("electric-pole", "solarpunk-wind-pole", "wind-by-planet-pole", "gleba", "fulgora", "aquilo")
tell_wind("constant-combinator", "solarpunk-weather-vane", "wind-by-planet-vane", "gleba", "fulgora")

-- Bicycles need the gravity vanilla's cars need.
for _, name in pairs({"solarpunk-bicycle", "solarpunk-bicycle-ridden", "solarpunk-bicycle-fallen"}) do
  data.raw["car"][name].surface_conditions = {{property = "gravity", min = 1}}
end

-- The open beds need an atmosphere and cannot survive Aquilo's cold.
data.raw["simple-entity-with-owner"]["solarpunk-planter-box"].surface_conditions =
{
  {property = "pressure", min = 400},
}

-- The sprinkler has only those beds to water.
data.raw["assembling-machine"]["solarpunk-sprinkler"].surface_conditions =
{
  {property = "pressure", min = 400},
}

-- The timber canopy's climbing plants follow the same rule. So it needs no frozen art, which the game
-- could not show on its entity type anyway.
data.raw["simple-entity-with-owner"]["solarpunk-timber-canopy"].surface_conditions =
{
  {property = "pressure", min = 400},
}

-- The solar canopy goes wherever the timber canopy it is made of does.
data.raw["simple-entity-with-owner"]["solarpunk-solar-canopy"].surface_conditions =
{
  {property = "pressure", min = 400},
}

-- So does the topiary.
data.raw["simple-entity-with-owner"]["solarpunk-topiary"].surface_conditions =
{
  {property = "pressure", min = 400},
}

-- So do the garden pond's lilies: its water would be ice on Aquilo.
data.raw["simple-entity-with-owner"]["solarpunk-garden-pond"].surface_conditions =
{
  {property = "pressure", min = 400},
}

-- And so do the daisugi grove's cedars.
data.raw["assembling-machine"]["solarpunk-daisugi-grove"].surface_conditions =
{
  {property = "pressure", min = 400},
}

-- And so do the moss and grass at the timber bench's feet.
for i, look in ipairs(require("prototypes.base.bench-looks")) do
  data.raw["simple-entity-with-owner"]["solarpunk-timber-bench" .. (i > 1 and "-" .. look or "")].surface_conditions =
  {
    {property = "pressure", min = 400},
  }
end

-- And round the retrofit workbench.
data.raw["assembling-machine"]["solarpunk-retrofit-workbench"].surface_conditions = {{property = "pressure", min = 400}}

-- And so does the grass round garden clutter.
data.raw["simple-entity-with-owner"]["solarpunk-garden-clutter"].surface_conditions =
{
  {property = "pressure", min = 400},
}

-- And the timber signpost, for its moss and grass.
for name, board in pairs(data.raw["display-panel"]) do
  if name:find("^solarpunk%-timber%-signpost") then board.surface_conditions = {{property = "pressure", min = 400}} end
end

-- The hedge is alive, so it needs air: not on Aquilo, nor in space.
for name, hedge in pairs(data.raw["wall"]) do
  if name:find("^solarpunk%-hedge") then hedge.surface_conditions = {{property = "pressure", min = 400}} end
end
for name, arch in pairs(data.raw["simple-entity-with-owner"]) do
  if name:find("^solarpunk%-hedge%-arch") then arch.surface_conditions = {{property = "pressure", min = 400}} end
end

-- The timber fence and wall and their gates stand on every planet, Aquilo too (scripts/timber-fence.lua dresses them in snow), but not in space.
for _, kind in pairs{"wall", "gate"} do
  for name, piece in pairs(data.raw[kind]) do
    if name:find("^solarpunk%-.*timber%-fence") or name:find("^solarpunk%-.*timber%-wall") then piece.surface_conditions = {{property = "pressure", min = 10}} end
  end
end

-- Among the vanilla planets, only Nauvis and Gleba have rainwater to collect.
data.raw["assembling-machine"]["solarpunk-rainwater-collector"].surface_conditions =
{
  {property = "pressure", min = 1000, max = 2000},
}

-- And open water that is neither lava, oil nor ammonia for the sun lily.
data.raw["simple-entity-with-owner"]["solarpunk-sun-lily"].surface_conditions =
{
  {property = "pressure", min = 1000, max = 2000},
}

-- The turbines at sea and their substation stand in the same water.
for kind, name in pairs({["electric-energy-interface"] = "solarpunk-offshore-wind-turbine", ["electric-pole"] = "solarpunk-offshore-substation"}) do
  data.raw[kind][name].surface_conditions = {{property = "pressure", min = 1000, max = 2000}}
end

-- The restoration port restores Nauvis's own ground, with trees that grow only there.
data.raw["assembling-machine"]["solarpunk-restoration-port"].surface_conditions =
{
  {property = "pressure", min = 1000, max = 1000},
}

-- The half-moon holds Nauvis's rain, on Nauvis's own ground.
data.raw["simple-entity-with-owner"]["solarpunk-half-moon"].surface_conditions = {{property = "pressure", min = 1000, max = 1000}}

-- And the living wall and the green bridge grow on it.
data.raw["wall"]["solarpunk-living-wall"].surface_conditions = {{property = "pressure", min = 1000, max = 1000}}
data.raw["simple-entity-with-owner"]["solarpunk-green-bridge"].surface_conditions = {{property = "pressure", min = 1000, max = 1000}}

-- Hot springs come up on Nauvis alone, and so what is built on them. Free heat would spoil Aquilo.
for kind, name in pairs({["mining-drill"] = "solarpunk-spring-tap", generator = "solarpunk-warm-engine", ["assembling-machine"] = "solarpunk-warm-pool"}) do
  data.raw[kind][name].surface_conditions = {{property = "pressure", min = 1000, max = 1000}}
end

-- Here the port replaces dead trees too, for tree seeds (scripts/restoration-port.lua). The script gives
-- it one of two recipes: water alone for bare ground, water and a seed for dead trees. Both have a slot
-- for the old trees' wood, which the script puts there when a tree is felled: no craft ever makes any.
local flight = data.raw["recipe"]["solarpunk-restoration-flight"]
flight.results = {{type = "item", name = "wood", amount = 1, independent_probability = 0}}
flight.main_product = ""
local replanting = table.deepcopy(flight)
replanting.name = "solarpunk-replanting-flight"
table.insert(replanting.ingredients, {type = "item", name = "tree-seed", amount = 1})
-- The port's alerts: an alert's picture has to be a signal.
local function alert(name, label)
  return
  {
    type = "virtual-signal", name = "solarpunk-" .. name, localised_name = {"solarpunk." .. label},
    icon = "__solarpunk__/graphics/icons/alerts/" .. name .. ".png", icon_size = 64,
    hidden = true, hidden_in_factoriopedia = true,
  }
end
data:extend({replanting, alert("no-tree-seeds", "port-out-of-seeds"), alert("no-room-for-wood", "port-full-of-wood")})
data.raw["assembling-machine"]["solarpunk-restoration-port"].fixed_recipe = nil

-- Sun-powered buildings run without fuel, so they need some sunlight: every planet of Space Age
-- has it, down to Aquilo's 1%. Under a sun weaker than Nauvis's they work as much less
-- (scripts/solar-furnace.lua), and their texts say so. On Aquilo they also freeze unless heated (their heating_energy, set in
-- prototypes/base/solar-furnace.lua). Like vanilla furnaces they also need air (pressure), which
-- keeps them off space platforms. Planned sun-powered machines should use the same rule.
local function sunlit_conditions()
  return
  {
    {property = "solar-power", min = 1},
    {property = "pressure", min = 10},
  }
end

data.raw["furnace"]["solarpunk-solar-furnace"].surface_conditions = sunlit_conditions()
data.raw["furnace"]["solarpunk-solar-furnace-two-modules"].surface_conditions = sunlit_conditions()
data.raw["furnace"]["solarpunk-solar-kiln"].surface_conditions = sunlit_conditions()
for _, name in pairs({"solarpunk-solar-kiln", "solarpunk-solar-furnace"}) do
  data.raw["furnace"][name].localised_description = {"", {"entity-description." .. name}, " ", {"solarpunk.weak-sun-planets"}}
end

-- Saplings can be made of wood from Gardening on, as without Space Age, so that a wood can be spread long before Gleba.
-- Here that is a recipe of its own: machines set to the older one, with tree seeds, go on as they were.
local from_wood = table.deepcopy(data.raw["recipe"]["solarpunk-sapling"])
from_wood.name = "solarpunk-sapling-from-wood"
from_wood.icons =
{
  {icon = "__solarpunk__/graphics/icons/sapling.png", icon_size = 64},
  {icon = "__base__/graphics/icons/wood.png", icon_size = 64, scale = 0.25, shift = {-8, -8}},
}
from_wood.order = data.raw["item"]["solarpunk-sapling"].order .. "-w[wood]"
from_wood.auto_recycle = false -- an item has one recycling recipe, and the sapling's gives seeds
data:extend({from_wood})

-- Seed bombs and that older recipe are made of tree seeds, and come with them: after Gleba. A sapling takes two: they
-- cost the 4 wood its tree gives.
local bomb = data.raw["recipe"]["solarpunk-seed-bomb"]
bomb.ingredients =
{
  {type = "item", name = "tree-seed", amount = 5},
  {type = "item", name = "solarpunk-garden-grass", amount = 5},
}
data.raw["recipe"]["solarpunk-sapling"].ingredients =
{
  {type = "item", name = "tree-seed", amount = 2},
  {type = "item", name = "solarpunk-garden-grass", amount = 1},
}
local seeding = data.raw["technology"]["tree-seeding"]
local effects = data.raw["technology"]["solarpunk-gardening"].effects
table.insert(effects, {type = "unlock-recipe", recipe = from_wood.name})
if seeding then -- another mod may have removed it: then both ways to a sapling come with Gardening
  for i = #effects, 1, -1 do
    if effects[i].recipe == "solarpunk-sapling" then table.remove(effects, i) end
  end
  seeding.effects = seeding.effects or {}
  table.insert(seeding.effects, {type = "unlock-recipe", recipe = "solarpunk-sapling"})
  local bomb = data.raw["technology"]["solarpunk-seed-bomb"] -- made of its seeds, so it comes after it and costs as much
  bomb.prerequisites = {"tree-seeding"}
  bomb.unit = table.deepcopy(seeding.unit) or bomb.unit
  data.raw["mod-data"]["solarpunk-steps"].data["solarpunk-seed-bomb"].was = {"tree-seeding"}
end
data.raw.capsule["solarpunk-seed-bomb"].localised_description = {"item-description.solarpunk-seed-bomb-seedlings"}

-- The strongest wind power needs something from beyond Nauvis (the user, 2026-12-31): carbon fiber from Gleba in the long blades, and
-- superconductors from Fulgora where all that power comes together. So the technology comes after both, and takes the packs of both. Whoever
-- knows it already keeps it: a technology that is researched stays so, whatever it asks for now.
for name, part in pairs({["solarpunk-offshore-wind-turbine"] = "carbon-fiber", ["solarpunk-offshore-substation"] = "superconductor"}) do
  table.insert(data.raw["recipe"][name].ingredients, {type = "item", name = part, amount = 20})
end
local offshore = data.raw["technology"]["solarpunk-offshore-wind"]
for _, first in ipairs({"carbon-fiber", "electromagnetic-science-pack"}) do -- another mod may have removed one
  if data.raw["technology"][first] then table.insert(offshore.prerequisites, first) end
end
for _, planet in ipairs({"space", "electromagnetic", "agricultural"}) do table.insert(offshore.unit.ingredients, {planet .. "-science-pack", 1}) end

-- A brief puff of loose soil marks each mound as the pollen disperses.
local dust = table.deepcopy(data.raw["trivial-smoke"]["small-dust-particle-smoke"].animation)
dust.tint = {1, 0.82, 0.55, 0.95}
dust.scale = 0.95
dust.animation_speed = 0.4
data:extend({{
  type = "explosion", name = "solarpunk-seed-dust",
  flags = {"not-on-map"}, hidden = true,
  animations = {dust}, render_layer = "higher-object-above",
}})

-- Spoilage makes biogas too.
local digest = require("prototypes.base.biogas").digest
data:extend({digest("spoilage", "__space-age__/graphics/icons/spoilage.png", 5)})
table.insert(data.raw["technology"]["solarpunk-biogas"].effects, 4,
  {type = "unlock-recipe", recipe = "solarpunk-biogas-from-spoilage"})
-- A place for fish that spoil inside (scripts/biogas-digester.lua).
data.raw["furnace"]["solarpunk-biogas-digester"].trash_inventory_size = 1
-- Gas needs air to burn, so both buildings stay off space platforms, like the solar furnace. On Aquilo
-- they freeze unless heated (their heating_energy, set in prototypes/base/biogas.lua), and so do the
-- covers on their pipe ends, with vanilla's own pictures.
local frozen_covers = {}
for _, direction in pairs({"north", "east", "south", "west"}) do
  frozen_covers[direction] =
  {
    filename = "__space-age__/graphics/entity/frozen/pipe-covers/pipe-cover-" .. direction .. ".png",
    priority = "extra-high", width = 128, height = 128, scale = 0.5,
  }
end
local digester, generator = data.raw["furnace"]["solarpunk-biogas-digester"], data.raw["generator"]["solarpunk-biogas-generator"]
digester.surface_conditions = {{property = "pressure", min = 10}}
generator.surface_conditions = {{property = "pressure", min = 10}}
digester.fluid_boxes[1].pipe_covers_frozen = frozen_covers
generator.fluid_box.pipe_covers_frozen = frozen_covers

-- A candle needs air, as a furnace does.
data.raw["lamp"]["solarpunk-beeswax-lantern"].surface_conditions = {{property = "pressure", min = 10}}

-- Nauvis's wild bees live where its trees do.
data.raw["container"]["solarpunk-beehive"].surface_conditions =
{
  {property = "pressure", min = 1000, max = 1000},
}
