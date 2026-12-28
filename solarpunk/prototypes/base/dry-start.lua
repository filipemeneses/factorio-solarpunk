-- Dry start: a choice in the new game window, where Nauvis is a desert to turn green. Map generation alone makes it, with no
-- script, so the window's preview shows it, and whoever doesn't pick it gets the map they always had. The reasons for the
-- numbers are in DESIGN.md.
--
-- Only maps that chose it use the expressions below. They are saved by name: changing one changes the land that those maps
-- have yet to explore. If the mod is removed, the game leaves them out and goes on with the desert's own settings.

-- Alien Biomes lays its own land, where the first lake can lie in snow or lava and no wood would grow round it.
if mods["alien-biomes"] then return end

local name = "solarpunk-dry-start"
local expressions = data.raw["noise-expression"]

-- The oasis: a ring of green round the first lake, which every map has within sight of the start. Its shore lies where this
-- distance is 24, with the same noise as in the game's own formula (elevation_nauvis_function), so that the ring follows it.
local SHORE = 24
local WIDTH = 13   -- tiles, from the shore to the last grass
local FADE = 5     -- of which the outer ones turn from soil to grass
local TREES = 0.022 -- the chance of a tree of each of the two kinds, on every tile of the ring

data:extend({
  {
    type = "noise-expression",
    name = name .. "-oasis", -- from 0 outside to 1 inside
    expression = "clamp((" .. SHORE + WIDTH .. " - lake_distance - lake_noise) / " .. FADE .. ", 0, 1)",
    local_expressions =
    {
      lake_distance = "distance_from_nearest_point{x = x, y = y, points = starting_lake_positions, maximum_distance = 1024}",
      lake_noise = "quick_multioctave_noise_persistence{x = x, y = y, seed0 = map_seed, seed1 = 14, input_scale = 1/8,\z
                                                        output_scale = 0.8, octaves = 4, octave_input_scale_multiplier = 0.5,\z
                                                        persistence = 0.68}",
    },
  },
  {
    type = "noise-expression",
    name = name .. "-moisture",
    -- Some maps begin in a region too wet for the bias alone. This dries out the first 300 tiles whatever they were, and
    -- less and less from there to 900. The game's own slider for the starting area can do it too, but only all the way
    -- to a sharp round edge.
    expression = "max(moisture_nauvis - clamp((900 - distance) / 600, 0, 1), 0.75 * var('" .. name .. "-oasis'), 0)",
  },
})

local names = {["control:moisture:bias"] = "-0.5", moisture = name .. "-moisture"}
-- The oasis's trees. They also grow wherever else they would.
for _, tree in pairs({"tree_02", "tree_04"}) do
  local wild = expressions[tree]
  if wild then
    local own = table.deepcopy(wild)
    own.name = name .. "-" .. tree:gsub("_", "-")
    own.expression = "max(" .. wild.expression .. ", " .. TREES .. " * var('" .. name .. "-oasis') * clamp(1 + 2 * tree_small_noise, 0, 3))"
    data:extend({own})
    names[tree] = own.name
  end
end

data.raw["map-gen-presets"]["default"][name] =
{
  order = "s[solarpunk]-a[dry-start]",
  basic_settings =
  {
    property_expression_names = names,
    autoplace_controls =
    {
      trees = {frequency = 0.5, size = 0.75}, -- mostly dead ones, two wood each: the way back for whoever felled the oasis
      coal = {frequency = 0.33, size = 0.5},
      water = {frequency = 1, size = 0.5},
    },
    starting_area = 1.5, -- sand and dead trees take up little smoke: nests further out make up for it
  },
  advanced_settings =
  {
    pollution = {ageing = 0.5}, -- all land takes up half the smoke, as in a death world, so it drifts further. A map copies this when it begins
  },
}
