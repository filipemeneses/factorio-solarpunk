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
  for _,x in ipairs{-5,6,18,28,39} do towers[#towers+1] = wire(x,9,"solarpunk-wind-pole") end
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
  -- Planter boxes on both sides of the path: a U-shaped border, and a row over a rainwater
  -- collector that fills a storage tank.
  storage.beds = {}
  for _,pos in ipairs{{9,17},{7,17},{5,17},{5,19},{5,21},{7,21},{9,21},{15,17},{17,17},{19,17},{21,17}} do
    storage.beds[#storage.beds+1] = place(s,"solarpunk-planter-box",pos[1],pos[2])
  end
  place(s,"solarpunk-rainwater-collector",15,20)
  for x=16.5,19.5 do place(s,"pipe",x,19.5) end
  storage.tank = place(s,"storage-tank",21.5,20.5)
  -- Sunflower trackers end the row, 3 free tiles apart so that neither shades the other.
  for x=30.5,36.5,6 do place(s,"solarpunk-sunflower-tracker",x,3.5) end
  for _,pos in ipairs{{0,4},{27.5,3},{33.5,1.5},{39.5,3},
                      {1,19},{2,22},{25,22},{39,22}} do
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

-- Two sunflower trackers through a short day, far east of the collector: a player walks under the
-- petals, they fold as it gets dark, and they open again in the morning.
local FIELD = {x=302,y=0}
local DAY = 640 -- ticks: two of the periods of 320 on which the petals can start to move
local function prepare_trackers(s)
  s.request_to_generate_chunks({FIELD.x,FIELD.y}, 2)
  s.force_generate_chunk_requests()
  local area = {{FIELD.x-20,FIELD.y-20},{FIELD.x+20,FIELD.y+20}}
  for _,e in pairs(s.find_entities_filtered{area=area,force="neutral"}) do e.destroy() end
  s.destroy_decoratives{area=area}
  local tiles = {}
  for x=FIELD.x-20,FIELD.x+19 do
    for y=FIELD.y-20,FIELD.y+19 do
      tiles[#tiles+1] = {name=y >= FIELD.y+2 and "solarpunk-flower-meadow" or "solarpunk-garden-grass",position={x,y}}
    end
  end
  s.set_tiles(tiles,true)
  storage.trackers = {}
  for _,x in ipairs{-3.5,2.5} do
    storage.trackers[#storage.trackers+1] = place(s,"solarpunk-sunflower-tracker",FIELD.x+x,FIELD.y+0.5)
  end
  storage.walker = place(s,"character",FIELD.x-9,FIELD.y+1.6)
end

-- Starts a day of DAY ticks in which the petals begin to fold at tick `start`, a multiple of 320,
-- and to open half a day later. The light fades while they fold and comes back while they open.
local function short_day(s,start)
  local function at(ticks) return 0.3+ticks/DAY end
  s.ticks_per_day = DAY
  -- One by one, from the last: the game wants dusk < evening < morning < dawn after each.
  s.dawn = at(370)
  s.morning = at(310)
  s.evening = at(90)
  s.dusk = at(20)
  s.daytime = at(game.tick-start)%1
  s.freeze_daytime = false
end

-- A restoration port in bare desert, far east of the trackers, fed by a rainwater collector. The
-- land beyond is desert too, so its drones keep to the middle.
local DESERT = {x=402,y=0}
local function prepare_port(s)
  storage.walker.destroy() -- still walking east, and by now in this desert
  s.freeze_daytime = true
  s.daytime = 0
  s.request_to_generate_chunks({DESERT.x,DESERT.y}, 2)
  s.force_generate_chunk_requests()
  local area = {{DESERT.x-32,DESERT.y-32},{DESERT.x+32,DESERT.y+32}}
  for _,e in pairs(s.find_entities_filtered{area=area,force="neutral"}) do e.destroy() end
  s.destroy_decoratives{area=area}
  local tiles = {}
  for x=DESERT.x-32,DESERT.x+31 do
    for y=DESERT.y-32,DESERT.y+31 do tiles[#tiles+1] = {name="sand-1",position={x,y}} end
  end
  s.set_tiles(tiles,true)
  local collector = place(s,"solarpunk-rainwater-collector",DESERT.x-7,DESERT.y)
  for x=-5.5,-2.5 do place(s,"pipe",DESERT.x+x,DESERT.y-0.5) end
  storage.port = place(s,"solarpunk-restoration-port",DESERT.x,DESERT.y)
  collector.insert_fluid{name="water",amount=300}
  storage.port.insert_fluid{name="water",amount=100}
  -- Power from below the frame.
  place(s,"substation",DESERT.x,DESERT.y+9)
  place(s,"electric-energy-interface",DESERT.x+3,DESERT.y+9)
end

script.on_event(defines.events.on_player_created,function(event)
  local player = game.get_player(event.player_index)
  player.set_controller{type=defines.controllers.spectator}
  storage.scene = game.create_surface("preview",{seed=712})
  prepare(storage.scene)
  prepare_collector(storage.scene)
  prepare_trackers(storage.scene)
  storage.start = game.tick
end)

script.on_event(defines.events.on_tick,function(event)
  if not storage.start then return end
  local s = storage.scene
  local t = event.tick - storage.start - 720
  if t == 0 then
    for _,bed in ipairs(storage.beds) do
      assert(bed.graphics_variation == 1, "A planter box dried out in the factory preview")
    end
    assert(storage.tank.get_fluid_count("water") > 0, "The collector fills no tank")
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
    -- The next multiple of 320 that is at least a second away.
    storage.fold = math.ceil((event.tick+60)/320)*320
    short_day(s,storage.fold)
  elseif storage.fold then
    -- One whole day, from the morning after: open, folded for the night, open again. The last
    -- trackers go back to their idle sway 200 ticks after they begin to open.
    local d = event.tick-storage.fold-DAY/2-210
    if d >= 0 and d < DAY then
      if d >= 20 and d < 130 then
        storage.walker.walking_state = {walking=true,direction=defines.direction.east}
      end
      if d%5 == 0 then
        game.take_screenshot{surface=s,position={FIELD.x-0.5,FIELD.y-0.25},resolution={704,352},zoom=2,
          anti_alias=true,daytime=s.daytime,show_gui=false,path=string.format("tracker%03d.png",d/5)}
      end
      for _,tracker in ipairs(storage.trackers) do
        if d == 0 or d == DAY-5 then
          assert(tracker.graphics_variation <= 4, "The sunflower trackers are not open by day")
        elseif d == 400 then
          assert(tracker.graphics_variation == 6, "The sunflower trackers are not folded at night")
        end
      end
    elseif d == DAY+10 then
      prepare_port(s)
      storage.fold = nil
      storage.dig = event.tick
    end
  elseif storage.dig then
    -- From the first drone in the hatch to the first grass.
    local d = event.tick-storage.dig-150
    if d >= 0 and d < 1200 and d%5 == 0 then
      game.take_screenshot{surface=s,position={DESERT.x-1.5,DESERT.y-0.75},resolution={704,352},zoom=1.25,
        anti_alias=true,daytime=0,show_gui=false,path=string.format("port%03d.png",d/5)}
    elseif d == 1210 then
      assert(storage.port.products_finished > 4, "The restoration port sends no drones")
      game.tick_paused = true
      log("Capture complete")
    end
  end
end)
