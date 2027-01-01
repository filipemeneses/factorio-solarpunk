-- The culture tank (3x3) and the mine culture that lives in it, loaded only with Space Age: the culture carries ore under ground to the drills of its patch, makes
-- them dig faster and gets better when the patch is empty. All of that is done by scripts/culture-tank.lua. Here is the tank, which eats and has a place for
-- the culture.
--
-- It burns nutrients, as the biochamber does: one lasts 20 seconds. So the game itself does the eating, the warnings and the pictures, and whatever feeds biochambers feeds
-- it too. A machine only burns while it makes something, so it has a recipe that takes nothing and gives nothing.
--
-- The culture is a module, as only those have a place of their own in a machine, keep their quality there and can be asked for by blueprint. Its effect is empty:
-- put into any other machine it does nothing. What it does for the drills stands in culture-tank-shape.lua.
--
-- Art: factorio-art-kit-solarpunk, examples/solarpunk/culture-tank.
local shape = require("prototypes.compat.culture-tank-shape")
local wires = require("prototypes.circuit-wires")
local item_sounds = require("__base__.prototypes.item_sounds")
local space_age_item_sounds = require("__space-age__.prototypes.item_sounds")

local name, culture, work = shape.NAME, shape.CULTURE, "solarpunk-culture-work"
local graphics = "__solarpunk__/graphics/"
local path = graphics .. "entity/" .. name .. "/"
local icon, culture_icon = graphics .. "icons/culture-tank.png", graphics .. "icons/mine-culture.png"
local function item(what, amount) return {type = "item", name = what, amount = amount} end
local function copy(v) return v and table.deepcopy(v) end

local sizes = require("graphics.entity." .. name .. "." .. name .. "-graphics")
local BREATH = 64 -- pictures in a breath, 5 ticks each
-- At its usual pace a crafting machine plays its pictures at half the speed that stands here (measured in 2.1.28).
local SLOW, QUICK = 2 / 5, 2 / 3

local function sheet(part, more)
  local z = sizes[part]
  local t = {filename = path .. part .. ".png", width = z.width, height = z.height, shift = z.shift, scale = z.scale, frame_count = z.frame_count, line_length = z.line_length, priority = "high"}
  for k, v in pairs(more or {}) do t[k] = v end
  return t
end

-- As large as the biochamber: its wreck's time, its noises when hit and its loop are the biochamber's.
local chamber = data.raw["assembling-machine"]["biochamber"]

local remnants = copy(data.raw["corpse"][chamber.corpse])
remnants.name = name .. "-remnants"
remnants.localised_name = {"remnant-name", {"entity-name." .. name}} -- the game's own words
remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
remnants.order = remnants.order .. "-c[" .. name .. "]"
remnants.animation = sheet("remnants", {direction_count = 1})

