-- Steam thrusters of saves from before 0.25.0 (Space Age): their old push, and how one is swapped for today's. That a save's own become
-- early ones is in dev/old-saves.
return function(say, expect)
  if not script.active_mods["space-age"] then return {} end
  local NEW, EARLY = "solarpunk-steam-thruster", "solarpunk-steam-thruster-early"
  local STEAM = {name = "steam", amount = 700, temperature = 315}
  local PIPE_X = -6.5 -- west of the first engine
  local T = {}

  local function platform(name)
    local p = game.forces.player.create_space_platform{name = name, planet = "nauvis", starter_pack = "space-platform-starter-pack"}
    p.apply_starter_pack()
    local tiles = {}
    for x = -14, 13 do for y = 3, 19 do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end end
    p.surface.set_tiles(tiles)
    return p, p.surface
  end
  local function at(surface, name, x) return surface.find_entities_filtered{name = name, position = {x, 17.5}, radius = 1}[1] end
  local function ghost(surface, name, x) return surface.find_entities_filtered{ghost_name = name, position = {x, 17.5}, radius = 1}[1] end
  local function put(surface, name, x, extra)
    local options = {name = name, position = {x, 17.5}, force = "player", raise_built = true}
    for key, value in pairs(extra or {}) do options[key] = value end
    return surface.create_entity(options)
  end

  return {["early-thrusters"] =
  {
    function()
      game.map_settings.asteroids.spawning_rate = 0
      local early, new = prototypes.entity[EARLY], prototypes.entity[NEW]
      expect(early.hidden_in_factoriopedia and not new.hidden_in_factoriopedia, "an early engine is in Factoriopedia, or a new one isn't")
      expect(early.next_upgrade and early.next_upgrade.name == NEW, "the upgrade planner leaves an early engine")
      expect(early.mineable_properties.products[1].name == NEW and early.items_to_place_this[1].name == NEW, "an early engine's item")
      expect(prototypes.item[NEW].place_result.name == NEW, "the item places", prototypes.item[NEW].place_result.name)
      local vanilla = prototypes.entity["thruster"]
      expect(vanilla.fast_replaceable_group ~= new.fast_replaceable_group, "a steam engine is swapped for a vanilla one")

      game.forces.player.create_ghost_on_entity_death = true
      -- The platform's own hands: four early engines, uncommon ones among them, and steam in them
      local p, s = platform("swaps")
      T.p, T.s = p, s
      p.hub.insert{name = NEW, count = 4}
      p.hub.insert{name = NEW, count = 2, quality = "rare"}
      T.ordered = {x = -4, unit = put(s, EARLY, -4)}
      T.hand = put(s, EARLY, 0)
      T.rare = put(s, EARLY, 4, {quality = "rare"})
      T.torn = put(s, EARLY, 8)
      expect(T.ordered.unit and T.hand and T.rare and T.torn, "early engines missing")
      for y = 15.5, 17.5 do s.create_entity{name = "pipe", position = {PIPE_X, y}, force = "player"} end
      for _, e in pairs({T.ordered.unit, T.hand, T.rare, T.torn}) do for i = 1, 2 do e.set_fluid(i, STEAM) end end

      -- An empty upgrade planner, dragged over the first and the third
      local planner = game.create_inventory(1)
      planner.insert("upgrade-planner")
      s.upgrade_area{area = {{-5.5, 15.5}, {-2.5, 19}}, force = "player", item = planner[1]}
      s.upgrade_area{area = {{2.5, 15.5}, {5.5, 19}}, force = "player", item = planner[1]}
      planner.destroy()
      expect(T.ordered.unit.to_be_upgraded(), "the empty planner does nothing to an early engine")
      local target, quality = T.rare.get_upgrade_target()
      expect(target and target.name == NEW and quality.name == "rare", "a rare early engine becomes", target and target.name, quality and quality.name)

      -- A new one built over the second, as a player's ghost on it does
      expect(s.can_fast_replace{name = NEW, position = {0, 17.5}, force = "player"}, "a new engine can't be built over an early one")
      local before = T.hand.get_fluid_count("steam")
      local new_one = s.create_entity{name = NEW, position = {0, 17.5}, force = "player", fast_replace = true, spill = false, raise_built = true}
      expect(new_one and new_one.name == NEW and not at(s, EARLY, 0), "a new engine built over an early one")
      expect(new_one and math.abs(new_one.get_fluid_count("steam") - before) < 1, "its steam is lost:", new_one and new_one.get_fluid_count("steam"), "of", before)

      T.steam = T.ordered.unit.get_fluid_count("steam")

      -- One shot off comes back as it was
      T.torn.die()
      return 2
    end,
    function()
      local s = T.s
      expect(ghost(s, EARLY, 8) and not ghost(s, NEW, 8), "the ghost of an engine that was shot off is another")

      -- A ship that is copied, or built from a blueprint of an older save, gets new engines
      local q, d = platform("copy")
      T.d = d
      local stock = game.create_inventory(1)
      stock.insert("blueprint")
      put(d, EARLY, -10, {quality = "rare"})
      stock[1].create_blueprint{surface = d, force = "player", area = {{-13, 14}, {-7, 20}}}
      local inside = stock[1].get_blueprint_entities() or {}
      expect(inside[1] and inside[1].name == EARLY, "the blueprint holds", inside[1] and inside[1].name)
      T.stock = stock
      stock[1].build_blueprint{surface = d, force = "player", position = {0, 17.5}, raise_built = true}
      local pasted, old = d.find_entities_filtered{ghost_name = NEW}, d.count_entities_filtered{ghost_name = EARLY}
      expect(#pasted == 1 and old == 0, "pasted ghosts of new engines", #pasted, "of early ones", old)
      expect(pasted[1] and pasted[1].quality.name == "rare", "the pasted one's quality", pasted[1] and pasted[1].quality.name)
      d.find_entities_filtered{name = EARLY}[1].clone{position = {8, 17.5}}
      expect(d.count_entities_filtered{name = EARLY} == 2, "a cloned early engine is another")
      return 1500 -- for the hub to build and swap
    end,
    function()
      local s = T.s
      local first, third, torn = at(s, NEW, -4), at(s, NEW, 4), at(s, EARLY, 8)
      expect(first and not at(s, EARLY, -4), "the platform didn't swap the first engine")
      expect(first and first.get_fluid_count("steam") > 0.9 * T.steam, "the swapped engine lost its steam:", first and first.get_fluid_count("steam"), "of", T.steam)
      expect(third and third.quality.name == "rare", "the platform didn't swap the rare one for a rare one:", third and third.quality.name)
      expect(torn, "the engine that was shot off is not back as it was")
      expect(first and #first.get_fluid_box_neighbours(1) + #first.get_fluid_box_neighbours(2) >= 4, "the pipes are off:", first and #first.get_fluid_box_neighbours(1), first and #first.get_fluid_box_neighbours(2))
      local hub = T.p.hub.get_inventory(defines.inventory.hub_main)
      expect(hub.get_item_count{name = NEW, quality = "normal"} == 3 and hub.get_item_count{name = NEW, quality = "rare"} == 2,
        "engines in the hub: one taken for each put back, but for the one that was shot off", hub.get_contents())
    end,
  }}
end
