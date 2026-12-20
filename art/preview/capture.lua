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
      elseif y < 6 and x >= 18 then tile = "flower-carpet"
      elseif y < 2 or y >= 14 then
        tile = "flower-meadow"
        if y >= 15 and y < 21 and x >= 2 and x < 22 then
          tile = x < 12 and "flower-garden" or "flower-carpet"
        end
        if y >= 14 and x >= 11 and x < 13 then tile = "stone-path" end
        if y >= 15 and x >= 25 and x < 40 then tile = "garden-grass" end -- the wind field
      elseif y >= 7 and y < 11 then
        tile = x >= 10 and x < 20 and "flower-garden" or "cottage-garden"
      elseif y == 12 or y == 13 then tile = "stone-path" end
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
  -- Mirror two irrigated plots across the path. Feed them from below the frame.
  local garden = wire(12,25,"substation")
  garden.disconnect_all()
  place(s,"electric-energy-interface",12,28)
  storage.beds = {}
  for _,side in ipairs{-1,1} do
    for col=0,2 do
      local x = 12 + side*(3+2*col)
      for _,y in ipairs{17,19} do
        if col == 0 and y == 17 then
          place(s,"solarpunk-rainwater-collector",x,y)
        else
          storage.beds[#storage.beds+1] = place(s,"solarpunk-planter-box",x,y)
        end
      end
    end
  end
  place(s,"electric-energy-interface",-11,-2)
  for x=-30,62 do
    local belt = place(s,"transport-belt",x+0.5,6.5,defines.direction.west)
    for i=0,3 do belt.get_transport_line(2).insert_at(i/4,"iron-ore") end
  end
  for x=3.5,31.5,4 do
    place(s,"solarpunk-solar-furnace",x,3.5)
    place(s,"inserter",x-1,5.5,defines.direction.south)
    place(s,"inserter",x+1,5.5,defines.direction.north)
  end
end

script.on_event(defines.events.on_player_created,function(event)
  local player = game.get_player(event.player_index)
  player.set_controller{type=defines.controllers.spectator}
  storage.scene = game.create_surface("preview",{seed=712})
  prepare(storage.scene)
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
    storage.rover.speed = 36/192
    if t%2 == 0 then
      -- 40 x 22.5 tiles: room for the tall turbines below the road.
      game.take_screenshot{surface=s,position={20,11.3},resolution={960,540},zoom=0.75,anti_alias=true,
        show_gui=false,path=string.format("factory%03d.png",t/2)}
    end
  elseif t == 192 then
    assert(storage.rover.position.x > 32)
    log("Rover x "..storage.rover.position.x)
    for _,f in pairs(s.find_entities_filtered{name="solarpunk-solar-furnace"}) do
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
  elseif t == 570 then
    game.tick_paused = true
    log("Capture complete")
  end
end)
