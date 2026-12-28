-- How the engineer looks in the beetle suit: standing, running, digging, flying and fallen.
local SHEETS = require("prototypes.compat.beetle-suit-sprites")
local PATH = "__solarpunk__/graphics/entity/solarpunk-beetle-suit/"
local SPARK = "solarpunk-beetle-suit-spark"

-- One layer of an animation. `extra` overrides what the sheet says; without directions it is the fallen suit.
local function layer(name, directions, extra)
  local sheet = SHEETS[name]
  local out =
  {
    width = sheet.width, height = sheet.height, shift = {sheet.x, sheet.y}, scale = 0.5,
    frame_count = sheet.frame_count, line_length = sheet.line_length, direction_count = directions, usage = "player",
    -- Packed as 4x4 pieces: the empty space around him stays out of video memory. Shadows stay whole. Renai Transportation copies every
    -- character and puts one empty pixel in place of its shadows, and the game doesn't start if it has to cut that into pieces.
    dice = not extra.draw_as_shadow and 4 or nil,
  }
  if sheet.files == 1 then
    out.filename = PATH .. name .. ".png"
  else
    out.filenames, out.lines_per_file = {}, sheet.lines_per_file
    for i = 1, sheet.files do out.filenames[i] = PATH .. name .. "-" .. i .. ".png" end
  end
  for key, value in pairs(extra) do out[key] = value end
  return out
end

-- Body, the player's paint, shadow and lights. `common` goes to all of them.
local function man(name, directions, common, lights)
  local function with(own)
    for key, value in pairs(common) do if own[key] == nil then own[key] = value end end
    return own
  end
  local layers =
  {
    layer(name .. "-main", directions, with{}),
    layer(name .. "-mask", directions, with{apply_runtime_tint = true}),
    layer(name .. "-shadow", directions, with{draw_as_shadow = true}),
  }
  if SHEETS[name .. "-glow"] then
    local own = {draw_as_light = true, blend_mode = "additive"}
    for key, value in pairs(lights or {}) do own[key] = value end
    layers[4] = layer(name .. "-glow", directions, lights and own or with(own))
  end
  return {layers = layers}
end

-- What he throws on the ground in flight: amber light, and air that ripples. The same in all eight directions.
local function add_downwash(animation, prefix, common)
  local function around(name, extra)
    local sheet = SHEETS[prefix .. name]
    extra.filenames, extra.lines_per_file = {}, sheet.lines_per_file
    for i = 1, 8 do extra.filenames[i] = PATH .. prefix .. name .. ".png" end
    extra.scale = extra.scale or 1
    for key, value in pairs(common) do extra[key] = value end
    local out = layer(prefix .. name, 8, extra)
    out.filename = nil
    return out
  end
  table.insert(animation.layers, 1, around("ripple", {scale = 0.5}))
  table.insert(animation.layers, 1, around("shine", {draw_as_glow = true, blend_mode = "additive"}))
  table.insert(animation.layers, around("light", {draw_as_light = true, blend_mode = "additive"}))
  return animation
end

local BREATH, BACKWARDS = {1, 2, 3, 4, 5, 6, 6, 5, 4, 3, 2, 1}, {}
local idle_sequence = {}
for _ = 1, 3 do for _, frame in ipairs(BREATH) do table.insert(idle_sequence, frame) end end
for _, frame in ipairs({7, 8, 9, 10, 10, 10, 10, 11, 12, 13, 14, 14, 14, 14, 15, 16}) do table.insert(idle_sequence, frame) end -- a look right, then left
for frame = 24, 1, -1 do table.insert(BACKWARDS, frame) end
-- His body has 5 pictures in the air and his lights 20. Not `repeat_count`: with `dice` the game draws only the first round.
local HOVER = {}
for _ = 1, 4 do for frame = 1, 5 do table.insert(HOVER, frame) end end

local function animations(name)
  local rise, sink = {animation_speed = 0.6}, {animation_speed = 0.6, frame_sequence = BACKWARDS}
  return
  {
    armors = {name},
    idle = man("idle", 8, {animation_speed = 0.12, frame_sequence = idle_sequence}),
    idle_with_gun = man("idle-gun", 8, {animation_speed = 0.12, frame_sequence = BREATH}),
    running = man("run", 8, {animation_speed = 0.37}), -- a frame for every 0.13 tiles, so his feet do not slide
    running_with_gun = man("run-gun", 40, {animation_speed = 0.37}),
    mining_with_tool = man("mining", 8, {animation_speed = 0.9}),
    mining_with_tool_particles_animation_positions = {19},
    take_off = add_downwash(man("take-off", 8, rise), "rise-", rise),
    landing = add_downwash(man("take-off", 8, sink), "rise-", sink),
    idle_with_gun_in_air = add_downwash(man("air", 8, {animation_speed = 0.2, frame_sequence = HOVER}, {animation_speed = 0.2}), "", {animation_speed = 0.2}),
    smoke_in_air = -- fireflies in place of the mech's exhaust
    {
      {
        name = SPARK, frequency = 1, position = {0, 0.1}, deviation = {0.7, 0.4}, height = 0.4, height_deviation = 0.3,
        starting_vertical_speed = 0.006, starting_vertical_speed_deviation = 0.008,
      },
    },
    smoke_cycles_per_tick = 0.09,
    extra_smoke_cycles_per_tile = 0.2,
  }
end

local spark = {filename = PATH .. "spark.png", size = 16, scale = 0.5, frame_count = 1}
local lit = table.deepcopy(spark)
lit.draw_as_light, lit.blend_mode = true, "additive"

return function(name)
  data:extend({
    {
      type = "trivial-smoke", name = SPARK, animation = spark, glow_animation = lit, color = {1, 1, 1, 1},
      duration = 110, fade_in_duration = 4, fade_away_duration = 60, glow_fade_away_duration = 60, spread_duration = 100,
      start_scale = 1, end_scale = 0.45, movement_slow_down_factor = 0.985, affected_by_wind = false, show_when_smoke_off = true, cyclic = true,
    },
  })
  -- Every character that can wear the mech armor, other mods' too.
  for _, character in pairs(data.raw["character"]) do
    for _, animation in pairs(character.animations or {}) do
      local mech = false
      for _, armor in pairs(animation.armors or {}) do mech = mech or armor == "mech-armor" end
      if mech then table.insert(character.animations, animations(name)) break end
    end
  end
  for _, corpse in pairs(data.raw["character-corpse"]) do
    if corpse.armor_picture_mapping and corpse.pictures and corpse.armor_picture_mapping["mech-armor"] then
      table.insert(corpse.pictures, man("corpse", nil, {animation_speed = 1}))
      corpse.armor_picture_mapping[name] = #corpse.pictures
    end
  end
end
