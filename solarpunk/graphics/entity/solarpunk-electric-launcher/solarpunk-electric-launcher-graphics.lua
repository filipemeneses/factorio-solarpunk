-- The electric launcher's sprites (factorio-art examples/electric-launcher) and how they play together. No script: all of it hangs on what a silo shows and when.
--
-- Packing is charging. The arm rests; the store at the back fills bar by bar, five in each of its five cells, and the next bar pulses. The visual states do that, one for each bar. They run at the pace of the crafting,
-- so with little power and at every quality the store shows how far the parcel is. Without any power for two or three seconds the store runs empty and fills anew: a state can't wait.
-- Then the silo's arms make their way, once: the parcel rises into the claw. Their last picture stays for as long as it waits for a ship: the parcel in the claw and a full store.
-- The doors are the shutter over the chute. They open when the parcel is done and shut when it has gone.
--
-- The throw is three explosions that follow each other, each one the whole bowl with all that shines, a picture a tick: the arm sets off slowly, gets faster and faster until it has no shape any more, lets go and comes to
-- rest, while the store gives its charge away, cell by cell, in sparks. The silo sets off the first one as its rocket flies; the rocket is the parcel, which is on its way unseen until the arm lets go of it.

local path = "__solarpunk__/graphics/entity/solarpunk-electric-launcher/solarpunk-electric-launcher-"

-- The throw, in ticks after the call. course.py reads these numbers for the pictures and the sound.
local RUN = 360 -- from the call until it lets go
local MELTED = 320 -- from here on the arm has no shape any more
local START = 30 -- it gets going
local FIRST = 2 -- degrees a tick, once it has got going ...
local FASTEST = 62 -- ... and at last
local STOP = {{33, 2}, {74, 1}, {4, 2}, {6, 3}} -- the empty arm: how many pictures, and for how many ticks each
local EMPTY = {80, 165, 235, 295, 352} -- when each cell of the store has given its charge away, the last one first
local RELEASE = 0.35 -- tiles a tick: the parcel, as the arm lets go of it ...
local GROWS = 0.03 -- ... and by how much it gets faster each tick
local SHARP = 96 -- before this the arm is drawn at full size, a picture for every second tick
local DISC = 4 -- ticks for each picture of the disc
local COILS = 0.65 -- how bright the coils shine at full speed, of what glow-ring has

local BARS = 25 -- in the store
local CHARGE = 60 * 60 -- ticks for a parcel
local PACE = 1 / 2 -- a state lasts a whole number up to 255, divided by this. A power of two: with others the engine gets out of step
local PULSE = {8, 120} -- how many pictures a pulsing bar has, and in how many ticks it pulses once
local RISE = 3 -- ticks for each picture of the parcel that rises into the claw

-- One sheet, or one picture of it (`frame`, from 1), with what its numbers say.
local function sheet(file, extra)
  local numbers = require(path .. file)
  local t = {filename = path .. file .. ".png", width = numbers.width, height = numbers.height, shift = numbers.shift, line_length = numbers.line_length, scale = numbers.scale, priority = "high"}
  for k, v in pairs(extra or {}) do t[k] = v end
  if t.frame then t.x, t.y, t.frame, t.line_length = (t.frame - 1) % numbers.line_length * numbers.width, math.floor((t.frame - 1) / numbers.line_length) * numbers.height, nil, nil end
  return t
end
-- These have much empty space between what they show. Packed as 4x4 pieces it stays out of video memory.
local DICED = {["run-1"] = true, ["run-2"] = true, blur = true, stop = true, load = true, burst = true, feed = true, ["glow-cells"] = true, ["glow-bar"] = true}
local function pictures(file, extra)
  local t = sheet(file, extra)
  if DICED[file] then t.dice = 4 end
  if not (extra and extra.frame) then t.frame_count = require(path .. file).frame_count end
  t.allow_forced_downscale = true -- as vanilla's big animations: weak GPUs may halve them
  return t
end
local function light(file, extra) -- only light: the game adds it to the picture, and by night it shines
  local t = pictures(file, extra)
  t.draw_as_glow, t.blend_mode = true, "additive"
  return t
end
local function last(file) return require(path .. file).frame_count end -- the empty picture of a sheet of lights

