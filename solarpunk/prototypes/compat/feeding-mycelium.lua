-- The feeding mycelium, loaded only with Space Age: a mound of fungus that hands nutrients on to the biochambers near it, through threads that creep over the
-- ground. All of that is done by scripts/feeding-mycelium.lua. Here are the mound, which is a chest with a place for nutrients and one for spoilage, and
-- the threads, which the script draws on the ground.
--
-- Art: factorio-art, examples/feeding-mycelium.
local shape = require("prototypes.compat.feeding-mycelium-shape")
local wires = require("prototypes.circuit-wires")

local name = shape.NAME
local graphics = "__solarpunk__/graphics/"
local path = graphics .. "entity/" .. name .. "/"
local icon = graphics .. "icons/feeding-mycelium.png"
local function copy(v) return v and table.deepcopy(v) end

local sizes = require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-graphics")

-- A sheet of the mound, all of them cut to what shows.
local function sheet(part, more)
  local z = sizes[part]
  local t = {filename = path .. part .. ".png", width = z.width, height = z.height, shift = z.shift, scale = z.scale, frame_count = z.frame_count, line_length = z.line_length, priority = "high"}
  for k, v in pairs(more or {}) do t[k] = v end
  return t
end

local chamber = data.raw["assembling-machine"]["biochamber"]

local remnants = copy(data.raw["corpse"]["steel-chest-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"remnant-name", {"entity-name." .. name}} -- the game's own words
remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
remnants.order = remnants.order .. "-m[" .. name .. "]"
remnants.selection_box = {{-1, -1}, {1, 1}}
remnants.tile_width, remnants.tile_height = 2, 2
remnants.animation = sheet("wreck", {direction_count = 1})

local swallows = {}
for i = 1, 5 do swallows[i] = {filename = "__solarpunk__/sound/feeding-mycelium-swallow-" .. i .. ".ogg", volume = 0.22} end

data:extend({
  remnants,
  {
    type = "sound", name = name .. "-swallow", category = "game-effect", variations = swallows, audible_distance_modifier = 0.6,
    aggregation = {max_count = 3, remove = true, count_already_playing = true}, -- forty mounds must not be forty times as loud
  },
  {type = "sprite", name = name .. "-food", layers = {sheet("food")}},
  {type = "sprite", name = name .. "-rot", layers = {sheet("rot")}},
  {type = "animation", name = name .. "-pulse", layers = {sheet("pulse", {animation_speed = 0.2}), sheet("pulse-light", {animation_speed = 0.2, draw_as_light = true})}},
  {
    type = "container",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.3, result = name},
    max_health = 200,
    corpse = remnants.name,
    dying_explosion = "biochamber-explosion",
    impact_category = "organic",
    collision_box = {{-0.8, -0.8}, {0.8, 0.8}},
    selection_box = {{-1, -1}, {1, 1}},
    damaged_trigger_effect = copy(chamber.damaged_trigger_effect),
    inventory_size = 2,
    inventory_type = "with_filters_and_bar", -- the script sets the filters: nutrients, and spoilage
    quality_affects_inventory_size = false,
    -- Empty. The script lays over it what lies in the bowl, and the veins while they feed.
    picture = {layers = {sheet("mound"), sheet("shadow", {draw_as_shadow = true}), sheet("light", {draw_as_light = true})}},
    surface_conditions = {{property = "pressure", min = 10}}, -- its threads need ground
    circuit_connector = {wires{26, 23, 17, 3}[1]}, -- on the compost
    circuit_wire_max_distance = default_circuit_wire_max_distance,
    open_sound = copy(chamber.open_sound),
    close_sound = copy(chamber.close_sound),
    radius_visualisation_specification =
    {
      sprite = {filename = "__base__/graphics/entity/beacon/beacon-radius-visualization.png", size = 10, priority = "extra-high-no-scale"},
      distance = shape.REACH,
    },
    custom_tooltip_fields =
    {
      {name = {"solarpunk.mycelium-pace"}, value = {"solarpunk.mycelium-pace-value", tostring(shape.PACE)}},
      {name = {"solarpunk.mycelium-share"}, value = {"solarpunk.mycelium-share-value", tostring(shape.SHARE * 100)}},
    },
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "agriculture",
    order = "b[biochamber]-s[" .. name .. "]",
    inventory_move_sound = copy(data.raw["item"]["spoilage"].inventory_move_sound),
    pick_sound = copy(data.raw["item"]["spoilage"].pick_sound),
    drop_sound = copy(data.raw["item"]["spoilage"].drop_sound),
    place_result = name,
    stack_size = 20,
    default_import_location = "gleba",
  },
  {
    type = "recipe",
    name = name,
    enabled = false, -- opened by a step: prototypes/steps.lua
    categories = {"organic", "crafting"}, -- grown in a biochamber or by hand, as the biochamber itself
    energy_required = 20,
    ingredients =
    {
      {type = "item", name = "solarpunk-spore-garden", amount = 10},
      {type = "item", name = "bioflux", amount = 10},
      {type = "item", name = "spoilage", amount = 50},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})

-- Each piece reaches from the middle of a tile to the middle of the next. Real mycelium shines a little by night, and so does this.
for _, kind in ipairs{"tip", "thread", "cord"} do
  for _, way in ipairs(shape.WAYS) do
    local file = graphics .. "decorative/feeding-mycelium/" .. kind .. "-" .. way[1]
    for i = 1, shape.PICTURES do
      local x = i - 1
      data:extend({{
        type = "sprite",
        name = "solarpunk-mycelium-" .. kind .. "-" .. way[1] .. "-" .. i,
        layers = {{filename = file .. ".png", size = 192, x = x * 192, scale = 0.5}, {filename = file .. "-light.png", size = 96, x = x * 96, draw_as_light = true}},
      }})
    end
  end
end
-- And its thick beginning on the mound itself, for each of the places where a thread can leave the four tiles under it.
for _, way in ipairs(shape.WAYS) do
  for x = -1, 0 do
    for y = -1, 0 do
      local x1, y1 = x + way[2], y + way[3]
      if x1 < -1 or x1 > 0 or y1 < -1 or y1 > 0 then
        local k = shape.key(x1, y1)
        local file, i, shift = graphics .. "decorative/feeding-mycelium/root-" .. way[1], shape.picture(k) - 1, {(x + x1 + 1) / 2, (y + y1 + 1) / 2}
        data:extend({{
          type = "sprite",
          name = "solarpunk-mycelium-root-" .. way[1] .. "-" .. k,
          layers =
          {
            {filename = file .. ".png", size = 192, x = i * 192, scale = 0.5, shift = shift},
            {filename = file .. "-light.png", size = 96, x = i * 96, shift = shift, draw_as_light = true},
          },
        }})
      end
    end
  end
end
