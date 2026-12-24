-- Garden tiles: only garden grass can be crafted, after Gardening, and the rest grow in clean air, slower in dirty air
-- and not at all in very dirty air,
-- and a grown tile keeps what stands on it, the ground under it and its own item.
local TIERS = {
  "solarpunk-garden-grass", "solarpunk-flower-meadow", "solarpunk-cottage-garden",
  "solarpunk-flower-garden", "solarpunk-flower-carpet",
}
local function set_speed(speed) remote.call("solarpunk-gardens", "set_growth_speed", speed) end
-- Three lawns of 16x16 tiles. The clean one lies across a chunk border, the others inside one chunk each.
local CLEAN, DIRTY, SMOKY = {{24,8},{40,24}}, {{72,8},{88,24}}, {{104,8},{120,24}}
local FULL = 256

local function counts(area)
  local s, list = game.surfaces[1], {}
  for tier, name in ipairs(TIERS) do list[tier] = s.count_tiles_filtered{area=area, name=name} end
  return list
end

script.on_init(function()
  local s = game.surfaces[1]
  s.request_to_generate_chunks({64,16}, 3)
  s.force_generate_chunk_requests()
  for _, e in pairs(s.find_entities_filtered{area={{0,0},{128,32}}}) do e.destroy() end
  local ground = {}
  for x = 0, 127 do for y = 0, 31 do ground[#ground+1] = {name="grass-1", position={x,y}} end end
  s.set_tiles(ground)

  local recipes = game.forces.player.recipes
  assert(not recipes[TIERS[1]].enabled)
  game.forces.player.technologies["solarpunk-gardening"].researched = true
  assert(recipes[TIERS[1]].enabled)
  for tier, name in ipairs(TIERS) do
    if tier > 1 then assert(not recipes[name], name .. " can't be crafted") end
    assert(prototypes.tile[name].mineable_properties.products[1].name == name, "flowers can be moved")
    assert(prototypes.item[name].place_as_tile_result.result.name == name)
  end

  local p = game.map_settings.pollution
  p.enabled, p.diffusion_ratio, p.ageing = true, 0, 0
  s.pollute({80,16}, 2000) -- the lawn itself absorbs a little
  s.pollute({112,16}, 240) -- a quarter as fast

  local lawn = {}
  for _, area in pairs{CLEAN, DIRTY, SMOKY} do
    for x = area[1][1], area[2][1] - 1 do for y = area[1][2], area[2][2] - 1 do
      lawn[#lawn+1] = {name=TIERS[1], position={x,y}}
    end end
  end
  storage.chest = s.create_entity{name="wooden-chest", position={30.5,12.5}, force="player"}
  s.set_tiles(lawn, true, false, false, true)
end)

local at_seconds =
{
  [1] = function() set_speed(0) end, -- the mod is ready only after this script's on_init
  [30] = function()
    assert(counts(CLEAN)[1] == FULL, "speed 0 keeps a garden as it is")
    set_speed(100)
  end,
  [60] = function()
    local clean = counts(CLEAN)
    log("Clean lawn after 50 minutes' growth: " .. table.concat(clean, " "))
    assert(clean[1] < FULL and clean[2] > 0, "clean air grows flowers")
    local smoky = counts(SMOKY)
    log("Lawn in air four times as dirty: " .. table.concat(smoky, " "))
    assert(smoky[1] < FULL and smoky[1] > clean[1], "dirty air grows them too, only slower")
  end,
  [240] = function(s)
    local clean = counts(CLEAN)
    log("Clean lawn after 5.8 hours' growth: " .. table.concat(clean, " "))
    assert(clean[1] == 0 and clean[4] > 0, "tier after tier")
    assert(counts(DIRTY)[1] == FULL, "very dirty air keeps a garden waiting")
    s.pollute({80,16}, -5000)
  end,
  [300] = function() assert(counts(DIRTY)[1] < FULL, "and it grows once the air clears") end,
  [1500] = function(s)
    assert(counts(CLEAN)[5] == FULL and counts(DIRTY)[5] == FULL, "up to the last, everywhere")
    assert(storage.chest.valid, "what stands on the garden stays")
    assert(s.get_tile(30, 12).hidden_tile == "grass-1", "the ground is still under it")
    log("PASS gardens")
    script.finish_test()
  end,
}

script.on_nth_tick(60, function(event)
  local check = at_seconds[event.tick / 60]
  if check then check(game.surfaces[1]) end
end)
