-- Timber signpost: a post with up to four boards. Each board is a display panel of its own, so its icon, text, map tag,
-- blueprints and copy-paste are the game's.
--
-- The item places a stand-in that turns four ways. scripts/timber-signpost.lua puts a board in its place, and swaps boards for
-- others of these prototypes as they are turned, reshaped or moved along the post. There is one for each
--   look:   "pointed" or "square", then "-white" or "-old", its paint. A square board looks the same whichever way it faces, but
--           keeps its direction for when it is made pointed;
--   place:  from the ground up "a", "b", "c" and "d". A lone board is at "b", which draws the foot of the post, and "over" is
--           the same place once there is an "a" below it;
--   turn:   the game turns a selection box along with its entity, off the board. "0" to "3" have theirs turned back by that
--           many quarters. "x" is for the four diagonals, which need pictures of their own; the game leaves their boxes in place.
--
-- Art: factorio-art examples/timber-signpost (build_signpost.py, then pack.py, which writes the -graphics.lua).

local NAME = "solarpunk-timber-signpost"
local path = "__solarpunk__/graphics/entity/" .. NAME .. "/"
local gfx = require(path .. NAME .. "-graphics")
local icon = "__solarpunk__/graphics/icons/timber-signpost.png"
local chest = data.raw["container"]["wooden-chest"]
local wood = data.raw["item"]["wood"]
local HEIGHT = {a = 0.46, b = 0.92, over = 0.92, c = 1.38, d = 1.84} -- the middle of the board, in tiles
local LOOKS = {"pointed-white", "pointed-old", "square-white", "square-old"}

local function frame(key, way, shadow)
  local g = gfx[key]
  return
  {
    filename = path .. key .. ".png",
    priority = "high",
    width = g.width,
    height = g.height,
    x = way * g.width,
    shift = g.shift,
    scale = 0.5,
    draw_as_shadow = shadow,
  }
end

-- Four pictures from the eight ways, which run clockwise from up.
local function pictures(look, place, first)
  local key, ways = look .. "-" .. place, {}
  for i, side in ipairs{"north", "east", "south", "west"} do
    local way = look:find("^square") and 0 or first + (i - 1) * 2
    ways[side] = {layers = {frame(key .. "-shadow", way, true), frame(key, way)}}
  end
  return ways
end

local function board(name, look, place, first, box)
  local up = HEIGHT[place]
  return
  {
    type = "display-panel",
    name = name,
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.1, result = NAME},
    max_health = 50,
    corpse = "small-remnants",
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
    drawing_box_vertical_extension = 1.8,
    open_sound = {filename = "__base__/sound/wooden-chest-open.ogg", volume = 0.5},
    close_sound = {filename = "__base__/sound/wooden-chest-close.ogg", volume = 0.5},
    sprites = pictures(look, place, first),
    max_text_width = 400,
    text_shift = {0, -up - 0.2},
    text_color = {1, 1, 1},
    background_color = {0, 0, 0, 0.4},
    icon_draw_specification = {shift = {0, 0.1 - up}, scale = 0.5}, -- its shadow: scripts/timber-signpost.lua
    circuit_wire_max_distance = 0, -- no wires: signals are the display panel's job
  }
end

data:extend({
  board(NAME, "pointed-white", "b", 0, {{-0.5, -1.2}, {0.5, 0.2}}),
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
    enabled = true, -- from the start, like the fence
    energy_required = 0.5,
    ingredients =
    {
      {type = "item", name = "wood", amount = 2},
      {type = "item", name = "iron-plate", amount = 1},
    },
    results = {{type = "item", name = NAME, amount = 1}},
  },
  -- R on a built board. The game itself turns no display panel by an eighth.
  {type = "custom-input", name = "solarpunk-signpost-turn", key_sequence = "", linked_game_control = "rotate"},
  {type = "custom-input", name = "solarpunk-signpost-turn-back", key_sequence = "", linked_game_control = "reverse-rotate"},
})

for _, look in pairs(LOOKS) do
  for place, up in pairs(HEIGHT) do
    local top, bottom, wide = -up - 0.22, -up + 0.22, 0.6
    local boxes =
    {
      ["0"] = {{-wide, top}, {wide, bottom}},
      ["1"] = {{top, -wide}, {bottom, wide}},
      ["2"] = {{-wide, -bottom}, {wide, -top}},
      ["3"] = {{-bottom, -wide}, {-top, wide}},
      x = {{-wide, top}, {wide, bottom}},
    }
    for turn, box in pairs(boxes) do
      local one = board(NAME .. "-" .. look .. "-" .. place .. "-" .. turn, look, place, turn == "x" and 1 or 0, box)
      one.flags[#one.flags + 1] = "building-direction-8-way"
      one.localised_name = {"entity-name." .. NAME}
      one.localised_description = {"entity-description." .. NAME}
      one.placeable_by = {item = NAME, count = 1}
      one.hidden_in_factoriopedia = true
      data:extend({one})
    end
  end
end
