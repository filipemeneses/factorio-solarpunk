-- Timber boardwalk: a floor of planks on land, and a pier of the same planks over water.
-- Art from M:\code\factorio-art, examples/timber-boardwalk (boardwalk.py, pack.py).
-- Each is a pair of tiles, planks running north-south and east-west, that R swaps before placing, as
-- hazard concrete does. All four tiles are one floor to the engine: the three others merge with the
-- first, so there is no trim between them, and all share its trim toward other ground and its pilings
-- toward water.

local function copy(v)
  if v == nil then return nil end
  return table.deepcopy(v)
end

local TERRAIN = "__solarpunk__/graphics/terrain/"
local STEM = TERRAIN .. "timber-boardwalk-"

-- The trim's sheets share one layout: each shape's four directions in rows a quarter turn clockwise apart.
local COUNTS = {inner_corner = 4, outer_corner = 4, side = 16, u_transition = 2, o_transition = 2}
local ROWS = {inner_corner = 0, outer_corner = 256, side = 512, u_transition = 768, o_transition = 1024}

local function layout(sheet, stem)
  local out = {}
  for shape, count in pairs(COUNTS) do
    out[shape] = {spritesheet = (stem or STEM) .. sheet .. ".png", count = count, x = 0, y = ROWS[shape], scale = 0.5}
  end
  return out
end

-- "edge-mask": where the planks run on into the next cell, up to the 45-degree beam in a corner. This one is empty.
local function no_mask() return layout("garden-floor-mask", TERRAIN) end

-- The ripple mask beside the deck: the same rows, one sprite in each.
local function effect_map()
  local out = {}
  for shape, y in pairs(ROWS) do
    out[shape] = {spritesheet = STEM .. "shore-effect.png", count = 1, x = 0, y = y, scale = 0.5}
  end
  return out
end

local concrete = data.raw.tile["concrete"]

-- Concrete's transitions, with the one toward water replaced: its trim on pilings.
local function toward_water(transitions)
  local out = copy(transitions)
  for _, t in pairs(out) do
    if t.spritesheet and t.spritesheet:find("water-transitions", 1, true) then
      t.spritesheet = nil
      t.layout = nil
      t.background_enabled = false
      t.mask_enabled = true
      t.mask_layout = layout("edge-mask")
      t.overlay_layout = layout("shore")
      t.effect_map_layout = effect_map()
    end
  end
  return out
end

local MERGE = "solarpunk-boardwalk"

-- Footsteps: 11 steps each on bare and on frozen planks, picked at random, at the volumes of concrete's.
local function footsteps(stem, volume)
  local out = {variations = {}, advanced_volume_control = copy(concrete.walking_sound.advanced_volume_control)}
  for i = 1, 11 do out.variations[i] = {filename = "__solarpunk__/sound/" .. stem .. "-" .. i .. ".ogg", volume = volume} end
  return out
end

-- def: name (of the item, its recipe and the tile with planks running north-south), art (icon), order, layer,
-- mask (collision), fluid (what an offshore pump beside it draws), place (place_as_tile without its result), recipe = {ingredients, count}
local function floor_pair(def)
  local across = def.name .. "-horizontal"
  for i, plank in ipairs{{def.name, "vertical", across}, {across, "horizontal", def.name}} do
    local name = plank[1]
    data:extend({{
      type = "tile",
      name = name,
      localised_name = {"tile-name." .. def.name},
      order = "a[artificial]-s[solarpunk]-" .. def.order .. "-" .. i,
      subgroup = "artificial-tiles",
      needs_correction = false,
      next_direction = plank[3],
      collision_mask = copy(def.mask),
      fluid = def.fluid,
      layer_group = concrete.layer_group,
      layer = def.layer + i - 1,
      transition_overlay_layer_offset = 6, -- over all these tiles, the frozen ones too
      transition_merges_with_tile = name ~= MERGE and MERGE or nil,
      decorative_removal_probability = 1, -- nothing grows through planks but their own grass
      variants = {
        material_background = {picture = STEM .. plank[2] .. ".png", count = 4, scale = 0.5},
        transition = name == MERGE and {overlay_layout = layout("edge"), mask_layout = layout("edge-mask")}
          or {mask_layout = layout("edge-mask")},
      },
      -- The first draws the trim of all four, over water too, as concrete does for hazard concrete: with trims of their
      -- own, a corner between two of them would get straight beams across its slanted one.
      transitions = name == MERGE and toward_water(concrete.transitions) or nil,
      transitions_between_transitions = name == MERGE and toward_water(concrete.transitions_between_transitions) or nil,
      walking_sound = footsteps("walk-timber", 0.5),
      driving_sound = copy(concrete.driving_sound),
      build_sound = copy(concrete.build_sound),
      mined_sound = copy(concrete.mined_sound),
      trigger_effect = copy(concrete.trigger_effect),
      scorch_mark_color = copy(concrete.scorch_mark_color),
      map_color = {96, 86, 70},
      walking_speed_modifier = 1.3,    -- as stone path
      vehicle_friction_modifier = 1.1, -- as stone path
      minable = {mining_time = 0.1, result = def.name},
      placeable_by = {item = def.name, count = 1},
    }})
  end
  local wood = data.raw.item["wood"]
  local place = copy(def.place)
  place.result = def.name
  data:extend({
    {
      type = "item",
      name = def.name,
      icon = "__solarpunk__/graphics/icons/" .. def.art .. ".png",
      subgroup = "terrain",
      order = "c[landfill]-s[solarpunk]-f[path]-" .. def.order,
      inventory_move_sound = copy(wood.inventory_move_sound),
      pick_sound = copy(wood.pick_sound),
      drop_sound = copy(wood.drop_sound),
      stack_size = 100,
      place_as_tile = place,
    },
    {
      type = "recipe",
      name = def.name,
      enabled = false, -- opened by a step: prototypes/steps.lua
      energy_required = 0.5,
      ingredients = {{type = "item", name = "wood", amount = def.recipe.wood}},
      results = {{type = "item", name = def.name, amount = def.recipe.count}},
    },
  })
