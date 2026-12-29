-- What one more and one less of a building cost where hundreds stand already, for dev/bench/bench.py crowd: everything
-- that Solarpunk's items place, one kind after another, in a dense field. The game tells scripts of a building that is gone
-- only at the end of the tick, so whole ticks are measured, not calls.
--
-- Each kind takes ROUND ticks. The odd rounds tell scripts of what is built, the even ones don't, so that the difference is ours.
-- "CROWD|kind|told or silent|what|tick" says in the log which tick to look at.

local config = require("config")
local ROUND = 90
local s

local function kinds()
  local list, seen = {}, {}
  for name, item in pairs(prototypes.item) do
    local entity, tile = item.place_result, item.place_as_tile_result
    if name:find("^solarpunk%-") and name:find(config.only, 1, true) then
      if entity and not seen[entity.name] then
        seen[entity.name] = true
        list[#list + 1] = {name = entity.name, wide = entity.tile_width, high = entity.tile_height, type = entity.type}
      elseif tile and not seen[tile.result.name] then
        seen[tile.result.name] = true
        list[#list + 1] = {name = tile.result.name, tile = true, wide = 1, high = 1}
      end
    end
  end
  table.sort(list, function(a, b) return a.name < b.name end)
  return list
end

local function square(name, side)
  local tiles = {}
  for x = -4, side do for y = -4, side do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
  return tiles
end

local function put(kind, i, across, told)
  local x, y = i % across * kind.wide + kind.wide / 2, math.floor(i / across) * kind.high + kind.high / 2
  if kind.tile then
    s.set_tiles({{name = kind.name, position = {x, y}}}, true, false, false, told)
    return
  end
  return s.create_entity{name = kind.name, position = {x, y}, force = "player", raise_built = told or nil, create_build_effect_smoke = false,
    auto_connect = false}
end

script.on_init(function()
  s = game.create_surface("crowd", {
    default_enable_all_autoplace_controls = false, starting_area = 1, water = 0,
    autoplace_settings = {
      entity = {treat_missing_as_default = false}, decorative = {treat_missing_as_default = false},
      tile = {treat_missing_as_default = false, settings = {["grass-1"] = {}}},
    },
  })
  s.request_to_generate_chunks({100, 100}, 8)
  s.force_generate_chunk_requests()
  s.freeze_daytime = true
  game.forces.player.enable_all_recipes()
  storage.surface, storage.kinds, storage.made = s, kinds(), {}
  log("CROWDKINDS|" .. #storage.kinds .. "|" .. ROUND)
end)

script.on_event(defines.events.on_tick, function(event)
  s = storage.surface
  local at = event.tick - 60
  local round, step = math.floor(at / ROUND), at % ROUND
  local kind = storage.kinds[math.floor(round / 2) + 1]
  if at < 0 or not kind then return end
  local told, made = round % 2 == 0, storage.made
  local count = math.min(config.count, math.floor(200 / kind.wide) * math.floor(200 / kind.high) - 3)
  local across = math.ceil(math.sqrt(count * kind.high / kind.wide)) + 1
  local function say(what, n) log("CROWD|" .. kind.name .. "|" .. (told and "told" or "silent") .. "|" .. what .. "|" .. n .. "|" .. event.tick) end
  local function gone(i) if made[i] and made[i].valid then made[i].destroy{raise_destroy = told} end end
  if step == 0 then
    if kind.name:find("sun%-lily") then s.set_tiles(square("water", 210), false, false, false) end
    if kind.type == "locomotive" then
      for y = 0, 200, 8 do for x = 0, 200, 2 do s.create_entity{name = "straight-rail", position = {x, y}, direction = defines.direction.east, force = "player"} end end
    end
  elseif step == 5 then
    if kind.tile then
      local tiles = {}
      for i = 0, count - 1 do tiles[#tiles + 1] = {name = kind.name, position = {i % across, math.floor(i / across)}} end
      s.set_tiles(tiles, true, false, false, told)
      say("build all", count)
    elseif kind.type == "locomotive" then
      for i = 0, count - 1 do
        made[#made + 1] = s.create_entity{name = kind.name, position = {4 + i % 25 * 8, math.floor(i / 25) * 8}, direction = defines.direction.east,
          force = "player", raise_built = told or nil}
      end
      say("build all", #made)
    else
      for i = 0, count - 1 do made[#made + 1] = put(kind, i, across, told) end
      say("build all", #made)
    end
  elseif step == 40 and kind.type ~= "locomotive" then
    storage.last = put(kind, count, across, told)
    say("one more", kind.tile and 1 or storage.last and 1 or 0)
  elseif step == 50 then
    if kind.tile then s.set_tiles({{name = "grass-1", position = {across / 2, 3}}}, true, false, false, told)
    else gone(math.floor(#made / 2) + 1) end
    say("one less", 1)
  elseif step == 60 then
    if kind.tile then
      local tiles = square("grass-1", 210)
      s.set_tiles(tiles, true, false, false, told)
    else
      for i = 1, #made do gone(i) end
      if storage.last and storage.last.valid then storage.last.destroy{raise_destroy = told} end
    end
    say("all gone", kind.tile and count or #made)
    storage.made, storage.last = {}, nil
  elseif step == 75 then
    for _, left in pairs(s.find_entities_filtered{type = "character", invert = true}) do left.destroy() end
    s.set_tiles(square("grass-1", 210), false, false, false, false)
    rendering.clear("solarpunk-bench-crowd")
  end
end)
