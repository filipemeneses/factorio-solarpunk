-- What the player grows on Gleba of what its farms leave over (loaded only with Space Age): a garden that lives on spores, a small lamp of
-- glowing mushrooms, and an arch of living roots. They are there for the look of the place. They touch no spoilage, spores, nutrients or
-- pentapods. The one thing of ours that handles nutrients and spoilage is the feeding mycelium (feeding-mycelium.lua), and it changes no rule of theirs either.
--
-- Art: factorio-art, examples/spore-garden, examples/mycelium-lamp and examples/root-arch.
local graphics = "__solarpunk__/graphics/"

local function item(name, amount) return {type = "item", name = name, amount = amount} end
local function copy(v) return v and table.deepcopy(v) end

-- Spore garden ------------------------------------------------------------------------------------

-- Three tiers that grow into each other (scripts/garden-growth.lua): threads of mycelium on dark ground, moss, and moss with glowing mushrooms.
-- They take in exactly the spores that the ground under them did, and the glow is a picture of the tile's own: no lamp and no script.
local peer, landfill, landfill_item = data.raw.tile["midland-turquoise-bark"], data.raw.tile["landfill"], data.raw.item["landfill"]

-- Gleba's dry ground, and what players filled in. Not the soils that its two crops need, nor its swamps.
local ground = {"landfill"}
for name, tile in pairs(data.raw.tile) do
  if tile.subgroup == "gleba-tiles" and (name:find("^midland%-") or name:find("^highland%-") or name:find("^lowland%-") or name == "pit-rock") then
    ground[#ground + 1] = name
  end
end
table.sort(ground)

local TIERS =
{
  {name = "solarpunk-spore-garden", art = "spore-garden", layer = 96, map_color = {96, 86, 74}},
  {name = "solarpunk-moss-garden", art = "moss-garden", layer = 97, map_color = {66, 84, 42}},
  {name = "solarpunk-mushroom-garden", art = "mushroom-garden", layer = 98, map_color = {84, 108, 66}, light = true},
}
-- One picture of 24 by 24 tiles, laid by the map's own coordinates: no tile has a rim, and a hill of threads, moss or mushrooms stays on its spot as its tile grows.
local PATCH = 24
local function patch(file) return {picture = graphics .. "terrain/" .. file .. ".png", count = 1, line_length = 1, scale = 0.5} end

local function layout(file)
  local function at(y, count) return {spritesheet = graphics .. "terrain/" .. file .. ".png", count = count, x = 0, y = y, scale = 0.5} end
  return {inner_corner = at(0, 8), outer_corner = at(256, 8), side = at(512, 16), u_transition = at(768, 4), o_transition = at(1024, 4)}
end

-- Toward other ground the garden runs a little into the tile beside it, and goes straight at 45 degrees along a slanted side; there lie crumbs of its compost, and threads that feel their way out.
local function edge() return {mask_layout = layout("spore-garden-edge-mask"), overlay_layout = layout("spore-garden-edge")} end

-- Toward threads the moss thins out over half a tile. The tier with mushrooms has the same moss as the one before it, so nothing lies between those two (an empty mask).
local function onward(to, mask) return {to_tiles = {to}, transition_group = 0, mask_layout = layout(mask), overlay_enabled = false, background_enabled = false} end
local ONWARD =
{
  {},
  {onward("solarpunk-spore-garden", "spore-garden-moss-mask")},
  {onward("solarpunk-spore-garden", "spore-garden-moss-mask"), onward("solarpunk-moss-garden", "garden-floor-mask")},
}

for i, tier in ipairs(TIERS) do
  local transitions = copy(peer.transitions) or {}
  for _, one in pairs(transitions) do
    if one.effect_map_layout then -- toward water: the garden's own bank of damp compost instead of the peer's bark, under the same waves
      one.spritesheet, one.layout, one.mask_layout, one.overlay_layout = nil, nil, layout("spore-garden-edge-mask"), layout("spore-garden-shore")
    end
  end
  for _, one in ipairs(ONWARD[i]) do transitions[#transitions + 1] = one end
  local name, icon = tier.name, graphics .. "icons/" .. tier.art .. ".png"
  data:extend({
    {
      type = "tile",
      name = name,
      order = "c[land-tiles]-s[solarpunk]-" .. i,
      subgroup = "gleba-tiles",
      collision_mask = copy(peer.collision_mask),
      layer = tier.layer,
      sprite_usage_surface = "gleba",
      variants =
      {
        material_background = patch(tier.art),
        material_light = tier.light and patch(tier.art .. "-light") or nil,
        material_texture_width_in_tiles = PATCH,
        material_texture_height_in_tiles = PATCH,
        transition = edge(),
      },
      transitions = transitions,
      transitions_between_transitions = copy(peer.transitions_between_transitions),
      walking_sound = copy((i == 1 and peer or data.raw.tile["grass-1"]).walking_sound), -- moss is as soft underfoot as a lawn
      landing_steps_sound = copy(peer.landing_steps_sound),
      driving_sound = copy(peer.driving_sound),
      ambient_sounds = copy(peer.ambient_sounds),
      map_color = tier.map_color,
      scorch_mark_color = copy(peer.scorch_mark_color),
      absorptions_per_second = copy(peer.absorptions_per_second),
      walking_speed_modifier = peer.walking_speed_modifier,
      vehicle_friction_modifier = peer.vehicle_friction_modifier,
      trigger_effect = copy(peer.trigger_effect),
      minable = {mining_time = 0.1, result = name},
      mined_sound = copy(landfill.mined_sound),
      build_sound = copy(landfill.build_sound),
    },
    {
      type = "item",
      name = name,
      icon = icon,
      icon_size = 64,
      flags = i > 1 and {"always-show"} or nil, -- only the first has a recipe: the game would leave the others out of filters and requests
      subgroup = "terrain",
      order = "c[landfill]-s[solarpunk]-g[gleba]-" .. i, -- after the gardens of Nauvis
      inventory_move_sound = copy(landfill_item.inventory_move_sound),
      pick_sound = copy(landfill_item.pick_sound),
      drop_sound = copy(landfill_item.drop_sound),
      stack_size = 100,
      default_import_location = "gleba",
      place_as_tile = {result = name, condition_size = 1, condition = {layers = {water_tile = true}}, tile_condition = ground},
    },
  })
end
data:extend({{
  type = "recipe",
  name = "solarpunk-spore-garden",
  enabled = false, -- opened by a step: prototypes/steps.lua
  energy_required = 2,
  ingredients = {item("spoilage", 10), item("jelly", 2)},
  results = {item("solarpunk-spore-garden", 10)},
}})

-- Mycelium lamp -----------------------------------------------------------------------------------

-- Glowing mushrooms under a bell of jelly that dried on two iron hoops. It shines day and night without power, and as they live in their own air, on
-- every planet. Dimmer and colder than the beeswax lantern: it marks a way, and lights no workplace. Its light is the green of real fungi, 520 to 530 nm.
local name = "solarpunk-mycelium-lamp"
local path = graphics .. "entity/" .. name .. "/"
local icon = graphics .. "icons/mycelium-lamp.png"

local lamp = copy(data.raw["lamp"]["small-lamp"])
lamp.name = name
lamp.icon, lamp.icon_size, lamp.icons = icon, 64, nil
lamp.minable = {mining_time = 0.1, result = name}
lamp.next_upgrade = nil
lamp.max_health = 60
lamp.corpse = name .. "-remnants"
lamp.impact_category = "metal"
lamp.energy_source = {type = "void"}
lamp.heating_energy = nil
lamp.always_on = true
lamp.circuit_connector, lamp.circuit_wire_max_distance = nil, 0 -- nothing to wire
lamp.light = {intensity = 0.4, size = 14, color = {0.42, 1, 0.6}}
lamp.light_when_colored = lamp.light
lamp.water_reflection = nil
lamp.surface_conditions = {{property = "pressure", min = 10}}
lamp.picture_on = nil -- all of it is in picture_off, by night in its own light
local pictures, broken = require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-graphics")(path)
for key, value in pairs(pictures) do lamp[key] = value end

local remnants = copy(data.raw["corpse"]["small-remnants"])
remnants.name = name .. "-remnants"
remnants.localised_name = {"remnant-name", {"entity-name." .. name}} -- the game's own words
remnants.icon, remnants.icon_size, remnants.icons = icon, 64, nil
remnants.order = remnants.order .. "-s[" .. name .. "]"
remnants.hidden_in_factoriopedia = true
remnants.selection_box = {{-0.5, -0.5}, {0.5, 0.5}}
remnants.animation = broken

local lamp_item = copy(data.raw["item"]["small-lamp"])
lamp_item.name = name
lamp_item.icon, lamp_item.icon_size, lamp_item.icons = icon, 64, nil
lamp_item.order = "a[light]-d[" .. name .. "]"
lamp_item.place_result = name

data:extend({
  lamp,
  remnants,
  lamp_item,
  {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = 4,
    ingredients = {item("spoilage", 10), item("jelly", 4), item("iron-stick", 4)},
    results = {item(name, 8)},
  },
})

-- Root arch ---------------------------------------------------------------------------------------

-- Living roots led over a path, after the root bridges of Meghalaya, 4 x 1 tiles with a way 2 tiles wide through it. It begins as two bent canes with a few
-- threads and closes over an hour (scripts/root-arch.lua), a prototype for each stage. As the hedge arch, it stops nobody itself: hidden legs do. Over a path from
-- west to east, the southern leg also draws the crown again, so that the game draws it over whoever is under the arch, and the northern one draws its own foot, which
-- people pass in front of.
local STAGES = require("prototypes.base.root-arch-stages")
name = STAGES.names[1]
path = graphics .. "entity/" .. name .. "/"
icon = graphics .. "icons/root-arch.png"
local gfx = require("__solarpunk__/graphics/entity/" .. name .. "/" .. name .. "-graphics")
local tree, wood = data.raw["plant"]["jellystem"], data.raw["item"]["wood"]

local function picture(key, up)
  local sprite = {filename = path .. key .. ".png", scale = 0.5, draw_as_shadow = key:find("%-shadow$") ~= nil}
  for k, v in pairs(gfx[key]) do sprite[k] = v end
  if up then sprite.shift = {sprite.shift[1], sprite.shift[2] - up} end
  return sprite
end

for stage, arch in ipairs(STAGES.names) do
  local function look(way) return {layers = {picture(stage .. "-" .. way .. "-shadow"), picture(stage .. "-" .. way)}} end
  local across, along, again = look("ew"), look("ns"), look("south") -- again: another plant for whoever turns the arch twice, so that a row need not repeat
  data:extend({{
    type = "simple-entity-with-owner",
    name = arch,
    localised_name = {"entity-name." .. name},
    localised_description = {"entity-description." .. name},
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "player-creation"},
    minable = {mining_time = 0.2, result = name},
    placeable_by = {item = name, count = 1},
    hidden_in_factoriopedia = stage > 1,
    fast_replaceable_group = name,
    max_health = 100,
    corpse = name .. "-remnants",
    dying_trigger_effect = copy(tree.dying_trigger_effect),
    damaged_trigger_effect = copy(tree.damaged_trigger_effect),
    mined_sound = copy(tree.mined_sound),
    impact_category = "tree",
    collision_box = {{-1.9, -0.35}, {1.9, 0.35}},
    -- Nothing can be built on it, but it lacks the layers that stop characters, cars and animals.
    collision_mask = {layers = {object = true, water_tile = true, meltable = true}},
    selection_box = {{-2, -0.5}, {2, 0.5}},
    drawing_box_vertical_extension = 2,
    render_layer = "object",
    picture = {north = across, east = along, south = again, west = along},
    surface_conditions = {{property = "pressure", min = 2000, max = 2000}},
    custom_tooltip_fields = stage == 1 and {{name = {"solarpunk.takes"}, value = {"solarpunk.minutes", tostring(STAGES.seconds[#STAGES.seconds] / 60)}}} or nil,
  }})
  for _, side in pairs({"leg", "south", "north"}) do
    if side ~= "leg" or stage == 1 then
      data:extend({{
        type = "simple-entity-with-owner",
        name = side == "leg" and name .. "-leg" or arch .. "-leg-" .. side,
        localised_name = {"entity-name." .. name},
        icon = icon,
        icon_size = 64,
        flags =
        {
          "placeable-neutral", "not-on-map", "not-blueprintable", "not-deconstructable", "not-repairable", "not-upgradable", "not-in-kill-statistics",
        },
        hidden = true,
        hidden_in_factoriopedia = true,
        selectable_in_game = false,
        max_health = 150,
        healing_per_tick = 0.1,
        collision_box = {{-0.35, -0.35}, {0.35, 0.35}},
        collision_mask = {layers = {player = true}}, -- stops characters, vehicles and animals, and lets a better arch be built over this one
        selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
        impact_category = "tree",
        render_layer = "object",
        picture = side == "south" and picture(stage .. "-ns-crown", 1.5) or side == "north" and picture(stage .. "-ns-foot", -1.5)
          or {filename = "__core__/graphics/empty.png", size = 1},
      }})
    end
  end
end

local wreck = picture("wreck") -- with its own shadow in it: the game would draw a shadow of its own over the wreck
wreck.direction_count, wreck.line_length = 4, 4
data:extend({
  {
    type = "corpse",
    name = name .. "-remnants",
    localised_name = {"remnant-name", {"entity-name." .. name}}, -- the game's own words
    icon = icon,
    icon_size = 64,
    flags = {"placeable-neutral", "not-on-map"},
    subgroup = data.raw["corpse"]["wall-remnants"].subgroup,
    order = data.raw["corpse"]["wall-remnants"].order .. "-s[" .. name .. "]",
    hidden_in_factoriopedia = true,
    selectable_in_game = false,
    selection_box = {{-2, -0.5}, {2, 0.5}},
    tile_width = 4,
    tile_height = 1,
    time_before_removed = 60 * 60 * 15,
    final_render_layer = "remnants",
    animation = wreck,
  },
  {
    type = "item",
    name = name,
    icon = icon,
    icon_size = 64,
    subgroup = "terrain",
    order = "c[landfill]-w[solarpunk-hedge]-b[root-arch]", -- after the hedge arch
    inventory_move_sound = wood.inventory_move_sound,
    pick_sound = wood.pick_sound,
    drop_sound = wood.drop_sound,
    place_result = name,
    stack_size = 50,
    default_import_location = "gleba",
  },
  {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = 2,
    ingredients = {item("jellynut-seed", 4), item("spoilage", 20)},
    results = {item(name, 1)},
  },
})
