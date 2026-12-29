-- Timber bench: a 2x1 bench in four directions, there only for its look. Players can sit on it, two side by side:
-- scripts/timber-bench.lua makes the hidden seat below and draws them. A placed bench can take on one of six looks
-- (bench-looks.lua), each a prototype of its own that passes for the bench.
--
-- Art: factorio-art examples/timber-bench (run.sh and run_variants.sh, then pack.py and pack_variants.py, which write the graphics lists). The sitters are Wube's
-- own model of the engineer, under CC BY-NC 4.0: see graphics/entity/solarpunk-timber-bench/CREDITS.txt.

local name = "solarpunk-timber-bench"
local path = "__solarpunk__/graphics/entity/" .. name .. "/"
local gfx = require(path .. name .. "-graphics")
local looks, look_gfx = require("prototypes.base.bench-looks"), require(path .. "looks-graphics")
local icon = "__solarpunk__/graphics/icons/timber-bench.png"
local chest = data.raw["container"]["wooden-chest"]
local wood = data.raw["item"]["wood"]

local function picture(key, extra)
  local sprite = {filename = path .. key .. ".png", scale = 0.5}
  for k, v in pairs(gfx[key]) do sprite[k] = v end
  for k, v in pairs(extra or {}) do sprite[k] = v end
  return sprite
end

local ways = {}
for _, way in pairs({"north", "east", "south", "west"}) do -- the way a sitter would face
  ways[way] = {layers = {picture("shadow-" .. way, {draw_as_shadow = true}), picture(way)}}
end

local remnants = table.deepcopy(data.raw["corpse"]["wooden-chest-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"entity-name." .. remnants.name} -- the copy carries the vanilla chest's
remnants.icon = icon
remnants.icon_size = 64
remnants.icons = nil
remnants.order = remnants.order .. "-u[" .. name .. "]"
remnants.selection_box = {{-1, -0.5}, {1, 0.5}}
remnants.tile_width = 2
remnants.tile_height = 1
remnants.animation =
{
  layers =
  {
    picture("remnants-shadow", {draw_as_shadow = true, direction_count = 4, line_length = 1}),
    picture("remnants", {direction_count = 4, line_length = 1}),
  },
}

data:extend({
  {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.2, result = name},
    max_health = 100,
    corpse = name .. "-remnants",
    dying_explosion = chest.dying_explosion,
    damaged_trigger_effect = table.deepcopy(chest.damaged_trigger_effect),
    impact_category = chest.impact_category,
    collision_box = {{-0.85, -0.35}, {0.85, 0.35}},
    selection_box = {{-1, -0.5}, {1, 0.5}},
    drawing_box_vertical_extension = 0.8,
    render_layer = "object",
    picture = ways,
  },
  remnants,
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-v[" .. name .. "]", -- after the planter box and the timber canopy
    inventory_move_sound = wood.inventory_move_sound,
    pick_sound = wood.pick_sound,
    drop_sound = wood.drop_sound,
    place_result = name,
    stack_size = 50,
  },
  {
    type = "recipe",
    name = name,
    enabled = false, -- prototypes/steps.lua opens it
    energy_required = 1,
    ingredients =
    {
      {type = "item", name = "wood", amount = 4},
      {type = "item", name = "iron-plate", amount = 1}, -- no iron sticks: they are locked at the start
    },
    results = {{type = "item", name = name, amount = 1}},
  },
  -- What a sitter gets into: a car with no picture, no trunk and no power to move.
  {
    type = "car",
    name = name .. "-seat",
    localised_name = {"entity-name." .. name},
    localised_description = {"entity-description." .. name},
    icon = icon,
    icon_size = 64,
    flags = {"placeable-off-grid", "not-on-map", "not-blueprintable", "not-deconstructable", "not-repairable", "not-flammable", "no-copy-paste"},
    hidden = true,
    hidden_in_factoriopedia = true,
    selectable_in_game = false,
    collision_box = {{-0.3, -0.3}, {0.3, 0.3}},
    collision_mask = {layers = {}},
    max_health = 100,
    is_military_target = true, -- or enemies would leave alone whoever sits
    energy_source = {type = "void"},
    consumption = "1W",
    effectivity = 0.001,
    weight = 1e6,
    friction_force = 1,
    braking_force = 1e6,
    rotation_speed = 0,
    energy_per_hit_point = 1e8,
    inventory_size = 0,
    animation = {filename = "__core__/graphics/empty.png", size = 1, direction_count = 1},
  },
  {type = "custom-input", name = name .. "-sit", key_sequence = "", linked_game_control = "toggle-driving"},
})

