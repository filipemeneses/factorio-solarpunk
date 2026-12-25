-- Timber fence and wall, each with its gate: a low post and rail fence to edge gardens, paths and boardwalks, and a tall
-- wall of upright boards. They are there for their look.
--
-- It is a `wall`, which gives it every connection piece, and joins only the other: `visual_merge_group` keeps them apart from
-- stone walls. Gates join any wall in the engine, so the gate also fits a stone wall, and a vanilla gate this fence.
-- With 50 health and no resistances it is no cheap stand-in for a stone wall. It holds no circuit wires.
--
-- The gate swings open on hinges: one leaf for a single tile, a pair hung on the outer posts for two to four. The game
-- has one animation an axis for every tile of a gate, so each leaf is an entity of its own: the tile at the post draws
-- the whole leaf, the tiles it reaches over draw nothing. The item places the one-tile leaf, and
-- scripts/timber-fence.lua gives each tile of a row its part. Leaves open north or east, over rails too.
--
-- Walls can't freeze, so on Aquilo scripts/timber-fence.lua swaps in the snowy twins made here.
--
-- Both come in the signpost's paints too (scripts/paint-brush.lua). Neither walls nor gates take a colour from a script,
-- so each paint is a twin of every piece: the same sheets, under a layer of old paint that is tinted here.
--
-- Art: factorio-art examples/timber-fence (run.sh, then pack.py, which writes the -graphics.lua).
--
-- scripts/timber-fence.lua and scripts/perches.lua know both kinds by name.

local KINDS =
{
  {name = "solarpunk-timber-fence", wood = 1, made = 2, gate_wood = 2, gate_iron = 1},
  {name = "solarpunk-timber-wall", wood = 2, made = 1, gate_wood = 4, gate_iron = 2},
}
local PAINTS = require("scripts.timber-signpost-paints")

local chest = data.raw["container"]["wooden-chest"]
local wood = data.raw["item"]["wood"]

-- The parts of a gate, by the end of the entity's name, which scripts/timber-fence.lua uses too: a leaf hung on its west or
-- north ("left") or its east or south post, by its length in tiles, or a tile that a longer leaf reaches over.
local LEAVES = {[""] = "left-1", ["-right-1"] = "right-1", ["-left-1-5"] = "left-1-5", ["-right-1-5"] = "right-1-5",
                ["-left-2"] = "left-2", ["-right-2"] = "right-2", ["-span"] = false}
local FRAMES = 16

