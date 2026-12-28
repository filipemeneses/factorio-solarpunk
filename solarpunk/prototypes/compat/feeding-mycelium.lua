-- The feeding mycelium, loaded only with Space Age: a mound of fungus that hands nutrients on to the biochambers near it, through threads that creep over the
-- ground. All of that is done by scripts/feeding-mycelium.lua. Here are the mound, which is a chest with a place for nutrients and one for spoilage, and
-- the threads, which are decoratives: nothing collides with them, whatever is built there takes them away, and they cost nothing.
--
-- Art: factorio-art, examples/feeding-mycelium.
local shape = require("prototypes.compat.feeding-mycelium-shape")

local name = shape.NAME
local graphics = "__solarpunk__/graphics/"
local path = graphics .. "entity/" .. name .. "/"
local icon = graphics .. "icons/feeding-mycelium.png"
local function copy(v) return v and table.deepcopy(v) end

local chest, chamber = data.raw["container"]["wooden-chest"], data.raw["assembling-machine"]["biochamber"]

data:extend({
  {
    type = "container",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.3, result = name},
    max_health = 200,
    impact_category = "organic",
    collision_box = {{-0.8, -0.8}, {0.8, 0.8}},
    selection_box = {{-1, -1}, {1, 1}},
    damaged_trigger_effect = copy(chamber.damaged_trigger_effect),
    inventory_size = 2,
    inventory_type = "with_filters_and_bar", -- the script sets the filters: nutrients, and spoilage
    quality_affects_inventory_size = false,
    picture =
    {
      layers =
      {
        {filename = path .. "mound.png", size = 192, scale = 0.5},
        {filename = path .. "shadow.png", size = 192, scale = 0.5, draw_as_shadow = true},
      },
    },
    surface_conditions = {{property = "pressure", min = 10}}, -- its threads need ground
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
    energy_required = 10,
    ingredients =
    {
      {type = "item", name = "solarpunk-spore-garden", amount = 10},
      {type = "item", name = "bioflux", amount = 10},
      {type = "item", name = "spoilage", amount = 50},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})

for kind, box in pairs({thread = 0.3, cord = 0.4}) do
  for _, way in ipairs(shape.WAYS) do
    local pictures = {}
    for i = 1, 6 do
      pictures[i] = {filename = graphics .. "decorative/feeding-mycelium/" .. kind .. "-" .. way[1] .. ".png", size = 192, x = (i - 1) * 192, scale = 0.5,
        shift = {way[2] / 2, way[3] / 2}, priority = "extra-high"}
    end
    data:extend({{
      type = "optimized-decorative",
      name = "solarpunk-mycelium-" .. kind .. "-" .. way[1],
      order = "s[solarpunk]-mycelium-" .. kind .. "-" .. way[1],
      render_layer = "ground-patch-higher2",
      collision_box = {{-box, -box}, {box, box}},
      grows_through_rail_path = true,
      pictures = pictures,
    }})
  end
end
