-- Gardens leave the soil of Gleba's fruit trees and the pool of a restoration port, and a port whose land is deleted
-- under it does no harm.
return function(say, expect, lab_surface)
  local POOL, PORT = "solarpunk-restoration-port-pool", "solarpunk-restoration-port"
  local s
  local soils = {}
  for _, name in pairs{"natural-yumako-soil", "natural-jellynut-soil"} do if prototypes.tile[name] then soils[#soils + 1] = name end end
  local function put(name, x, y) return assert(s.create_entity{name = name, position = {x, y}, force = "player", raise_built = true}, name) end

  return
  {
    ["kept-ground"] =
    {
      function()
        s = lab_surface("kept-ground")
        remote.call("solarpunk-gardens", "set_growth_speed", 0)
        local tiles = {}
        for x = -30, 30 do for y = -20, 20 do tiles[#tiles + 1] = {name = "dirt-1", position = {x, y}} end end
        for i, name in ipairs(soils) do for x = -4, 3 do tiles[#tiles + 1] = {name = name, position = {x, 1 + i}} end end
        s.set_tiles(tiles, false)
        put("solarpunk-planter-box", 0, 0)
        put("solarpunk-garden-pond", 0, -6)
        put(PORT, -5, 0)
        expect(s.count_tiles_filtered{name = POOL} == 6, "a pool", s.count_tiles_filtered{name = POOL})
        return 60 * 60 * 14
      end,
      function()
        local grown = s.count_tiles_filtered{name = "solarpunk-garden-grass"}
        expect(grown > 50, "a garden", grown)
        expect(s.count_tiles_filtered{name = POOL} == 6, "the pool stays", s.count_tiles_filtered{name = POOL})
        for _, name in pairs(soils) do expect(s.count_tiles_filtered{name = name} == 8, name, "stays", s.count_tiles_filtered{name = name}) end
        for x = -1, 0 do for y = -1, 0 do s.delete_chunk{x, y} end end
        return 60
      end,
      function()
        s.request_to_generate_chunks({0, 0}, 2)
        s.force_generate_chunk_requests()
        put(PORT, 10, 10)
        return 60
      end,
      function()
        s.clear()
        return 60
      end,
      function() expect(s.valid, "the game goes on") end,
    },
  }
end
