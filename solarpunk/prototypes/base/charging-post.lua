-- Charging post: a medium electric pole that also charges solar locomotives. One that stands with a
-- socket inside the post's supply area gets its cable (scripts/solar-locomotive.lua).
--
-- A pole has no energy source of its own, so a hidden interface on the same spot draws the power:
-- its buffer refills from the network, and the script moves what is in it to the train.
-- With no train the buffer stays full and nothing is drawn.
--
-- This file gives a function that makes such a post, for the quick one of Fulgora as well (compat/quick-charging-post.lua):
--   name        of the post, its item, its pictures and its sprites
--   icon, sound the start of the names of its icon and its sounds; hum: of the charging's, if it has its own
--   power       it takes from the network while it charges
--   buffer      holds more than the script takes at once, every 10 ticks, so it never runs full while charging
--   wires       the insulators, and where their shadows fall (tiles, y down)
--   reflection  size and shift of its reflection in water, from art/reflection.py
--   volumes     of the charging, and of the plug that goes in and out
--
-- Art: factorio-art examples/charging-post (finish.py).

local function charging_post(spec)
  local name = spec.name
  local dir = "__solarpunk__/graphics/entity/" .. name .. "/" .. name
  local gfx = require(dir .. "-graphics")
  local icon = "__solarpunk__/graphics/icons/" .. spec.icon .. ".png"

  local function picture(kind, extra)
    local sheet = table.deepcopy(gfx[kind])
    sheet.line_length = nil
    sheet.filename = dir .. "-" .. kind .. ".png"
    sheet.scale = 0.5
    for k, v in pairs(extra or {}) do sheet[k] = v end
    return sheet
  end

  local post = table.deepcopy(data.raw["electric-pole"]["medium-electric-pole"])
  post.name = name
  post.icon = icon
  post.icon_size = 64
  post.icons = nil
  post.minable = {mining_time = 0.2, result = name}
  post.corpse = name .. "-remnants"
  post.next_upgrade = nil
  post.fast_replaceable_group = nil
  post.water_reflection =
  {
    pictures =
    {
      filename = dir .. "-reflection.png", priority = "extra-high", variation_count = 1,
      width = spec.reflection.width, height = spec.reflection.height, shift = spec.reflection.shift, scale = 5,
    },
    rotate = false,
    orientation_to_variation = false,
  }
  post.drawing_box_vertical_extension = 2
  post.pictures =
  {
    layers =
    {
      picture("base", {direction_count = 1, priority = "extra-high"}),
      picture("shadow", {direction_count = 1, draw_as_shadow = true}),
    },
  }
  post.connection_points = {spec.wires}

  local remnants = table.deepcopy(data.raw["corpse"]["medium-electric-pole-remnants"])
  remnants.name = name .. "-remnants"
  remnants.localised_name = {"entity-name." .. remnants.name} -- the copy carries the vanilla pole's
  remnants.icon = icon
  remnants.icon_size = 64
  remnants.icons = nil
  remnants.order = remnants.order .. "-t[" .. name .. "]"
  local wreck = require(dir .. "-remnants-graphics")
  wreck.filename = dir .. "-remnants.png"
  wreck.line_length = 1
  wreck.direction_count = 1
  wreck.scale = 0.5
  remnants.animation = make_rotated_animation_variations_from_sheet(4, wreck) -- the game picks one
  remnants.animation_overlay = nil -- vanilla's standing broken pole; ours is all on one sheet

  local power =
  {
    type = "electric-energy-interface",
    name = name .. "-power",
    localised_name = {"entity-name." .. name},
    icon = icon,
    icon_size = 64,
    hidden = true,
    hidden_in_factoriopedia = true,
    flags = {"placeable-off-grid", "not-on-map", "not-blueprintable", "not-deconstructable", "not-repairable", "hide-alt-info"},
    selectable_in_game = false,
    max_health = 100,
    collision_box = {{-0.1, -0.1}, {0.1, 0.1}},
    collision_mask = {layers = {}},
    energy_source =
    {
      type = "electric",
      usage_priority = "secondary-input",
      buffer_capacity = spec.buffer,
      input_flow_limit = spec.power,
      output_flow_limit = "0W",
    },
    energy_usage = "0W",
  }

  -- The hum of charging and the sparks at the insulators. The interface is always on, so they would never
  -- stop; this stands on the post only while power flows to a train. The engine plays both.
  local sparks
  if gfx.sparks then
    sparks = picture("sparks", {frame_count = 24, animation_speed = 0.5, blend_mode = "additive", draw_as_glow = true})
    sparks.line_length = gfx.sparks.line_length
  else -- it has a claw, which the script draws: up, and at work, and the light of its cans while it rests
    sparks = {filename = "__core__/graphics/empty.png", size = 1}
    local strikes = {}
    for i, extra in ipairs({{}, {blend_mode = "additive", draw_as_glow = true}}) do
      strikes[i] = picture("working-" .. i, extra)
      strikes[i].frame_count, strikes[i].animation_speed, strikes[i].line_length = 30, 0.5, gfx["working-" .. i].line_length
    end
    data:extend({picture("ready", {type = "sprite", name = name .. "-ready"}), picture("lit", {type = "sprite", name = name .. "-lit", blend_mode = "additive", draw_as_glow = true}), {type = "animation", name = name .. "-working", layers = strikes}})
  end

  local hum =
  {
    type = "simple-entity",
    name = name .. "-hum",
    localised_name = {"entity-name." .. name},
    icon = icon,
    icon_size = 64,
    hidden = true,
    hidden_in_factoriopedia = true,
    flags = {"placeable-off-grid", "not-on-map", "not-blueprintable", "not-deconstructable", "not-repairable", "hide-alt-info"},
    selectable_in_game = false,
    collision_box = {{-0.1, -0.1}, {0.1, 0.1}},
    collision_mask = {layers = {}},
    animations = sparks,
    secondary_draw_order = 1, -- over the post, which stands on the same spot
    working_sound =
    {
      sound = {filename = "__solarpunk__/sound/" .. (spec.hum or spec.sound) .. "-charging.ogg", volume = spec.volumes.charging, audible_distance_modifier = 0.5},
      fade_in_ticks = 20,
      fade_out_ticks = 20,
      max_sounds_per_prototype = 3,
    },
  }

  local function click(kind)
    return
    {
      type = "sound",
      name = name .. "-" .. kind,
      category = "environment",
      filename = "__solarpunk__/sound/" .. spec.sound .. "-" .. kind .. ".ogg",
      volume = spec.volumes[kind],
      audible_distance_modifier = 0.6,
      aggregation = {max_count = 3, remove = true},
    }
  end

  local item = table.deepcopy(data.raw["item"]["medium-electric-pole"])
  item.name = name
  item.icon = icon
  item.icon_size = 64
  item.icons = nil
  item.place_result = name
  item.order = "a[energy]-b[medium-electric-pole]-t[" .. name .. "]"

  -- Script-drawn parts: the cable on its hook, and the gauge with 1 to 4 bars lit.
  data:extend({post, remnants, power, hum, item, click("plug"), click("unplug"), picture("cable", {type = "sprite", name = name .. "-cable"})})
  for i = 1, 4 do
    local sheet = gfx.gauge
    data:extend({picture("gauge", {
      type = "sprite", name = name .. "-gauge-" .. i, blend_mode = "additive", draw_as_glow = true, tint = {0.35, 0.9, 0.3},
      x = (i - 1) % sheet.line_length * sheet.width, y = math.floor((i - 1) / sheet.line_length) * sheet.height,
    })})
  end
end

local name = "solarpunk-charging-post"
charging_post
{
  name = name, icon = "charging-post", sound = "charging-post",
  power = "1MW", buffer = "200kJ",
  wires =
  {
    wire = {copper = {0.30, -2.227}, red = {-0.30, -2.227}, green = {-0.22, -2.05}},
    shadow = {copper = {2.70, -0.23}, red = {2.10, -0.23}, green = {2.10, -0.20}},
  },
  reflection = {width = 12, height = 24, shift = {0.000, 1.250}},
  volumes = {charging = 0.6, plug = 0.5, unplug = 0.5},
}

-- Recipe confirmed by the user (DESIGN.md).
data:extend({{
  type = "recipe",
  name = name,
  enabled = false,
  energy_required = 0.5,
  ingredients =
  {
    {type = "item", name = "medium-electric-pole", amount = 1},
    {type = "item", name = "plastic-bar", amount = 5},
    {type = "item", name = "copper-cable", amount = 10},
    {type = "item", name = "electronic-circuit", amount = 5},
  },
  results = {{type = "item", name = name, amount = 1}},
}})

return charging_post
