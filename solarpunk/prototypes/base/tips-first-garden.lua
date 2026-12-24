-- The scene of the tip "A first garden" (tips.lua), run by the game inside its window: three planter boxes
-- wilt on bare soil; a rainwater collector is built, one box drinks from it and a sprinkler rains over the
-- others; their garden fills the ground up to a stone path. About 24 s, over and over.

local STEP, ROUND = 7, 1470          -- ticks between two bits of growth, and for the whole scene
local BUILT = 175                    -- when the collector comes
local THIRST, RECOVERY, GROWTH = 6, 20, 5.5 -- seconds that pass for the boxes in a STEP; a tile takes 5.5

local surface = game.surfaces[1]
game.simulation.camera_position = {0.5, 0}
game.simulation.camera_zoom = 1

for x = -1, 0 do for y = -1, 0 do surface.set_chunk_generated_status({x, y}, defines.chunk_generated_status.entities) end end
for _, entity in pairs(surface.find_entities_filtered{}) do entity.destroy() end
surface.destroy_decoratives{}

local ground, soil = {}, {}
for x = -32, 31 do
  for y = -32, 31 do
    local path = y == 5 or y == 6
    local tile = {name = path and "stone-path" or "dirt-4", position = {x, y}}
    ground[#ground + 1] = tile
    if not path then soil[#soil + 1] = tile end
  end
end
surface.set_tiles(ground)

local function build(name, x, y)
  return surface.create_entity{name = name, position = {x, y}, force = "player", raise_built = true}
end
for _, tree in pairs({{"tree-04", -14.5, -6}, {"tree-02", 15, -7.5}, {"tree-05", -12, 9}, {"tree-02", 13, 9.5}}) do
  surface.create_entity{name = tree[1], position = {tree[2], tree[3]}}
end
for x = -3.5, 3.5 do build("pipe", x, -0.5) end

local built = {}
script.on_nth_tick(STEP, function(event)
  local tick = event.tick % ROUND
  if tick == 0 then
    for _, entity in pairs(built) do entity.destroy() end
    surface.set_tiles(soil)
    surface.destroy_decoratives{}
    built =
    {
      build("solarpunk-planter-box", -7, 0), build("solarpunk-planter-box", 5, -5), build("solarpunk-planter-box", 9, 1),
      build("solarpunk-sprinkler", 4.5, -0.5),
    }
  elseif tick == BUILT then
    built[#built + 1] = build("solarpunk-rainwater-collector", -5, 0)
    -- It takes a while to fill a sprinkler, which starts with a full tank here.
    built[4].insert_fluid{name = "water", amount = 1000}
  end
  local seconds = tick < BUILT and THIRST or tick < BUILT + 120 and RECOVERY or GROWTH
  remote.call("solarpunk-planters", "hurry", seconds)
end)
