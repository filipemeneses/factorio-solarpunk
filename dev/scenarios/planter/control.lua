-- Planter boxes: what they cost, how much pollution they absorb, and that they stay green in dirty air,
-- dry out in very dirty air and recover in clean air, whatever the player planted in them. All have water: the planter-garden test
-- covers thirst and gardens. Chunk centres are used as spots, so each box has a chunk to itself.
local NAME = "solarpunk-planter-box"
local OLD = "solarpunk-planter-box-irrigated"
local GREEN, WILTING, DRY = 1, 2, 3
local CLEAN, EDGE, DIRTY, EMPTY, BUILT, SMOKY = {16,16}, {48,16}, {80,16}, {112,16}, {16,48}, {80,48}

local function near(value, expected, slack, what)
  assert(math.abs(value - expected) <= slack, what .. ": " .. value .. ", expected " .. expected)
end

local function surface() return game.surfaces[1] end
local PLANTINGS = 6
-- The variation holds both: three looks of the first planting, then three of the second, and so on.
local function look(box) return (box.graphics_variation - 1) % 3 + 1 end
local function planting(box) return math.floor((box.graphics_variation - 1) / 3) + 1 end
local function place(name, at)
  local x, y = at[1] or at.x, at[2] or at.y
  surface().create_entity{name="solarpunk-rainwater-collector", position={x-2, y}, force="player", raise_built=true}
  return assert(surface().create_entity{name=name, position=at, force="player", raise_built=true})
end

script.on_init(function()
  local s = surface()
  s.request_to_generate_chunks({64,32}, 4)
  s.force_generate_chunk_requests()
  for _, e in pairs(s.find_entities_filtered{area={{-32,-32},{160,96}}}) do e.destroy() end
  local tiles = {}
  for x = -32, 159 do for y = -32, 95 do tiles[#tiles+1] = {name="refined-concrete", position={x,y}} end end
  s.set_tiles(tiles)

  local f = game.forces.player
  assert(not f.recipes[NAME].enabled and f.technologies["solarpunk-gardening"], "waits for Gardening")
  for _, i in pairs(f.recipes[NAME].ingredients) do
    assert(i.type == "item" and (i.name == "wood" or i.name == "stone-brick"), "no pipes or circuits")
  end

  -- Pollution stays where the test puts it: only planter boxes take any away.
  local p = game.map_settings.pollution
  p.enabled, p.diffusion_ratio, p.ageing = true, 0, 0
  assert(p.min_pollution_to_damage_trees == 60)
  s.pollute(CLEAN, 30)
  s.pollute(EDGE, 60)
  s.pollute(DIRTY, 2000)
  s.pollute(SMOKY, 120)
  s.pollute(EMPTY, 1000)

  storage.clean, storage.edge, storage.dirty = place(NAME, CLEAN), place(NAME, EDGE), place(NAME, DIRTY)
  storage.smoky = place(NAME, SMOKY)
  assert(storage.clean.fluids_count == 0 and not storage.clean.electric_network_id)
end)

local at_seconds =
{
  [1] = function(s) -- the mod starts listening after this script's on_init
    -- A box from an old blueprint turns into today's box.
    s.create_entity{name=OLD, position=BUILT, force="player", raise_built=true}
    assert(s.count_entities_filtered{name=OLD} == 0 and s.count_entities_filtered{name=NAME, position=BUILT} == 1)
    -- A box built with a dry look, as a blueprint of a dry box has, starts green.
    local copy = s.create_entity{name=NAME, position={24,48}, force="player", variation=DRY}
    copy.graphics_variation = DRY
    script.raise_script_built{entity=copy}
    assert(copy.graphics_variation == GREEN)
    -- It keeps its planting, though, and so do a ghost and a blueprint of it.
    for i = 1, PLANTINGS do
      local position = {24 + i * 3, 56}
      local ghost = s.create_entity{name="entity-ghost", inner_name=NAME, position=position, force="player"}
      ghost.graphics_variation = i * 3 -- dry
      assert(ghost.graphics_variation == i * 3, "a ghost has plantings too")
      local _, box = ghost.revive{raise_revive=true}
      assert(planting(box) == i and look(box) == GREEN, "a dry blueprint of planting " .. i)
    end
    local inventory = game.create_inventory(1)
    inventory.insert("blueprint")
    inventory[1].create_blueprint{surface=s, force="player", area={{25,54},{44,58}}}
    local seen = {}
    for _, e in pairs(inventory[1].get_blueprint_entities()) do seen[e.variation or 1] = true end
    for i = 1, PLANTINGS do assert(seen[i * 3 - 2], "a blueprint keeps planting " .. i) end
    inventory.destroy()
    storage.dirty.graphics_variation = 4 -- lavender, from here on
  end,
  [30] = function() assert(look(storage.dirty) == GREEN, "it starts out green") end,
  [60] = function(s)
    near(30 - s.get_pollution(CLEAN), 0.5, 0.02, "a green box in a minute")
    assert(s.get_pollution(SMOKY) == 120, "a box is no air filter for a factory")
  end,
  [90] = function() assert(look(storage.dirty) == WILTING) end,
  [130] = function(s)
    assert(look(storage.dirty) == DRY)
    assert(planting(storage.dirty) == 2, "dry lavender is still lavender")
    storage.left = s.get_pollution(DIRTY)
    assert(storage.left == 2000, "very dirty air is too much for it: it absorbs nothing")
  end,
  [200] = function(s)
    assert(s.get_pollution(DIRTY) == storage.left, "a dry box absorbs nothing")
    assert(s.get_pollution(EMPTY) == 1000)
    assert(look(storage.clean) == GREEN and look(storage.edge) == GREEN, "60 is still clean")
    assert(look(storage.smoky) == GREEN, "and 120 is no harm")
    s.pollute(DIRTY, 60 - storage.left)
  end,
  [215] = function() assert(look(storage.dirty) == DRY, "it takes a moment to come back") end,
  [260] = function() assert(look(storage.dirty) == WILTING) end,
  [345] = function(s)
    assert(storage.dirty.graphics_variation == 4, "green lavender again")
    assert(s.get_pollution(DIRTY) < 60, "and it absorbs again")
    storage.dirty.destroy()
    storage.left = s.get_pollution(DIRTY)
  end,
  [360] = function(s)
    assert(s.get_pollution(DIRTY) == storage.left)
    log("PASS planter")
    script.finish_test()
  end,
}

script.on_nth_tick(60, function(event)
  local check = at_seconds[event.tick / 60]
  if check then check(surface()) end
end)
