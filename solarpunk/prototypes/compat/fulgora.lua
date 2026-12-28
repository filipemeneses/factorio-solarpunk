-- What the player makes of what Fulgora has too much of (loaded only with Space Age): flowers of glass that light up when lightning falls close
-- by, and a floor of ground scrap. Both are only to look at. The flowers stand on every planet and on ships: glass needs neither air nor heat. (The figures of
-- scrap are in prototypes/compat/figure-sets.lua, with those of the other planets.)
--
-- Art: factorio-art, examples/lightning-flowers and examples/scrap-mosaic.
local paved = require("prototypes.base.garden-paths")
local graphics = "__solarpunk__/graphics/"

local function item(name, amount) return {type = "item", name = name, amount = amount} end
local function copy(v) return v and table.deepcopy(v) end

-- Lightning flowers -------------------------------------------------------------------------------

-- Lightning itself tells them of a bolt: prototypes/final/lightning.lua gives it three rings that touch only what carries their mark, and
-- scripts/lightning-flowers.lua lights each flower with a flash of its own shape. Each look has one for each ring: the light runs outward, and the
-- game's own chance keeps a field from lighting in step.
local rings = require("prototypes.compat.lightning-rings")
local name = "solarpunk-lightning-flowers"
local path = graphics .. "entity/" .. name .. "/"
local gfx = require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-graphics")
local icon = graphics .. "icons/lightning-flowers.png"
local rod_item = data.raw["item"]["lightning-rod"]

local function look_of(sheet, look, extra)
  local sprite = {filename = path .. sheet.file .. ".png", width = sheet.width, height = sheet.height, shift = sheet.shift, scale = 0.5}
  if sheet.frames then
    sprite.y, sprite.frame_count, sprite.line_length = (look - 1) * sheet.height, sheet.frames, sheet.frames
    sprite.frame_sequence, sprite.animation_speed = sheet.sequence, #sheet.sequence / sheet.ticks
  else
    sprite.x = (look - 1) * sheet.width
  end
  for key, value in pairs(extra or {}) do sprite[key] = value end
  return sprite
end

data:extend({{type = "trigger-target-type", name = name}, {type = "custom-event", name = name .. "-struck"}})

-- One faint ring of glass for a bolt, after its thunder, however many flowers it lit. The files begin with the wait.
local rung = {}
for i = 1, 3 do rung[i] = {filename = "__solarpunk__/sound/lightning-flowers-ring-" .. i .. ".ogg", volume = 0.13} end
data:extend({{
  type = "sound", name = name .. "-ring", category = "environment", variations = rung, audible_distance_modifier = 0.4,
  aggregation = {max_count = 2, remove = true},
}})
local pictures = {}
for look = 1, gfx.looks do
  pictures[look] =
  {
    layers =
    {
      look_of(gfx.shadow, look, {draw_as_shadow = true}),
      look_of(gfx.body, look),
      look_of(gfx.glow, look, {draw_as_light = true, blend_mode = "additive"}),
    },
  }
  for ring, step in ipairs(rings) do
    data:extend({{
      type = "explosion",
      name = name .. "-flash-" .. look .. "-" .. ring,
      localised_name = {"entity-name." .. name},
      icon = icon,
      icon_size = 64,
      flags = {"not-on-map", "placeable-off-grid"},
      hidden = true,
      hidden_in_factoriopedia = true,
      subgroup = "explosions",
      delay = step.delay,
      delay_deviation = step.chance,
      height = 0,
      render_layer = "object",
      animations = look_of(gfx.flash, look,
        {draw_as_glow = true, blend_mode = "additive", tint = {step.strength, step.strength, step.strength}}),
      light = {intensity = gfx.light.intensity * step.strength, size = gfx.light.size, color = gfx.light.color},
      -- The light's size stays, and its strength falls from the start.
      light_intensity_factor_initial = 1,
      light_intensity_factor_final = 0,
      light_intensity_peak_start_progress = 0,
      light_intensity_peak_end_progress = 0.1,
      light_size_factor_initial = 1,
      light_size_factor_final = 1,
    }})
  end
end

local remnants = copy(data.raw["corpse"]["small-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"entity-name." .. name}
remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
remnants.order = remnants.order .. "-x[" .. name .. "]"
remnants.animation = {}
for k = 1, 3 do -- the game picks one
  remnants.animation[k] = {layers = {
    look_of(gfx.wreck_shadow, k, {draw_as_shadow = true, direction_count = 1}), look_of(gfx.wreck, k, {direction_count = 1})}}
end

data:extend({
  remnants,
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    rotated_sound = require("prototypes.quiet-turn"),
    minable = {mining_time = 0.1, result = name},
    max_health = 40,
    corpse = remnants.name,
    damaged_trigger_effect = copy(data.raw["lamp"]["small-lamp"].damaged_trigger_effect),
    impact_category = "glass",
    resistances = {{type = "electric", percent = 100}},
    trigger_target_mask = {"common", name}, -- not "ground-unit": the puddles of worms and spitters would kill them and nothing else that is built
    collision_box = {{-0.35, -0.35}, {0.35, 0.35}},
    selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
    drawing_box_vertical_extension = 1,
    render_layer = "object",
    secondary_draw_order = -1, -- under its own flash, which stands on the same spot
    random_variation_on_create = true,
    pictures = pictures,
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-x[fulgora]-a[lightning-flowers]", -- after garden clutter
    inventory_move_sound = rod_item.inventory_move_sound,
    pick_sound = rod_item.pick_sound,
    drop_sound = rod_item.drop_sound,
    place_result = name,
    stack_size = 50,
    default_import_location = "fulgora",
  },
  {
    type = "recipe",
    name = name,
    enabled = false, -- opened by a step: prototypes/steps.lua
    energy_required = 4,
    ingredients = {item("stone", 10), item("holmium-plate", 1), item("copper-cable", 4)},
    results = {item(name, 4)},
  },
})

-- Scrap mosaic ------------------------------------------------------------------------------------

-- Scrap cast into concrete and ground flat, as terrazzo is made. As good underfoot as the concrete in it.
local concrete = data.raw.tile["concrete"]
paved({
  name = "solarpunk-scrap-mosaic",
  art = "scrap-mosaic",
  mask = "garden-floor-edge-mask",
  layer = 27,
  map_color = {88, 82, 78},
  order = "h[scrap-mosaic]",
  walking_speed = concrete.walking_speed_modifier,
  vehicle_friction = concrete.vehicle_friction_modifier,
  recipe = {energy = 1, count = 10, enabled = false, ingredients = {item("concrete", 10), item("scrap", 5)}},
})
data.raw.item["solarpunk-scrap-mosaic"].default_import_location = "fulgora"
