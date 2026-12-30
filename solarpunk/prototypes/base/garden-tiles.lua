-- Garden tiles: ground you can place that looks like a tended garden.
-- Art comes from the factorio-art soil kit (M:\code\factorio-art, examples/garden-grass).
-- Each tile borrows from its vanilla peer only what the engine shares between tiles of one family:
-- the transition mask toward other ground, the shore toward water, sounds and pollution absorption.

local function copy(v)
  if v == nil then return nil end
  return table.deepcopy(v)
end

-- One sprite sheet per tile, in the soil kit's layout: rows of 1x1, 2x2 and 4x4 variants.
-- p2 and p4 are how likely the engine is to use a 2x2 or 4x4 variant where one fits, as the
-- soil kit sets them per tier.
local function variants(sheet, p2, p4)
  local even = {1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1}
  return {
    {picture = sheet, count = 16, size = 1, y = 0, line_length = 16, scale = 0.5, weights = even},
    {picture = sheet, count = 16, size = 2, y = 128, line_length = 16, scale = 0.5, probability = p2, weights = even},
    {picture = sheet, count = 16, size = 4, y = 320, line_length = 16, scale = 0.5, probability = p4, weights = even},
  }
end

-- What lives in a garden is heard as vanilla's trees are: zoomed in, with the daytime critters' and the
-- night insects' settings. No script: the engine picks the moments and plays each voice only while at
-- least 25 tiles (5x5) of its tier are near.
-- darkness: darkness_threshold. Below 0 a voice fades out as darkness climbs to that much, above 0 it
-- fades in up to it. pause is the mean gap in seconds.
local function voice(file, takes, quiet, loud, darkness, pause)
  local calls = {}
  for i = 1, takes do
    calls[i] = {
      filename = "__solarpunk__/sound/garden-" .. file .. "-" .. i .. ".ogg",
      min_volume = quiet,
      max_volume = loud,
      min_speed = 0.95,
      max_speed = 1.04,
    }
  end
  return {
    sound = {
      variations = calls,
      advanced_volume_control = {
        fades = {fade_in = {curve_type = "S-curve", from = {0.5, 0}, to = {1.5, 100}}},
        darkness_threshold = darkness,
      },
    },
    radius = 10,
    min_entity_count = 25,
    max_entity_count = 30,
    entity_to_sound_ratio = 0.05,
    average_pause_seconds = pause,
  }
end

-- By day each tier brings one bird of its own, and a richer tier's bird sings a little more often, so a
-- garden gains voices as it grows. Calls from art/sound/make_birdsong.py.
local function birdsong(bird, pause)
  return voice("bird-" .. bird, 3, 0.18, 0.32, -0.3, pause) -- vanilla's critters, levelled the same, play at 0.35
end

-- After dark each tier has a night voice instead. The crickets come in while the birds fade, the
-- nightjar and the nightingale once it is properly dark. An owl hoots over any garden, once in a long
-- while. The frogs by the water are in frogs.lua. Calls from art/sound/make_nightsong.py.
local function owl() return voice("night-owl", 3, 0.25, 0.35, 0.8, 900) end

-- Defines the tile, its item and, if it can be crafted, its recipe.
-- def: name, art (file stem under graphics/), peer (vanilla tile), layer, map_color, order,
-- probability = {p2, p4} for the variant sizes, birdsong, night (its voice after dark), recipe (optional).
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
        main = variants("__solarpunk__/graphics/terrain/" .. def.art .. ".png", def.probability[1], def.probability[2]),
        transition = copy(peer.variants.transition),
      },
      transitions = copy(peer.transitions),
      transitions_between_transitions = copy(peer.transitions_between_transitions),
      walking_sound = copy(peer.walking_sound),
      driving_sound = copy(peer.driving_sound),
      ambient_sounds = {def.birdsong, def.night, owl()},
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
      flags = not def.recipe and {"always-show"} or nil, -- or the game would leave it out of filters and requests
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
  })
  if not def.recipe then return end
  data:extend({
    {
      type = "recipe",
      name = def.name,
      enabled = false, -- until Gardening: prototypes/steps.lua
      energy_required = def.recipe.energy,
      ingredients = def.recipe.ingredients,
      results = {{type = "item", name = def.name, amount = def.recipe.count}},
    },
  })
end

-- Five tiers, each richer than the one before. Art from the factorio-art soil kit
-- (examples/garden-grass, flower-meadow, cottage-garden, flower-garden, flower-carpet).
-- Layers 66-69 and 71 are used by no base or Space Age tile (70 is the editor's lab-white), so a
-- garden never ties with another ground tile, even when placed on another planet. A higher tier
-- draws its edge over a lower one, and gardens draw over landfill (60). Paths and concrete are
-- in the artificial layer group, so they always draw over gardens.
-- Only tier 1 has a recipe, unlocked by Gardening. It also grows round planter boxes. The other tiers grow
-- from it in clean air (scripts/garden-growth.lua). Mining a grown tile gives its own item, so
-- flowers can be moved.

-- Tier 1: Nauvis' greenest grass (grass-1), kept like a lawn and sown with daisies, buttercups and clover.
garden_tile({
  name = "solarpunk-garden-grass",
  art = "garden-grass",
  peer = "grass-1",
  layer = 66,
  map_color = {55, 57, 13},
  order = "a[garden-grass]",
  birdsong = birdsong("chirp", 40),
  night = voice("night-cricket", 5, 0.1, 0.17, 0.5, 7),
  probability = {0.7, 0.5},
  recipe = {energy = 0.5, count = 10, ingredients = {{type = "item", name = "wood", amount = 1}}},
})

-- Tier 2: garden grass let grow a little longer and sown thick with wildflowers.
garden_tile({
  name = "solarpunk-flower-meadow",
  art = "flower-meadow",
  peer = "grass-1",
  layer = 67,
  map_color = {55, 58, 15},
  order = "b[flower-meadow]",
  birdsong = birdsong("tit", 34),
  night = voice("night-tree-cricket", 4, 0.09, 0.16, 0.5, 14),
  probability = {0.7, 0.85},
})

-- Tier 3: a tended lawn with planted beds of lupins, foxgloves and cosmos, herbs and ferns.
garden_tile({
  name = "solarpunk-cottage-garden",
  art = "cottage-garden",
  peer = "grass-1",
  layer = 68,
  map_color = {55, 58, 16},
  order = "c[cottage-garden]",
  birdsong = birdsong("warbler", 28),
  night = voice("night-bush-cricket", 4, 0.08, 0.14, 0.5, 16),
  probability = {0.7, 0.85},
})

-- Tier 4: the cottage garden's beds, bigger and denser, over a lawn starred with tiny blossoms.
garden_tile({
  name = "solarpunk-flower-garden",
  art = "flower-garden",
  peer = "grass-1",
  layer = 69,
  map_color = {59, 62, 21},
  order = "d[flower-garden]",
  birdsong = birdsong("robin", 22),
  night = voice("night-nightjar", 3, 0.12, 0.2, 0.8, 36),
  probability = {0.7, 0.85},
})

-- Tier 5: only flowers, no lawn left, with drifts of blossom gathered by colour.
garden_tile({
  name = "solarpunk-flower-carpet",
  art = "flower-carpet",
  peer = "grass-1",
  layer = 71,
  map_color = {60, 61, 32},
  order = "e[flower-carpet]",
  birdsong = birdsong("blackbird", 18),
  night = voice("night-nightingale", 4, 0.13, 0.23, 0.8, 30),
  probability = {1, 1},
})
