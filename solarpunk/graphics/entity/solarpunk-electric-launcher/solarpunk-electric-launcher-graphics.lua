-- The electric launcher's sprites (factorio-art examples/electric-launcher) and how they play together.
--
-- A long arm takes a parcel out of the loader and whirls it round, faster and faster, for as long as the parcel is made. Then the shutter slides off the chute and the arm
-- whirls on until a ship calls; the claw lets go, the parcel flies up the chute, and the empty arm slows down to its rest. No script: all of it hangs on what a silo shows and when.
--
-- While a parcel is made, the visual states play over everything else: `load`, then EVERY states in each of the speeds, then `full` round and round until it is done, and `hold`,
-- which covers the silo's arms on their way. Without power they go back one by one, so the arm coasts down; `unload` lays the parcel back.
-- While a parcel waits, the silo's arms stand at their last picture, which is empty: through it one sees the whirling arm that is always drawn under them.
-- The silo's arms go back from there to their first picture while the parcel flies: these pictures are the empty arm that stops. The first one is the arm at rest.
-- The silo's doors are the shutter. They open by themselves when the parcel is done and shut after the throw.

local path = "__solarpunk__/graphics/entity/solarpunk-electric-launcher/solarpunk-electric-launcher-"
local STOPS, LOAD = 30, 12 -- pictures of `stop` and of `load`

