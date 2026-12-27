-- What the player makes of what Fulgora has too much of (loaded only with Space Age): flowers of glass that light up when lightning falls close
-- by, a floor of ground scrap, and small figures welded from it. All three are only to look at, and stand on every planet and on ships: glass
-- and steel need neither air nor heat.
--
-- Art: factorio-art, examples/lightning-flowers, examples/scrap-mosaic and examples/scrap-figures.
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
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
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

-- Scrap figures -----------------------------------------------------------------------------------

-- The player picks one of six in a window (scripts/figure-window.lua), and R turns it a quarter (scripts/scrap-figures.lua), as with garden clutter.
local looks = require("prototypes.compat.figure-looks")
name = "solarpunk-scrap-figures"
path = graphics .. "entity/" .. name .. "/"
gfx = require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-graphics")
icon = graphics .. "icons/scrap-figures.png"
local chest, scrap = data.raw["container"]["steel-chest"], data.raw["item"]["scrap"]

-- One side of a figure. All sides of one are on a single sheet, side by side.
local function side_of(file, side, extra)
  local size = gfx[file]
  local sprite =
  {
    filename = path .. file .. ".png", width = size.width, height = size.height, x = (side - 1) * size.width, shift = size.shift, scale = 0.5,
  }
  for key, value in pairs(extra or {}) do sprite[key] = value end
  return sprite
end

pictures = {}
for _, look in ipairs(looks.names) do
  for side = 1, looks.sides do
    pictures[#pictures + 1] = {layers = {side_of(look .. "-shadow", side, {draw_as_shadow = true}), side_of(look, side)}}
  end
  data:extend({{
    type = "sprite", name = "solarpunk-figure-" .. look, filename = graphics .. "gui/figure-" .. look .. ".png", size = 64, flags = {"gui-icon"},
  }})
end
for action, control in pairs({
  open = "open-gui", copy = "copy-entity-settings", paste = "paste-entity-settings",
  turn = "rotate", ["turn-back"] = "reverse-rotate",
}) do
  data:extend({{type = "custom-input", name = name .. "-" .. action, key_sequence = "", linked_game_control = control}})
end

local remnants = copy(data.raw["corpse"]["steel-chest-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"remnant-name", {"entity-name." .. name}} -- the game's own words
remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
remnants.order = remnants.order .. "-w[" .. name .. "]"
remnants.selection_box = {{-0.5, -0.5}, {0.5, 0.5}}
remnants.tile_width, remnants.tile_height = 1, 1
remnants.animation = {layers = {side_of("wreck-shadow", 1, {draw_as_shadow = true, direction_count = 1}), side_of("wreck", 1, {direction_count = 1})}}

data:extend({
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.2, result = name},
    max_health = 100,
    corpse = remnants.name,
    dying_explosion = chest.dying_explosion,
    damaged_trigger_effect = copy(chest.damaged_trigger_effect),
    impact_category = chest.impact_category,
    collision_box = {{-0.35, -0.35}, {0.35, 0.35}},
    selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
    drawing_box_vertical_extension = 1, -- for the heron
    render_layer = "object",
    random_variation_on_create = false, -- a new one is the heron
    pictures = pictures,
  },
  remnants,
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-x[fulgora]-b[scrap-figures]",
    inventory_move_sound = scrap.inventory_move_sound,
    pick_sound = scrap.pick_sound,
    drop_sound = scrap.drop_sound,
    place_result = name,
    stack_size = 50,
    default_import_location = "fulgora",
  },
  {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = 1,
    ingredients = {item("scrap", 10)},
    results = {item(name, 1)},
  },
})
