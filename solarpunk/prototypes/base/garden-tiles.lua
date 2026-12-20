-- Garden tiles: ground you can place that looks like a tended garden.
-- Art comes from the factorio-art soil kit (M:\code\factorio-art, examples/garden-grass).
-- Each tile borrows from its vanilla peer only what the engine shares between tiles of one family:
-- the transition mask toward other ground, the shore toward water, sounds and pollution absorption.

local function copy(v)
  if v == nil then return nil end
  return table.deepcopy(v)
end

-- One sprite sheet per tile, in the soil kit's layout: rows of 1x1, 2x2 and 4x4 variants.
local function variants(sheet)
  local even = {1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1}
  return {
    {picture = sheet, count = 16, size = 1, y = 0, line_length = 16, scale = 0.5, weights = even},
    {picture = sheet, count = 16, size = 2, y = 128, line_length = 16, scale = 0.5, probability = 0.7, weights = even},
    {picture = sheet, count = 16, size = 4, y = 320, line_length = 16, scale = 0.5, probability = 0.5, weights = even},
  }
end

-- Defines the tile, its item and its recipe.
-- def: name, art (file stem under graphics/), peer (vanilla tile), layer, map_color, order, recipe.
local function garden_tile(def)
  local peer = data.raw.tile[def.peer]
  local landfill = data.raw.tile["landfill"]
  local landfill_item = data.raw.item["landfill"]

  data:extend({
    {
      type = "tile",
      name = def.name,
      order = "b[natural]-a[grass]-s[solarpunk]-" .. def.order,
      subgroup = "nauvis-tiles",
      collision_mask = copy(peer.collision_mask),
      layer = def.layer,
      variants = {
        main = variants("__solarpunk__/graphics/terrain/" .. def.art .. ".png"),
        transition = copy(peer.variants.transition),
      },
      transitions = copy(peer.transitions),
      transitions_between_transitions = copy(peer.transitions_between_transitions),
      walking_sound = copy(peer.walking_sound),
      driving_sound = copy(peer.driving_sound),
      map_color = def.map_color,
      scorch_mark_color = copy(peer.scorch_mark_color),
      absorptions_per_second = copy(peer.absorptions_per_second),
      vehicle_friction_modifier = peer.vehicle_friction_modifier,
      trigger_effect = copy(peer.trigger_effect),
      minable = {mining_time = 0.1, result = def.name},
      mined_sound = copy(landfill.mined_sound),
      build_sound = copy(landfill.build_sound),
    },
    {
      type = "item",
      name = def.name,
      icon = "__solarpunk__/graphics/icons/" .. def.art .. ".png",
      subgroup = "terrain",
      order = "c[landfill]-s[solarpunk]-" .. def.order,
      inventory_move_sound = copy(landfill_item.inventory_move_sound),
      pick_sound = copy(landfill_item.pick_sound),
      drop_sound = copy(landfill_item.drop_sound),
      stack_size = 100,
      place_as_tile = {
        result = def.name,
        condition_size = 1,
        condition = {layers = {water_tile = true}},
      },
    },
    {
      type = "recipe",
      name = def.name,
      enabled = true, -- placeholder until the garden technology exists
      energy_required = def.recipe.energy,
      ingredients = def.recipe.ingredients,
      results = {{type = "item", name = def.name, amount = def.recipe.count}},
    },
  })
end

-- Tier 1: Nauvis' greenest grass (grass-1), kept like a lawn and sown with daisies, buttercups and clover.
garden_tile({
  name = "solarpunk-garden-grass",
  art = "garden-grass",
  peer = "grass-1",
  layer = 58, -- above natural ground (grass-1 is 26), below landfill (60) and paths
  map_color = {55, 57, 13},
  order = "a[garden-grass]",
  recipe = {energy = 0.5, count = 10, ingredients = {{type = "item", name = "wood", amount = 1}}},
})
