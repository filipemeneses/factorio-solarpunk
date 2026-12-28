-- The solar foundry's sprites (factorio-art examples/solar-foundry/tower) and how they play together.
--
-- Three lenses, each smaller than the one above it, narrow the sunlight down to a pot of metal that leans over and pours into a ladle. Electric coils round the pot
-- take over when the sun is away.
--
-- The game's visual states play it. As it wakes, the crust breaks where the light lands, a load of ore slides in, the pot leans over and a tongue of metal runs over
-- the lip until it is a broad sheet. Then two loops take turns, which differ only in the way the ore swims, for as long as there is work. As it goes to rest the
-- sheet thins and tears off, the pot stands up and the crust closes.
--
-- Day and night are one set of pictures. Sunlight is an ordinary picture, so it goes out with the day. What shines by itself, the metal and the coils, has a layer of
-- light besides, `night-...`: what the picture by day has to be multiplied with to become the picture by night. By day it doesn't show.
--
-- That the coils draw power the game's states can't tell. `coils` are two animations for a script to lay over the machine: they turn red hot, and they cool down.

local path = "__solarpunk__/graphics/entity/solarpunk-solar-foundry/solarpunk-solar-foundry-"

-- Ticks at crafting speed 4. A state lasts (2 * duration + 1) / crafting speed ticks (measured), and what is drawn in it plays once through in that time.
local WAKES, WORKS, SLEEPS = 60, 120, 60
local works = {"west", "east"}
local states =
{
  {name = "rests", duration = 1, next_active = "wakes", next_inactive = "rests"},
  {name = "wakes", duration = 2 * WAKES, next_active = "west", next_inactive = "sleeps"},
  {name = "west", duration = 2 * WORKS, next_active = "east", next_inactive = "sleeps"},
  {name = "east", duration = 2 * WORKS, next_active = "west", next_inactive = "sleeps"},
  {name = "sleeps", duration = 2 * SLEEPS, next_active = "wakes", next_inactive = "rests"},
}

-- The pictures of a sheet, counted from 1. The last cell of `tilt` and of `sun` is empty: there the pot stands as in the base, or there is no sun.
local CELLS = {tilt = 14, rest = 1, wakes = 15, sleeps = 15, lit = 1, melt = 30, ladle = 30, pour = 20, slide = 35, sun = 7}
CELLS["ore-west"], CELLS["ore-east"], CELLS["shine-wakes"], CELLS["shine-sleeps"] = 30, 30, 15, 15
CELLS["night-wakes"], CELLS["night-works"], CELLS["night-sleeps"], CELLS.hot = 15, 1, 15, 8

local function sheet(file, extra)
  extra = extra or {}
  extra.priority = "high"
  extra.scale = extra.scale or 0.5
  return util.sprite_load(path .. file, extra)
end

local function numbers(count, picture)
  local list = {}
  for f = 1, count do list[f] = picture and picture(f) or f end
  return list
end

local visuals = {}
-- One sheet in one state or more. pictures: which of its cells it plays, all of them if nil. how: "light" and "add" lie on the sheets of half the size.
local function show(name, file, when, pictures, how)
  local cells = CELLS[file]
  table.insert(visuals,
  {
    name = name,
    always_draw = true,
    draw_in_states = when,
    animation = sheet(file,
    {
      frame_count = cells,
      frame_sequence = pictures,
      scale = how and 1 or nil,
      draw_as_light = how == "light" or nil,
      blend_mode = how == "add" and "additive" or nil,
      allow_forced_downscale = cells > 1 or nil, -- as vanilla's big animations: weak GPUs may halve them
    }),
  })
end

-- The ore on the chute lies still at 1; the gate lets a load go after so many ticks, and it has a picture every second tick, 26 of them. In the last eight, lumps that
-- have landed stay in view until the next picture of `ore-...` takes them over. `wakes` shows them itself, so for it those eight come once more without them.
local SLIDES, LANDED = 26, 19
local function slides(gate, ticks, bare)
  return numbers(ticks / 2, function(f)
    local k = f - gate
    if k < 1 or k > SLIDES then return 1 end
    return k + 1 + (bare and k >= LANDED and SLIDES + 1 - LANDED or 0)
  end)
