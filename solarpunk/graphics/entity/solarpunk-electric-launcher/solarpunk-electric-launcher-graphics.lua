-- The electric launcher's sprites (factorio-art examples/electric-launcher) and how they play together.
--
-- A long arm takes a parcel out of the loader and whirls it round. It starts slow and gets faster in 26 small steps, its picture smears, and after two and a half minutes it has no
-- shape any more: a see-through disc, like a fan. It stays one until the parcel is made, and until a ship calls. Then the parcel flies up the chute, and out of the disc comes the empty arm and stops. No script:
-- all of it hangs on what a silo shows and when.
--
-- While a parcel is made, the visual states play over everything else: `load`, then a state for each speed, then `full` round and round until it is done, and `hold`,
-- which covers the silo's arms on their way. Without power they go back, two speeds at a time, so the arm coasts down; `unload` lays the parcel back.
-- While a parcel waits, the silo's arms stand at their last picture, which is empty in the bowl: through it one sees the disc that always turns under them.
-- The silo's arms go back from there to their first picture while the parcel flies: these pictures are the disc that falls apart into the empty arm, which stops. The first one is the arm at rest.
-- The silo's doors are the shutter. They open by themselves when the parcel is done and shut after the throw.
--
-- The light says how much strength has been gathered. Four cells of the store light up one after the other, the fifth when the parcel is ready, the coils round the hub shine brighter with each speed, and small arcs jump from the rim,
-- more and more often. At the throw all of it goes off in one discharge up the chute.

local path = "__solarpunk__/graphics/entity/solarpunk-electric-launcher/solarpunk-electric-launcher-"

-- The silo's arms on their way back: how many pictures of the empty arm, and for how many steps each. The disc needs few, the arm that comes out of it many, the slow one few again. A step is 1 / ARMS ticks.
local STOP, ARMS = {{33, 2}, {74, 1}, {4, 2}, {6, 3}}, 0.78
local SHOWN = 0 for _, part in ipairs(STOP) do SHOWN = SHOWN + part[1] end

-- How the arm gathers speed: a state for each. A layer that belongs to a state shows its pictures evenly over that state, once, and its animation_speed counts for nothing: so what a state plays is
-- written out picture by picture. An animation has room for 255 of them, a machine for 32 states, and a state lasts a whole number up to 255, divided by PACE.
-- {sheet, turns, ticks, every which picture; in `melt` also the first picture of this speed and how many a turn has}. Turns may end on a half, as long as the last one ends over the loader.
local PACE = 0.25
local SPEEDS = {
  {"turn-1", 2, 600}, {"turn-1", 2, 512}, {"turn-1", 2.5, 548}, {"turn-1", 2.5, 468}, {"turn-1", 2.5, 400}, {"turn-1", 2.5, 344},          -- 5.0 to 2.3 s a turn
  {"turn-2", 3.5, 412}, {"turn-2", 3.5, 352}, {"turn-2", 3.5, 300}, {"turn-2", 3.5, 256},                                                  -- 2.0 to 1.2 s
  {"turn-3", 5, 312}, {"turn-3", 5, 268}, {"turn-3", 5, 228, 2},                                                                           -- 1.0 to 0.76 s
  {"melt", 10, 392, 1, 0, 24}, {"melt", 10.5, 352, 1, 0, 24}, {"melt", 10.5, 300, 1, 24, 24}, {"melt", 10, 244, 1, 24, 24},               -- 0.65 to 0.41 s: a long smear
  {"melt", 18.5, 388, 1, 48, 12}, {"melt", 20.5, 368, 1, 48, 12}, {"melt", 21, 324, 1, 60, 12}, {"melt", 21, 276, 1, 60, 12},              -- 0.35 to 0.22 s: longer than half a turn
  {"melt", 31, 348, 1, 72, 8}, {"melt", 31, 300, 1, 80, 8}, {"melt", 31, 256, 1, 88, 8}, {"melt", 41, 288, 1, 96, 6}, {"melt", 42, 252, 1, 102, 6}, -- 0.19 to 0.1 s: hardly any shape left
}
local DISC = 4 -- ticks for each picture of the disc
local HOLD = 270 -- ticks of disc that cover the silo's arms on their way up
local START = 30 -- the first pictures, in which the arm gets going
local COILS = 0.65 -- how bright the coils shine at full speed, of what lit-ring has
local CELLS = {6, 11, 16, 21} -- the speed at which each cell of the store lights up. The last one stays dark until the parcel is ready, or a full store would promise it for six minutes
local READY = #CELLS + 1
local ARCS = {[9] = 1, [13] = 2, [17] = 3, [21] = 4, [25] = 5} -- from which speed on arcs jump how often
-- At full speed, for minutes, they are fewer, and two states take turns, or one sees the same ones again and again: {when, in ticks, which}. When the parcel is ready they jump as often as they can once more
local CALM = {full = {{27, 2}}, ["full-2"] = {{9, 7}, {63, 11}}}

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
local function light(file, extra) -- only light: the game adds it to the picture, and by night it shines
  local t = (extra and extra.frame and sheet or pictures)(file, extra)
  t.draw_as_glow, t.blend_mode = true, "additive"
  return t
