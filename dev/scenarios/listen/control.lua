-- The stage dev/listen.py records: see there. settings.lua beside this file is written by it.
local set = require("settings")

local HALF = 60 -- tiles of flat ground each way
local TIERS = {"garden-grass", "flower-meadow", "cottage-garden", "flower-garden", "flower-carpet"}

local function build(surface)
  local tiles = {}
  local lake = set.stage == "tiers" or set.stage == "wood" or set.stage == "shore"
  local gardens = set.stage ~= "forest" and set.stage ~= "shore"
  for x = -HALF, HALF - 1 do
    for y = -HALF, HALF - 1 do
      local name = "grass-1"
      if lake and x >= 13 and math.abs(y) < 12 then
        name = "water"
      elseif gardens and x >= -12 and x < 13 and math.abs(y) < 12 then
        name = "solarpunk-" .. (set.stage == "lawn" and TIERS[1] or set.stage == "carpet" and TIERS[5] or TIERS[math.max(1, math.min(5, math.floor((x + 10) / 4) + 1))])
      end
      tiles[#tiles + 1] = {name = name, position = {x, y}}
    end
  end
  for _, entity in pairs(surface.find_entities_filtered{area = {{-HALF, -HALF}, {HALF, HALF}}, type = "character", invert = true}) do
    entity.destroy()
  end
  surface.set_tiles(tiles, true, false, true, true)
  if set.stage == "forest" or set.stage == "wood" then
    for x = -30, 30, 3 do
      for y = -30, 30, 3 do
        if (x + y) % 2 == 0 and x ~= 0 then surface.create_entity{name = "tree-01", position = {x, y}} end
      end
    end
  end
end

script.on_event(defines.events.on_player_created, function(event)
  local player = game.get_player(event.player_index)
  local surface = game.surfaces.nauvis
  surface.request_to_generate_chunks({0, 0}, 3)
  surface.force_generate_chunk_requests()
  surface.peaceful_mode = true
  game.forces.enemy.kill_all_units()
  build(surface)
  player.teleport({0.5, 0.5}, surface)
  surface.daytime = set.from
  surface.freeze_daytime = true
  storage.darkness = {}
  storage.start = game.tick + 180 -- let the loading and the first sounds settle
end)

script.on_nth_tick(60, function(event)
  if not storage.start or event.tick < storage.start then return end
  local surface = game.surfaces.nauvis
  if not storage.began then
    storage.began = event.tick
    surface.freeze_daytime = not set.run
    helpers.write_file("start", "")
  end
  storage.darkness[#storage.darkness + 1] = surface.darkness
  if event.tick - storage.began == set.seconds * 60 then
    helpers.write_file("listen.json", helpers.table_to_json{darkness = storage.darkness})
  end
end)
