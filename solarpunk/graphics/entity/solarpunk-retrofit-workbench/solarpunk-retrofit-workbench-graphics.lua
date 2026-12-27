-- The retrofit workbench's sprites (art/import_workbench.py, from factorio-art examples/retrofit-workbench) and how they play together.
--
-- A machine stands on a wheel in a timber frame. The arm pushes a new panel in, that pushes an old one out, and the wheel
-- turns a sixth of the way round to the next. Then everything stands where its neighbour stood, and the round begins again.
--
-- The game's visual states play it, so a round is never cut off: the machine fades in, the arm fetches a panel, and the
-- rounds go on while there is work. Then the machine waits a while, so that it doesn't come and go between two crafts;
-- only after that the arm pushes its last panel in, the wheel turns back a third, which brings new panels to the front all
-- round, and the finished machine fades out. This end takes two seconds and is never cut off either: new work waits for it.

local path = "__solarpunk__/graphics/entity/solarpunk-retrofit-workbench/solarpunk-retrofit-workbench-"

local ROUND, FETCH = 48, 14 -- pictures of a round, and of the arm's way to its first panel
local PUSH, TURNED, HOME, BACK = 14, 22, 11, 26 -- of a round until the wheel turns; of the turn back; of the arm's way to rest; of all that
local FADES, WAITS = 4, 8 -- steps in which a machine comes and goes, and states in which it waits for more work

-- The sheets: `wait` is the empty wheel and the arm at rest; `turn` the wheel with the machine; `pile` the old panels in their
-- tray, `old` those and the one in the machine's front, which `work` moves; `load` and `work` the arm and what it holds; `done` the machine
-- as it turns back, and `home` the arm on its way to rest, with the last old panel as it falls.

-- The wheel's sheet: the gap in the machine, the gap filled, and the 16 steps of a sixth of a turn, which begins while
-- the arm fetches the next panel. The last step looks as the first picture does, a sixth of a turn on.
local wheel = {}
for f = 1, ROUND do wheel[f] = f <= 12 and 1 or f <= 14 and 2 or math.min(18, f - 12) end

local function sheet(file, extra)
  extra = extra or {}
  extra.priority = "high"
  extra.scale = 0.5
  extra.allow_forced_downscale = extra.frame_sequence and true or nil -- as vanilla's big animations: weak GPUs may halve them
  return util.sprite_load(path .. file, extra)
end
local function shadow(file, extra)
  extra = extra or {}
  extra.draw_as_shadow = true
  return sheet(file, extra)
end
-- The first pictures of a sheet, `length` of them. Where it holds fewer its last one stays: the arm waits at the end of a
-- round and the machine at the end of its work, and pictures that are alike are stored once.
local function played(file, length, draw)
  local stored, sequence = require(path .. file).line_length, {}
  for f = 1, length do sequence[f] = math.min(f, stored) end
  return (draw or sheet)(file, {frame_count = stored, frame_sequence = sequence})
end

-- A state lasts 2 * duration + 1 ticks (measured), and in it every picture plays its loop once.
local states = {{name = "empty", duration = 1, next_active = "comes-1", next_inactive = "empty"}}
local function state(name, duration, active, inactive)
  table.insert(states, {name = name, duration = duration, next_active = active, next_inactive = inactive or active})
end
for i = 1, FADES do state("comes-" .. i, 1, i < FADES and "comes-" .. i + 1 or "fetches") end
state("fetches", 21, "works")
state("works", 72, "works", "waits-1")
for i = 1, WAITS do state("waits-" .. i, 12, "works", i < WAITS and "waits-" .. i + 1 or "pushes") end
state("pushes", 21, "turns-back")
state("turns-back", 38, "goes-" .. FADES)
for i = FADES, 1, -1 do state("goes-" .. i, 1, i > 1 and "goes-" .. i - 1 or "empty") end

local working, no_machine, waits = {}, {"empty"}, {}
for i = 1, FADES do
  table.insert(no_machine, "comes-" .. i)
  table.insert(no_machine, "goes-" .. i)
end
for i = 1, WAITS do waits[i] = "waits-" .. i end
local function show(when, layers, name)
  table.insert(working, {always_draw = true, draw_in_states = when, animation = {layers = layers}, name = name})
end

show(no_machine, {sheet("wait"), shadow("wait-shadow")})
for i = 1, FADES do
  local tint = i / (FADES + 1)
  tint = {tint, tint, tint, tint}
  show({"comes-" .. i}, {sheet("turn", {tint = tint}), sheet("old", {tint = tint}), shadow("turn-shadow", {tint = tint})})
  show({"goes-" .. i}, {sheet("done", {tint = tint, frame_count = TURNED, frame_sequence = {TURNED}}), sheet("pile", {tint = tint}), shadow("turn-shadow", {tint = tint})})
end
show({"fetches"},
{
  sheet("turn", {repeat_count = FETCH}), sheet("old", {repeat_count = FETCH}), played("load", FETCH),
  shadow("turn-shadow", {repeat_count = FETCH}), played("load-shadow", FETCH, shadow),
}, "fetches")
show(waits, {sheet("turn"), sheet("pile"), sheet("work"), shadow("turn-shadow"), shadow("work-shadow")})
for name, length in pairs({works = ROUND, pushes = PUSH}) do
  show({name},
  {
    sheet("turn", {frame_count = 18, frame_sequence = {table.unpack(wheel, 1, length)}}), sheet("pile", {repeat_count = length}), played("work", length),
    shadow("turn-shadow", {repeat_count = length}), played("work-shadow", length, shadow),
  }, name)
end
show({"turns-back"},
{
  played("done", BACK), sheet("pile", {repeat_count = BACK}), played("home", BACK),
  shadow("turn-shadow", {repeat_count = BACK}), played("home-shadow", BACK, shadow),
}, "turns-back")

return
{
  graphics_set =
  {
    animation = {layers = {sheet("base"), shadow("shadow")}},
    states = states,
    working_visualisations = working,
  },
  remnants = sheet("remnants", {direction_count = 1}),
}
