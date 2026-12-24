-- Garden pond: a pond of 6x4 tiles in an old concrete rim. It waters the planter boxes round it, and once it has lilies
-- the garden there grows faster (scripts/planter-box.lua, scripts/garden-growth.lua). The player picks its shape in
-- a window (scripts/pond-window.lua), and in clean air water lilies and rushes come by themselves
-- (scripts/garden-pond.lua). Shape and growth are both held in the entity's graphics variation, so saves and
-- blueprints keep them.
--
-- The water is a loop of 64 pictures that the engine draws, not a water tile: the game's shore would spill past
-- the rim, and tiles would need a script to lay and lift them. So nothing here is water to the rest of the game,
-- and no pump or pipe can draw from it.
--
-- A fully grown pond has three fish. Their swimming is part of the same loop, three rounds of the water long, so they
-- cost no script time and ponds in old saves have them too. Like the lilies they are part of the pond's look: the map
-- setting for ambient life, which is about what the script draws, leaves them alone. Nothing can catch or harm them.
--
-- Art: factorio-art, examples/water-garden (build_pond.py, then assemble.py, which writes the
-- -graphics.lua, then fish.py, which writes the -fish.lua).
local garden = require("prototypes.base.planter-garden")
local ponds = require("prototypes.base.ponds")
local unlock = require("prototypes.unlock")

local name = "solarpunk-garden-pond"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local water, fish = require(path .. name .. "-graphics"), require(path .. name .. "-fish")
local icon = "__solarpunk__/graphics/icons/garden-pond.png"
local wall, concrete = data.raw["wall"]["stone-wall"], data.raw["item"]["concrete"]
local FRAMES, SPEED = 64, 0.25
local CIRCLE = garden.pond_reach / garden.rain -- how much larger than the sprinkler's, whose picture it is

local function still(file, frames, shadow)
  return {
    filename = path .. file .. ".png", width = 448, height = 320, scale = 0.5,
    repeat_count = frames, animation_speed = SPEED, draw_as_shadow = shadow,
  }
end

local animations, buttons = {}, {}
for _, shape in ipairs(ponds.shapes) do
  local loop = water[shape]
  for stage = 0, ponds.stages - 1 do
    local grown = stage == ponds.stages - 1
    local frames = grown and fish.frames or FRAMES -- layers must all have as many
    local layers =
    {
      still(shape .. "-shadow", frames, true),
      {
        filename = path .. shape .. "-water.png", width = loop.width, height = loop.height, shift = loop.shift,
        frame_count = FRAMES, repeat_count = frames / FRAMES, line_length = 8, animation_speed = SPEED,
      },
    }
    for i, one in ipairs(grown and fish[shape] or {}) do
      layers[#layers + 1] =
      {
        filename = path .. shape .. "-fish-" .. i .. ".png", width = one.width, height = one.height, shift = one.shift,
        frame_count = frames, line_length = fish.line_length, animation_speed = SPEED,
      }
    end
    layers[#layers + 1] = still(shape .. "-" .. stage, frames) -- the leaves and the rim, over the fish
    animations[#animations + 1] = {layers = layers}
  end
  buttons[#buttons + 1] =
  {
    type = "sprite", name = "solarpunk-pond-" .. shape,
    filename = "__solarpunk__/graphics/gui/pond-" .. shape .. ".png", size = 64, flags = {"gui-icon"},
  }
end
data:extend(buttons)

-- The game has no window for this kind of entity, so the script listens to the game's own controls.
for action, control in pairs({open = "open-gui", copy = "copy-entity-settings", paste = "paste-entity-settings"}) do
  data:extend({{type = "custom-input", name = name .. "-" .. action, key_sequence = "", linked_game_control = control}})
end

data:extend({
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation", "not-rotatable"},
    minable = {mining_time = 0.5, result = name},
    max_health = 350,
    corpse = "big-remnants",
    dying_explosion = "big-explosion",
    damaged_trigger_effect = table.deepcopy(wall.damaged_trigger_effect),
    impact_category = "stone",
    mined_sound = table.deepcopy(wall.mined_sound),
    collision_box = {{-2.85, -1.85}, {2.85, 1.85}},
    selection_box = {{-3, -2}, {3, 2}},
    render_layer = "object",
    random_variation_on_create = false,
    animations = animations,
    custom_tooltip_fields =
    {
      {name = {"solarpunk.pond-reach"}, value = {"solarpunk.tiles", tostring(garden.pond_reach)}},
      {name = {"solarpunk.pond-growth"}, value = string.format("+%d%%", (garden.pond_growth - 1) * 100)},
    },
    -- The boxes it waters and the garden it hurries.
    radius_visualisation_specification =
    {
      sprite = {filename = "__solarpunk__/graphics/entity/solarpunk-sprinkler/reach.png", size = 480, scale = CIRCLE},
      distance = (garden.rain + 1) * CIRCLE, -- the picture has a tile of margin
    },
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-v[" .. name .. "]",
    inventory_move_sound = concrete.inventory_move_sound,
    pick_sound = concrete.pick_sound,
    drop_sound = concrete.drop_sound,
    place_result = name,
    stack_size = 10,
  },
  {
    type = "recipe",
    name = name,
    enabled = false,
    categories = {"crafting-with-fluid"}, -- it comes filled, so only an assembling machine with a pipe makes it
    energy_required = 5,
    ingredients =
    {
      {type = "item", name = "concrete", amount = 10},
      {type = "item", name = "solarpunk-garden-grass", amount = 5},
      {type = "fluid", name = "water", amount = 1000},
    },
    results = {{type = "item", name = name, amount = 1}},
  },
})
unlock("concrete", name) -- open once both are researched: scripts/pond-unlock.lua
unlock("solarpunk-gardening", name)
