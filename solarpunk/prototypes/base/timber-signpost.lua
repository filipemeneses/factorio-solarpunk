-- Timber signpost: a post with up to four boards. Each board is a display panel of its own, so its icon, text, map tag,
-- blueprints and copy-paste are the game's.
--
-- The item places a stand-in. scripts/timber-signpost.lua puts a board in its place, and swaps boards for
-- others of these prototypes as they are turned, reshaped or moved along the post. There is one for each
--   paint:  see scripts/timber-signpost-paints.lua. A prototype each, so blueprints and copies keep the colour;
--   place:  from the ground up "a", "b", "c" and "d". A lone board is at "b". The names with "top" are the same places with
--           nothing above, so the post ends there, and "over" is "b" once there is an "a" below it. Each draws its own piece of
--           the post, and no piece lies over another board, so it doesn't matter which the game draws first;
--   aim:    1, 2, 3, 5, 6 or 7 eighths of a turn from up, or "s", a square board that points nowhere. The game turns display
--           panels by quarters only, so the odd aims show their direction plus an eighth. It also turns a selection box along with
--           its entity, off the post, so each has a box turned back.
--
-- A board's box runs from the ground to its own top, and higher boards are picked first. So the topmost one answers for
-- the whole post, and the highlight goes round all of it.
--
-- Art: factorio-art examples/timber-signpost (build_signpost.py, then pack.py, which also writes the -graphics.lua).

local NAME = "solarpunk-timber-signpost"
local path = "__solarpunk__/graphics/entity/" .. NAME .. "/"
local gfx = require(path .. NAME .. "-graphics")
local icon = "__solarpunk__/graphics/icons/timber-signpost.png"
local chest = data.raw["container"]["wooden-chest"]
local wood = data.raw["item"]["wood"]
local paints = require("scripts.timber-signpost-paints")
local HEIGHT = {a = 0.40, b = 1.00, c = 1.60, d = 2.20} -- the middle of the board, in tiles
local PRIORITY = {a = 51, b = 52, c = 53, d = 54} -- against the usual 50
local PLACES = {a = "a", b = "b", btop = "b", over = "b", c = "c", ctop = "c", d = "d"} -- the level of each
local WAYS = {[1] = "up-right", [2] = "right", [3] = "down-right", [5] = "down-left", [6] = "left", [7] = "up-left"}
local FRAME = {[1] = 0, [2] = 1, [3] = 2, [5] = 3, [6] = 4, [7] = 5, s = 6} -- in the sheets

local function frame(key, aim, shadow, tint)
  local g = gfx[key]
  return
  {
    filename = path .. key .. ".png",
    priority = "high",
    width = g.width,
    height = g.height,
    x = FRAME[aim] * g.width,
    shift = g.shift,
    scale = 0.5,
    draw_as_shadow = shadow,
    tint = tint,
  }
end

-- What a board shows in each direction. There is no straight up or down: a board turned there leans to the side it had.
local function pictures(place, paint, aim)
  local ways = {}
  for i, side in ipairs{"north", "east", "south", "west"} do
    local way = aim
    if aim ~= "s" then
      way = (i - 1) * 2 + aim % 2
      if way == 0 then way = aim < 4 and 1 or 7 elseif way == 4 then way = aim < 4 and 3 or 5 end
    end
    local layers = {frame(place .. "-shadow", way, true), frame(place, way)}
    if paint.tint then layers[3] = frame(PLACES[place] .. "-paint", way, false, paint.tint) end
    ways[side] = {layers = layers}
  end
  return ways
end

local function board(name, place, sprites, box, paint)
  local up = HEIGHT[PLACES[place]]
  return
  {
    type = "display-panel",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.1, result = NAME},
    max_health = 50,
    corpse = NAME .. "-" .. paint.name .. "-remnants",
    dying_explosion = chest.dying_explosion,
    damaged_trigger_effect = table.deepcopy(chest.damaged_trigger_effect),
    impact_category = "wood",
    collision_box = {{-0.2, -0.2}, {0.2, 0.2}},
    collision_mask = -- boards share a post, and nothing else does
    {
      layers = {item = true, object = true, player = true, water_tile = true, is_object = true, is_lower_object = true},
      not_colliding_with_itself = true,
    },
    selection_box = box,
    selection_priority = PRIORITY[PLACES[place]],
    drawing_box_vertical_extension = 2.2,
    open_sound = {filename = "__base__/sound/wooden-chest-open.ogg", volume = 0.5},
    close_sound = {filename = "__base__/sound/wooden-chest-close.ogg", volume = 0.5},
    sprites = sprites,
    max_text_width = 400,
    text_shift = {0, -up - 0.68},
    text_color = {1, 1, 1},
    background_color = {0, 0, 0, 0.4},
    icon_draw_specification = {shift = {0, 0.1 - up}, scale = 0.4}, -- on a dark patch: scripts/timber-signpost.lua
    circuit_wire_max_distance = 0, -- no wires: signals are the display panel's job
  }
