-- Hedge arch: the hedge trained over a path on a thin steel hoop, 4 x 1 tiles with a way 2 tiles wide through it, one for each
-- foot the hedge can have. Everyone passes under it: people, vehicles and biters.
--
-- An entity has one collision box, so the arch itself stops nobody, and scripts/hedge-arch.lua puts a hidden piece of wall under
-- each leg. Being walls, the legs join the hedge and know their neighbours, and they draw the hedge's own piece for them. Over a
-- path from west to east, the southern one also draws the crown again: it stands south of whoever is under the arch, so the game
-- draws it over them.
--
-- Art: factorio-art, examples/hedge-arch (build_arch.py, then pack.py, which writes sizes.lua).

local STYLES = require("scripts.hedge-styles")
local HEDGE, ARCH = "solarpunk-hedge", "solarpunk-hedge-arch"

local wall = data.raw["wall"][HEDGE]
local FOLDER, HEDGES = "__solarpunk__/graphics/entity/" .. ARCH .. "/", "__solarpunk__/graphics/entity/" .. HEDGE .. "/"
local SIZES = require("graphics.entity.solarpunk-hedge-arch.sizes")
local SHEETS = require("graphics.entity.solarpunk-hedge.hedge-sheets")
local NOTHING = {filename = "__core__/graphics/empty.png", width = 1, height = 1}

local function sprite(name, up)
  local size = SIZES[name]
  return
  {
    filename = FOLDER .. name .. ".png", width = size.width, height = size.height, scale = 0.5,
    shift = {size.shift[1], size.shift[2] - (up or 0)}, draw_as_shadow = name:find("%-shadow$") ~= nil,
  }
end

-- The first picture of one of the flat hedge's pieces.
local function piece_of(foot, piece, shadow)
  local key = "flat-" .. foot .. "-" .. piece .. (shadow and "-shadow" or "")
  local sheet = SHEETS[key]
  return {filename = HEDGES .. key .. ".png", width = sheet.width, height = sheet.height, shift = sheet.shift, scale = 0.5, draw_as_shadow = shadow}
end

-- What a leg draws for each way the game may join it.
local function leg(foot, side, piece)
  if side == "north" or side == "south" then
    local layers = {piece_of(foot, piece, true), piece_of(foot, piece)}
    if side == "south" then layers[3] = sprite(foot .. "-ns-crown", 1.5) end
    return {layers = layers}
  end
  local name = foot .. "-" .. side .. "-" .. piece -- the piece with the hoop in front; there is none for a hedge in the way through
  return SIZES[name] and {layers = {piece_of(foot, piece, true), sprite(name)}} or NOTHING
end

local function arch(name) return {layers = {sprite(name .. "-shadow"), sprite(name)}} end
local function icons(foot) return {{icon = FOLDER .. "icon-" .. foot .. ".png", icon_size = 64}} end

local function wreck(name)
  local picture = sprite(name)
  picture.direction_count, picture.line_length = 4, 4
  return picture
end

local first = icons(STYLES.feet[1].name)
data:extend({
  {
    type = "corpse",
    name = ARCH .. "-remnants",
    localised_name = {"remnant-name", {"entity-name." .. ARCH}}, -- the game's own words
    icons = first,
    flags = {"placeable-neutral", "not-on-map"},
    subgroup = data.raw["corpse"]["wall-remnants"].subgroup,
    order = data.raw["corpse"]["wall-remnants"].order .. "-s[" .. ARCH .. "]",
    hidden_in_factoriopedia = true,
    selectable_in_game = false,
    selection_box = {{-2, -0.5}, {2, 0.5}},
    tile_width = 4,
    tile_height = 1,
    time_before_removed = 60 * 60 * 15,
    final_render_layer = "remnants",
    animation = {layers = {wreck("wreck-shadow"), wreck("wreck")}},
  },
  {
    type = "item",
    name = ARCH,
    icons = first,
    subgroup = "terrain",
    order = "c[landfill]-w[" .. HEDGE .. "]-a[arch]",
    inventory_move_sound = data.raw["item"][HEDGE].inventory_move_sound,
    pick_sound = data.raw["item"][HEDGE].pick_sound,
    drop_sound = data.raw["item"][HEDGE].drop_sound,
    place_result = ARCH,
    stack_size = 50,
  },
  {
    type = "recipe",
    name = ARCH,
    enabled = false, -- opened by a step: prototypes/steps.lua
    energy_required = 1,
    ingredients = {{type = "item", name = HEDGE, amount = 4}, {type = "item", name = "iron-plate", amount = 1}},
    results = {{type = "item", name = ARCH, amount = 1}},
  },
})

for i, foot in ipairs(STYLES.feet) do
  local name = ARCH .. foot.coat
  data:extend({
    {
      type = "simple-entity-with-owner",
      name = name,
      localised_name = {"entity-name." .. ARCH},
      localised_description = {"entity-description." .. ARCH},
      icons = icons(foot.name),
      flags = {"placeable-neutral", "player-creation"},
      minable = {mining_time = 0.2, result = ARCH},
      placeable_by = {item = ARCH, count = 1},
      hidden_in_factoriopedia = i > 1,
      fast_replaceable_group = ARCH,
      max_health = 50,
      healing_per_tick = 0.01,
      corpse = ARCH .. "-remnants",
      dying_trigger_effect = table.deepcopy(wall.dying_trigger_effect),
      damaged_trigger_effect = table.deepcopy(wall.damaged_trigger_effect),
      mined_sound = table.deepcopy(wall.mined_sound),
      impact_category = "tree",
      collision_box = {{-1.9, -0.35}, {1.9, 0.35}},
      -- Nothing can be built on it, but it lacks the layers that stop characters, cars and biters.
      collision_mask = {layers = {object = true, water_tile = true, meltable = true}},
      selection_box = {{-2, -0.5}, {2, 0.5}},
      drawing_box_vertical_extension = 2,
      render_layer = "object",
      picture = {north = arch(foot.name .. "-ew"), east = arch(foot.name .. "-ns"), south = arch(foot.name .. "-ew"), west = arch(foot.name .. "-ns")},
    },
  })
  for _, side in pairs({"west", "east", "north", "south"}) do
    local pictures = {}
    for _, piece in pairs({"single", "straight_vertical", "straight_horizontal", "corner_right_down", "corner_left_down", "t_up", "ending_right", "ending_left"}) do
      pictures[piece] = leg(foot.name, side, (piece:gsub("_", "-")))
    end
    data:extend({
      {
        type = "wall",
        name = name .. "-leg-" .. side,
        localised_name = {"entity-name." .. ARCH},
        icons = icons(foot.name),
        flags =
        {
          "placeable-neutral", "not-on-map", "not-blueprintable", "not-deconstructable", "not-repairable", "not-upgradable",
          "not-in-kill-statistics",
        },
        hidden = true,
        hidden_in_factoriopedia = true,
        selectable_in_game = false,
        max_health = 150,
        healing_per_tick = 0.1,
        collision_box = {{-0.35, -0.35}, {0.35, 0.35}},
        collision_mask = {layers = {player = true}}, -- nothing more, or a better arch can't be built over this one by hand: the arch itself keeps the ground
        selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
        impact_category = "tree",
        visual_merge_group = wall.visual_merge_group,
        pictures = pictures,
      },
    })
  end
end