for _, kind in ipairs(KINDS) do
  local FENCE, GATE = kind.name, kind.name .. "-gate"
  local FROZEN = FENCE:gsub("^solarpunk%-", "solarpunk-frozen-")
  local path = "__solarpunk__/graphics/entity/" .. FENCE .. "/"
  local gfx = require(path .. FENCE .. "-graphics")
  for key, g in pairs(require(path .. FENCE .. "-paint")) do gfx[key] = g end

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

  local function pair(key, look, tint, counted, extra)
    local shade = table.deepcopy(extra or {})
    shade.draw_as_shadow = true
    local layers = {sheet(key .. "-shadow", counted, shade), sheet(key .. look, counted, extra)}
    local paint = key .. look .. "-paint"
    if tint and gfx[paint] then -- a wall's post alone has nothing to paint
      layers[3] = sheet(paint, counted, extra)
      layers[3].tint = tint
    end
    return {layers = layers}
  end

  local function health(name, icon)
    return
    {
      name = name,
      icon = "__solarpunk__/graphics/icons/" .. icon .. ".png",
      icon_size = 64,
      fast_replaceable_group = "solarpunk-timber-fence", -- fences, walls and their gates replace each other, and never a stone wall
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

  local function fence(look, tint)
    local pictures = {}
    for _, piece in pairs{"single", "straight_vertical", "straight_horizontal", "corner_right_down", "corner_left_down",
                          "t_up", "ending_right", "ending_left"} do
      pictures[piece] = pair((piece:gsub("_", "-")), look, tint, "variation_count")
    end
    -- Beside a gate: a stout post with a steel band. The sheet runs north, east, south, west.
    pictures.gate_connection_patch = {sheets = pair("gate-patch", look, tint).layers}
    return merge(health(FENCE, FENCE:sub(#"solarpunk-" + 1)),
    {
      type = "wall",
      flags = {"placeable-neutral", "player-creation"},
      minable = {mining_time = 0.1, result = FENCE},
      visual_merge_group = 750, -- any number no other mod uses
      pictures = pictures,
    })
  end

  local function gate(look, leaf, tint)
    local across, along
    if leaf then
      across, along = pair("gate-x-" .. leaf, look, tint, "frame_count"), pair("gate-y-" .. leaf, look, tint, "frame_count")
    else
      across = {filename = "__core__/graphics/empty.png", size = 1, repeat_count = FRAMES}
      along = across
    end
    -- The game leaves the gatepost south of a gate to the gate: the north patch of the fence there, one tile down.
    local patch = pair("gate-patch", look, tint, nil, {repeat_count = FRAMES, line_length = 1})
    for _, layer in pairs(patch.layers) do layer.shift = {layer.shift[1], layer.shift[2] + 1} end
    return merge(health(GATE, GATE:sub(#"solarpunk-" + 1)),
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
      order = "c[landfill]-v[" .. FENCE .. "]-" .. order .. "[" .. name .. "]",
      inventory_move_sound = wood.inventory_move_sound,
      pick_sound = wood.pick_sound,
      drop_sound = wood.drop_sound,
      place_result = name,
      stack_size = stack,
    }
  end

  data:extend({
    fence(""),
    gate("", LEAVES[""]),
    remnants(FENCE, "wall-remnants", "wreck"),
    remnants(GATE, "gate-remnants", "gate-wreck"),
    item(FENCE, "a", 100),
    item(GATE, "b", 50),
    {
      type = "recipe",
      name = FENCE,
      enabled = true, -- the low fence is there from the start. The wall is opened by a step: prototypes/steps.lua
      energy_required = 0.5,
      ingredients = {{type = "item", name = "wood", amount = kind.wood}},
      results = {{type = "item", name = FENCE, amount = kind.made}},
    },
    {
      type = "recipe",
      name = GATE,
      enabled = false, -- opened by a step: prototypes/steps.lua
      energy_required = 0.5,
      ingredients =
      {
        {type = "item", name = "wood", amount = kind.gate_wood},
        {type = "item", name = "iron-plate", amount = kind.gate_iron},
      },
      results = {{type = "item", name = GATE, amount = 1}},
    },
  })

  -- A piece the script puts in place of the one the player built, and which passes for it.
  local function twin(entity, name)
    local item = entity.name
    entity.name = name
    entity.localised_name = {"entity-name." .. item}
    entity.localised_description = {"entity-description." .. item}
    entity.placeable_by = {item = item, count = 1}
    entity.hidden_in_factoriopedia = true
    data:extend({entity})
  end

  local function twins(tint, coat)
    if tint then twin(fence("", tint), FENCE .. coat) end
    for suffix, leaf in pairs(LEAVES) do
      if tint or suffix ~= "" then twin(gate("", leaf, tint), GATE .. suffix .. coat) end
      if mods["space-age"] then twin(gate("-frozen", leaf, tint), FROZEN .. "-gate" .. suffix .. coat) end
    end
    if mods["space-age"] then twin(fence("-frozen", tint), FROZEN .. coat) end
  end
  twins(nil, "")
  for _, paint in ipairs(PAINTS) do
    twins(paint.tint or {1, 0.97, 0.88}, "-paint-" .. paint.name) -- white is brighter than on a signpost: it lies on silver wood
  end
end

-- The paint brush, and the shortcut that puts it in the hand.
local BRUSH, icons = "solarpunk-paint-brush", "__solarpunk__/graphics/icons/shortcuts/paint-brush"
local painted = {"entity-ghost"}
for _, kind in pairs{"wall", "gate"} do
  for name in pairs(data.raw[kind]) do
    if name:find("^solarpunk%-.*timber%-wall") or name:find("^solarpunk%-.*timber%-fence") then painted[#painted + 1] = name end
  end
end
local function selects(colour)
  return
  {
    border_color = colour, cursor_box_type = "copy", mode = {"any-entity", "same-force"}, entity_filters = painted,
    started_sound = {filename = "__core__/sound/upgrade-select-start.ogg"}, ended_sound = {filename = "__core__/sound/upgrade-select-end.ogg"},
  }
end
data:extend({
  {
    type = "selection-tool", name = BRUSH, icon = icons .. "-tool.png", icon_size = 64,
    flags = {"only-in-cursor", "not-stackable", "spawnable"}, hidden = true, stack_size = 1,
    select = selects({0.9, 0.7, 0.3}), alt_select = selects({0.9, 0.7, 0.3}), reverse_select = selects({0.7, 0.7, 0.7}),
  },
  {
    type = "shortcut", name = BRUSH, order = "s[solarpunk]-b[paint-brush]", action = "spawn-item", item_to_spawn = BRUSH,
    localised_description = {"item-description." .. BRUSH},
    icon = icons .. "-x56.png", icon_size = 56, small_icon = icons .. "-x24.png", small_icon_size = 24,
  },
})
