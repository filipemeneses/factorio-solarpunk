-- Run with capture.py in a fresh base-game scenario.
local function place(s, name, x, y, direction)
  return assert(s.create_entity{name=name, position={x,y}, direction=direction,
    force="player", raise_built=true, create_build_effect_smoke=false}, name)
end

local function prepare(s)
  s.request_to_generate_chunks({30,0}, 3)
  s.force_generate_chunk_requests()
  for _,e in pairs(s.find_entities_filtered{area={{-40,-20},{130,30}},force="neutral"}) do
    e.destroy()
  end
  s.destroy_decoratives{area={{-40,-20},{130,30}}}
  local tiles = {}
  for x=-40,129 do
    for y=-20,29 do
      local tile = "garden-grass"
      if x >= 65 then
        if y < 2 then tile = "flower-meadow" end
        if y >= 4 and y <= 5 then tile = "stone-path" end
        if y >= 9 then tile = "cottage-garden" end
      elseif y == 12 or y == 13 then
        -- The road the rover drives, with a one-tile pavement for the lamp-posts on its north side.
        tile = "overgrown-concrete"
      elseif y == 11 then
        tile = "overgrown-refined-concrete"
      elseif y >= 14 and x >= 11 and x < 13 then
        tile = "gravel-path"
      elseif y == 10 or y == 14 or y == 15 or (y > 14 and (x == 10 or x == 13)) then
        tile = "flower-carpet"
      elseif y < 7 then
        tile = x >= 23 and "flower-garden" or "flower-meadow"
      elseif y < 11 then
        tile = x >= 10 and x < 23 and "flower-garden" or "cottage-garden"
      elseif x < 23 then
        tile = x < 11 and "flower-garden" or "cottage-garden"
      end
      tiles[#tiles+1] = {name=tile == "stone-path" and tile or "solarpunk-"..tile,position={x,y}}
    end
  end
  s.set_tiles(tiles,true)
  s.daytime = 0
  s.freeze_daytime = true
  s.show_clouds = false
  local function wire(x,y,name)
    return place(s,name,x,y).get_wire_connector(defines.wire_connector_id.pole_copper,true)
  end
  local towers, posts = {}, {}
  for _,x in ipairs{-5,6,18,28,38} do towers[#towers+1] = wire(x,9,"solarpunk-wind-pole") end
  for x=-3.5,32.5,6 do posts[#posts+1] = wire(x,11.5,"solarpunk-lamp-post-pole") end
  -- Two lamp-posts on the path, fed by poles far outside the shot so it shows where the light ends.
  local path = {wire(62.5,3.5,"medium-electric-pole"), wire(86.5,3.5,"solarpunk-lamp-post-pole"),
    wire(94.5,3.5,"solarpunk-lamp-post-pole"), wire(118.5,3.5,"medium-electric-pole")}
  for _,connector in ipairs(path) do connector.disconnect_all() end
  for i=2,#path do assert(path[i-1].connect_to(path[i],false)) end
  place(s,"electric-energy-interface",60,4)
  -- Off-camera power distribution for the inserters.
  local stations = {}
  for x=-9,39,16 do stations[#stations+1] = wire(x,-2,"substation") end
  -- Route the three copper lines independently, with one tie between each.
  for _,row in ipairs{stations,towers,posts} do
    for _,connector in ipairs(row) do connector.disconnect_all() end
    for i=2,#row do assert(row[i-1].connect_to(row[i])) end
  end
  assert(towers[1].connect_to(stations[1]))
  assert(towers[1].connect_to(posts[1]))
  -- Both wind turbines in a field below the road, fed into the lamp-post line.
  place(s,"solarpunk-wind-turbine",27.5,18.5)
  place(s,"solarpunk-wind-turbine-2",35,19)
  local farm = wire(31.5,18.5,"solarpunk-lamp-post-pole")
  farm.disconnect_all()
  assert(farm.connect_to(posts[#posts]))
  -- A U-shaped border and a staggered kitchen garden share off-camera power.
  local garden = wire(12,25,"substation")
  garden.disconnect_all()
  place(s,"electric-energy-interface",12,28)
  storage.beds = {}
  for _,plot in ipairs{
    {{9,17},{7,17},{5,17},{5,19},{5,21},{7,21}},
    {{17,19},{15,19},{15,17},{17,17},{19,19},{21,19}}
  } do
    for i,pos in ipairs(plot) do
      if i == 1 then
        place(s,"solarpunk-rainwater-collector",pos[1],pos[2])
      else
        storage.beds[#storage.beds+1] = place(s,"solarpunk-planter-box",pos[1],pos[2])
      end
    end
  end
  for _,pos in ipairs{{0,4},{25,1},{27,3},{31,2},{34,4},{37,3},{39,5},
                      {1,19},{2,22},{23,23},{24,21},{39,22}} do
    s.create_entity{name="tree-01",position=pos,force="neutral"}
  end
  place(s,"electric-energy-interface",-11,-2)
  for x=-30,62 do
    local belt = place(s,"transport-belt",x+0.5,6.5,defines.direction.west)
    for i=0,3 do belt.get_transport_line(2).insert_at(i/4,"iron-ore") end
  end
  for x=3.5,15.5,4 do
    place(s,"solarpunk-solar-furnace",x,3.5)
    place(s,"inserter",x-1,5.5,defines.direction.south)
    place(s,"inserter",x+1,5.5,defines.direction.north)
  end
  -- The small solar kilns carry the row on.
  for x=19,25,3 do
    place(s,"solarpunk-solar-kiln",x,4)
    place(s,"inserter",x-0.5,5.5,defines.direction.south)
    place(s,"inserter",x+0.5,5.5,defines.direction.north)
  end
end

-- A collector fills a storage tank that supplies an assembling machine making concrete, far east of
-- the other scenes. Pipes join the collector and the tank, so both gauges show the same level.
local ROW = {x=202,y=0}
local function prepare_collector(s)
  s.request_to_generate_chunks({ROW.x+6,ROW.y}, 2)
  s.force_generate_chunk_requests()
  local area = {{ROW.x-20,ROW.y-20},{ROW.x+34,ROW.y+20}}
  for _,e in pairs(s.find_entities_filtered{area=area,force="neutral"}) do e.destroy() end
  s.destroy_decoratives{area=area}
  local tiles = {}
  for x=ROW.x-20,ROW.x+33 do
    for y=ROW.y-20,ROW.y+19 do tiles[#tiles+1] = {name="solarpunk-garden-grass",position={x,y}} end
  end
  s.set_tiles(tiles,true)
  storage.collector = place(s,"solarpunk-rainwater-collector",ROW.x,ROW.y)
  for x=1.5,2.5 do place(s,"pipe",ROW.x+x,ROW.y-0.5) end
  storage.reservoir = place(s,"storage-tank",ROW.x+4.5,ROW.y+0.5)
  for x=6.5,7.5 do place(s,"pipe",ROW.x+x,ROW.y+1.5) end
  -- Concrete takes 7.5 water/s here, less than the collector makes.
  local mixer = place(s,"assembling-machine-2",ROW.x+9.5,ROW.y+1.5,defines.direction.west)
  mixer.force.recipes["concrete"].enabled = true
  mixer.set_recipe("concrete")
  mixer.direction = defines.direction.west
  mixer.insert{name="stone-brick",count=50}
  mixer.insert{name="iron-ore",count=10}
  storage.mixer = mixer
  -- Power from below the frame.
  place(s,"substation",ROW.x+6,ROW.y+9)
  place(s,"electric-energy-interface",ROW.x+9,ROW.y+9)
  storage.collector.insert_fluid{name="water",amount=storage.collector.get_fluid_segment_capacity(1)*0.65}
end

script.on_event(defines.events.on_player_created,function(event)
  local player = game.get_player(event.player_index)
  player.set_controller{type=defines.controllers.spectator}
  storage.scene = game.create_surface("preview",{seed=712})
  prepare(storage.scene)
  prepare_collector(storage.scene)
  storage.start = game.tick
end)

script.on_event(defines.events.on_tick,function(event)
  if not storage.start then return end
  local s = storage.scene
  local t = event.tick - storage.start - 720
  if t == 0 then
    for _,bed in ipairs(storage.beds) do
      assert(bed.products_finished > 0, "Dry planter in the factory preview")
    end
    storage.rover = place(s,"solarpunk-solar-rover",-3,13,defines.direction.east)
    storage.rover.orientation = 0.25
    storage.rover.color = {0.869,0.5,0.13}
  end
  if t >= 0 and t < 192 then
    storage.rover.speed = 46/192
    if t%2 == 0 then
      -- 40 x 22.5 tiles: room for the tall turbines below the road.
      game.take_screenshot{surface=s,position={20,11.3},resolution={960,540},zoom=0.75,anti_alias=true,
        show_gui=false,path=string.format("factory%03d.png",t/2)}
    end
  elseif t == 192 then
    assert(storage.rover.position.x > 41)
    log("Rover x "..storage.rover.position.x)
    for _,f in pairs(s.find_entities_filtered{name={"solarpunk-solar-furnace","solarpunk-solar-kiln"}}) do
      assert(f.products_finished > 0)
      log("Furnace plates "..f.products_finished)
    end
    s.ticks_per_day = 360
    s.daytime = 0
    s.freeze_daytime = false
  elseif t > 192 and t <= 552 and t%10 == 2 then
    local i = (t-192)/10-1
    if i%6 == 5 then log("Darkness "..s.darkness) end
    -- Wide enough that the night frames show dark ground beyond both pools of light.
    game.take_screenshot{surface=s,position={90.5,3},resolution={768,384},zoom=0.6,anti_alias=true,
      daytime=s.daytime,show_gui=false,path=string.format("lamp%03d.png",i)}
  elseif t >= 560 and t < 680 and t%2 == 0 then
    -- Two seconds, over which the water in the collector's gauge loops.
    if t == 560 then
      assert(storage.mixer.products_finished > 0, "No concrete in the collector preview")
      log(string.format("Collector %.1f/100, tank %.0f/25000",storage.collector.get_fluid_count("water"),
        storage.reservoir.get_fluid_count("water")))
    end
    game.take_screenshot{surface=s,position={ROW.x+5.1,ROW.y+0.5},resolution={1008,384},zoom=2.25,anti_alias=true,
      daytime=0,show_gui=false,path=string.format("collector%03d.png",(t-560)/2)}
  elseif t == 690 then
    game.tick_paused = true
    log("Capture complete")
  end
end)
