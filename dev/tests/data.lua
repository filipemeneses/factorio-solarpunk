-- A hidden sink that soaks up power, so a test can see what a network delivers each tick.
data:extend({
  {
    type = "electric-energy-interface",
    name = "solarpunk-tests-sink",
    hidden = true,
    icon = "__base__/graphics/icons/accumulator.png",
    flags = {"placeable-off-grid", "not-on-map"},
    max_health = 100,
    collision_box = {{-0.1, -0.1}, {0.1, 0.1}},
    collision_mask = {layers = {}},
    energy_source =
    {
      type = "electric",
      usage_priority = "secondary-input",
      buffer_capacity = "10MJ",
      input_flow_limit = "100MW",
    },
    energy_usage = "0kW",
  },
})