end
local function whirl(speed, from, start) -- `from`: where the arm stands at first, in turns. `start`: it stands still at first
  local count, skip, first, played = speed[6] or require(path .. speed[1]).frame_count, speed[4] or 1, speed[5] or 0, {}
  if start then for k = 0, START - 1 do played[k + 1] = first + math.floor(k * k / START / 2 + from * count + 0.5) % count + 1 end end
  for k = start and START / 2 or 0, speed[2] * count / skip - 1 do played[#played + 1] = first + math.floor(k * skip + from * count + 0.5) % count + 1 end
  return pictures(speed[1], {frame_sequence = played})
end
local function loop(file, ticks, each, extra) -- a sheet round and round for as long as a state lasts
  local count, played = require(path .. file).frame_count, {}
  for k = 0, math.ceil(ticks / each) - 1 do played[k + 1] = k % count + 1 end
  local t = extra or {} t.frame_sequence = played
  return pictures(file, t)
end

-- Arcs: twelve of them, four pictures each, and nothing between them. `often` 1 to 5; every state has its own order.
local function arcs(ticks, often, seed)
  local gap, played, count = ({26, 17, 11, 7, 4})[often], {}, math.min(255, math.floor(ticks / 3))
  local at, which = (seed * 7) % gap, seed * 5
  while #played < count do
    for _ = 1, at do played[#played + 1] = 49 end -- the empty picture
    for i = 1, 4 do played[#played + 1] = which % 12 * 4 + i end
    which, at = which + 5, math.floor(gap * (0.5 + (which * 0.618) % 1) + 0.5)
  end
  for k = #played, count + 1, -1 do played[k] = nil end
  return light("arcs", {frame_sequence = played})
end

local function struck(ticks, strikes)
  local played = {}
  for k = 1, ticks / 3 do played[k] = 49 end
  for _, strike in pairs(strikes) do for i = 1, 4 do played[strike[1] / 3 + i] = strike[2] * 4 + i end end
  return light("arcs", {frame_sequence = played})
end

local FULL = #SPEEDS + 1
-- How much of the arm's shape is left at this speed, as in tools/melt.py: 1 up to 24 degrees a tick, 0 from 62. By as much the coils' light lies under the arm; the rest is seen through the whirl.
local function shape(speed) local x = math.max(0, math.min(1, math.log(speed[2] * 360 / speed[3] / 24) / math.log(62 / 24))) return 1 - x * x * (3 - 2 * x) end
local states = {{name = "still", duration = 1, next_active = "load", next_inactive = "still"}}
local function strength(speed) local s = COILS * math.min(1, speed / FULL) ^ 1.6 return {s, s, s, s} end -- how bright the coils shine
local function state(name, ticks, active, inactive, speed) states[#states + 1] = {name = name, duration = math.floor(ticks * PACE + 0.5), next_active = active, next_inactive = inactive, color = strength(speed)} end
local DISC_ROUND = 24 * DISC
state("load", 80, "air-1", "unload", 0)
state("unload", 80, "still", "still", 0)
local covered, from, angle = {"load", "unload"}, {}, 0 -- covered: states with the bowl drawn anew, so that nothing below shows
for i, speed in ipairs(SPEEDS) do
  from[i] = angle
  angle = (angle + speed[2]) % 1
  -- Without power the arm goes two speeds down with each state, or as far as it stands on the same side there, and lays the parcel back at the end
  local slower = "unload"
  for k = i - 2, 1, -1 do if from[k] == angle or i > 17 then slower = "air-" .. k break end end
  if slower == "unload" and angle ~= 0 then slower = "air-" .. i + 1 end
  state("air-" .. i, speed[3] + (i == 1 and 20 or 0), i < #SPEEDS and "air-" .. i + 1 or "full", slower, i)
  covered[#covered + 1] = "air-" .. i
end
assert(angle == 0, "the arm has to end over the loader")
state("full", DISC_ROUND, "full-2", "hold", FULL)
state("full-2", DISC_ROUND, "full", "hold", FULL)
state("hold", HOLD, "full", "still", FULL) -- to `full`: after a short power cut
for _, name in pairs{"full", "full-2", "hold"} do covered[#covered + 1] = name end

return function(launcher, parcel, remnants)
  local views = {
    -- always there, under the silo's arms: what one sees while a parcel waits. Without names: a sound tied to them would play for as long as the launcher gathers
    {animation = pictures("disc", {animation_speed = 1 / DISC}), always_draw = true, constant_speed = true, secondary_draw_order = 1},
    {animation = light("glow-through", {frame = 1, tint = {COILS, COILS, COILS, COILS}}), always_draw = true, constant_speed = true, secondary_draw_order = 1},
    {animation = sheet("hub", {frame = 1}), always_draw = true, secondary_draw_order = 1},
    {animation = (function() local t = arcs(765, 1, 3) t.animation_speed = 1 / 3 return t end)(), always_draw = true, constant_speed = true, secondary_draw_order = 1},

    {animation = sheet("floor", {frame = 1}), draw_in_states = covered, always_draw = true, secondary_draw_order = 100},
    {animation = sheet("stop", {frame = SHOWN - require(path .. "blur").frame_count + 1}), draw_in_states = {"load", "unload"}, always_draw = true, secondary_draw_order = 102},
    {name = "load", animation = pictures("load"), draw_in_states = {"load"}, always_draw = true, secondary_draw_order = 103},
    {animation = pictures("load", {run_mode = "backward"}), draw_in_states = {"unload"}, always_draw = true, secondary_draw_order = 103},
    {name = "air-full", animation = pictures("disc"), draw_in_states = {"full", "full-2"}, always_draw = true, secondary_draw_order = 102},
    {name = "air-hold", animation = loop("disc", HOLD, DISC), draw_in_states = {"hold"}, always_draw = true, secondary_draw_order = 102},
  }
  local function add(view) view.always_draw = true views[#views + 1] = view end
  local function on(first) local t = {"full", "full-2", "hold"} for i = #SPEEDS, first, -1 do t[#t + 1] = "air-" .. i end return t end
  for i, speed in ipairs(SPEEDS) do add{name = "air-" .. i, animation = whirl(speed, from[i], i == 1), draw_in_states = {"air-" .. i}, secondary_draw_order = 102} end
  local whole = {} -- the states in which the arm still has its shape: the coils shine under it
  for i = 2, #SPEEDS do
    local under, name = shape(SPEEDS[i]), "air-" .. i
    if under == 1 then whole[#whole + 1] = name else
      local a, b = strength(i)[1] * under, strength(i)[1] * (1 - under)
      add{animation = light("glow-ring", {frame = 1, tint = {a, a, a, a}}), draw_in_states = {name}, secondary_draw_order = 101}
      add{animation = light("glow-through", {frame = 1, tint = {b, b, b, b}}), draw_in_states = {name}, secondary_draw_order = 103}
    end
  end
  add{animation = light("glow-ring", {frame = 1}), draw_in_states = whole, apply_tint = "visual-state-color", secondary_draw_order = 101}
  add{animation = light("glow-through", {frame = 1}), draw_in_states = {"full", "full-2", "hold"}, apply_tint = "visual-state-color", secondary_draw_order = 103}
  add{animation = light("glow-lamp", {frame = 1}), draw_in_states = covered, secondary_draw_order = 104} -- the green lamp: at work
  for i, first in ipairs(CELLS) do -- picture i has the first i of them
    local alight = {}
    for speed = first, (CELLS[i + 1] or #SPEEDS + 1) - 1 do alight[#alight + 1] = "air-" .. speed end
    if i == #CELLS then alight[#alight + 1], alight[#alight + 2] = "full", "full-2" end
    add{animation = light("glow-cells", {frame = i}), draw_in_states = alight, secondary_draw_order = 104}
  end
  add{animation = light("glow-cells", {frame = READY}), draw_in_states = {"hold"}, secondary_draw_order = 104}
  add{animation = sheet("hub", {frame = 1}), draw_in_states = on(11), secondary_draw_order = 103}
  add{animation = sheet("shine", {frame = 1, draw_as_light = true, blend_mode = "additive"}), draw_in_states = on(2), apply_tint = "visual-state-color", secondary_draw_order = 105}
  local often = 0
  for i, speed in ipairs(SPEEDS) do
    often = ARCS[i] or often
    if often > 0 then add{animation = arcs(speed[3], often, i), draw_in_states = {"air-" .. i}, secondary_draw_order = 105} end
  end
  for name, strikes in pairs(CALM) do add{animation = struck(DISC_ROUND, strikes), draw_in_states = {name}, secondary_draw_order = 105} end
  add{animation = arcs(HOLD, 5, 2), draw_in_states = {"hold"}, secondary_draw_order = 105}
  launcher.graphics_set = {
    animation_progress = PACE,
    states = states,
    working_visualisations = views,
  }
  launcher.perceived_performance = {minimum = 0.25, maximum = 1.7} -- the best ones craft 2.5 times as fast; at 1.7 the arm still melts long before the parcel is done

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

  -- The silo's arms, from their last picture, as long as a parcel waits, to their first: the throw. In the bowl: nothing, then the floor and on it the empty arm, from the disc to its rest. Over it the light: the
  -- full store while it waits, the discharge, then nothing.
  local blurred, last = require(path .. "blur").frame_count - 1, SHOWN
  local DARK = require(path .. "burst").frame_count -- its last picture is empty
  local floor, fast, slow, cap, lit, lamp, burst = {2}, {blurred + 1}, {last - blurred + 1}, {2}, {READY}, {1}, {DARK}
  local picture = 0
  for _, part in ipairs(STOP) do
    for _ = 1, part[1] do
      picture = picture + 1
      for _ = 1, part[2] do
        floor[#floor + 1], lit[#lit + 1], lamp[#lamp + 1], cap[#cap + 1] = 1, READY + 1, 2, picture > blurred and 2 or 1
        fast[#fast + 1] = math.min(picture, blurred + 1)
        slow[#slow + 1] = picture > blurred and picture - blurred or last - blurred + 1
        burst[#burst + 1] = math.min(#burst, DARK)
      end
    end
  end
  local function backward(t) local b = {} for k = #t, 1, -1 do b[#b + 1] = t[k] end return b end
  local function way(file, t, how) return (how or pictures)(file, {frame_sequence = backward(t), animation_speed = ARMS}) end
  launcher.arm_01_back_animation = way("floor", floor)
  launcher.arm_02_right_animation = {layers = {way("stop", slow), way("blur", fast), way("hub", cap)}}
  launcher.arm_03_front_animation = {layers = {way("glow-cells", lit, light), way("glow-lamp", lamp, light), way("burst", burst, light)}}

  -- The parcel. It is drawn only once it has left the disc: the slots that the silo's light and smoke use fade in with the way they have gone. It sets out AHEAD tiles below.
  local AHEAD = 1.2
  parcel.rocket_sprite, parcel.rocket_shadow_sprite = nil, nil
  parcel.rocket_glare_overlay_sprite = sheet("parcel", {shift = util.add_shift(require(path .. "parcel").shift, {2.8, 0.566 + AHEAD})})
  parcel.rocket_initial_offset, parcel.rocket_rise_offset, parcel.rocket_launch_offset = {0, 0}, {0, 0}, {0, -256}
  parcel.effects_fade_in_start_distance, parcel.effects_fade_in_end_distance = AHEAD, AHEAD + 0.3

  remnants.animation = sheet("remnants", {direction_count = 1})
end