end
local GATE_WAKES, GATE_WORKS = 2, 6 -- in pictures of `slide`

show("rests", "rest", {"rests"})

-- The pot's lean, picture by picture: slowly at first, a little too far, and back.
show("tilts-wakes", "tilt", {"wakes"}, {14, 3, 4, 5, 6, 7, 8, 9, 11, 13, 13, 12, 11, 11, 11})
show("shines-wakes", "shine-wakes", {"wakes"}, nil, "add")
show("wakes", "wakes", {"wakes"})
show("tilts-sleeps", "tilt", {"sleeps"}, {11, 10, 9, 8, 7, 6, 5, 4, 14, 1, 1, 2, 14, 14, 14})
show("shines-sleeps", "shine-sleeps", {"sleeps"}, nil, "add")
show("sleeps", "sleeps", {"sleeps"})

show("leans", "lit", works)
show("melt", "melt", works)
show("ore-west", "ore-west", {"west"})
show("ore-east", "ore-east", {"east"})
show("ladle", "ladle", works)
show("pour", "pour", works, numbers(60, function(f) return (f - 1) % CELLS.pour + 1 end)) -- three times a loop, two ticks a picture

show("chute", "slide", {"rests", "sleeps"}, {1})
show("slides-wakes", "slide", {"wakes"}, slides(GATE_WAKES, WAKES, true))
show("slides", "slide", works, slides(GATE_WORKS, WORKS))

show("sun-wakes", "sun", {"wakes"}, {1, 2, 3, 4, 5, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6})
show("sun", "sun", works, {6})
show("sun-sleeps", "sun", {"sleeps"}, {3, 2, 1, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7})

show("night-wakes", "night-wakes", {"wakes"}, nil, "light")
show("night-works", "night-works", works, nil, "light")
show("night-sleeps", "night-sleeps", {"sleeps"}, nil, "light")

-- Pipes are drawn where the recipe has a fluid.
local function pipe(side) return sheet("pipe-" .. side) end
table.insert(visuals,
{
  name = "output-pipe", always_draw = true, enabled_by_name = true, north_secondary_draw_order = -10,
  north_animation = pipe("north"), east_animation = pipe("east"), south_animation = pipe("south"), west_animation = pipe("west"),
})
table.insert(visuals,
{
  name = "input-pipe", always_draw = true, enabled_by_name = true, south_secondary_draw_order = -10,
  north_animation = pipe("south"), east_animation = pipe("west"), south_animation = pipe("north"), west_animation = pipe("east"),
})
-- The game draws a frozen one from the place of the pipe's connection.
local function frozen(side, shift) return sheet("pipe-" .. side .. "-frozen", {shift = shift}) end

return
{
  animation = {layers = {sheet("shadow", {draw_as_shadow = true, scale = 1}), sheet("base")}},
  states = states,
  working_visualisations = visuals,
  frozen_patch = sheet("frozen"),
  reset_animation_when_frozen = true,
  water_reflection = -- from the mod's art/reflection.py
  {
    pictures =
    {
      filename = path .. "reflection.png",
      priority = "extra-high",
      width = 40,
      height = 48,
      shift = {0, 3.125},
      variation_count = 1,
      scale = 5,
    },
    rotate = false,
    orientation_to_variation = false,
  },
  coils =
  {
    heats = sheet("hot", {frame_count = CELLS.hot, frame_sequence = numbers(100, function(f) return math.min(f, CELLS.hot) end)}), -- hot at the eighth, and stays so
    cools = sheet("hot", {frame_count = CELLS.hot, frame_sequence = numbers(CELLS.hot - 1, function(f) return CELLS.hot - f end)}),
  },
  remnants = sheet("remnants", {direction_count = 1}),
  pipes_frozen = {north = frozen("north", {-1, 3}), east = frozen("east", {-3, -1}), south = frozen("south", {1, -3}), west = frozen("west", {3, 1})},
}