-- Seconds for a turn at normal quality and full power: STATE / 60 / turns. Each state is a whole number of turns, so that the next one begins where it ends, with the arm at rest over the loader.
-- `air`: the name its sounds hang on.
local STATE, PACE, EVERY = 120, 0.1, 3 -- a state lasts STATE / PACE ticks
local SPEEDS = {
  {air = "air-1", turns = 5, sheet = "turn-a"},  -- 4.0 s
  {air = "air-2", turns = 7, sheet = "turn-a"},  -- 2.9 s
  {air = "air-3", turns = 10, sheet = "turn-a"}, -- 2.0 s
  {air = "air-4", turns = 14, sheet = "turn-b"}, -- 1.4 s
  {air = "air-5", turns = 18, sheet = "turn-b"}, -- 1.1 s
  {air = "air-6", turns = 22, sheet = "turn-c"}, -- 0.9 s
  {air = "air-7", turns = 26, sheet = "turn-c"}, -- 0.77 s
  {air = "air-8", turns = 30, sheet = "turn-d"}, -- 0.67 s
}
local FULL = SPEEDS[#SPEEDS]

-- One sheet, or one picture of it (`frame`, from 1), with what its numbers say.
local function sheet(file, extra)
  local numbers = require(path .. file)
  local t = {filename = path .. file .. ".png", width = numbers.width, height = numbers.height, shift = numbers.shift, line_length = numbers.line_length, scale = numbers.scale, priority = "high"}
  for k, v in pairs(extra or {}) do t[k] = v end
  if t.frame then t.x, t.y, t.frame, t.line_length = (t.frame - 1) % numbers.line_length * numbers.width, math.floor((t.frame - 1) / numbers.line_length) * numbers.height, nil, nil end
  return t
end
local function pictures(file, extra)
  local t = sheet(file, extra)
  t.frame_count = require(path .. file).frame_count
  t.allow_forced_downscale = true -- as vanilla's big animations: weak GPUs may halve them
  return t
end
local function whirl(speed, per_tick) -- `per_tick`: how much of a state goes by in a tick
  local count = require(path .. speed.sheet).frame_count
  return pictures(speed.sheet, {animation_speed = count * speed.turns / STATE * (per_tick or 1)})
end

local states = {{name = "still", duration = 1, next_active = "load", next_inactive = "still"}}
local function state(name, duration, active, inactive) states[#states + 1] = {name = name, duration = duration, next_active = active, next_inactive = inactive} end
state("load", 8, "air-1-1", "unload")
state("unload", 8, "still", "still")
local covered, shown = {"load", "unload"}, {} -- states with the floor drawn anew, so that nothing below shows
local before = "unload"
for i, speed in ipairs(SPEEDS) do
  shown[i] = {}
  for k = 1, EVERY do
    local name = speed.air .. "-" .. k
    local next = k < EVERY and speed.air .. "-" .. k + 1 or SPEEDS[i + 1] and SPEEDS[i + 1].air .. "-1" or "full"
    state(name, STATE, next, before)
    before = name
    covered[#covered + 1], shown[i][k] = name, name
  end
end
state("full", STATE / FULL.turns, "full", "hold") -- one turn
state("hold", 6 * STATE / FULL.turns, "still", "still")

return function(launcher, parcel, remnants)
  local views = {
    -- always there, under the silo's arms: what one sees while a parcel waits
    {name = FULL.air, animation = whirl(FULL, PACE), always_draw = true, constant_speed = true, secondary_draw_order = 1},
    {animation = sheet("floor", {frame = 1}), draw_in_states = covered, always_draw = true, secondary_draw_order = 100},
    {animation = sheet("floor", {frame = 1}), draw_in_states = {"full", "hold"}, always_draw = true, secondary_draw_order = 100},
    {animation = sheet("stop", {frame = STOPS}), draw_in_states = {"load", "unload"}, always_draw = true, secondary_draw_order = 101},
    {name = "load", animation = pictures("load", {animation_speed = LOAD / 8}), draw_in_states = {"load"}, always_draw = true, secondary_draw_order = 102},
    {animation = pictures("load", {animation_speed = LOAD / 8, run_mode = "backward"}), draw_in_states = {"unload"}, always_draw = true, secondary_draw_order = 102},
    {name = FULL.air, animation = whirl(FULL), draw_in_states = {"full", "hold"}, always_draw = true, secondary_draw_order = 101},
  }
  for i, speed in ipairs(SPEEDS) do views[#views + 1] = {name = speed.air, animation = whirl(speed), draw_in_states = shown[i], always_draw = true, secondary_draw_order = 101} end
  launcher.graphics_set = {
    animation_progress = PACE,
    states = states,
    working_visualisations = views,
  }
  launcher.perceived_performance = {minimum = 0.25, maximum = 2.5} -- a legendary one is 2.5 times as fast; without power the arm coasts on at a quarter

  for _, slot in ipairs({"base_night_sprite", "hole_light_sprite", "rocket_shadow_overlay_sprite", "rocket_glow_overlay_sprite", "door_front_sprite", "base_front_sprite", "red_lights_back_sprites", "red_lights_front_sprites",
                         "satellite_animation", "satellite_shadow_animation", "arm_03_front_animation", "robot_door", "working_sound", "base_light", "base_engine_light"}) do launcher[slot] = nil end
  launcher.shadow_sprite = sheet("shadow", {draw_as_shadow = true})
  launcher.hole_sprite = {layers = {sheet("floor", {frame = 1}), sheet("chute")}}
  launcher.base_day_sprite = sheet("base")
  launcher.door_back_sprite = sheet("leaf")
  launcher.door_back_open_offset, launcher.door_front_open_offset = {-0.92, 0}, {0, 0}

  launcher.base_front_frozen, launcher.hole_frozen, launcher.door_back_frozen = sheet("frozen"), sheet("chute-frozen"), sheet("leaf-frozen")
  launcher.base_frozen, launcher.door_front_frozen = nil, nil
  launcher.water_reflection = -- from the mod's art/reflection.py
  {
    pictures = {filename = path .. "reflection.png", priority = "extra-high", width = 52, height = 64, shift = {-0.156, 4.531}, variation_count = 1, scale = 5},
    rotate = false,
    orientation_to_variation = false,
  }
  launcher.circuit_connector = require("__solarpunk__/prototypes/circuit-wires"){26, 92, 78, 6} -- on the box in front, at the right
  launcher.hole_clipping_box = {{-3.5, -8}, {3.5, 3.5}}

  -- the silo's arms, 32 pictures: at rest, then the stop backwards, then nothing
  local still, back = {}, {}
  for f = 1, 32 do still[f], back[f] = f < 32 and 1 or 2, f == 1 and STOPS or 32 - f end
  launcher.arm_01_back_animation = pictures("floor", {frame_sequence = still, animation_speed = 0.3})
  back[32] = STOPS + 1
  launcher.arm_02_right_animation = pictures("stop", {frame_sequence = back, animation_speed = 0.3})

  -- The parcel. It is drawn only once it moves: as long as it waits, the arm has it. The slots that the silo's light and smoke use fade in with the way they have gone.
  parcel.rocket_sprite, parcel.rocket_shadow_sprite = nil, nil
  parcel.rocket_glare_overlay_sprite = sheet("parcel", {shift = util.add_shift(require(path .. "parcel").shift, {2.8, 0.566})}) -- from where the claw lets go
  parcel.rocket_initial_offset, parcel.rocket_rise_offset, parcel.rocket_launch_offset = {0, 0}, {0, 0}, {0, -256}
  parcel.effects_fade_in_start_distance, parcel.effects_fade_in_end_distance = 0.1, 0.5

  remnants.animation = sheet("remnants", {direction_count = 1})
end
