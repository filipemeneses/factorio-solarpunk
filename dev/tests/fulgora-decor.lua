-- What scrap and lightning give: lightning flowers light up round a bolt, each once, the nearest first, stay calm beside a collector that draws every bolt, and never take a bolt from a building. The scrap mosaic is a
-- floor as good as concrete, and the scrap figures are picked and turned as garden clutter is. (Their window is in windows.lua, their upgrade to another quality
-- in upgrades.lua.)
return function(say, expect, lab_surface)
  if not script.active_mods["space-age"] then return {} end
  local FLOWERS, FIGURES, MOSAIC = "solarpunk-lightning-flowers", "solarpunk-scrap-figures", "solarpunk-scrap-mosaic"
  local MANUAL = defines.build_check_type.manual
  local rings = require("__solarpunk__/prototypes/compat/lightning-rings")
  local looks = require("__solarpunk__/prototypes/compat/figure-looks")
  local figures = require("__solarpunk__/scripts/scrap-figures")
  local look = require("__solarpunk__/scripts/figure-look")
  local s, at, flowers, lit, seen, most, chests, times, dark

  local function fill(on, name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    on.set_tiles(tiles, true, true, true, true)
  end
  local function planet(name, chunks)
    local on = game.planets[name].surface or game.planets[name].create_surface()
    on.request_to_generate_chunks({0, 0}, chunks)
    on.force_generate_chunk_requests()
    local reach = chunks * 32
    for _, e in pairs(on.find_entities{{-reach, -reach}, {reach, reach}}) do if e.type ~= "character" then e.destroy() end end
    return on
  end
  local function put(name, x, y, quality)
    return assert(s.create_entity{name = name, position = {x, y}, force = "player", quality = quality, raise_built = true}, name)
  end
  -- All flashes there are: by flower, which ring.
  local function flashes()
    local found, count = {}, 0
    for _, e in pairs(s.find_entities_filtered{type = "explosion"}) do
      local shape, ring = e.name:match("^" .. FLOWERS:gsub("%-", "%%-") .. "%-flash%-(%d+)%-(%d+)$")
      if shape then
        local key = e.position.x .. "," .. e.position.y
        expect(not found[key], "one flash at a time on a flower, not two, at", key)
        found[key], count = {shape = tonumber(shape), ring = tonumber(ring)}, count + 1
      end
    end
    return found, count
  end

  -- Waits for a bolt to light the flowers, then holds each against how far it stands from where the bolt ended.
  local function struck(where, what)
    return function()
      local found, count = flashes()
      if count == 0 and lit < 40 then lit = lit + 1 return 1, true end
      expect(count > 0, what, "lights the flowers") if count == 0 then return end
      for _, flower in pairs(flowers) do
        local x, y = flower.position.x, flower.position.y
        local far = math.sqrt((x - where()[1]) ^ 2 + (y - where()[2]) ^ 2)
        local flash = found[x .. "," .. y]
        local ring, inner -- the engine counts from the edge of a flower's box, which is between 0.35 and 0.5 tiles nearer: near a border it can be either ring
        for i = #rings, 1, -1 do
          if far - 0.35 <= rings[i].radius then ring = i end
          if far - 0.5 <= rings[i].radius then inner = i end
        end
        if ring then
          expect(flash, what, "lights a flower", string.format("%.1f", far), "tiles away")
          expect(flash and flash.ring >= inner and flash.ring <= ring, "in ring", ring, "but it is in", flash and flash.ring)
          expect(flash and flash.shape == flower.graphics_variation, "with a flash of its own shape")
        elseif far > rings[#rings].radius + 1 then
          expect(not flash, what, "leaves a flower", string.format("%.1f", far), "tiles away dark")
        end
      end
      return 150
    end
  end

  return {["fulgora-decor"] = {
    function()
      s = planet("fulgora", 3)
      fill(s, "fulgoran-rock", -96, -96, 96, 96)
      s.freeze_daytime, s.daytime = true, 0 -- noon: no bolts but ours
      -- Where they stand.
      for name in pairs(game.planets) do
        local on = name == "fulgora" and s or planet(name, 1)
        fill(on, name == "aquilo" and "concrete" or "landfill", -8, -8, 8, 8)
        for _, what in pairs{FLOWERS, FIGURES} do
          expect(on.can_place_entity{name = what, position = {5.5, 5.5}, force = "player", build_check_type = MANUAL}, what, "stands on", name)
        end
      end
      local ship = game.forces.player.create_space_platform{name = "Test", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      ship.apply_starter_pack()
      fill(ship.surface, "space-platform-foundation", 10, 10, 14, 14)
      for _, what in pairs{FLOWERS, FIGURES} do
        expect(ship.surface.can_place_entity{name = what, position = {11.5, 11.5}, force = "player", build_check_type = MANUAL}, what, "stands on a ship")
      end

      -- The floor.
      local tile, concrete = prototypes.tile[MOSAIC], prototypes.tile["concrete"]
      expect(tile.walking_speed_modifier == concrete.walking_speed_modifier, "as fast underfoot as concrete")
      expect(tile.vehicle_friction_modifier == concrete.vehicle_friction_modifier, "and under wheels")
      expect(tile.frozen_variant and tile.frozen_variant.name == "solarpunk-frozen-scrap-mosaic", "it freezes")
      for _, ground in pairs{"fulgoran-rock", "fulgoran-dust", "concrete", "landfill"} do
        fill(s, ground, -40, -40, -38, -38)
        expect(s.can_place_entity{name = "tile-ghost", inner_name = MOSAIC, position = {-39.5, -39.5}, force = "player", build_check_type = MANUAL}, "it lies on", ground)
      end

      -- A field of flowers with a hole in the middle, and one far off.
      flowers, lit = {}, 0
      for x = -10, 10, 2 do for y = -10, 10, 2 do
        if x ~= 0 or y ~= 0 then flowers[#flowers + 1] = put(FLOWERS, x + 0.5, y + 0.5) end
      end end
      local shapes, kinds = {}, 0
      for _, flower in pairs(flowers) do if not shapes[flower.graphics_variation] then shapes[flower.graphics_variation], kinds = true, kinds + 1 end end
      expect(kinds >= 6, "chance gives them many looks", kinds)
      at = {0.5, 0.5}
      s.execute_lightning{name = "lightning", position = at}
      return 1
    end,
    struck(function() return at end, "a bolt into the ground"),
    function()
      local _, count = flashes()
      expect(count == 0, "all dark again after two and a half seconds", count)
      for _, flower in pairs(flowers) do expect(flower.valid and flower.health == flower.max_health, "no flower is hurt") end
      return 120 -- until they have rested
    end,
    function()
      -- With a rod: it takes the bolt, and the flowers round the rod light up.
      at, lit = {6.5, 0.5 + 1}, 0
      put("lightning-rod", at[1], at[2])
      s.execute_lightning{name = "lightning", position = {4.5, 1.5}}
      return 1
    end,
    struck(function() return at end, "a bolt into a rod"),
    function()
      -- Nothing for them to see: a bolt far off.
      s.execute_lightning{name = "lightning", position = {-60.5, 60.5}}
      return 20
    end,
    function()
      local _, count = flashes()
      expect(count == 0, "a bolt far off lights none", count)
      -- Beside a collector, which draws every bolt: two bolts a second for ten seconds.
      put("lightning-collector", 7, -7)
      times, dark, seen = 0, true, game.tick
      return 300 -- all have rested
    end,
    function()
      local past = game.tick - seen - 300
      if past % 30 == 0 then s.execute_lightning{name = "lightning", position = {9, -9}} end
      local _, count = flashes()
      if count > 0 and dark then times = times + 1 end
      dark = count == 0
      if past < 600 then return 5, true end
      expect(times >= 2 and times <= 3, "20 bolts into a collector light the flowers beside it two or three times, and they go dark in between", times)
      -- Worms spit at gardens too. Nothing that is built minds their puddles.
      s.create_entity{name = "acid-splash-fire-worm-big", position = flowers[1].position, force = "enemy"}
      return 120
    end,
    function()
      expect(flowers[1].valid and flowers[1].health == flowers[1].max_health, "a worm's puddle does a flower no harm")
      s.find_entities_filtered{name = "lightning-collector"}[1].destroy()
      -- A storm over wooden chests, each in the middle of flowers and figures. These take no bolt from the chests, so most chests burn. If they did, half of the chests would be left.
      for _, e in pairs(s.find_entities_filtered{name = {FLOWERS, "lightning-rod"}}) do e.destroy() end
      chests, most = {}, 0
      for x = -80, 80, 20 do for y = -80, 80, 20 do
        chests[#chests + 1] = put("wooden-chest", x + 0.5, y + 0.5)
        for i = 1, 10 do put(i % 2 == 0 and FLOWERS or FIGURES, x - 5 + i + 0.5, y + 3.5) end
      end end
      s.daytime = 0.5
      seen = game.tick
      return 5
    end,
    function()
      local _, count = flashes()
      most = math.max(most, count)
      if game.tick - seen < 3600 then return 5, true end
      local burnt = 0
      for _, chest in pairs(chests) do if not chest.valid then burnt = burnt + 1 end end
      say(burnt, "of", #chests, "chests struck,", most, "flashes at a time")
      expect(burnt >= 58, "flowers and figures take no bolts from chests: struck", burnt)
      expect(most >= 5, "a storm lights them", most)
      expect(s.count_entities_filtered{name = FIGURES} == 5 * #chests, "no figure is lost")
      expect(s.count_entities_filtered{name = FLOWERS} == 5 * #chests, "nor any flower")
    end,
  },

  ["scrap-figures"] = {
    function()
      s = lab_surface("scrap-figures")
      expect(#prototypes.entity[FIGURES].items_to_place_this == 1, "placed by its item")
      local function shows(entity, name, side, what)
        local got, turned = look.names[look.get(entity)], look.get_look(entity)
        expect(got == name and turned == side, what, "should show", name, side, "but shows", got, turned)
      end
      local figure = put(FIGURES, 0.5, 0.5)
      shows(figure, looks.names[1], 1, "a new one")
      local last = #looks.names * looks.sides
      figure.graphics_variation = last
      shows(figure, looks.names[#looks.names], looks.sides, "the last picture")
      figure.graphics_variation = last + 1
      expect(figure.graphics_variation == 1, "no picture after the last: the game starts over", figure.graphics_variation)
      look.set(figure, 3)
      look.set_look(figure, 4)
      shows(figure.clone{position = {4.5, 4.5}}, looks.names[3], 4, "a clone")

      local player = game.players[1]
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
      player.teleport({0.5, 3.5}, s)
      if not player.character then player.create_character() end
      player.clear_cursor()
      player.selected = figure
      figures.events[FIGURES .. "-turn"]{player_index = player.index}
      shows(figure, looks.names[3], 1, "after R it")
      figures.events[FIGURES .. "-turn-back"]{player_index = player.index}
      shows(figure, looks.names[3], 4, "after Shift+R it")
      figure.die()
      expect(s.count_entities_filtered{name = FIGURES .. "-remnants"} == 1, "remnants")
    end,
  }}
end
