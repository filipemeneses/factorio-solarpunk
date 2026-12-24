-- The beetle suit (Space Age): made from a mech armor, and a choice beside it. It carries and flies as the mech
-- does and has a larger grid, but it is leather and wing covers instead of plate, so it stops less.
local NAME = "solarpunk-beetle-suit"
local mech = data.raw["armor"]["mech-armor"]
if not mech then return end -- another mod removed what it is made from

local function sound(name, volume)
  return {filename = "__solarpunk__/sound/beetle-suit-" .. name .. ".ogg", volume = volume, aggregation = {max_count = 2, remove = true, count_already_playing = true}}
end

local moves = {}
for i = 1, 8 do moves[i] = {filename = "__solarpunk__/sound/beetle-suit-moves-" .. i .. ".ogg", volume = 0.4} end

local suit = table.deepcopy(mech) -- its 50 slots, so nothing falls out of the bag by the change
suit.name = NAME
suit.icon, suit.icons, suit.icon_size = "__solarpunk__/graphics/icons/beetle-suit.png", nil, 64
suit.order = (mech.order or "f") .. "-b[beetle-suit]"
suit.factoriopedia_simulation = nil
suit.equipment_grid = NAME
suit.resistances = -- the modular armor's: with the extra room full of shields the suit lasts about as long as the mech
{
  {type = "physical", decrease = 6, percent = 30},
  {type = "acid", decrease = 0, percent = 50},
  {type = "explosion", decrease = 30, percent = 35},
  {type = "fire", decrease = 0, percent = 40},
}
suit.provides_flight = true
suit.takeoff_sound = sound("takeoff", 0.2)
suit.landing_sound = sound("landing", 0.3)
suit.flight_sound = {sound = {filename = "__solarpunk__/sound/beetle-suit-flight.ogg", volume = 0.2}}
suit.steps_sound = nil -- boots of leather, so the ground's own footsteps stay
suit.moving_sound = {variations = moves, advanced_volume_control = mech.moving_sound and mech.moving_sound.advanced_volume_control}

local technology =
{
  type = "technology", name = NAME,
  icon = "__solarpunk__/graphics/technology/beetle-suit.png", icon_size = 256,
  effects = {{type = "unlock-recipe", recipe = NAME}},
  prerequisites = {},
  unit =
  {
    count = 5000, -- as the mech armor
    ingredients =
    {
      {"automation-science-pack", 1},
      {"logistic-science-pack", 1},
      {"chemical-science-pack", 1},
      {"military-science-pack", 1},
      {"utility-science-pack", 1},
      {"space-science-pack", 1},
      {"electromagnetic-science-pack", 1},
      {"agricultural-science-pack", 1},
    },
    time = 60,
  },
}
for _, name in ipairs({"mech-armor", "carbon-fiber"}) do
  if data.raw["technology"][name] then table.insert(technology.prerequisites, name) end
end

data:extend({
  suit,
  technology,
  {type = "equipment-grid", name = NAME, width = 12, height = 12, equipment_categories = {"armor"}}, -- the mech's is 10x12
  {
    type = "recipe", name = NAME, enabled = false, energy_required = 60,
    ingredients =
    {
      {type = "item", name = "mech-armor", amount = 1},
      {type = "item", name = "carbon-fiber", amount = 200},
      {type = "item", name = "processing-unit", amount = 100},
      {type = "item", name = "superconductor", amount = 50},
      {type = "item", name = "wood", amount = 50},
    },
    results = {{type = "item", name = NAME, amount = 1}},
  },
})

require("prototypes.compat.beetle-suit-looks")(NAME)