end

-- Layers 39-42 (and 43-44, frozen) of the artificial group: over every floor there, coloured concrete
-- (28-38) too, so the trim always shows, and used by no other tile, Space Age's included.
floor_pair({
  name = MERGE,
  art = "boardwalk",
  order = "b[boardwalk]",
  layer = 39,
  mask = concrete.collision_mask,
  place = {condition_size = 1, condition = {layers = {water_tile = true}}},
  recipe = {wood = 1, count = 2},
})

-- The pier goes on water only, and nothing can be built on it, or a little wood would replace landfill. People
-- and vehicles cross it. Its mask is shallow water's. Mined, it gives the water back.
-- data-updates.lua gives it landfill's list of waters, once Space Age has added its own.
floor_pair({
  name = "solarpunk-pier",
  art = "pier",
  order = "c[pier]",
  layer = 41,
  mask = data.raw.tile["water-shallow"].collision_mask,
  fluid = "water", -- a pump takes the pier for water, so it must find some
  place = {condition_size = 1, condition = {layers = {ground_tile = true}}},
  recipe = {wood = 2, count = 1},
})

-- On Aquilo the boardwalk freezes away from heat, as concrete does (only its look, name and steps change). The
-- pier needs no frozen twin: like landfill, it can't be laid on Aquilo's sea.
if mods["space-age"] then
  for i, way in ipairs{"vertical", "horizontal"} do
    local base = data.raw.tile[way == "vertical" and MERGE or MERGE .. "-horizontal"]
    local frozen = copy(base)
    base.frozen_variant = "solarpunk-frozen-" .. base.name:sub(#"solarpunk-" + 1)
    frozen.name = base.frozen_variant
    frozen.localised_name = {"tile-name.solarpunk-frozen-boardwalk"}
    frozen.frozen_variant = nil
    frozen.thawed_variant = base.name
    frozen.next_direction = "solarpunk-frozen-boardwalk" .. (way == "vertical" and "-horizontal" or "")
    frozen.order = "z[frozen-concrete]-s[solarpunk]-" .. i
    frozen.subgroup = "aquilo-tiles"
    frozen.can_be_part_of_blueprint = true
    frozen.sprite_usage_surface = "aquilo"
    frozen.layer = 42 + i
    frozen.transition_merges_with_tile = MERGE
    frozen.variants = {
      material_background = {picture = STEM .. way .. "-frozen.png", count = 4, scale = 0.5},
      transition = {overlay_layout = layout("edge-frozen"), mask_layout = layout("edge-mask")},
    }
    -- No trim toward the rest of the same floor, or a beam would lie across it wherever heat ends.
    frozen.transitions = {{
      to_tiles = {MERGE, MERGE .. "-horizontal", "solarpunk-pier", "solarpunk-pier-horizontal",
                  "solarpunk-frozen-boardwalk", "solarpunk-frozen-boardwalk-horizontal"},
      transition_group = 200,
      background_enabled = false, overlay_enabled = false, mask_layout = no_mask(),
    }}
    frozen.transitions_between_transitions = nil
    frozen.walking_sound = footsteps("walk-timber-frozen", 0.8)
    data:extend({frozen})
  end
end
