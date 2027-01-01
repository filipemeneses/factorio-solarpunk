-- The Solarpunk tab, row by row as the game shows it: ten to a line. The rows follow Factorio's own tabs, and so does what stands in
-- them: logistics, production, intermediate products, space, combat. Each row says which of the game's it stands for.
--
-- Every item and recipe of ours has its place here and nowhere else (prototypes/tab.lua); dev/tests/tab.lua finds what is missing. A name is that of the item, of the
-- recipe, or of both, without "solarpunk-" in front. What only Space Age brings may stand here all the same.
-- The retired machines come last, in the rows of their own list. Elsewhere on purpose: fluids and barrels stay with the game's.
local rows =
{
  -- Logistics.
  {"poles", -- energy-pipe-distribution
    "lamp-post-pole", "retrofit-lamp-post-pole", "wind-pole"},
  {"transport", -- train-transport and transport: what stands by the track, then what drives
    "charging-post", "quick-charging-post", "solar-locomotive", "bicycle", "solar-rover"},
  {"lights", -- circuit-network
    "beeswax-lantern", "ember-lantern", "mycelium-lamp", "ice-lantern", "weather-vane"},
  {"floors", -- terrain: what one walks on. Stone, then timber, then gardens
    "gravel-path", "flagstone-lawn", "stone-brick-path", "grass-pavers", "hexagon-pavers", "overgrown-concrete", "overgrown-refined-concrete",
    "basalt-paving", "scrap-mosaic", "ice-path",
    "boardwalk", "pier",
    "garden-grass", "flower-meadow", "cottage-garden", "flower-garden", "flower-carpet", "spore-garden", "moss-garden", "mushroom-garden"},
  {"gardening", -- terrain too: what makes the land green
    "planter-box", "sprinkler", "garden-pond", "sapling", "sapling-from-wood", "half-moon", "restoration-port"},
  {"fences",
    "timber-fence", "timber-fence-gate", "timber-wall", "timber-wall-gate", "living-wall", "hedge", "hedge-arch", "root-arch"},
  {"furniture",
    "timber-bench", "timber-signpost", "garden-clutter", "topiary", "timber-canopy", "green-bridge", "journey-tree"},
  {"planets", -- what decorates Vulcanus, Gleba, Fulgora and Aquilo, in the game's order of planets
    "lava-figures", "ash-hollow", "grown-figures", "scrap-figures", "lightning-flowers", "ice-figures", "warm-pool"},

  -- Production.
  {"energy",
    "wind-turbine", "timber-wind-turbine", "wind-turbine-2", "offshore-wind-turbine", "offshore-substation", "biogas-generator", "warm-engine",
    "sunflower-tracker", "sun-lily", "solar-canopy"},
  {"extraction", -- extraction-machine
    "rainwater-collector", "spring-tap", "culture-tank", "mine-culture", "mine-culture-division"},
  {"smelting", -- smelting-machine
    "solar-kiln", "retrofit-solar-kiln", "solar-furnace", "retrofit-solar-furnace-from-steel-furnace", "retrofit-solar-furnace-from-electric-furnace",
    "solar-foundry", "retrofit-solar-foundry"},
  {"machines", -- agriculture, then production-machine
    "beehive", "orchard-tree", "daisugi-grove", "feeding-mycelium", "retrofit-workbench", "biogas-digester"},

  -- Intermediate products.
  {"fluid-recipes", -- the more gas, the earlier
    "biogas-from-raw-fish", "biogas-from-solarpunk-honey", "biogas-from-wood", "biogas-from-solarpunk-fruit", "biogas-from-spoilage", "petroleum-gas-from-biogas", "lubricant-from-beeswax"},
  {"products", -- raw-resource
    "honey", "beeswax", "fruit", "orchard-apple", "orchard-orange", "orchard-pear", "nutrients-from-fruit"},

  -- Space.
  {"space",
    "electric-launcher", "launcher-parcel", "steam-thruster", "sun-boiler", "garden-dome"},

  -- Combat: gun, ammo, capsule, armor.
  {"equipment",
    "soil-sprayer", "soil-tonic", "seed-bomb", "fertilizer", "beetle-suit"},
}

for _, machines in ipairs(require("__solarpunk__/prototypes/base/retired-list")) do
  local row = {"retired-" .. machines.row}
  for i, machine in ipairs(machines) do row[i + 1] = "retired-" .. machine end
  rows[#rows + 1] = row
end

return rows
