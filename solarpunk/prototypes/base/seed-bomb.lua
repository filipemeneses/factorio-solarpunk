local name = "solarpunk-seed-bomb"
local icon = "__solarpunk__/graphics/icons/seed-bomb.png"
local effects = "__solarpunk__/graphics/seed-bomb/"
local capsule = table.deepcopy(data.raw.capsule.grenade)
capsule.name = name
capsule.icon = icon
capsule.order = "s[solarpunk]-a[seed-bomb]"
-- Keep the standard throw controls and sound. The projectile has no damage action.
capsule.capsule_action.attack_parameters.ammo_type.action[1].action_delivery.projectile = name

local function scatter(particle, count, speed, lift)
  return {
    type = "create-particle", particle_name = particle, repeat_count = count,
    initial_height = 0.3, initial_vertical_speed = lift,
    initial_vertical_speed_deviation = 0.06,
    speed_from_center = speed, speed_from_center_deviation = speed * 0.45,
    frame_speed = 1, frame_speed_deviation = 0.8,
    offset_deviation = {{-0.3, -0.3}, {0.3, 0.3}}, only_when_visible = true,
  }
end

data:extend({
  {
    type = "optimized-particle", name = name .. "-leaf",
    life_time = 72, fade_away_duration = 25, movement_modifier = 0.97,
    pictures = {{filename = effects .. "leaf.png", size = 32, frame_count = 16, animation_speed = 0.45, scale = 0.55}},
    shadows = {{filename = effects .. "shadow.png", size = 32, frame_count = 16, animation_speed = 0.45, scale = 0.55}},
  },
  {
    type = "optimized-particle", name = name .. "-pollen",
    life_time = 36, fade_away_duration = 26, movement_modifier = 0.95,
    pictures = {{filename = effects .. "pollen.png", size = 32, scale = 0.6, draw_as_glow = true}},
  },
  capsule,
  {
    type = "projectile", name = name, flags = {"not-on-map"}, hidden = true,
    acceleration = 0.005,
    animation = {filename = icon, size = 64, scale = 0.28},
    action = {
      type = "direct",
      action_delivery = {
        type = "instant",
        target_effects = {
          scatter(name .. "-leaf", 34, 0.16, 0.17),
          scatter(name .. "-pollen", 56, 0.23, 0.12),
          scatter("stone-particle-tiny", 12, 0.13, 0.09),
          {type = "script", effect_id = name},
        },
      },
    },
  },
  {
    type = "recipe", name = name, enabled = false, energy_required = 2,
    ingredients = {
      {type = "item", name = "wood", amount = 10}, -- what Space Age's 5 tree seeds cost; its trees give about 30
      {type = "item", name = "solarpunk-garden-grass", amount = 5},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
