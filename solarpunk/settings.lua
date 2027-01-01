data:extend({
  {
    type = "double-setting",
    name = "solarpunk-garden-growth-speed",
    setting_type = "runtime-global",
    default_value = 1,
    minimum_value = 0,
    maximum_value = 100,
  },
  {
    type = "bool-setting",
    name = "solarpunk-restored-land-needs-port",
    setting_type = "runtime-global",
    default_value = false,
  },
  {
    type = "bool-setting",
    name = "solarpunk-ambient-life",
    setting_type = "runtime-global",
    default_value = true,
  },
  {
    type = "bool-setting",
    name = "solarpunk-land-wears-out",
    setting_type = "runtime-global",
    default_value = true,
  },
  {
    type = "bool-setting",
    name = "solarpunk-trees-heal",
    setting_type = "runtime-global",
    default_value = true,
  },
  {
    type = "bool-setting",
    name = "solarpunk-pets",
    setting_type = "runtime-per-user",
    default_value = true,
  },
  {
    type = "bool-setting",
    name = "solarpunk-abandoned-workshops",
    setting_type = "runtime-global",
    default_value = true,
  },
  {
    type = "bool-setting",
    name = "solarpunk-hot-springs",
    setting_type = "runtime-global",
    default_value = false, -- they change a world: scripts/hot-springs.lua switches this on for a new map whose player chose them
  },
})