-- What the throw shows at each tick.
local still = 0 for _, part in ipairs(STOP) do still = still + part[1] * part[2] end
local BLURRED = last("blur") - 1 -- so many of the pictures in STOP lie in this sheet, the others in `stop`
local function pace(t) return math.min(FASTEST, FIRST * (FASTEST / FIRST) ^ (t / MELTED)) * math.min(1, t / START) end
-- How much of the arm's shape is left at this pace, as in tools/melt.py: 1 up to 24 degrees a tick, 0 from 62. By as much the coils' light lies under the arm; the rest is seen through the whirl.
local function shape(v) local x = math.max(0, math.min(1, math.log(math.max(v, 1) / 24) / math.log(62 / 24))) return 1 - x * x * (3 - 2 * x) end
local function coils(t) return t < RUN and COILS * math.max(0, math.log(math.max(pace(t), 1.2) / 1.2) / math.log(FASTEST / 1.2)) ^ 1.6 or 0 end
local function bars(t) -- how many are still alight
  local from = 0
  for i, till in ipairs(EMPTY) do
    if t < till then return BARS - 5 * (i - 1) - math.ceil((t - from) / (till - from) * 5) end
    from = till
  end
  return 0
end
local function chance(t, seed) local n = (t * 7919 + seed * 5741 + 31) % 1009 return (n * n * 17 + n * 281) % 1009 / 1009 end -- the same each time
local function stopping(t) -- which picture of the empty arm
  local at, picture = RUN, 0
  for _, part in ipairs(STOP) do
    if t < at + part[1] * part[2] then return picture + math.floor((t - at) / part[2]) + 1 end
    at, picture = at + part[1] * part[2], picture + part[1]
  end
end

-- The sparks round a cell: all the time while it is being emptied, and now and then round the full ones, the more often the faster the arm.
local function cage(cell)
  local turn, none = 6 - cell, last("cage")
  local from, till = EMPTY[turn - 1] or 6, EMPTY[turn]
  return function(t)
    local pair = math.floor(t / 2) -- a new shape every second tick
    local lively = t >= from and t < till and chance(math.floor(t / 6), cell) < 0.4 + (t - from) / 14 or t > 60 and t < from and chance(math.floor(t / 9), cell) < 0.1 + 0.5 * (t / RUN) ^ 2
    return lively and (pair * 3 + math.floor(chance(pair, cell + 7) * 2) + cell * 2) % (none - 1) + 1 or none
  end
end
local function feed(t) -- the charge on its way to the coils
  local none = last("feed")
  if t < 8 or t >= RUN or chance(math.floor(t / 7), 3) > 0.35 + 0.8 * t / RUN then return none end
  return (math.floor(t / 2) * 3 + math.floor(chance(math.floor(t / 2), 9) * 2)) % (none - 1) + 1
end
local rim = {} -- small arcs from the rim to the arm, four pictures of three ticks each: when they jump
do
  local at, which = 150, 2
  while at < RUN - 12 do
    for k = 0, 11 do rim[at + k] = which % 12 * 4 + math.floor(k / 3) + 1 end
    which, at = which + 5, at + 12 + math.floor((44 - 40 * at / RUN) * (0.5 + chance(at, 1)))
  end
end

-- The lines are pulled tight as the parcel goes: all at once, a shiver while the blow lasts, then they swing out. Each sheet has a picture for each of these tensions, and an empty one: as it lies at rest.
local TENSE = {-0.35, 0.3, 0.6, 0.8, 1}
local SHIVER, SWINGS = 12, 26 -- for how many ticks it stays tight, and how long one swing takes after that
local function line(file, late) -- `late`: ticks after the first one, so that they don't all move in step
  return function(t)
    local x, k = t - RUN - late, 0
    if x < 0 then return end
    if x < SHIVER then k = x == 0 and 0.6 or 1 - 0.2 * (math.floor(x / 2) % 2)
    else k = math.exp((SHIVER - x) / 16) * math.cos((x - SHIVER) / SWINGS * 2 * math.pi) end
    local best, picture = math.abs(k), last(file)
    for i, tension in ipairs(TENSE) do if math.abs(k - tension) < best then best, picture = math.abs(k - tension), i end end
    return picture
  end
end

