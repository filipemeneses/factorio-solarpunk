-- With Space Age, tree seeds can be planted in gardens, by hand and by an agricultural tower, also where a
-- garden covers landfill. Used by control.lua, which passes its helpers.
return function(say, expect)
  local MANUAL = defines.build_check_type.manual
  local GARDENS = {"garden-grass", "flower-meadow", "cottage-garden", "flower-garden", "flower-carpet"}
  local S, tower = nil, nil

  local function fill(name, x0, y0, x1, y1)
    local tiles = {}
    for x = x0, x1 - 1 do for y = y0, y1 - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
    S.set_tiles(tiles, true)
  end
  local function can_plant(x, y)
    return S.can_place_entity{name = "tree-plant", position = {x, y}, force = "player", build_check_type = MANUAL}
  end

  local steps = {
    function()
      S = game.surfaces.nauvis
      S.request_to_generate_chunks({0, 0}, 3)
      S.force_generate_chunk_requests()
      for _, e in pairs(S.find_entities{{-64, -64}, {64, 64}}) do if e.type ~= "character" then e.destroy() end end
      fill("landfill", -64, -64, 64, 64)
      expect(not can_plant(0, -40), "bare landfill still takes no trees")
      for i, garden in ipairs(GARDENS) do
        local x = i * 10 - 30
        fill("solarpunk-" .. garden, x - 3, -33, x + 4, -26)
        expect(can_plant(x, -30), garden, "takes a tree")
      end
      fill("solarpunk-stone-brick-path", 37, -33, 44, -26)
      expect(not can_plant(40, -30), "a paved floor takes no trees")

      fill("solarpunk-garden-grass", -14, -14, 15, 15)
      tower = S.create_entity{name = "agricultural-tower", position = {0.5, 0.5}, force = "player", raise_built = true}
      S.create_entity{name = "electric-energy-interface", position = {20, 0}, force = "player"}
      S.create_entity{name = "substation", position = {17, 0}, force = "player"}
      S.create_entity{name = "substation", position = {3, 17}, force = "player"}
      S.create_entity{name = "substation", position = {17, 14}, force = "player"}
      S.create_entity{name = "substation", position = {3, -3}, force = "player"}
      tower.get_inventory(defines.inventory.agricultural_tower_input).insert{name = "tree-seed", count = 10}
      return 1500
    end,
    function()
      local trees = S.count_entities_filtered{name = "tree-plant", area = {{-14, -14}, {15, 15}}}
      say("the tower planted", trees, "trees")
      expect(trees > 0, "an agricultural tower plants in a garden on landfill")
      return 1
    end,
  }
  return {["garden-trees"] = script.active_mods["space-age"] and steps or nil} -- they need its tree seeds
end
