-- The retrofit workbench's sprites (art/import_workbench.py, from factorio-art examples/retrofit-workbench) and how they play together.
--
-- A machine stands on a wheel in a timber frame. The arm pushes a new panel in, that pushes an old one out, and the wheel
-- turns a sixth of the way round to the next. Then everything stands where its neighbour stood, and the round begins again.
--
-- The game's visual states play it, so a round is never cut off: the machine fades in, the arm fetches a panel, and the
-- rounds go on while there is work. Then the machine waits a while, so that it doesn't come and go between two crafts;
-- only after that the arm puts its panel back and the wheel is empty again.

local path = "__solarpunk__/graphics/entity/solarpunk-retrofit-workbench/solarpunk-retrofit-workbench-"

local ROUND, FETCH = 48, 14 -- pictures of a round, and of the arm's way to its first panel
local FADES, WAITS = 4, 8 -- steps in which a machine comes and goes, and states in which it waits for more work

-- The sheets: `wait` is the empty wheel and the arm at rest; `turn` the wheel with the machine; `pile` the old panels in their
-- tray, `old` those and the one in the machine's front, which `work` moves; `load` and `work` the arm and what it holds.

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
-- An animation from a sheet, its pictures from first to last; last before first plays it backwards. The arm waits at the end
-- of a round: pictures that are alike are stored once.
local function played(file, first, last, draw)
  local stored, sequence = require(path .. file).line_length, {}
  for f = first, last, first <= last and 1 or -1 do table.insert(sequence, math.min(f, stored)) end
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
for i = 1, WAITS do state("waits-" .. i, 12, "works", i < WAITS and "waits-" .. i + 1 or "puts-back") end
state("puts-back", 21, "goes-" .. FADES)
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
  show({"comes-" .. i, "goes-" .. i}, {sheet("turn", {tint = tint}), sheet("old", {tint = tint}), shadow("turn-shadow", {tint = tint})})
end
for name, way in pairs({fetches = {1, FETCH}, ["puts-back"] = {FETCH, 1}}) do
  show({name},
  {
    sheet("turn", {repeat_count = FETCH}), sheet("old", {repeat_count = FETCH}), played("load", way[1], way[2]),
    shadow("turn-shadow", {repeat_count = FETCH}), played("load-shadow", way[1], way[2], shadow),
  }, name)
end
show(waits, {sheet("turn"), sheet("pile"), sheet("work"), shadow("turn-shadow"), shadow("work-shadow")})
show({"works"},
{
  sheet("turn", {frame_count = 18, frame_sequence = wheel}), sheet("pile", {repeat_count = ROUND}), played("work", 1, ROUND),
  shadow("turn-shadow", {repeat_count = ROUND}), played("work-shadow", 1, ROUND, shadow),
}, "works")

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
