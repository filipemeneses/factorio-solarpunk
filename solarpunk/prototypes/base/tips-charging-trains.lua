-- The scene of the tip "Charging solar trains" (tips.lua), run by the game inside its window: a solar
-- locomotive stops with its rear end beside a charging post, the cable plugs in, the battery fills, and the
-- train goes on. About 15 s, over and over.

local ROUND = 900
local WAIT = 480      -- ticks at the stop
local LOCO = "solarpunk-solar-locomotive"
local FULL = prototypes.item[LOCO .. "-charge"].fuel_value

local surface = game.surfaces[1]
game.simulation.camera_position = {0, -1}
game.simulation.camera_zoom = 1.4
remote.call("solarpunk-view", "always", true) -- the window has no player to draw the cable for

for x = -3, 2 do for y = -1, 0 do surface.set_chunk_generated_status({x, y}, defines.chunk_generated_status.entities) end end
for _, entity in pairs(surface.find_entities_filtered{}) do entity.destroy() end
surface.destroy_decoratives{}
local ground = {}
for x = -96, 95 do
  for y = -32, 31 do ground[#ground + 1] = {name = "solarpunk-garden-grass", position = {x, y}} end
end
surface.set_tiles(ground)

local function build(name, x, y, direction)
  return surface.create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true}
end
for x = -93, 93, 2 do build("straight-rail", x, 1, defines.direction.east) end
build("train-stop", 7, 3, defines.direction.east).backer_name = "1"
build("train-stop", 85, 3, defines.direction.east).backer_name = "2"

-- The network: solar panels in view, and the rest of the power out of it.
build("solarpunk-charging-post", 1.5, -1.5)
build("medium-electric-pole", 1.5, -6.5)
for _, x in pairs({-2.5, 5.5}) do build("solar-panel", x, -6.5) end
build("medium-electric-pole", 1.5, -14.5)
local source = build("electric-energy-interface", 4, -15)
source.power_production, source.electric_buffer_size = 1e6, 1e8

local loco
script.on_nth_tick(1, function(event)
  local tick = event.tick % ROUND
  if tick == 0 then
    for _, carriage in pairs(surface.find_entities_filtered{type = {"locomotive", "cargo-wagon"}}) do carriage.destroy() end
    loco = build(LOCO, -28, 1, defines.direction.east)
    build("cargo-wagon", -35, 1, defines.direction.east)
    build("cargo-wagon", -42, 1, defines.direction.east)
    local train = loco.train
    train.schedule =
    {
      current = 1,
      records =
      {
        {station = "1", wait_conditions = {{type = "time", ticks = WAIT}}},
        {station = "2", wait_conditions = {{type = "time", ticks = ROUND}}},
      },
    }
    train.manual_mode = false
    train.speed = 0.25
  elseif loco and loco.valid and loco.burner.currently_burning and loco.train.state == defines.train_state.wait_station then
    -- The real charge takes over half a minute. This fills the battery while the train stands here.
    loco.burner.remaining_burning_fuel = math.min(FULL, loco.burner.remaining_burning_fuel + FULL / (WAIT - 60))
  end
end)
