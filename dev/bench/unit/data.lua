-- Copies of two machines that never sleep, to find out why: under a name that no script knows, and with other power.
if not mods["solarpunk"] then return end
local function copy(kind, name, new, change)
  local machine = table.deepcopy(data.raw[kind][name])
  machine.name, machine.localised_name, machine.minable = new, new, nil
  if change then change(machine) end
  data:extend({machine})
end
local function electric(machine)
  machine.energy_source = {type = "electric", usage_priority = "secondary-input"}
  machine.energy_usage = "60kW"
end
copy("assembling-machine", "solarpunk-rainwater-collector", "bench-collector")
copy("assembling-machine", "solarpunk-rainwater-collector", "bench-collector-electric", electric)
copy("assembling-machine", "solarpunk-sprinkler", "bench-sprinkler-electric", electric)
copy("furnace", "solarpunk-biogas-digester", "bench-digester")
