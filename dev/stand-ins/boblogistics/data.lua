-- A stand-in for Bob's Logistics, written for our tests from its source: before our data.lua it gives the game's locomotive a better one as its next
-- upgrade. Whatever we copy from the game must not take that along. The other things we copy get an upgrade here too, as any mod could give them one.
-- https://github.com/modded-factorio/bobsmods
local interface = data.raw["electric-energy-interface"]["electric-energy-interface"]
interface.minable = {mining_time = interface.minable.mining_time} -- what gives a hidden item can have no upgrade
for kind, names in pairs({
  ["locomotive"] = {"locomotive"}, ["car"] = {"car"}, ["electric-energy-interface"] = {"electric-energy-interface"},
  ["lamp"] = {"small-lamp"}, ["solar-panel"] = {"solar-panel"}, ["electric-pole"] = {"medium-electric-pole", "big-electric-pole"},
  ["assembling-machine"] = mods["space-age"] and {"foundry"} or {},
}) do
  for _, name in pairs(names) do
    local entity = data.raw[kind][name]
    entity.fast_replaceable_group = entity.fast_replaceable_group or name
    local better = table.deepcopy(entity)
    better.name, better.placeable_by = "bob-" .. name .. "-2", {item = "wooden-chest", count = 1}
    data:extend({better})
    entity.next_upgrade = better.name
  end
end
