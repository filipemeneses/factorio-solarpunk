-- Timber fence and gate: a low post and rail fence to edge gardens, paths and boardwalks. It is there for its look.
--
-- It is a `wall`, which gives it every connection piece, and joins only itself: `visual_merge_group` keeps it apart from
-- stone walls. Gates join any wall in the engine, so the gate also fits a stone wall, and a vanilla gate this fence.
-- With 50 health and no resistances it is no cheap stand-in for a stone wall. It holds no circuit wires.
--
-- The gate lies down flat instead of sinking: each tile is a leaf of its own, so a gate of any width works, and people,
-- vehicles and trains pass over it (the game draws an open gate under them). It needs no picture of its own over rails.
--
-- Walls can't freeze, so on Aquilo scripts/timber-fence.lua swaps in the snowy twins made here.
--
-- Art: factorio-art examples/timber-fence (run.sh, then pack.py, which writes the -graphics.lua).

local FENCE, GATE = "solarpunk-timber-fence", "solarpunk-timber-fence-gate"
local path = "__solarpunk__/graphics/entity/" .. FENCE .. "/"
local gfx = require(path .. FENCE .. "-graphics")
local chest = data.raw["container"]["wooden-chest"]
local wood = data.raw["item"]["wood"]

-- One sheet, with its variations or its frames counted under `counted`.
local function sheet(key, counted, extra)
  local g = gfx[key]
  local sprite =
  {
    filename = path .. key .. ".png",
    priority = "extra-high",
    width = g.width,
    height = g.height,
    line_length = g.line_length,
    shift = g.shift,
    scale = 0.5,
  }
  if counted then sprite[counted] = g.count end
  for k, v in pairs(extra or {}) do sprite[k] = v end
  return sprite
end

local function pair(key, look, counted, extra)
  local shade = table.deepcopy(extra or {})
  shade.draw_as_shadow = true
  return {layers = {sheet(key .. "-shadow", counted, shade), sheet(key .. look, counted, extra)}}
end

local function health(name, icon)
  return
  {
    name = name,
    icon = "__solarpunk__/graphics/icons/" .. icon .. ".png",
    icon_size = 64,
    fast_replaceable_group = FENCE, -- fence and gate replace each other, and never a stone wall
    max_health = 50,
    collision_box = {{-0.29, -0.29}, {0.29, 0.29}},
    selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
    corpse = name .. "-remnants",
    dying_explosion = chest.dying_explosion,
    damaged_trigger_effect = table.deepcopy(chest.damaged_trigger_effect),
    impact_category = "wood",
  }
end

local function merge(base, extra)
  for k, v in pairs(extra) do base[k] = v end
  return base
end

local function fence(look)
  local pictures = {}
  for _, piece in pairs{"single", "straight_vertical", "straight_horizontal", "corner_right_down", "corner_left_down",
                        "t_up", "ending_right", "ending_left"} do
    pictures[piece] = pair(piece:gsub("_", "-"), look, "variation_count")
  end
  -- Beside a gate: a stout post with a steel band. The sheet runs north, east, south, west.
  pictures.gate_connection_patch = {sheets = pair("gate-patch", look).layers}
  return merge(health(FENCE, "timber-fence"),
  {
    type = "wall",
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.1, result = FENCE},
    visual_merge_group = 750, -- any number no other mod uses
    pictures = pictures,
  })
end

local function gate(look)
  local across, along = pair("gate-x", look, "frame_count"), pair("gate-y", look, "frame_count")
  -- The game leaves the gatepost south of a gate to the gate: the north patch of the fence there, one tile down.
  local patch = pair("gate-patch", look, nil, {repeat_count = 16, line_length = 1})
  for _, layer in pairs(patch.layers) do layer.shift = {layer.shift[1], layer.shift[2] + 1} end
  return merge(health(GATE, "timber-fence-gate"),
  {
    type = "gate",
    flags = {"placeable-neutral", "placeable-player", "player-creation"},
    minable = {mining_time = 0.1, result = GATE},
    opening_speed = 0.0666666, -- as the vanilla gate, with its reach and its 5 ticks before closing
    activation_distance = 3,
    timeout_to_close = 5,
    fadeout_interval = 15,
    horizontal_animation = across,
    vertical_animation = along,
    horizontal_rail_animation_left = across,
    horizontal_rail_animation_right = across,
    vertical_rail_animation_left = along,
    vertical_rail_animation_right = along,
    wall_patch = patch,
    opening_sound = {filename = "__base__/sound/wooden-chest-open.ogg", volume = 0.5, aggregation = {max_count = 3, remove = true}},
    closing_sound = {filename = "__base__/sound/wooden-chest-close.ogg", volume = 0.5, aggregation = {max_count = 3, remove = true}},
  })
end

local function remnants(name, source, key)
  local g, wrecks = gfx[key], {}
  for i = 1, g.count do
    local at = {direction_count = 1, line_length = 1, x = (i - 1) * g.width}
    local shade = gfx[key .. "-shadow"]
    wrecks[i] =
    {
      layers =
      {
        sheet(key .. "-shadow", nil, {direction_count = 1, line_length = 1, x = (i - 1) * shade.width, draw_as_shadow = true}),
        sheet(key, nil, at),
      },
    }
  end
  local out = table.deepcopy(data.raw["corpse"][source])
  out.name = name .. "-remnants"
  out.localised_name = {"remnant-name", {"entity-name." .. name}} -- the game's own words
  out.icon = "__solarpunk__/graphics/icons/" .. name:sub(#"solarpunk-" + 1) .. ".png"
  out.icon_size = 64
  out.order = out.order .. "-s[" .. name .. "]"
  out.animation = wrecks -- the game picks one
  return out
end

local function item(name, order, stack)
  return
  {
    type = "item",
    name = name,
    icon = "__solarpunk__/graphics/icons/" .. name:sub(#"solarpunk-" + 1) .. ".png",
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-v[" .. FENCE .. "]-" .. order,
    inventory_move_sound = wood.inventory_move_sound,
    pick_sound = wood.pick_sound,
    drop_sound = wood.drop_sound,
    place_result = name,
    stack_size = stack,
  }
end

data:extend({
  fence(""),
  gate(""),
  remnants(FENCE, "wall-remnants", "wreck"),
  remnants(GATE, "gate-remnants", "gate-wreck"),
  item(FENCE, "a[fence]", 100),
  item(GATE, "b[gate]", 50),
  {
    type = "recipe",
    name = FENCE,
    enabled = true, -- from the start, like the timber boardwalk
    energy_required = 0.5,
    ingredients = {{type = "item", name = "wood", amount = 1}},
    results = {{type = "item", name = FENCE, amount = 2}},
  },
  {
    type = "recipe",
    name = GATE,
    enabled = true,
    energy_required = 0.5,
    ingredients =
    {
      {type = "item", name = "wood", amount = 2},
      {type = "item", name = "iron-plate", amount = 1},
    },
    results = {{type = "item", name = GATE, amount = 1}},
  },
})

if mods["space-age"] then
  for name, frozen in pairs{[FENCE] = fence("-frozen"), [GATE] = gate("-frozen")} do
    frozen.name = "solarpunk-frozen-" .. name:sub(#"solarpunk-" + 1)
    frozen.localised_name = {"entity-name." .. name}
    frozen.localised_description = {"entity-description." .. name}
    frozen.placeable_by = {item = name, count = 1}
    frozen.hidden_in_factoriopedia = true
    data:extend({frozen})
  end
end