-- What it does, for each quality there is. Other mods may bring more of them: prototypes/final/culture-tank.lua fills them in.
data:extend({
  remnants,
  {type = "module-category", name = culture},
  {type = "recipe-category", name = work},
  {
    type = "module",
    name = culture,
    icon = culture_icon,
    icon_size = 64,
    category = culture,
    tier = 1,
    effect = {},
    stack_size = 50,
    auto_recycle = false, -- a recycler with quality modules would raise it
    inventory_move_sound = space_age_item_sounds.agriculture_inventory_move,
    pick_sound = space_age_item_sounds.agriculture_inventory_pickup,
    drop_sound = space_age_item_sounds.agriculture_inventory_move,
    default_import_location = "gleba",
    weight = 20 * kg,
  },
  {
    type = "recipe",
    name = culture,
    enabled = false, -- opened by prototypes/steps.lua, as all of them
    categories = {"organic"},
    energy_required = 20,
    ingredients = {item("iron-bacteria", 5), item("copper-bacteria", 5), item("bioflux", 5)},
    results = {item(culture, 1)},
    allow_quality = false, -- quality modules do nothing here. Better bacteria and bioflux still make a better one, as with any recipe
    allow_productivity = false,
    auto_recycle = false,
    crafting_machine_tint = {primary = {0.82, 0.66, 0.36, 1}, secondary = {0.94, 0.85, 0.62, 1}},
  },
  {
    type = "recipe",
    name = culture .. "-division",
    localised_name = {"recipe-name." .. culture .. "-division"},
    icons =
    {
      {icon = culture_icon, icon_size = 64, scale = 0.4, shift = {-5, 2}, draw_background = true},
      {icon = culture_icon, icon_size = 64, scale = 0.4, shift = {6, -2}, draw_background = true},
    },
    enabled = false,
    categories = {"organic"},
    energy_required = 60,
    ingredients = {{type = "item", name = culture, amount = 1, ignored_by_stats = 1}, {type = "fluid", name = "water", amount = 100}},
    results = {{type = "item", name = culture, amount = 2, ignored_by_stats = 1, ignored_by_productivity = 1}}, -- as the pentapod egg: the one put in is no gain
    main_product = "",
    allow_quality = false,
    allow_productivity = false,
    auto_recycle = false,
    allow_decomposition = false, -- "Total raw" counts bacteria and bioflux
    crafting_machine_tint = {primary = {0.82, 0.66, 0.36, 1}, secondary = {0.94, 0.85, 0.62, 1}},
  },
  {
    type = "recipe",
    name = work,
    localised_name = {"item-name." .. culture}, -- its window tells it
    icon = culture_icon,
    icon_size = 64,
    categories = {work},
    hidden = true, -- nobody chooses it
    hidden_in_factoriopedia = true,
    enabled = true,
    can_set_quality = false,
    allow_quality = false,
    allow_productivity = false,
    auto_recycle = false,
    allow_decomposition = false,
    energy_required = 20, -- the bar in its window fills once for each nutrient
    ingredients = {},
    results = {},
  },
  {
    type = "assembling-machine",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "placeable-player", "player-creation"},
    minable = {mining_time = 0.3, result = name},
    max_health = 300,
    corpse = remnants.name,
    dying_explosion = chamber.dying_explosion,
    collision_box = {{-1.2, -1.2}, {1.2, 1.2}},
    selection_box = {{-1.5, -1.5}, {1.5, 1.5}},
    damaged_trigger_effect = copy(chamber.damaged_trigger_effect),
    surface_conditions = {{property = "pressure", min = 10}}, -- there is no ore on a ship
    crafting_categories = {work},
    fixed_recipe = work,
    crafting_speed = 1,
    module_slots = 1,
    allowed_effects = {"speed"}, -- the game wants one where there is a slot
    allowed_module_categories = {culture},
    quality_affects_module_slots = false,
    effect_receiver = {uses_beacon_effects = false, uses_surface_effects = false}, -- or a beacon would make it hungry
    energy_usage = "100kW", -- 3 nutrients a minute
    energy_source =
    {
      type = "burner",
      fuel_categories = {"nutrients"},
      burner_usage = "nutrients",
      effectivity = 1,
      fuel_inventory_size = 1,
      -- The gas that turns its fan. As much as an electric mining drill, and on Gleba as an agricultural tower.
      emissions_per_minute = {pollution = 10, spores = 4},
      light_flicker = {minimum_intensity = 0, maximum_intensity = 0, color = {0, 0, 0}}, -- no fire in there
    },
    heating_energy = feature_flags["freezing"] and "100kW" or nil,
    circuit_connector = wires{26, 30, 34, 4},
    circuit_wire_max_distance = assembling_machine_circuit_wire_max_distance,
    icon_draw_specification = {shift = {0, -0.3}},
    graphics_set =
    {
      animation =
      {
        layers =
        {
          sheet("shadow", {draw_as_shadow = true, repeat_count = BREATH, animation_speed = SLOW}),
          sheet("breath-shadow", {draw_as_shadow = true, animation_speed = SLOW}),
          sheet("base", {repeat_count = BREATH, animation_speed = SLOW}),
          sheet("breath", {animation_speed = SLOW}),
        },
      },
      working_visualisations =
      {
        {animation = sheet("fan", {animation_speed = QUICK})}, -- at rest it is on the picture of the building
        {fadeout = true, animation = sheet("light", {animation_speed = SLOW, draw_as_light = true, blend_mode = "additive"})},
      },
      frozen_patch = sheet("frozen"),
      reset_animation_when_frozen = true, -- the ice fits the first picture
    },
    drawing_box_vertical_extension = 1.2, -- the dome and the bellows stand out over the back
    working_sound = copy(chamber.working_sound),
    open_sound = copy(chamber.open_sound),
    close_sound = copy(chamber.close_sound),
    impact_category = "glass",
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    inventory_move_sound = item_sounds.fluid_inventory_move,
    pick_sound = item_sounds.fluid_inventory_pickup,
    drop_sound = item_sounds.fluid_inventory_move,
    place_result = name,
    stack_size = 20,
    default_import_location = "gleba",
  },
  {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = 10,
    ingredients = {item("biochamber", 1), item("steel-plate", 20), item("carbon-fiber", 10)},
    results = {item(name, 1)},
  },
})

-- Set down by scripts/culture-tank-placing.lua right before the game would build a tank in a wrong place, so that the game refuses it itself. Gone in the next tick.
data:extend(
{
  {
    type = "simple-entity-with-force",
    name = shape.BLOCK,
    localised_name = {"entity-name." .. name},
    icon = icon,
    icon_size = 64,
    flags = {"not-on-map", "placeable-off-grid", "not-deconstructable", "not-blueprintable"},
    hidden = true,
    hidden_in_factoriopedia = true,
    collision_box = {{-0.4, -0.4}, {0.4, 0.4}},
    picture = util.empty_sprite(),
  },
})

-- Its culture, as it creeps over the patch: small webs, and large ones where it has been for a while. They are ground cover, which costs the game nothing however much of it
-- there is. With an empty mask, nothing that is built on it takes it away.
for kind, size in pairs{young = 152, old = 304} do
  local pictures = {}
  for i = 1, 8 do pictures[i] = {filename = "__solarpunk__/graphics/decorative/mine-culture/" .. kind .. ".png", size = size, x = (i - 1) * size, scale = 0.5} end
  data:extend({{
    type = "optimized-decorative",
    name = shape.WEBS[kind],
    order = "s[solarpunk]-mine-culture",
    hidden = true,
    collision_box = {{-0.1, -0.1}, {0.1, 0.1}},
    collision_mask = {layers = {}},
    render_layer = "decorative",
    pictures = pictures,
  }})
end
