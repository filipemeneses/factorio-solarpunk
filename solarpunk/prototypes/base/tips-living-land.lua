-- The scene of the tip "Living land" (tips.lua), run by the game inside its window: two furnaces smoke
-- and the land dries out; they stop, and it all comes back, except for one dead tree. About 24 s, over
-- and over.

local STEP, ROUNDS = 5, 6 -- ticks between two bits of work, and bits from one change to the next, so the land script keeps up
local DIRTY, WORN, CLEAN, ROUND = 120, 660, 780, 1440 -- when the furnaces start, the land is worn, they stop, and it starts over

local surface = game.surfaces[1]
game.simulation.camera_position = {0, 0}
game.simulation.camera_zoom = 1

-- Only these four chunks, for less work: the window shows no more.
local CHUNKS = {{-1, -1}, {0, -1}, {-1, 0}, {0, 0}}
-- In a simulation no chunk counts as generated until a script says so, and the land script asks.
for _, chunk in pairs(CHUNKS) do surface.set_chunk_generated_status(chunk, defines.chunk_generated_status.entities) end
for _, entity in pairs(surface.find_entities_filtered{}) do entity.destroy() end
local tiles = {}
for x = -32, 31 do
  for y = -32, 31 do tiles[#tiles + 1] = {name = x + y > 4 and "grass-2" or "grass-1", position = {x, y}} end
end
surface.set_tiles(tiles)
surface.destroy_decoratives{}
-- The tufts the land script would leave on healed grass (GREEN and TUFT_CHANCE there), so that every round looks alike.
local tufts, kinds = {}, {"green-hairy-grass", "green-carpet-grass", "green-small-grass", "green-bush-mini"}
for _, tile in pairs(tiles) do
  if math.random() < 0.25 then tufts[#tufts + 1] = {name = kinds[math.random(#kinds)], position = tile.position, amount = 1} end
end
surface.create_decoratives{check_collision = true, decoratives = tufts}

storage.furnaces, storage.trees = {}, {}
for _, x in pairs({-1.5, 1.5}) do
  storage.furnaces[#storage.furnaces + 1] = surface.create_entity{name = "steel-furnace", position = {x, 0}, force = "player"}
end
for _, tree in pairs({
  {"tree-04", -9, -3}, {"tree-02", -7, 4}, {"tree-05", 7, -2.5}, {"tree-04", 9.5, 3.5}, {"tree-08", 4.5, 4.5}, {"tree-02", -4.5, -3.5},
}) do
  storage.trees[#storage.trees + 1] = surface.create_entity{name = tree[1], position = {tree[2], tree[3]}}
end
surface.create_entity{name = "dead-grey-trunk", position = {-10.5, 2}}

-- The share of a stretch of time that has passed.
local function share(tick, from, to) return math.max(0, math.min(1, (tick - from) / (to - from))) end

script.on_nth_tick(STEP, function(event)
  local tick = event.tick % ROUND
  local wear = share(tick, DIRTY, WORN) - share(tick, CLEAN, ROUND - 180)
  if tick % (STEP * ROUNDS) == 0 then
    remote.call("solarpunk-land", "watch", 1, CHUNKS)
    remote.call("solarpunk-land", "set_wear", wear, true)
  end
  remote.call("solarpunk-land", "hurry", 45)
  for i, tree in pairs(storage.trees) do
    -- Up to 10 steps, the most a tree can lose and still heal (scripts/dead-trees.lua), one tree a little after the other.
    local lost = math.floor(math.max(0, math.min(1, wear * 1.4 - i * 0.06)) * 10)
    tree.tree_stage_index = lost > 5 and 2 or 1
    tree.tree_gray_stage_index = lost > 5 and lost - 4 or lost
  end
  for _, furnace in pairs(storage.furnaces) do
    if tick == DIRTY then
      furnace.insert{name = "coal", count = 5}
      furnace.insert{name = "iron-ore", count = 50}
    elseif tick == CLEAN then
      furnace.get_fuel_inventory().clear()
      furnace.burner.remaining_burning_fuel = 0
    end
  end
end)
