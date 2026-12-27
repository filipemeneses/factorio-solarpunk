-- Gardens at the edge of the generated map, and on a surface that is cleared: a plot reads the tiles
-- round it, which may not exist.

return function(say, expect)
  local surface, left
  local cleared = 0
  local function valid(x, y) return surface.get_tile(x, y).valid end
  local function count() return surface.count_tiles_filtered{name = "solarpunk-garden-grass"} end
  local steps =
  {
    function()
      remote.call("solarpunk-gardens", "set_growth_speed", 100)
      surface = game.create_surface("garden-plots")
      surface.generate_with_lab_tiles = true
      surface.request_to_generate_chunks({16, 16}, 0)
      surface.force_generate_chunk_requests()
      left = 0
      while valid(left - 1, 0) do left = left - 32 end -- the westernmost chunk
      local tiles = {}
      for x = left, left + 31 do
        for y = 0, 31 do tiles[#tiles + 1] = {name = "solarpunk-garden-grass", position = {x, y}} end
      end
      surface.set_tiles(tiles, false, false, false, true)
      expect(count() == 1024, "garden laid", count())
      expect(not valid(left - 1, 0), "nothing beside it")
      -- Another mod may tell of tiles that aren't there: overgrown concrete looks at each.
      script.raise_script_set_tiles{surface_index = surface.index, tiles = {{name = "landfill", position = {x = left - 1, y = 0}}}}
      return 900
    end,
    function()
      expect(count() < 1024, "a garden at the edge of the map grows", count())
      return 1
    end,
    function()
      -- The ground comes back within some ticks, so clear it again and again until every plot had a turn.
      surface.clear(true)
      cleared = cleared + 1
      if cleared == 2 then expect(not valid(left, 0), "the garden's ground is gone") end
      return 1, cleared < 150
    end,
    function()
      remote.call("solarpunk-gardens", "set_growth_speed", 1)
      -- The game corrects tiles as gardens grow, and once in old saves (migrations/solarpunk-0.23.0.lua). It must never change one: strips a
      -- tile wide, single tiles, water, paths and every tier beside every other.
      local s = game.create_surface("garden-correction")
      s.generate_with_lab_tiles = true
      s.request_to_generate_chunks({0, 0}, 2)
      s.force_generate_chunk_requests()
      local kinds = {"solarpunk-garden-grass", "solarpunk-flower-meadow", "solarpunk-cottage-garden", "solarpunk-flower-garden", "solarpunk-flower-carpet",
        "grass-1", "sand-1", "water", "deepwater", "landfill", "stone-path", "refined-concrete"}
      local random, tiles, gardens = game.create_random_generator(1), {}, {}
      for x = -40, 39 do for y = -40, 39 do
        local one = {name = kinds[random(#kinds)], position = {x, y}}
        tiles[#tiles + 1] = one
        if one.name:find("^solarpunk") then gardens[#gardens + 1] = one end
      end end
      s.set_tiles(tiles, false)
      s.set_tiles(gardens, true, false, false, false)
      local changed = 0
      for _, tile in pairs(tiles) do if s.get_tile(tile.position[1], tile.position[2]).name ~= tile.name then changed = changed + 1 end end
      expect(#gardens > 2000 and changed == 0, "laid again with correction, every tile stays what it was", #gardens, changed)
      return 1
    end,
  }
  return {["garden-plots"] = steps}
end
