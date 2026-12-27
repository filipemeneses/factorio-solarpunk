-- The uranium garden's sprites (factorio-art examples/uranium-garden) and how they play together.
--
-- A bed of flowers goes east on a belt, one row at a time, and a roller presses the ripe ones. Each step ends in the
-- picture it began with, one row on, so it can go round for ever.
--
-- The game's visual states play it, so a step is never cut off: the roller comes down, water begins to run into the sowing
-- trough and the first lump of ore rolls to the lip of the spout; then a step every four seconds while there is work, with a
-- lump that drops into the tray. Between two crafts the machine waits a while with the water running; only after that the
-- last lump drops, the roller goes up and the earth in the trough dries.

local path = "__solarpunk__/graphics/entity/solarpunk-uranium-garden/solarpunk-uranium-garden-"

-- The pictures in the sheets, counted from 1. `step`: 20, the last looks as the first. `lift`: 9, from the roller on the bed
-- to the roller at rest. `ore`: a lump drops from the lip (1 to 8), the next one rolls down and stays there (9 to 18), none (19).
-- `water`: it begins (1, 2), runs (3 to 8), the earth dries (9 to 12), dry (13). `shadow`: the roller down, halfway and up.
local STEP, UP, ON_LIP, NO_ORE, RUNS, DRY = 20, 9, 18, 19, 3, 13
local MOVES, HOLDS, WAITS = 20, 60, 8 -- pictures of the start and of the end, and of a step; states in which it waits for work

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
local function running(f) return RUNS + f % 6 end

-- A state lasts 2 * duration + 1 ticks (measured), and in it every picture plays its loop once: four ticks a picture.
local states = {{name = "rest", duration = 1, next_active = "starts", next_inactive = "rest"}}
local function state(name, duration, active, inactive)
  table.insert(states, {name = name, duration = duration, next_active = active, next_inactive = inactive or active})
end
state("starts", 2 * MOVES, "step")
state("step", 2 * HOLDS, "step", "waits-1")
for i = 1, WAITS do state("waits-" .. i, 12, "step", i < WAITS and "waits-" .. i + 1 or "lifts") end
state("lifts", 2 * MOVES, "rest")

local working, waits = {}, {}
for i = 1, WAITS do waits[i] = "waits-" .. i end
-- name: for the sounds, whose accents count the pictures of the visualisation they name
local function show(name, length, pictures, when)
  local layers = {}
  for _, file in ipairs{"shadow", "step", "lift", "ore", "water"} do
    local picture = pictures[file]
    if picture then table.insert(layers, played(file, length, type(picture) == "function" and picture or function() return picture end)) end
  end
  table.insert(working, {always_draw = true, draw_in_states = when or {name}, animation = {layers = layers}, name = name})
end

show("rest", 1, {lift = UP, shadow = 3})
show("starts", MOVES,
{
  lift = function(f) return math.max(1, UP + 1 - f) end, -- on the bed at 9
  shadow = function(f) return f < 4 and 3 or f < 7 and 2 or 1 end,
  ore = function(f) return f <= 10 and NO_ORE or f - 2 end, -- on the lip at 20
  water = function(f) return f <= 2 and f or running(f - 3) end,
})
show("step", HOLDS,
{
  step = function(f) return f <= STEP and f or 1 end, -- the bed moves from 1 to 11 and comes to rest until 20
  shadow = 1,
  ore = function(f) return math.min(f, ON_LIP) end, -- the lump lands in the tray at 8, the next one is on the lip at 18
  water = function(f) return running(f - 1) end,
})
show("waits", 6, {lift = 1, shadow = 1, ore = ON_LIP, water = function(f) return running(f - 1) end}, waits)
show("lifts", MOVES,
{
  lift = function(f) return math.min(UP, math.max(1, f - 4)) end, -- leaves the bed at 6, up at 13
  shadow = function(f) return f < 8 and 1 or f < 11 and 2 or 3 end,
  ore = function(f) return f <= 8 and f or NO_ORE end, -- lands at 8
  water = function(f) return f <= 2 and running(f - 1) or math.min(DRY, 9 + math.floor((f - 3) / 4)) end,
})

return
{
  graphics_set =
  {
    animation = sheet("base"),
    states = states,
    working_visualisations = working,
  },
  remnants = sheet("remnants", {direction_count = 1}),
}
