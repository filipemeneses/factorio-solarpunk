-- The electric launcher's sprites (factorio-art examples/electric-launcher) and how they play together.
--
-- A long arm takes a parcel out of the loader and whirls it round, faster and faster, for as long as the parcel is made. Then the shutter slides off the chute and the arm
-- whirls on until a ship calls; the claw lets go, the parcel flies up the chute, and the empty arm slows down to its rest. No script: all of it hangs on what a silo shows and when.
--
-- While a parcel is made, the visual states play over everything else: `load`, then some states in each of the speeds, then `full` round and round until it is done, and `hold`,
-- which covers the silo's arms on their way. Without power they go back speed by speed, so the arm coasts down; `unload` lays the parcel back.
-- While a parcel waits, the silo's arms stand at their last picture, which is empty: through it one sees the whirling arm that is always drawn under them.
-- The silo's arms go back from there to their first picture while the parcel flies: these pictures are the last third of a turn, up to the chute, and then the empty arm that stops. The first one is the arm at rest.
-- For that third the parcel is on its way already, but out of sight.
-- The silo's doors are the shutter. They open by themselves when the parcel is done and shut after the throw.

local path = "__solarpunk__/graphics/entity/solarpunk-electric-launcher/solarpunk-electric-launcher-"
local TURN = 48 -- pictures of a turn in `turn-d`; an empty one follows them
local HOLD = 5 -- turns that cover the silo's arms on their way up

-- The silo's arms: how many pictures of `stop` they show for one, two and three steps, as in pack_sheets.py, and before them how many steps with the parcel. A step is 1 / ARMS ticks.
local STOP, LAST, ARMS = {11, 24, 8}, 10, 0.78

-- How the arm gathers speed. A layer that belongs to a state shows its pictures evenly over that state, once, and its animation_speed counts for nothing: so what a state plays is
-- written out picture by picture. An animation has room for 255 of them and a machine for 32 states, which makes 5 minutes; after that the arm goes on at full speed until the parcel is done.
-- Vanilla's electromagnetic plant shows a new picture every 4 ticks. Here it is every 2 to 3.
-- `air`: what the names of its layers begin with, for the sounds; each layer needs a name of its own, or a loop is silent while the other one is drawn. `turns` in a state of `ticks`; a half turn is allowed, as long as the arm is back at the loader when the last state ends. `skip`: every second picture.
local PACE = 0.1 -- a state of duration 1 lasts 10 ticks
local SPEEDS = {
  {air = "air-1", sheet = "turn-a", turns = 2.5, ticks = 750, states = 6},          -- 5.0 s a turn
  {air = "air-2", sheet = "turn-b", turns = 3.5, ticks = 760, states = 5},          -- 3.6 s
  {air = "air-3", sheet = "turn-b", turns = 3.5, ticks = 570, states = 5},          -- 2.7 s
  {air = "air-4", sheet = "turn-c", turns = 5, ticks = 600, states = 4},            -- 2.0 s
  {air = "air-5", sheet = "turn-c", turns = 5, ticks = 450, states = 2},            -- 1.5 s
  {air = "air-6", sheet = "turn-d", turns = 10, ticks = 660, states = 3, skip = 2}, -- 1.1 s
  {air = "air-7", sheet = "turn-d", turns = 10, ticks = 510, states = 2, skip = 2}, -- 0.85 s
}
local FULL = {air = "air-8", sheet = "turn-d", ticks = 40} -- one turn, 0.67 s
local START = 30 -- the first pictures, in which the arm gets going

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
  t.frame_count = t.frame_count or require(path .. file).frame_count
  t.allow_forced_downscale = true -- as vanilla's big animations: weak GPUs may halve them
  return t
