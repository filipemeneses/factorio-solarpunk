-- Every machine that has a retired twin, in rows as our crafting tab shows them, after everything else. The names are the game's own.
-- To add one: its name here, and its layers in graphics/entity/retired-machines (factorio-art, examples/retired-machines-*).
-- A machine that isn't in the game, as Space Age's without that mod, is left out.
-- since: the version that brought a row, for those who had made such a machine before it (prototypes/steps.lua).
return
{
  {row = "mining", "burner-mining-drill", "electric-mining-drill", "big-mining-drill", "pumpjack", "stone-furnace", "steel-furnace", "electric-furnace", "foundry"},
  {row = "power", "boiler", "steam-engine", "solar-panel", "accumulator", "big-electric-pole", "substation", "heat-exchanger", "steam-turbine", "nuclear-reactor", "heating-tower"},
  {row = "production", "assembling-machine-1", "assembling-machine-2", "assembling-machine-3", "lab", "chemical-plant", "oil-refinery", "centrifuge", "storage-tank", "electromagnetic-plant"},
  {row = "defence", "radar", "gun-turret", "laser-turret", "artillery-turret", "car", "tank", "roboport"},
  {row = "space", since = "0.25.0", "rocket-silo", "cargo-landing-pad"},
}
