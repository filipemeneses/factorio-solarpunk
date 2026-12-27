-- The metal garden's sprites (factorio-art examples/metal-garden) and how they play together.
--
-- A bed of flowers goes east on a belt, one row at a time, and a roller presses the ripe ones; what runs out of them becomes ore
-- in a wheel of four moulds, which goes on by one with every row. Each step ends in the picture it began with, one row and one
-- mould on, so it can go round for ever.
--
-- The game's visual states play it, so a step is never cut off: the roller comes down and water fills the sowing trough; then
-- a step every four seconds while there is work, with a lump that drops into the tray. All that time one soft light goes down
-- the water, once in two seconds, so that the garden looks at work in the pauses as well. Between two crafts it waits a while
-- with water in the trough; only after that the roller goes up, the water sinks into the earth and the earth dries. The moulds
-- stay full.
--
-- The ore in the tray (`heap`) lies there while the garden works. At rest it is tinted by the garden's status: it stays when
-- the garden stopped because its ore is not taken, and is gone when there is no water or power. No script has to look.

local path = "__solarpunk__/graphics/entity/solarpunk-metal-garden/solarpunk-metal-garden-"

-- The pictures in the sheets, counted from 1. `step`: 20, the last looks as the first. `lift`: 9, from the roller on the bed
-- to the roller at rest. `wheel`: 26 pictures of the same step; it turns until 11, a pin throws the lump out, which lands at 20 and
-- sinks behind another, and juice runs into the next mould; the last looks as the first. `water`: it fills the trough (1 to 6), the light goes down it (7 to 36; none
-- at 7), it sinks away (37 to 40), the earth dries (41 to 43), dry (44). `shadow`: the roller down, halfway and up. `splash`: 30
-- where the water comes out of the pipe, and an empty one.
local STEP, WHEEL, UP, FULL, LIGHT, ENDS, SPLASH = 20, 26, 9, 7, 30, 37, 30
local MOVES, HOLDS, WAITS = 20, 60, 2 -- pictures of the start and of the end, and of a step; states in which it waits for work

local function sheet(file, extra)
  extra = extra or {}
  extra.priority = "high"
  extra.scale = 0.5
  extra.allow_forced_downscale = extra.frame_sequence and true or nil -- as vanilla's big animations: weak GPUs may halve them
  return util.sprite_load(path .. file, extra)
end
local function played(file, length, picture)
  local sequence = {}
  for f = 1, length do sequence[f] = picture(f) end
  return sheet(file, {frame_count = require(path .. file).line_length, frame_sequence = sequence, draw_as_shadow = file == "shadow" or nil})
end
local function light(f) return FULL + (f - 1) % LIGHT end -- a step and each state of the wait hold it a whole number of times
local function splash(f) return (f - 1) % SPLASH + 1 end -- as long as the light

-- A state lasts 2 * duration + 1 ticks (measured), and in it every picture plays its loop once: four ticks a picture.
local states = {{name = "rest", duration = 1, next_active = "starts", next_inactive = "rest"}}
local function state(name, duration, active, inactive)
  table.insert(states, {name = name, duration = duration, next_active = active, next_inactive = inactive or active})
end
state("starts", 2 * MOVES, "step")
state("step", 2 * HOLDS, "step", "waits-1")
for i = 1, WAITS do state("waits-" .. i, 2 * LIGHT, "step", i < WAITS and "waits-" .. i + 1 or "lifts") end
state("lifts", 2 * MOVES, "rest")

local working, waits = {}, {}
for i = 1, WAITS do waits[i] = "waits-" .. i end
-- name: for the sounds, whose accents count the pictures of the visualisation they name
local function show(name, length, pictures, when)
  local layers = {}
  for _, file in ipairs{"shadow", "step", "lift", "heap", "wheel", "water", "splash"} do
    local picture = pictures[file]
    if file == "heap" and name ~= "rest" then picture = 1 end
    if picture then table.insert(layers, played(file, length, type(picture) == "function" and picture or function() return picture end)) end
  end
  table.insert(working, {always_draw = true, draw_in_states = when or {name}, animation = {layers = layers}, name = name})
end

show("rest", 1, {lift = UP, shadow = 3})
table.insert(working, {always_draw = true, draw_in_states = {"rest"}, apply_tint = "status", animation = sheet("heap", {frame_count = 1})})
local NONE, ALL = {0, 0, 0, 0}, {1, 1, 1, 1}
show("starts", MOVES,
{
  lift = function(f) return math.max(1, UP + 1 - f) end, -- on the bed at 9
  shadow = function(f) return f < 4 and 3 or f < 7 and 2 or 1 end,
  water = function(f) return math.min(FULL, 1 + math.floor(f / 2)) end, -- full at 12
  splash = function(f) return f < 4 and SPLASH + 1 or splash(f + SPLASH - MOVES) end,
})
show("step", HOLDS,
{
  step = function(f) return f <= STEP and f or 1 end, -- the bed moves from 1 to 11 and comes to rest until 20
  shadow = 1,
  wheel = function(f) return f <= WHEEL and f or 1 end, -- the lump lands in the tray at 20
  water = light,
  splash = splash,
})
show("waits", LIGHT, {lift = 1, shadow = 1, water = light, splash = splash}, waits)
show("lifts", MOVES,
{
  lift = function(f) return math.min(UP, math.max(1, f - 4)) end, -- leaves the bed at 6, up at 13
  shadow = function(f) return f < 8 and 1 or f < 11 and 2 or 3 end,
  water = function(f) return ENDS + (f < 8 and math.floor(f / 2) or math.floor(f / 4) + 2) end, -- sunk away at 8, dry at 20
})

return
{
  graphics_set =
  {
    animation = sheet("base"),
    states = states,
    working_visualisations = working,
    status_colors = {full_output = ALL, working = ALL, low_power = ALL, idle = NONE, no_power = NONE, insufficient_input = NONE, disabled = NONE},
  },
  remnants = sheet("remnants", {direction_count = 1}),
}
