-- Who sends what, when a rocket and a parcel of the electric launcher both stand ready: light things go with the launcher, heavy and large orders with the rocket. That is the game's own choice;
-- the mod only sets how much a parcel lifts. If a new version of the game chooses differently, one sees it here.
return function(say, expect)
  if not script.active_mods["space-age"] then return {} end
  local LAUNCHER, PARCEL = "solarpunk-electric-launcher", "solarpunk-launcher-parcel"
  local READY = defines.rocket_silo_status.rocket_ready
  local s, ship, launcher, silo, waited, sent

  local CASES = { -- what a ship asks for; what goes up with the launcher and with the rocket. `packing`: the launcher has no parcel yet
    {ask = {["fast-inserter"] = 2}, launcher = "10 fast-inserter"},
    {ask = {["foundry"] = 1}, launcher = "1 foundry"}, -- 200 kg: just light enough
    {ask = {["iron-plate"] = 1000}, rocket = "1000 iron-plate"},
    {ask = {["nuclear-reactor"] = 1}, rocket = "1 nuclear-reactor"},
    {ask = {["nuclear-reactor"] = 1, pipe = 5}, launcher = "40 pipe", rocket = "1 nuclear-reactor"},
    {ask = {["fast-inserter"] = 2}, rocket = "50 fast-inserter", packing = true}, -- nothing waits for it
  }

  local function put(name, x, y) return assert(s.create_entity{name = name, position = {x, y}, force = "player", raise_built = true}, name) end
  local function want(ask)
    local point = ship.hub.get_logistic_point(defines.logistic_member_index.space_platform_hub_requester)
    local section
    for i = 1, point.sections_count do if point.get_section(i).is_manual then section = point.get_section(i) end end
    section = section or point.add_section()
    for i = 1, 10 do section.clear_slot(i) end
    local slot = 0
    for name, count in pairs(ask) do
      slot = slot + 1
      section.set_slot(slot, {value = {type = "item", name = name, quality = "normal", comparator = "="}, min = count, import_from = "nauvis"})
    end
  end
  local function note(event)
    local pod, what = event.rocket and event.rocket.attached_cargo_pod, {}
    for _, item in pairs(pod and pod.get_inventory(defines.inventory.cargo_unit).get_contents() or {}) do what[#what + 1] = item.count .. " " .. item.name end
    local who = event.rocket_silo.name == LAUNCHER and "launcher" or "rocket"
    sent[who] = (sent[who] and sent[who] .. ", then " or "") .. table.concat(what, " + ")
  end

  local steps = {
    function()
      script.on_event(defines.events.on_rocket_launch_ordered, note)
      s = game.surfaces.nauvis
      s.request_to_generate_chunks({0, 0}, 2)
      s.force_generate_chunk_requests()
      for _, e in pairs(s.find_entities{{-40, -40}, {40, 40}}) do if e.type ~= "character" then e.destroy() end end
      local tiles = {}
      for x = -40, 39 do for y = -40, 39 do tiles[#tiles + 1] = {name = "concrete", position = {x, y}} end end
      s.set_tiles(tiles)
      s.freeze_daytime, s.daytime = true, 0
      game.forces.player.research_all_technologies()
      game.forces.player.recipes[PARCEL].enabled = true
      ship = game.forces.player.create_space_platform{name = "Test", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      ship.apply_starter_pack()
      ship.paused = true
      ship.hub.get_inventory(defines.inventory.hub_main).clear()
      put("electric-energy-interface", 0, 0).power_production = 1e9
      put("substation", 4, 0) put("substation", -14, 0) put("substation", 14, 4) put("substation", -6, 14) put("roboport", -4, 6).insert{name = "logistic-robot", count = 50}
      for i, name in ipairs{"fast-inserter", "foundry", "iron-plate", "nuclear-reactor", "pipe"} do put("passive-provider-chest", -12.5 + i, -5.5).insert{name = name, count = 4000} end
      silo, launcher = put("rocket-silo", -14.5, 14.5), put(LAUNCHER, 10.5, 10.5) -- the rocket stands closer to the chests, and was there first
      silo.use_transitional_requests, launcher.use_transitional_requests = true, true
      waited = 0
      return 60
    end,
  }
  for _, case in ipairs(CASES) do
    steps[#steps + 1] = function()
      waited = waited + 1
      if silo.rocket_silo_status == defines.rocket_silo_status.building_rocket then silo.rocket_parts = prototypes.entity["rocket-silo"].rocket_parts_required end
      if not case.packing then
        for _, part in pairs(prototypes.recipe[PARCEL].ingredients) do launcher.insert{name = part.name, count = part.amount} end
        if launcher.is_crafting() and launcher.crafting_progress < 0.99 then launcher.crafting_progress = 0.99 end
      end
      local ready = silo.rocket_silo_status == READY and (case.packing or launcher.rocket_silo_status == READY)
      if not ready and waited < 60 then return 60, true end
      expect(ready and (not case.packing or launcher.rocket_silo_status ~= READY), "ready, and the ship asks for", serpent.line(case.ask))
      sent = {}
      want(case.ask)
      return 1500
    end
    steps[#steps + 1] = function()
      expect(sent.launcher == case.launcher, "the launcher sends", sent.launcher or "nothing")
      expect(sent.rocket == case.rocket, "the rocket sends", sent.rocket or "nothing")
      want{}
      return 1500
    end
    steps[#steps + 1] = function()
      ship.hub.get_inventory(defines.inventory.hub_main).clear()
      launcher.get_inventory(defines.inventory.rocket_silo_input or defines.inventory.crafter_input).clear() -- so that it stands empty for a case that wants it so
      waited = 0
      return 30
    end
  end
  return {["launcher-orders"] = steps}
end
