-- Lightning tells the lightning flowers of a bolt (scripts/lightning-flowers.lua). Every kind of lightning does, whatever planet or mod it belongs to, whether
-- it ends in the ground, in a building or in a rod. Its rings touch only what carries the flowers' mark, so a bolt with none of them near raises no event. The event is
-- one of their own, so that no other script and no other mod hears of it.
local flowers = "solarpunk-lightning-flowers"
local rings = require("prototypes.compat.lightning-rings")

for _, lightning in pairs(data.raw["lightning"] or {}) do
  for _, field in ipairs({"strike_effect", "attractor_hit_effect"}) do
    local effect = lightning[field] or {}
    if effect.type then effect = {effect} else effect = table.deepcopy(effect) end
    for i, ring in ipairs(rings) do -- the innermost first: a flower takes the first that reaches it
      effect[#effect + 1] =
      {
        type = "area",
        radius = ring.radius,
        trigger_target_mask = {flowers},
        action_delivery = {type = "instant", target_effects = {type = "script", effect_id = tostring(i), custom_event = flowers .. "-struck"}},
      }
    end
    lightning[field] = effect
  end
end

-- Bolts look for something to strike, and these are nothing to them. Otherwise a field of flowers would take the bolts meant for the buildings beside it, and a
-- row of steel figures would be a cheap lightning rod.
for _, kind in ipairs({"planet", "surface"}) do
  for _, place in pairs(data.raw[kind] or {}) do
    local properties = place.lightning_properties
    if properties then
      properties.exemption_rules = properties.exemption_rules or {}
      for _, name in ipairs({flowers, "solarpunk-scrap-figures"}) do
        table.insert(properties.exemption_rules, {type = "id", string = name})
      end
    end
  end
end
