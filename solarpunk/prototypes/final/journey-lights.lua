-- Each planet's light joins the journey tree's recipe, and hangs on a limb of its own, if there is such a thing
-- (prototypes/base/journey-lights.lua). It runs in data-updates, when every light has its item.
local lights = require("prototypes.base.journey-lights")
local look = require("scripts.journey-look")

local NAME = "solarpunk-journey-tree"
local tree = data.raw["simple-entity-with-owner"][NAME]
local recipe, technology = data.raw["recipe"][NAME], data.raw["technology"][NAME] -- the recipe is Space Age's

local known = {}
for _, name in pairs(technology.prerequisites) do known[name] = true end

-- What opens a light may open other things too, and have a name of its own (prototypes/steps.lua). So it is found by what it does.
local opener = {}
for name, one in pairs(data.raw["technology"]) do
  for _, effect in pairs(one.effects or {}) do
    if effect.type == "unlock-recipe" and not one.hidden then opener[effect.recipe] = opener[effect.recipe] or name end
  end
end

local hung = {}
for _, light in ipairs(lights) do
  if data.raw["item"][light.item] then
    hung[#hung + 1] = light
    if recipe then recipe.ingredients[#recipe.ingredients + 1] = {type = "item", name = light.item, amount = lights.amount} end
    local first = opener[light.item]
    if first and not known[first] then
      known[first] = true
      table.insert(technology.prerequisites, first)
    end
  end
end

-- A string of each light is a layer of the tree's picture, so that what stands in front of the tree also hides them. The young tree is
-- too small for them. What they light is only drawn at night: the game shows the visualisations of the same number as the picture.
local path = "__solarpunk__/graphics/entity/" .. NAME .. "/"
local sizes = require(path .. NAME .. "-graphics")
local function picture(kind, stage, light, extra)
  local file = kind .. "-" .. stage .. "-" .. light.planet
  local sprite = {filename = path .. file .. ".png", scale = 0.5, priority = "medium"}
  for key, value in pairs(sizes[file]) do sprite[key] = value end
  for key, value in pairs(extra or {}) do sprite[key] = value end
  return sprite
end

-- What a tree that gives has besides. In its wood light rises from the roots to the crowns and runs out through their leaves, one
-- surge in 4 seconds, as its breath (sound/journey-tree-giving.ogg). Petals fall from every crown, and points of light rise. No script does any of it.
local SURGE = 238 -- ticks
local crowns = -- of the full-grown tree, in tiles: where on the picture, and the colour of its light
{
  {x = -4.05, up = 3.4, color = {1, 0.80, 0.45}},
  {x = -2.75, up = 6.0, color = {1, 0.55, 0.35}},
  {x = 0.25, up = 7.1, color = {0.75, 0.95, 0.55}},
  {x = 3.15, up = 5.8, color = {0.75, 0.62, 1}},
  {x = 4.25, up = 3.0, color = {0.55, 0.85, 1}},
}

local function alive(stage)
  local file, size, show = "sap-" .. stage, look.sizes[stage], {}
  local sap = {filename = path .. file .. ".png", animation_speed = 0, draw_as_glow = true, priority = "medium"} -- over the wood, not added to it: blue light added to brown wood is white
  for key, value in pairs(sizes[file]) do sap[key] = value end
  sap.dice = 4 -- packed as 4x4 pieces: the empty space between the branches stays out of video memory
  sap.animation_speed = sap.frame_count / SURGE
  sap.shift = {sap.shift[1], sap.shift[2] - 0.1} -- a little nearer to the viewer, or the tree would hide it
  show[1] = {count = 1, offset_y = {0.1, 0.1}, animation = sap}
  for i, crown in ipairs(crowns) do
    local x, up, wide = crown.x * size, crown.up * size, 1.6 * size
    show[#show + 1] = {count = 1, light = {intensity = 0.4, size = 11 * size, shift = {x, -up}, color = crown.color}, animation = util.empty_sprite()} -- open flowers shine: by night they are what one sees of it
    local fall = 0.013 -- tiles a tick
    show[#show + 1] =
    {
      count = 3,
      period = math.floor((up + 1.2) / fall),
      offset_x = {x - wide, x + wide}, offset_y = {0.3, 2.1}, offset_z = {up + 0.6, up + 1.8},
      speed_x = {-0.003, 0.004}, speed_y = {0, 0}, speed_z = {-1.1 * fall, -0.9 * fall},
      fade_in_progress_duration = 0.08, fade_out_progress_duration = 0.12,
      affected_by_wind = true, can_lay_on_the_ground = true, render_layer = "object",
      animation = {filename = path .. "petal.png", y = 16 * (i - 1), width = 16, height = 16, scale = 0.5, frame_count = 16, line_length = 16, animation_speed = 0.17, priority = "low"},
    }
    show[#show + 1] =
    {
      count = 3,
      period = 480,
      offset_x = {x - wide, x + wide}, offset_y = {0.3, 0.6}, offset_z = {up - 1, up + 1},
      speed_x = {-0.002, 0.002}, speed_y = {0, 0}, speed_z = {0.002, 0.006},
      fade_in_progress_duration = 0.35, fade_out_progress_duration = 0.45, scale = {0.5, 1},
      affected_by_wind = true, can_lay_on_the_ground = false, render_layer = "higher-object-under",
      animation = {filename = path .. "mote.png", width = 24, height = 24, scale = 0.5, tint = crown.color, draw_as_glow = true, blend_mode = "additive", priority = "low", flags = {"smoke"}},
    }
  end
  return show
end

local nights = {{count = 1, animation = util.empty_sprite()}} -- an entry must show something
for stage = look.first_flowers, #look.stages do
  for _, open in ipairs({true, false}) do
    local variation, glows = look.variation(stage, open), open and alive(stage) or {}
    local layers = tree.pictures[variation].layers
    for _, light in ipairs(hung) do
      layers[#layers + 1] = picture("light", stage, light)
      glows[#glows + 1] =
      {
        count = 1,
        light = {intensity = 0.25 / #hung + 0.06, size = 7 + stage, shift = {0, 2.5 + 0.75 * stage}, color = light.color}, -- a bench before the tree. Wider or nearer, it outshines the flowers on the trunk
        animation = picture("glow", stage, light, {draw_as_light = true, blend_mode = "additive"}),
      }
    end
    nights[variation] = glows
  end
end
tree.stateless_visualisation_variations = nights
