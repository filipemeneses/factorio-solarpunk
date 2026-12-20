local name = "solarpunk-planter-box"
local collector = "solarpunk-rainwater-collector"
script.on_init(function()
  local s = game.surfaces[1]
  s.request_to_generate_chunks({16,16},3)
  s.force_generate_chunk_requests()
  for _,e in pairs(s.find_entities_filtered{area={{0,0},{64,32}}}) do e.destroy() end
  local tiles = {}
  for x=0,63 do for y=0,31 do table.insert(tiles,{name="refined-concrete",position={x,y}}) end end
  s.set_tiles(tiles)
  local function place(n,x,y)
    return assert(s.create_entity{name=n,position={x,y},force="player"})
  end
  local f=game.forces.player
  assert(not f.recipes[name].enabled)
  assert(not f.recipes[collector].enabled)
  f.technologies["automation-2"].researched=true
  assert(f.recipes[name].enabled)
  assert(f.recipes[collector].enabled)
  -- Keep this row in a separate chunk from the pollution measurement.
  storage.source=place(collector,40,12)
  storage.beds={}
  for i=1,5 do storage.beds[i]=place(name,40+2*i,12) end
  place("substation",46,9)
  place("electric-energy-interface",48,9)
  storage.isolated=place(collector,56,26)
  storage.outlet=place("pipe",57.5,25.5)
  storage.a=place(name,12,12)
  storage.b=place(name,14,12)
  storage.c=place(name,14,14)
  storage.dry=place(name,12,16)
  storage.off=place(name,26,24)
  storage.off.insert_fluid{name="water",amount=50}
  place("substation",9,10)
  place("electric-energy-interface",7,10)
  storage.pipe=place("pipe",10.5,11.5)
  storage.pipe.insert_fluid{name="water",amount=100}
  game.map_settings.pollution.enabled=true
  game.map_settings.pollution.diffusion_ratio=0
  game.map_settings.pollution.ageing=0
  s.pollute({12,12},100)
end)

-- The three connected beds share 100 water. Exactly 50 one-second cycles
-- should finish, then absorption should stop even with power still on.
script.on_nth_tick(300, function(event)
  if event.tick < 900 then return end
  local cycles = storage.a.products_finished + storage.b.products_finished + storage.c.products_finished
  assert(storage.dry.products_finished == 0 and storage.off.products_finished == 0)
  assert(storage.off.get_fluid_count("water") == 50)
  local absorbed = 100 - game.surfaces[1].get_pollution({12,12})
  if event.tick == 900 then
    assert(storage.isolated.products_finished == 15)
    assert(storage.outlet.get_fluid_count("water") > 0)
    assert(cycles == 42 and math.abs(absorbed - 0.75) < 0.01)
  else
    assert(storage.source.products_finished == 20)
    for _,bed in pairs(storage.beds) do assert(bed.products_finished == 19) end
    assert(cycles == 50 and math.abs(absorbed - 50/60) < 0.001)
    script.finish_test()
  end
end)
