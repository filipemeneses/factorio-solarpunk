-- Garden paths: floors you can place to walk and drive through a garden, and overgrown concrete.
-- Art comes from the factorio-art soil kit (M:\code\factorio-art, examples/gravel-path,
-- overgrown-concrete, overgrown-refined-concrete; examples/garden-floors for the four paved ones).
-- Each tile borrows from a vanilla peer, as the garden tiles do: the shore toward water, sounds and the
-- layer group, and the edge toward other ground unless it has its own (edge = true: an overlay and a
-- mask sheet from the kit's fakit/edges.py). A path's speed, friction and pollution absorption are its own.


local function copy(v)
  if v == nil then return nil end
  return table.deepcopy(v)
end

-- One sprite sheet per tile, in the soil kit's layout: rows of 1x1, 2x2 and 4x4 variants.
local function variants(sheet, p2, p4)
  local even = {1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1}
  return {
    {picture = sheet, count = 16, size = 1, y = 0, line_length = 16, scale = 0.5, weights = even},
    {picture = sheet, count = 16, size = 2, y = 128, line_length = 16, scale = 0.5, probability = p2, weights = even},
    {picture = sheet, count = 16, size = 4, y = 320, line_length = 16, scale = 0.5, probability = p4, weights = even},
  }
end

-- A path's own edge: graphics/terrain/ART-edge.png (overlay) and ART-edge-mask.png, each shape's four
-- directions in rows a quarter turn clockwise apart (one row for o), as vanilla's stone path lays them.
-- mask: another mask sheet; frozen: Aquilo's overlay; glows: ART-edge-light.png, in the overlay's layout, is what shines of it.
local function edge_transition(art, mask, frozen, glows)
  local function layout(sheet)
    local function at(y, count)
      return {spritesheet = sheet, count = count, x = 0, y = y, scale = 0.5}
    end
    return {
      inner_corner = at(0, 8),
      outer_corner = at(256, 8),
      side = at(512, 16),
      u_transition = at(768, 4),
      o_transition = at(1024, 4),
    }
  end
  local stem = "__solarpunk__/graphics/terrain/" .. art
  return {overlay_layout = layout(stem .. "-edge" .. (frozen and "-frozen" or "") .. ".png"),
          mask_layout = layout(mask and "__solarpunk__/graphics/terrain/" .. mask .. ".png" or stem .. "-edge-mask.png"),
          lightmap_layout = glows and layout(stem .. "-edge-light.png") or nil}
end

-- Decals for a tile over a vanilla floor: graphics/terrain/ART-decal.png, a row of 32 sprites a
-- tile square (mould, cracks, moss and grass), each fading out at its border. The tile binds them
-- (bound_decoratives), so the game scatters them over it as it is built, as Space Age does on its
-- platforms: a floor's own material is drawn alone, under no tile sprite. A decal's centre lands
-- anywhere on the tile, so one larger than a tile spills onto the ground beside it. count: decals
-- per chunk.
local function decals(art, count)
  local name = "solarpunk-" .. art .. "-decal"
  local pictures = {}
  for i = 0, 31 do
    pictures[#pictures + 1] = {filename = "__solarpunk__/graphics/terrain/" .. art .. "-decal.png",
                               x = i * 64, width = 64, height = 64, scale = 0.5}
  end
  data:extend({{
    type = "optimized-decorative",
    name = name,
    order = "s[solarpunk]-" .. art,
    collision_box = {{-0.4, -0.4}, {0.4, 0.4}},
    minimal_separation = 0.2,
    target_count = count,
    render_layer = "ground-layer-1",
    pictures = pictures,
  }})
  return {name}
end

-- Defines the tile, its item and its recipe.
-- def: name, art (file stem under graphics/), peer (vanilla tile), layer, map_color, order,
-- probability = {p2, p4}, walking_speed, vehicle_friction, absorbs (pollution per second or nil),
-- edge (true: the path's own edge sheets), over (a vanilla floor: the tile is that floor's material
-- with the art's decals scattered over it, and merges with it as hazard concrete does, so it is that
-- floor wherever the two meet and keeps its kerb toward other ground), decals (per chunk, for over),
-- material (true: the art is four 8 x 8-tile textures laid on the world's grid, as vanilla concrete's, instead of
-- a sheet of small variants; probability is not used), pieces (of the material, if not four), mask (the edge's mask sheet, if not its own),
-- glows (true, for a material: ART-light.png is what shines of it in the dark, laid out as the material; ART-edge-light.png of its edge),
-- recipe = {energy, count, ingredients, enabled, categories}.
local function path_tile(def)
  local peer = data.raw.tile[def.peer]
  local over = def.over and data.raw.tile[def.over]
  local transition = copy(peer.variants.transition)
  if def.edge then
    transition = edge_transition(def.art, def.mask, false, def.glows)
  elseif over then                    -- hazard concrete's: masks only, between it and the floor
    transition = copy(data.raw.tile["hazard-concrete-left"].variants.transition)
  end
  local landfill = data.raw.tile["landfill"]
  local landfill_item = data.raw.item["landfill"]
  local artificial = peer.layer_group == "ground-artificial"

  data:extend({
    {
      type = "tile",
      name = def.name,
      order = (artificial and "a[artificial]-s[solarpunk]-" or "b[natural]-a[grass]-s[solarpunk]-") .. def.order,
      subgroup = artificial and "artificial-tiles" or "nauvis-tiles",
      collision_mask = copy(peer.collision_mask),
      layer_group = peer.layer_group,
      layer = def.layer,
      transition_overlay_layer_offset = peer.transition_overlay_layer_offset,
      decorative_removal_probability = peer.decorative_removal_probability,
      variants = {
        main = not over and not def.material and variants("__solarpunk__/graphics/terrain/" .. def.art .. ".png",
                                     def.probability[1], def.probability[2]) or nil,
        material_background = over and copy(over.variants.material_background)
          or def.material and {picture = "__solarpunk__/graphics/terrain/" .. def.art .. ".png", count = def.pieces or 4, scale = 0.5}
          or nil,
        material_light = def.glows and {picture = "__solarpunk__/graphics/terrain/" .. def.art .. "-light.png", count = def.pieces or 4, scale = 0.5} or nil,
        transition = transition,
      },
      transition_merges_with_tile = def.over,
      bound_decoratives = over and decals(def.art, def.decals) or nil,
      transitions = copy(peer.transitions),
      transitions_between_transitions = copy(peer.transitions_between_transitions),
      walking_sound = copy(peer.walking_sound),
      driving_sound = copy(peer.driving_sound),
      map_color = def.map_color,
      scorch_mark_color = copy(peer.scorch_mark_color),
      absorptions_per_second = def.absorbs and {pollution = def.absorbs} or nil,
      walking_speed_modifier = def.walking_speed,
      vehicle_friction_modifier = def.vehicle_friction,
      trigger_effect = copy(peer.trigger_effect),
      minable = {mining_time = 0.1, result = def.name},
      mined_sound = copy(peer.mined_sound or landfill.mined_sound),
      build_sound = copy(peer.build_sound or landfill.build_sound),
    },
    {
      type = "item",
      name = def.name,
      icon = "__solarpunk__/graphics/icons/" .. def.art .. ".png",
      subgroup = "terrain",
      order = "c[landfill]-s[solarpunk]-f[path]-" .. def.order,
      inventory_move_sound = copy(landfill_item.inventory_move_sound),
      pick_sound = copy(landfill_item.pick_sound),
      drop_sound = copy(landfill_item.drop_sound),
      stack_size = 100,
      place_as_tile = {
        result = def.name,
        condition_size = 1,
        condition = {layers = {water_tile = true}},
      },
    },
    {
      type = "recipe",
      name = def.name,
      enabled = def.recipe.enabled ~= false,
      categories = def.recipe.categories,
      energy_required = def.recipe.energy,
      ingredients = def.recipe.ingredients,
      results = {{type = "item", name = def.name, amount = def.recipe.count}},
    },
  })
end

local function item(name, amount)
  return {type = "item", name = name, amount = amount}
end

-- Garden grass absorbs what grass-1 does; overgrown concrete's moss a fraction of that.
local grass = data.raw.tile["grass-1"].absorptions_per_second.pollution

-- Layers: gravel over every garden tier (66-71) and every base or Space Age ground tile (the highest
-- is 90), so its chips spill onto gardens; no other tile uses 92. The overgrown concretes sit in the
-- artificial group as hazard concrete does, one above the floor they merge with and under its kerb
-- (the floor's transition_overlay_layer_offset of 2): 14 over concrete, 18 over refined concrete,
-- used by no vanilla tile, Space Age's included.

-- Gravel: grey and buff chips with worn patches and the odd weed. The cheapest path there is. Its
-- edge runs ragged and spills chips onto the ground beside it, thinning out like an ore patch's.
path_tile({
  name = "solarpunk-gravel-path",
  art = "gravel-path",
  peer = "dirt-4",
  edge = true,
  layer = 92,
  map_color = {104, 98, 86},
  order = "a[gravel-path]",
  probability = {0.7, 0.85},
  walking_speed = 1.2,
  vehicle_friction = 1.3,
  recipe = {energy = 0.5, count = 2, ingredients = {item("stone", 1)}},
})

-- The four paved paths. Each is four 8 x 8-tile textures, so nothing repeats from tile to tile, worn in patches:
-- stones sunk, cracked or gone, dirt over the lowest, moss and grass in the joints. They lie over stone path (11),
-- concrete (13) and refined concrete (17) at layers 21-23, and frozen at 24-26; scrap mosaic at 27 and 30, the lit ice path at 29, hexagon pavers at 32
-- and 35, basalt paving at 38 and 41. Those four share a layer with one coloured concrete each (28-38), and all lie under the boardwalk's trim (39-44).
-- On Aquilo they freeze away from heat, as concrete does, unless they are of ice themselves (freezes = false).
local function paved(def)
  def.peer, def.edge, def.material = "stone-path", true, true
  path_tile(def)
  if not mods["space-age"] or def.freezes == false then return end
  local tile = data.raw.tile[def.name]
  local cold = copy(tile)
  cold.name = "solarpunk-frozen-" .. def.art
  tile.frozen_variant = cold.name
  cold.thawed_variant = def.name
  cold.localised_name = {"tile-name.solarpunk-frozen-" .. def.art}
  cold.order = "z[frozen-concrete]-s[solarpunk]-" .. def.order
  cold.subgroup = "aquilo-tiles"
  cold.can_be_part_of_blueprint = true
  cold.sprite_usage_surface = "aquilo"
  cold.placeable_by = {item = def.name, count = 1}
  cold.layer = def.layer + 3
  cold.absorptions_per_second = nil
  cold.variants = {
    material_background = {picture = "__solarpunk__/graphics/terrain/" .. def.art .. "-frozen.png", count = 4, scale = 0.5},
    transition = edge_transition(def.art, def.mask, true),
  }
  -- No edge toward the thawed floor, or a border would lie across it wherever heat ends.
  local transitions = cold.transitions or {}
  table.insert(transitions, {
    to_tiles = {def.name},
    transition_group = 200,
    background_enabled = false,
    overlay_enabled = false,
    mask_layout = edge_transition(def.art, "garden-floor-mask").mask_layout, -- an empty mask
  })
  cold.transitions = transitions
  cold.transitions_between_transitions = nil
  data:extend({cold})
end

-- Flagstone lawn: slabs of limestone and slate laid over garden grass. Their border is a row of whole
-- slabs of uneven size and depth; the floor runs on a little under it.
paved({
  name = "solarpunk-flagstone-lawn",
  art = "flagstone-lawn",
  layer = 23,
  map_color = {92, 88, 68},
  order = "b[flagstone-lawn]",
  walking_speed = 1.2,
  vehicle_friction = 1.4,
  absorbs = grass,
  recipe = {energy = 0.5, count = 10, enabled = false,
            ingredients = {item("solarpunk-garden-grass", 10), item("stone", 5)}},
})

-- Stone brick path: vanilla's stone bricks re-laid in herringbone and edged with bricks on end, a few missing.
paved({
  name = "solarpunk-stone-brick-path",
  art = "stone-brick-path",
  mask = "garden-floor-edge-mask",
  layer = 22,
  map_color = {90, 83, 72},
  order = "c[stone-brick-path]",
  walking_speed = 1.3,
  vehicle_friction = 1.1,
  recipe = {energy = 0.5, count = 10, enabled = false,
            ingredients = {item("stone-brick", 10), item("solarpunk-garden-grass", 1)}},
})

-- Grass pavers: concrete turf blocks in running bond, the lawn growing through them.
paved({
  name = "solarpunk-grass-pavers",
  art = "grass-pavers",
  mask = "garden-floor-edge-mask",
  layer = 21,
  map_color = {74, 78, 56},
  order = "d[grass-pavers]",
  walking_speed = 1.4,
  vehicle_friction = 1.0,
  absorbs = grass / 2,
  recipe = {energy = 1, count = 10, enabled = false,
            ingredients = {item("concrete", 10), item("solarpunk-garden-grass", 10)}},
})

-- Hexagon pavers: plain concrete slabs with moss and short grass in the joints, as on old streets (Brazil's bloquete
-- sextavado, Poland's trylinka). Six sides leave no long straight joint, a road's weakest line. They roll better than
-- grass pavers. Edged with a concrete kerb.
paved({
  name = "solarpunk-hexagon-pavers",
  art = "hexagon-pavers",
  mask = "garden-floor-edge-mask",
  layer = 32,
  map_color = {92, 91, 75},
  order = "d[hexagon-pavers]",
  walking_speed = 1.4,
  vehicle_friction = 0.9,
  recipe = {energy = 1, count = 10, enabled = false,
            ingredients = {item("concrete", 10), item("solarpunk-garden-grass", 1)}},
})

-- Overgrown concrete: concrete with mould in its seams, cracks, and moss and grass coming up through
-- them. The tile is vanilla concrete's own material with the art's decals scattered over it; it merges
-- with concrete, so it is the same floor wherever the two meet, with concrete's kerb toward other ground.
-- The moss cleans a little air.
local concrete, refined = data.raw.tile["concrete"], data.raw.tile["refined-concrete"]
path_tile({
  name = "solarpunk-overgrown-concrete",
  art = "overgrown-concrete",
  peer = "concrete",
  over = "concrete",
  layer = 14,
  map_color = {60, 63, 52},
  order = "e[overgrown-concrete]",
  decals = 900,
  walking_speed = concrete.walking_speed_modifier,
  vehicle_friction = concrete.vehicle_friction_modifier,
  absorbs = grass / 4,
  recipe = {energy = 1, count = 10, enabled = false,
            ingredients = {item("concrete", 10), item("solarpunk-garden-grass", 2)}},
})

-- Overgrown refined concrete: the same over refined concrete's material, a little less grown over.
path_tile({
  name = "solarpunk-overgrown-refined-concrete",
  art = "overgrown-refined-concrete",
  peer = "refined-concrete",
  over = "refined-concrete",
  layer = 18,
  map_color = {48, 50, 43},
  order = "f[overgrown-refined-concrete]",
  decals = 500,
  walking_speed = refined.walking_speed_modifier,
  vehicle_friction = refined.vehicle_friction_modifier,
  absorbs = grass / 8,
  recipe = {energy = 1, count = 10, enabled = false,
            ingredients = {item("refined-concrete", 10), item("solarpunk-garden-grass", 1)}},
})

return paved -- for the floor of another planet (compat/vulcanus.lua)