end
local function whirl(speed, turns, from, start) -- `from`: where the arm stands at first, in turns. `start`: it stands still at first
  local count, skip, played = speed.sheet == "turn-d" and TURN or require(path .. speed.sheet).frame_count, speed.skip or 1, {}
  if start then for k = 0, START - 1 do played[k + 1] = math.floor(k * k / START / 2 + from * count + 0.5) % count + 1 end end
  local gone = start and START / 2 or 0
  for k = gone, turns * count / skip - 1 do played[#played + 1] = (k * skip + from * count) % count + 1 end
  return pictures(speed.sheet, {frame_sequence = played})
end

local states = {{name = "still", duration = 1, next_active = "load", next_inactive = "still"}}
local function state(name, duration, active, inactive) states[#states + 1] = {name = name, duration = duration, next_active = active, next_inactive = inactive} end
state("load", 8, "air-1-1", "unload")
state("unload", 8, "still", "still")
local covered, whirls = {"load", "unload"}, {} -- covered: states with the floor drawn anew, so that nothing below shows
local angle, slower = 0, {[0] = "unload", [0.5] = "air-1-2"} -- where the arm stands, and the states of the speed before, by where they begin
for i, speed in ipairs(SPEEDS) do
  whirls[i] = {}
  local these = {}
  for k = 1, speed.states do
    local name, start = speed.air .. "-" .. k, i == 1 and k == 1
    local next = k < speed.states and speed.air .. "-" .. k + 1 or SPEEDS[i + 1] and SPEEDS[i + 1].air .. "-1" or "full"
    local stop = (angle + speed.turns) % 1
    -- Without power the arm slows down by a speed with each state, which takes a minute, and lays the parcel down at the end
    state(name, speed.ticks * PACE + (start and 5 or 0), next, slower[stop])
    these[angle] = name
    local view = start and "start" or angle
    whirls[i][view] = whirls[i][view] or {from = angle, start = start, states = {}}
    table.insert(whirls[i][view].states, name)
    covered[#covered + 1] = name
    angle = stop
  end
  slower = these
end
assert(angle == 0, "the arm has to end over the loader")
state("full", FULL.ticks * PACE, "full", "hold") -- one turn
state("hold", HOLD * FULL.ticks * PACE, "full", "still") -- to `full`: after a short power cut

return function(launcher, parcel, remnants)
  local views = {
    -- always there, under the silo's arms: what one sees while a parcel waits. Without a name: a sound tied to it would play for as long as the launcher gathers
    {animation = pictures(FULL.sheet, {frame_count = TURN, animation_speed = TURN / FULL.ticks}), always_draw = true, constant_speed = true, secondary_draw_order = 1},
    {animation = sheet("floor", {frame = 1}), draw_in_states = covered, always_draw = true, secondary_draw_order = 100},
    {animation = sheet("floor", {frame = 1}), draw_in_states = {"full", "hold"}, always_draw = true, secondary_draw_order = 100},
    {animation = sheet("stop", {frame = STOP[1] + STOP[2] + STOP[3]}), draw_in_states = {"load", "unload"}, always_draw = true, secondary_draw_order = 101},
    {name = "load", animation = pictures("load"), draw_in_states = {"load"}, always_draw = true, secondary_draw_order = 102},
    {animation = pictures("load", {run_mode = "backward"}), draw_in_states = {"unload"}, always_draw = true, secondary_draw_order = 102},
    {name = FULL.air .. "-full", animation = whirl(FULL, 1, 0), draw_in_states = {"full"}, always_draw = true, secondary_draw_order = 101},
    {name = FULL.air .. "-hold", animation = whirl({sheet = FULL.sheet, skip = 2}, HOLD, 0), draw_in_states = {"hold"}, always_draw = true, secondary_draw_order = 101},
  }
  for i, speed in ipairs(SPEEDS) do
    for _, w in pairs(whirls[i]) do views[#views + 1] = {name = speed.air .. "-" .. #views, animation = whirl(speed, speed.turns, w.from, w.start), draw_in_states = w.states, always_draw = true, secondary_draw_order = 101} end
  end
  launcher.graphics_set = {
    animation_progress = PACE,
    states = states,
    working_visualisations = views,
  }
  launcher.perceived_performance = {minimum = 0.25, maximum = 1.7} -- the best ones craft 2.5 times as fast; at 1.7 the arm still gets to full speed before the parcel is done, and whirls no faster than it has to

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
  launcher.circuit_connector = require("__solarpunk__/prototypes/circuit-wires"){26, -86, 78, 6} -- on the box in front, at the left
  launcher.hole_clipping_box = {{-3.5, -8}, {3.5, 3.5}}

  -- the silo's arms, from their last picture to their first: nothing, the loaded arm up to the chute, the stop
  local floor, loaded, empty = {2}, {TURN + 1}, {STOP[1] + STOP[2] + STOP[3] + 1}
  local function show(l, e) floor[#floor + 1], loaded[#loaded + 1], empty[#empty + 1] = 1, l, e end
  local release = 160 / 360 * TURN -- the chute stands 160 degrees after the loader
  for k = LAST, 1, -1 do show(math.floor(release - (k - 1) / ARMS * TURN / FULL.ticks + 0.5) + 1, empty[1]) end
  local picture = 0
  for steps, count in ipairs(STOP) do for _ = 1, count do picture = picture + 1 for _ = 1, steps do show(loaded[1], picture) end end end
  local function backward(t) local b = {} for k = #t, 1, -1 do b[#b + 1] = t[k] end return b end
  launcher.arm_01_back_animation = pictures("floor", {frame_sequence = backward(floor), animation_speed = ARMS})
  launcher.arm_02_right_animation = {layers = {pictures("stop", {frame_sequence = backward(empty), animation_speed = ARMS}), pictures("turn-d", {frame_sequence = backward(loaded), animation_speed = ARMS})}}

  -- The parcel. It is drawn only once the arm lets go: the slots that the silo's light and smoke use fade in with the way they have gone. It sets out AHEAD tiles below, so that it comes by as the arm does.
  local AHEAD = 4.5
  parcel.rocket_sprite, parcel.rocket_shadow_sprite = nil, nil
  parcel.rocket_glare_overlay_sprite = sheet("parcel", {shift = util.add_shift(require(path .. "parcel").shift, {2.8, 0.566 + AHEAD})})
  parcel.rocket_initial_offset, parcel.rocket_rise_offset, parcel.rocket_launch_offset = {0, 0}, {0, 0}, {0, -256}
  parcel.effects_fade_in_start_distance, parcel.effects_fade_in_end_distance = AHEAD, AHEAD + 0.3

  remnants.animation = sheet("remnants", {direction_count = 1})
end
