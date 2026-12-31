-- Circuit wires on our machines: a wire holds, a signal stops and starts each one, a hive tells its honey, and a
-- restoration port that is switched off says so and keeps no lent bag.

return function(say, expect, lab_surface)
  local C = {}
  local GREEN = defines.wire_connector_id.circuit_green
  local GO = {type = "virtual", name = "signal-A"}
  local PORT = "solarpunk-restoration-port"
  local BAG = require("numbers").bag
  local OFF = defines.entity_status.disabled_by_control_behavior
  local NAMES =
  {
    "solarpunk-solar-kiln", "solarpunk-solar-furnace", "solarpunk-rainwater-collector", "solarpunk-sprinkler", PORT,
    "solarpunk-daisugi-grove", "solarpunk-warm-pool", "solarpunk-biogas-digester", "solarpunk-spring-tap",
  }
  for _, name in pairs{"solarpunk-sun-boiler", "solarpunk-solar-foundry", "solarpunk-gathering-vat"} do if prototypes.entity[name] then NAMES[#NAMES + 1] = name end end

  local function put(name, x, y)
    return C.s.create_entity{name = name, position = {x, y}, force = "player", raise_built = true} or error(name)
  end
  local function send(value)
    C.sender.get_control_behavior().get_section(1).set_slot(1,
      {value = {type = "virtual", name = "signal-A", quality = "normal", comparator = "="}, min = value})
  end
  local function port_works()
    for _ = 1, 2 do C.port.set_fluid(1, {name = "water", amount = 200}) end
    C.port.energy = 1e9
  end

  return
  {
    ["circuit-wires"] =
    {
      function()
        C.s = lab_surface("circuit-wires")
        local sand = {}
        for x = 20, 60 do for y = -20, 20 do sand[#sand + 1] = {name = "sand-1", position = {x, y}} end end
        C.s.set_tiles(sand)
        C.sender = put("constant-combinator", 0.5, 0.5)
        send(1)
        C.machines = {}
        for i, name in pairs(NAMES) do
          local x, y = -50 + i * 9, 30.5
          if name == PORT then x, y = 40, 0 end
          if name == "solarpunk-spring-tap" then C.s.create_entity{name = "solarpunk-hot-spring", position = {x + 0.5, y}, amount = 100000} end
          local machine = put(name, x + (name == PORT and 0 or 0.5), y)
          C.machines[name] = machine
          expect(prototypes.entity[name].get_max_circuit_wire_distance() == 9, name, "reach")
          machine.get_wire_connector(GREEN, true).connect_to(C.sender.get_wire_connector(GREEN, true), false)
          local behavior = machine.get_or_create_control_behavior()
          behavior.circuit_enable_disable = true
          behavior.circuit_condition = {first_signal = GO, comparator = ">", constant = 0}
        end
        C.port = C.machines[PORT]
        put("electric-energy-interface", 45, 6)
        put("substation", 45, 3)
        C.hive = put("solarpunk-beehive", 0, 6)
        C.lamp = put("small-lamp", 3.5, 6.5)
        C.hive.get_wire_connector(GREEN, true).connect_to(C.lamp.get_wire_connector(GREEN, true))
        C.hive.get_or_create_control_behavior().read_contents = true
        C.hive.insert{name = "solarpunk-honey", count = 7}
        port_works()
        return 120
      end,
      function()
        for name, machine in pairs(C.machines) do expect(not machine.get_control_behavior().disabled, name, "runs") end
        expect(C.machines["solarpunk-rainwater-collector"].products_finished > 0, "it rains")
        expect(C.lamp.get_signal({type = "item", name = "solarpunk-honey"}, GREEN) == 7, "honey in the hive")
        send(0)
        return 600 -- the flights that were paid for leave
      end,
      function()
        port_works()
        for name, machine in pairs(C.machines) do
          expect(machine.get_control_behavior().disabled, name, "stops")
          C[name] = machine.type ~= "mining-drill" and machine.products_finished or nil
        end
        expect(C.machines["solarpunk-rainwater-collector"].status == OFF, "status", C.machines["solarpunk-rainwater-collector"].status)
        C.checks = 0
        return 1
      end,
      function() -- tick by tick, as a lent bag would come and go
        C.checks = C.checks + 1
        if C.checks == 1 or C.port.get_item_count(BAG) > 0 then expect(C.port.get_item_count(BAG) == 0, "no lent bag", C.checks) end
        return 1, C.checks < 200
      end,
      function()
        say("port status", C.port.status, "said", C.port.custom_status and serpent.line(C.port.custom_status) or "nothing")
        expect(not C.port.custom_status, "the port leaves the word to the game")
        for name, before in pairs(C.machines) do
          if C[name] then expect(before.products_finished == C[name], name, "stands still", C[name], before.products_finished) end
        end
        send(1)
        return 900
      end,
      function()
        say("port flights", C[PORT], "then", C.port.products_finished)
        expect(C.port.products_finished > C[PORT], "the port flies again")
        expect(C.machines["solarpunk-rainwater-collector"].products_finished > C["solarpunk-rainwater-collector"], "it rains again")
        return 1
      end,
    },
  }
end