-- One stretch of the throw, from one tick up to another.
local function throw(from, till)
  local layers, ticks = {}, till - from
  local function steady(t) t.frame_count, t.repeat_count = 1, ticks layers[#layers + 1] = t end
  local function play(make, file, which, extra) -- `which`: the picture at each tick. A layer that is empty all the time is left out
    local played, empty = {}, last(file)
    local seen = false
    for t = from, till - 1 do played[#played + 1] = which(t) or empty seen = seen or played[#played] ~= empty end
    if not seen then return end
    local t = extra or {} t.frame_sequence = played
    layers[#layers + 1] = make(file, t)
  end
  local function grow(file, strength, step) -- light of any strength: so many layers of it, one more for each step
    for k = 1, math.floor(1 / step) do play(light, file, function(t) return strength(t) >= (k - 0.5) * step and 1 end, {tint = {step, step, step, step}}) end
  end
  steady(sheet("floor", {frame = 1}))
  for file, late in pairs({["hose-strands"] = 0, ["hose-store"] = 1, ["hose-bottle"] = 2, ["hose-desk"] = 1, ["hose-plug"] = 2}) do play(pictures, file, line(file, late)) end
  grow("glow-ring", function(t) return coils(t) * shape(pace(t)) end, 0.05)
  if from < SHARP then play(pictures, "run-1", function(t) return math.floor(t / 2) + 1 end)
  elseif from < MELTED then play(pictures, "run-2", function(t) return t - SHARP + 1 end)
  else
    play(pictures, "disc", function(t) return t < RUN and math.floor((t - MELTED) / DISC) % (last("disc") - 1) + 1 end)
    play(pictures, "blur", function(t) local k = t >= RUN and stopping(t) return k and k <= BLURRED and k end)
    play(pictures, "stop", function(t) local k = t >= RUN and stopping(t) return k and k > BLURRED and k - BLURRED end)
  end
  play(pictures, "hub", function(t) return t >= SHARP and (t < RUN or stopping(t) <= BLURRED) and 1 end)
  grow("glow-through", function(t) return coils(t) * (1 - shape(pace(t))) end, 0.05)
  play(light, "glow-cells", function(t) return t > 0 and bars(t) + 1 or 1 end) -- in the first tick one still sees those of the waiting parcel; picture 1 is the empty store
  play(light, "glow-lamp", function(t) return t > 0 and t < RUN and 1 end)
  for cell = 1, 5 do play(light, "cage", cage(cell), {shift = util.add_shift(require(path .. "cage").shift, {0.86 * (cell - 3), 0})}) end
  play(light, "feed", feed)
  play(light, "arcs", function(t) return rim[t] end)
  play(light, "burst", function(t) return t >= RUN and math.min(t - RUN + 1, last("burst")) end)
  for k = 1, 4 do play(sheet, "shine", function(t) return coils(t) >= (k - 0.5) * 0.17 and 1 end, {frame_count = 2, draw_as_light = true, blend_mode = "additive", tint = {0.17, 0.17, 0.17, 0.17}}) end
  return {layers = layers}
end

-- The states: one for each bar, `brim` until the parcel is done, and `done` for the moment after it, until the light of the full store is drawn with the parcel. Each bar is a little short, as every change of state costs
-- some ticks, and the store has to be full when the parcel is done. A state asks only at its end if the machine is still at work. If not, all begin anew: went it back bar by bar, the next parcel would find the store half full.
local states = {{name = "still", duration = 1, next_active = "bar-1", next_inactive = "still"}}
for k = 1, BARS do
  states[#states + 1] = {name = "bar-" .. k, duration = CHARGE / BARS * PACE - 2, next_active = k < BARS and "bar-" .. k + 1 or "brim", next_inactive = k == BARS and "done" or "still"}
end
states[#states + 1] = {name = "brim", duration = 1, next_active = "brim", next_inactive = "done"}
states[#states + 1] = {name = "done", duration = 1, next_active = "still", next_inactive = "still"}

return function(launcher, parcel, remnants)
  local views, all = {}, {}
  local function add(states, animation, name, tint) views[#views + 1] = {name = name, animation = animation, draw_in_states = states, always_draw = true, apply_tint = tint or "status", secondary_draw_order = 100} end
  for k = 1, BARS do
    local state, cell, bar = {"bar-" .. k}, math.floor((k - 1) / 5), (k - 1) % 5
    all[#all + 1] = state[1]
    if k > 1 then add(state, light("glow-cells", {frame = k})) end
    local played, count = {}, 250 -- the next bar pulses, and ends bright
    local rounds = math.floor(CHARGE / BARS / PULSE[2])
    for i = 1, count do
      local bright = 0.5 - 0.5 * math.cos((i / count * rounds - 0.5) * 2 * math.pi)
      played[i] = bar * PULSE[1] + math.floor(bright * (PULSE[1] - 1) + 0.5) + 1
    end
    add(state, light("glow-bar", {frame_sequence = played, shift = util.add_shift(require(path .. "glow-bar").shift, {0.86 * cell, 0})}), state[1])
  end
  add({"brim", "done"}, light("glow-cells", {frame = BARS + 1}), nil, "none") -- whatever the status says
  add({"brim", "done"}, light("glow-lamp", {frame = 1}), nil, "none")
  add(all, light("glow-lamp", {frame = 1})) -- the green lamp: at work
  launcher.graphics_set = {
    animation_progress = PACE,
    states = states,
    working_visualisations = views,
    -- As soon as the parcel is done these lights go out, however far they were after a power cut: the full store is drawn with the parcel
    status_colors = {idle = {0, 0, 0, 0}, full_output = {0, 0, 0, 0}, insufficient_input = {0, 0, 0, 0}, working = {1, 1, 1, 1}, low_power = {1, 1, 1, 1}, no_power = {0.6, 0.6, 0.6, 0.6}, disabled = {1, 1, 1, 1}},
  }
  launcher.perceived_performance = {minimum = 0} -- just as fast as it crafts

  for _, slot in ipairs({"base_night_sprite", "hole_light_sprite", "rocket_shadow_overlay_sprite", "rocket_glow_overlay_sprite", "door_front_sprite", "base_front_sprite", "red_lights_back_sprites", "red_lights_front_sprites",
                         "satellite_animation", "satellite_shadow_animation", "robot_door", "working_sound", "base_light", "base_engine_light"}) do launcher[slot] = nil end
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

  -- The silo's arms: the arm at rest, and on it the parcel that rises into the claw. The lights only in the last picture, so that they are gone at once when the throw begins.
  local load, full, lamp = {1}, {1}, {last("glow-lamp")}
  for k = 2, last("load") do
    for _ = 1, RISE do load[#load + 1], full[#full + 1], lamp[#lamp + 1] = k, 1, last("glow-lamp") end
  end
  full[#full], lamp[#lamp] = BARS + 1, 1
  launcher.arm_01_back_animation = sheet("stop", {frame = last("stop") - 1, frame_count = 1, repeat_count = #load, animation_speed = 1}) -- this one sets the pace of all three
  launcher.arm_02_right_animation = pictures("load", {frame_sequence = load})
  launcher.arm_03_front_animation = {layers = {light("glow-cells", {frame_sequence = full}), light("glow-lamp", {frame_sequence = lamp})}}

  -- The parcel. It sets out at the call, far below and unseen: the slots that the silo's light and smoke use fade in with the way they have gone, and it has gone AHEAD tiles as the arm lets go.
  local AHEAD = RELEASE / GROWS
  parcel.flying_speed, parcel.flying_acceleration = RELEASE / (1 + GROWS) ^ RUN / 256, GROWS -- the speed as a share of its way of 256 tiles
  parcel.rocket_sprite, parcel.rocket_shadow_sprite = nil, nil
  parcel.rocket_glare_overlay_sprite = sheet("parcel", {shift = util.add_shift(require(path .. "parcel").shift, {2.8, 0.566 + AHEAD})})
  parcel.rocket_initial_offset, parcel.rocket_rise_offset, parcel.rocket_launch_offset = {0, 0}, {0, 0}, {0, -256}
  parcel.effects_fade_in_start_distance, parcel.effects_fade_in_end_distance = AHEAD, AHEAD + 0.3

  remnants.animation = sheet("remnants", {direction_count = 1})

  -- `full`: the lights of the full store, from when the parcel is done until it is in the claw. `throw`: {tick, what is shown from then on}
  local rising = math.ceil(launcher.times_to_blink / launcher.light_blinking_speed + 1 / launcher.door_opening_speed) + 4 + #load
  return {
    full = {layers = {light("glow-cells", {frame = BARS + 1, frame_count = 1, repeat_count = rising}), light("glow-lamp", {frame = 1, frame_count = 1, repeat_count = rising})}},
    throw = {{0, throw(0, SHARP)}, {SHARP, throw(SHARP, MELTED)}, {MELTED, throw(MELTED, RUN + still)}},
    run = RUN,
  }
end