end

-- What is left of one board, in its colour. There is no stump, since the rest of the post may still stand.
local function remnants(paint)
  local wrecks = {}
  for i = 1, 3 do
    local function part(key, more)
      local g = gfx[key]
      local layer = {filename = path .. key .. ".png", width = g.width, height = g.height, x = (i - 1) * g.width, shift = g.shift, scale = 0.5, direction_count = 1}
      for k, v in pairs(more) do layer[k] = v end
      return layer
    end
    wrecks[i] = {layers = {part("wreck-shadow", {draw_as_shadow = true}), part("wreck", {})}}
    if paint.tint then wrecks[i].layers[3] = part("wreck-paint", {tint = paint.tint}) end
  end
  local out = table.deepcopy(data.raw["corpse"]["wooden-chest-remnants"])
  out.name = NAME .. "-" .. paint.name .. "-remnants"
  out.localised_name = {"entity-name." .. NAME .. "-remnants"}
  out.icon, out.icon_size, out.icons = icon, 64, nil
  out.hidden_in_factoriopedia = true
  out.order = out.order .. "-u[" .. NAME .. "]"
  out.animation = wrecks -- the game picks one
  return out
end

-- In the hand it points right or left, and right to begin with.
local right, left = pictures("btop", paints[1], 2), pictures("btop", paints[1], 6)
local square = "__solarpunk__/graphics/icons/signpost-square.png"

data:extend({
  board(NAME, "btop", {north = right.east, east = right.east, south = left.west, west = left.west}, {{-0.5, -1.3}, {0.5, 0.2}}, paints[1]),
  {type = "sprite", name = "solarpunk-signpost-square", filename = square, size = 64, flags = {"gui-icon"}},
  {
    type = "item",
    name = NAME,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-v[" .. NAME .. "]",
    inventory_move_sound = wood.inventory_move_sound,
    pick_sound = wood.pick_sound,
    drop_sound = wood.drop_sound,
    place_result = NAME,
    stack_size = 50,
  },
  {
    type = "recipe",
    name = NAME,
    enabled = false, -- opened by a step: prototypes/steps.lua
    energy_required = 0.5,
    ingredients =
    {
      {type = "item", name = "wood", amount = 2},
      {type = "item", name = "iron-plate", amount = 1},
    },
    results = {{type = "item", name = NAME, amount = 1}},
  },
})

for aim, i in pairs(FRAME) do
  data:extend({{type = "sprite", name = "solarpunk-signpost-patch-" .. aim, filename = path .. "patch.png", width = 72, height = 56, x = i * 72, scale = 0.5}})
end

for _, paint in ipairs(paints) do
  data:extend({{type = "sprite", name = "solarpunk-signpost-" .. paint.name, filename = square, size = 64, flags = {"gui-icon"}, tint = paint.swatch or paint.tint}})
  data:extend({remnants(paint)})
  for place, level in pairs(PLACES) do
    local top, bottom, wide = -HEIGHT[level] - 0.34, 0.2, 0.6
    local boxes =
    {
      {{-wide, top}, {wide, bottom}},
      {{top, -wide}, {bottom, wide}},
      {{-wide, -bottom}, {wide, -top}},
      {{-bottom, -wide}, {-top, wide}},
    }
    for aim in pairs(FRAME) do
      local quarter = aim == "s" and 0 or math.floor(aim / 2)
      local one = board(NAME .. "-" .. paint.name .. "-" .. place .. "-" .. aim, place, pictures(place, paint, aim), boxes[quarter + 1], paint)
      one.localised_name = {"entity-name." .. NAME}
      one.localised_description = {"entity-description." .. NAME}
      if WAYS[aim] then
        one.custom_tooltip_fields =
        {
          {
            name = {"solarpunk.signpost-aim"},
            value = {"", "[virtual-signal=" .. WAYS[aim] .. "-arrow] ", {"solarpunk.signpost-" .. WAYS[aim]}},
          },
        }
      end
      one.placeable_by = {item = NAME, count = 1}
      one.hidden_in_factoriopedia = true
      data:extend({one})
    end
  end
end
