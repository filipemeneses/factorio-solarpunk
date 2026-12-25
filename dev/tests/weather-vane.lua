-- The weather vane: what it sends, over a wire and to a machine, by day and night, in clean and dirty air; that it
-- keeps its values against meddling, and leaves nothing behind.

return function(say, expect, lab_surface)
  local C = {}
  local NAME = "solarpunk-weather-vane"
  local GREEN = defines.wire_connector_id.circuit_green
  local wind = require("__solarpunk__.scripts.wind")

  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for k, v in pairs(more or {}) do spec[k] = v end
    return C.s.create_entity(spec)
  end
  local function read(entity, signal)
    return entity.get_signal({type = "virtual", name = "solarpunk-signal-" .. signal}, GREEN)
  end
  local function drawings() return #rendering.get_all_objects("solarpunk") end

  return
  {
    ["weather-vane"] =
    {
      function()
        C.s = lab_surface("weather-vane")
        C.before = drawings()
        C.vane = put(NAME, 0.5, 0.5)
        C.pole = put("small-electric-pole", 3.5, 0.5)
        C.lamp = put("small-lamp", 5.5, 0.5)
        C.vane.get_wire_connector(GREEN, true).connect_to(C.pole.get_wire_connector(GREEN, true))
        C.pole.get_wire_connector(GREEN, true).connect_to(C.lamp.get_wire_connector(GREEN, true))
        expect(drawings() == C.before + 4, "arrow, cups and their shadows", drawings() - C.before)
        expect(not C.vane.operable, "can't be opened")
        C.s.daytime = 0
        return 70
      end,
      function()
        local want = wind.strength(game.tick) * 100
        say("wind", read(C.lamp, "wind"), "of", want, "daylight", read(C.lamp, "daylight"), "pollution", read(C.lamp, "pollution"))
        expect(math.abs(read(C.lamp, "wind") - want) <= 2, "the wind", read(C.lamp, "wind"), want)
        expect(read(C.lamp, "daylight") == 100, "full day", read(C.lamp, "daylight"))
        expect(read(C.lamp, "pollution") == 0, "clean air", read(C.lamp, "pollution"))
        C.s.daytime = 0.5
        C.s.set_pollution({0, 0}, 250)
        local behavior = C.vane.get_control_behavior() -- meddling
        behavior.enabled = false
        -- The settings of a combinator: one section in a logistic group, and one that is not.
        local other = put("constant-combinator", 0.5, 4.5)
        local theirs = other.get_or_create_control_behavior()
        for i = theirs.sections_count, 1, -1 do theirs.remove_section(i) end
        C.group = theirs.add_section("vane-test")
        C.group.filters = {{value = {type = "virtual", name = "signal-A", quality = "normal"}, min = 5}}
        theirs.add_section().filters = {{value = {type = "virtual", name = "signal-B", quality = "normal"}, min = 7}}
        C.vane.copy_settings(other)
        C.pasted = behavior.sections_count
        if C.pasted < 2 then -- the vane took nothing, so by script
          behavior.get_section(1).group = "vane-test"
          behavior.add_section().filters = {{value = {type = "virtual", name = "signal-B", quality = "normal"}, min = 7}}
        end
        return 70
      end,
      function()
        local dirt = C.s.get_pollution({0, 0})
        expect(read(C.lamp, "daylight") == 0, "night", read(C.lamp, "daylight"))
        say("sections pasted onto the vane", C.pasted)
        local function stray(name) return C.lamp.get_signal({type = "virtual", name = name}, GREEN) end
        expect(stray("signal-A") == 0 and stray("signal-B") == 0, "nothing but its own signals", stray("signal-A"), stray("signal-B"))
        expect(C.vane.get_control_behavior().sections_count == 1, "one section", C.vane.get_control_behavior().sections_count)
        local slot = C.group.get_slot(1)
        expect(C.group.filters_count == 1 and slot.value.name == "signal-A" and slot.min == 5, "the group is left alone", serpent.line(slot))
        expect(dirt > 100 and math.abs(read(C.lamp, "pollution") - dirt) < 0.05 * dirt, "dirty air", read(C.lamp, "pollution"), dirt)
        C.s.daytime = (C.s.dusk + C.s.evening) / 2
        return 70
      end,
      function()
        expect(math.abs(read(C.lamp, "daylight") - 50) <= 1, "dusk", read(C.lamp, "daylight"))
        C.low, C.high = 100, 0
        C.until_tick = game.tick + 11 * 60 * 60
        return 1
      end,
      function() -- ten minutes of wind
        local now = read(C.lamp, "wind")
        C.low, C.high = math.min(C.low, now), math.max(C.high, now)
        return 60, game.tick < C.until_tick
      end,
      function()
        say("wind from", C.low, "to", C.high)
        expect(C.low >= 10 and C.low <= 25 and C.high >= 90 and C.high <= 100, "calm to full", C.low, C.high)
        local copy = C.vane.clone{position = {0.5, 8.5}} -- its copy works alone
        expect(copy and drawings() == C.before + 8, "a clone gets its own drawings", drawings() - C.before)
        copy.destroy()
        C.vane.die()
        return 70
      end,
      function()
        expect(drawings() == C.before, "nothing left", drawings() - C.before)
        expect(C.s.count_entities_filtered{name = NAME .. "-remnants"} == 1, "a wreck")
        expect(read(C.lamp, "wind") == 0, "and silence", read(C.lamp, "wind"))
        local clock = helpers.create_profiler()
        for i = 0, 199 do put(NAME, (i % 20) * 2 + 0.5, 10.5 + math.floor(i / 20) * 2) end
        clock.stop()
        log({"", "TEST: building 200: ", clock})
        return 200
      end,
    },
  }
end