for _, way in pairs({"up", "down", "left", "right"}) do -- a walking key gets a sitter up
  data:extend({{type = "custom-input", name = name .. "-" .. way, key_sequence = "", linked_game_control = "move-" .. way}})
end

for half = 1, 2 do
  for way in pairs(ways) do
    local sitter = "sitter-" .. half .. "-" .. way
    local paint = picture(sitter .. "-mask")
    paint.type, paint.name = "sprite", name .. "-" .. sitter .. "-mask" -- the script tints it in the player's colour
    data:extend({
      {type = "sprite", name = name .. "-" .. sitter, layers = {picture(sitter .. "-shadow", {draw_as_shadow = true}), picture(sitter)}},
      paint,
    })
  end
end

-- The other looks: everything of one is on a single sheet.
local function cut(look, key, extra)
  local sprite = {filename = path .. look .. ".png", scale = 0.5, dice = 4} -- packed as 4x4 pieces: 1.2 MB less video memory
  for k, v in pairs(look_gfx[look][key]) do sprite[k] = v end
  for k, v in pairs(extra or {}) do sprite[k] = v end
  return sprite
end

for i, look in ipairs(looks) do
  data:extend({{type = "sprite", name = "solarpunk-bench-" .. look, filename = "__solarpunk__/graphics/gui/bench-" .. look .. ".png", size = 64, flags = {"gui-icon"}}})
  if i > 1 then
    local bench, wreck = table.deepcopy(data.raw["simple-entity-with-owner"][name]), table.deepcopy(remnants)
    bench.name, wreck.name = name .. "-" .. look, name .. "-" .. look .. "-remnants"
    bench.localised_name = {"entity-name." .. name}
    bench.localised_description = {"entity-description." .. name}
    bench.placeable_by = {item = name, count = 1}
    bench.hidden_in_factoriopedia = true
    bench.corpse = wreck.name
    bench.picture = {}
    for way in pairs(ways) do
      bench.picture[way] = {layers = {cut(look, "shadow-" .. way, {draw_as_shadow = true}), cut(look, way)}}
    end
    wreck.localised_name = {"entity-name." .. wreck.name}
    wreck.hidden_in_factoriopedia = true
    wreck.animation.layers =
    {
      cut(look, "remnants-shadow", {draw_as_shadow = true, direction_count = 4, line_length = 1}),
      cut(look, "remnants", {direction_count = 4, line_length = 1}),
    }
    data:extend({bench, wreck})
    for half = 1, 2 do
      for way in pairs(ways) do
        local sitter = "sitter-" .. half .. "-" .. way
        local paint = cut(look, sitter .. "-mask")
        paint.dice = nil -- the script draws it: in pieces it would vanish at the edge of the screen before the rest of whoever sits there
        paint.type, paint.name = "sprite", bench.name .. "-" .. sitter .. "-mask"
        data:extend({
          {type = "sprite", name = bench.name .. "-" .. sitter, layers = {picture(sitter .. "-shadow", {draw_as_shadow = true}), cut(look, sitter)}},
          paint,
        })
      end
    end
  end
end

-- The game has no window for this kind of entity, so the script listens to the game's own controls.
for action, control in pairs({open = "open-gui", copy = "copy-entity-settings", paste = "paste-entity-settings"}) do
  data:extend({{type = "custom-input", name = name .. "-" .. action, key_sequence = "", linked_game_control = control}})
end
