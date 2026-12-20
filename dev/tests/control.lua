-- Headless tests, run by dev/run.ps1 -Mode test -Test <name> (--test-save with --test-arg).
-- Each test is a list of steps. A step returns the ticks to wait before the next one, and true as
-- a second value to run again after that wait instead.
-- Results go to the log as "TEST:" lines, and the run ends with script.finish_test.

local TRACKER = "solarpunk-sunflower-tracker"
local POWER = "solarpunk-sunflower-tracker-power"
local SINK = "solarpunk-tests-sink"

local function say(...)
  local parts = {}
  for i = 1, select("#", ...) do parts[i] = tostring(select(i, ...)) end
  log("TEST: " .. table.concat(parts, " "))
end

local failures, checks = 0, 0
local function expect(ok, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    say("FAIL", ...)
  end
end

local function near(a, b) return a and b and math.abs(a - b) <= 1e-6 * math.max(1, math.abs(b)) end

local function lab_surface(name)
  local surface = game.create_surface(name)
  surface.generate_with_lab_tiles = true
  surface.request_to_generate_chunks({0, 0}, 4)
  surface.force_generate_chunk_requests()
  surface.freeze_daytime = true
  surface.daytime = 0
  return surface
end

-- Sunflower tracker ------------------------------------------------------------------------------

local T = {}

local function tracker(x, y)
  return T.surface.create_entity{
    name = TRACKER, position = {x, y}, force = "player", raise_built = true,
  }
end

local function power_of(entity_or_position)
  local position = entity_or_position.position or entity_or_position
  local power = T.surface.find_entity(POWER, position)
  return power and power.power_production
end

-- The share of full sun a solar panel gets now (the ramps measured against vanilla panels).
local function sun_now()
  local surface = T.surface
  local t = surface.daytime
  if t < surface.dusk or t >= surface.dawn then return 1 end
  if t < surface.evening then return 1 - (t - surface.dusk) / (surface.evening - surface.dusk) end
  if t < surface.morning then return 0 end
  return (t - surface.morning) / (surface.dawn - surface.morning)
end

-- Joules per tick a tracker gives now with `gap` free tiles on the low-sun side.
local function expected(gap)
  local s = sun_now()
  local full = s > 0 and math.min(1, s / 0.05) or 0
  return 1000 * (s + (full - s) * gap / 3)
end

-- Sets the time of day to where a solar panel gets share s on the morning (or evening) ramp.
local function set_sun(s, time)
  local surface = T.surface
  if time == "morning" then
    surface.daytime = surface.morning + s * (surface.dawn - surface.morning)
  else
    surface.daytime = surface.dusk + (1 - s) * (surface.evening - surface.dusk)
  end
end

-- Checks trackers against {name = free tiles on the low-sun side}.
local function check_all(label, gaps)
  for name, gap in pairs(gaps) do
    local want = expected(gap)
    local got = power_of(T[name])
    expect(near(got, want), label, name, "power", got, "want", want)
  end
end

local function check_frames(label, variation)
  for _, entity in pairs(T.surface.find_entities_filtered{name = TRACKER}) do
    expect(entity.graphics_variation == variation, label, "graphics_variation",
      entity.graphics_variation, "want", variation, "at", serpent.line(entity.position))
  end
end

local function status_label(entity)
  local status = entity.custom_status
  return status and status.label and status.label[1]
end

local tracker_steps =
{
  function()
    T.surface = lab_surface("tracker-test")
    -- Pairs A|g|B with g free tiles between them, one row each, rows 10 tiles apart.
    for g = 0, 3 do
      T["A" .. g] = tracker(0.5, 10 * g + 0.5)
      T["B" .. g] = tracker(3.5 + g, 10 * g + 0.5)
    end
    -- Rows that overlap by one tile shade; rows that only touch don't.
    T.C = tracker(0.5, 50.5)
    T.D = tracker(4.5, 52.5)
    T.E = tracker(0.5, 60.5)
    T.F = tracker(4.5, 63.5)
    -- A north-south pair never shades.
    T.G = tracker(20.5, 0.5)
    T.H = tracker(20.5, 3.5)
    -- A row with one free tile between each, to mine the middle one.
    T.L = tracker(40.5, 0.5)
    T.M = tracker(44.5, 0.5)
    T.R = tracker(48.5, 0.5)
    -- A lone tracker whose corner tile only is in a small pole's supply area, with a sink.
    T.K = tracker(60.5, 0.5)
    T.pole = T.surface.create_entity{
      name = "small-electric-pole", position = {57.5, -2.5}, force = "player",
    }
    T.sink = T.surface.create_entity{name = SINK, position = {56.5, -2.5}, force = "player"}
    -- A vanilla panel, to try fast replacing it.
    T.V = T.surface.create_entity{name = "solar-panel", position = {80.5, 0.5}, force = "player"}
    -- A vanilla panel on its own network, to compare with a packed tracker.
    T.surface.create_entity{name = "solar-panel", position = {100.5, 0.5}, force = "player"}
    T.surface.create_entity{name = "small-electric-pole", position = {102.5, 0.5}, force = "player"}
    T.panel_sink = T.surface.create_entity{name = SINK, position = {102.5, 1.5}, force = "player"}
    local count = #T.surface.find_entities_filtered{name = POWER}
    expect(count == 18, "power interfaces", count, "want 18")
    return 130
  end,

  function()
    local K = T.surface.find_entity(POWER, T.K.position)
    local network = T.pole.electric_network_id
    expect(K and K.electric_network_id ~= nil and K.electric_network_id == network,
      "corner tile connection", K and K.electric_network_id, network)
    local replace = T.surface.can_fast_replace{
      name = TRACKER, position = T.V.position, force = "player",
    }
    say("fast replace over a solar panel:", replace)
    local conditions = prototypes.entity[TRACKER].surface_conditions
    if script.active_mods["space-age"] then
      expect(conditions and conditions[1].property == "gravity" and conditions[1].min == 0.1,
        "gravity condition", serpent.line(conditions))
    else
      expect(conditions == nil, "no surface conditions without Space Age", serpent.line(conditions))
    end
    -- Noon: everything at full power, heads up (frame 12).
    check_all("noon", {A0 = 0, B0 = 0, G = 0, K = 0, M = 0})
    check_frames("noon", 13)
    expect(status_label(T.A0) == "solarpunk.tracker-status", "day status", status_label(T.A0))
    -- Each frame of the day sweep goes to every tracker.
    T.surface.daytime = T.surface.morning
    return 70
  end,

  function()
    check_frames("first light", 1)
    T.surface.daytime = T.surface.evening - 1e-9
    return 70
  end,

  function()
    check_frames("last light", 25)
    -- Early in the night the heads are on the way back east.
    local surface = T.surface
    surface.daytime = surface.evening + (surface.morning - surface.evening) * 0.2
    return 70
  end,

  function()
    check_frames("returning", 35)
    check_all("night", {A0 = 0, B3 = 3, G = 3})
    local label = status_label(T.A0)
    expect(label == "solarpunk.waiting-for-sunrise", "night status", label)
    local surface = T.surface
    surface.daytime = surface.evening + (surface.morning - surface.evening) * 0.8
    return 70
  end,

  function()
    check_frames("waiting east", 1)
    set_sun(0.2, "morning")
    return 70
  end,

  function()
    -- Morning: shade comes from the east. A's east gap is g; B is clear to the east.
    check_all("morning", {
      A0 = 0, A1 = 1, A2 = 2, A3 = 3, B0 = 3, B1 = 3, B2 = 3, B3 = 3,
      C = 1, D = 3, E = 3, F = 3, G = 3, H = 3, L = 1, M = 1, R = 3, K = 3,
    })
    T.panel_sink.energy = 0
    return 1
  end,

  function()
    -- A tracker shaded on its morning side gives what a vanilla solar panel delivers.
    local panel = T.panel_sink.energy
    expect(near(power_of(T.A0), panel), "packed tracker vs solar panel", power_of(T.A0), panel)
    say("morning at", sun_now(), "of full sun: solar panel", panel, "J/tick, packed tracker",
      power_of(T.A0), "clear tracker", power_of(T.B0))
    set_sun(0.2, "evening")
    return 70
  end,

  function()
    -- Evening: shade comes from the west. B's west gap is g; A is clear to the west.
    check_all("evening", {
      A0 = 3, A1 = 3, A2 = 3, A3 = 3, B0 = 0, B1 = 1, B2 = 2, B3 = 3,
      C = 3, D = 1, E = 3, F = 3, G = 3, H = 3, L = 3, M = 1, R = 1, K = 3,
    })
    -- The soft start: at 2% sun a clear tracker gives 40%.
    set_sun(0.02, "morning")
    return 70
  end,

  function()
    check_all("soft start", {A0 = 0, A1 = 1, B0 = 3, G = 3})
    -- Mining the middle tracker frees both its neighbours.
    set_sun(0.2, "morning")
    T.M_position = T.M.position
    local player_inventory = game.create_inventory(10)
    T.mined = T.M.mine{inventory = player_inventory}
    player_inventory.destroy()
    return 130
  end,

  function()
    expect(T.mined, "mined the middle tracker")
    expect(power_of(T.M_position) == nil, "the mined tracker's interface is gone")
    check_all("middle mined, morning", {L = 3, R = 3})
    set_sun(0.2, "evening")
    return 70
  end,

  function()
    check_all("middle mined, evening", {L = 3, R = 3})
    T.M = tracker(T.M_position.x, T.M_position.y)
    return 130
  end,

  function()
    check_all("middle rebuilt, evening", {L = 3, M = 1, R = 1})
    set_sun(0.2, "morning")
    return 70
  end,

  function()
    check_all("middle rebuilt, morning", {L = 1, M = 1, R = 3})
    -- What the network gets from K, tick by tick, once its buffer has drained into the sink.
    T.surface.daytime = 0
    T.ticks = 0
    return 70
  end,

  function()
    local got = T.sink.energy
    T.sink.energy = 0
    T.ticks = T.ticks + 1
    if T.ticks < 20 then return 1, true end
    expect(near(got, 1000), "delivered per tick at noon", got, "want 1000")
    return 1
  end,
}

local tests =
{
  ["sunflower-tracker"] = tracker_steps,
}

-- Runner -----------------------------------------------------------------------------------------

local run = {step = 1, at = 1}

script.on_event(defines.events.on_tick, function(event)
  local steps = tests[script.test_arg or ""]
  if not steps then return end
  if event.tick < run.at then return end
  local step = steps[run.step]
  if not step then
    local summary = "(" .. checks .. " checks, " .. failures .. " failed)"
    say(failures == 0 and "PASS" or "FAIL", script.test_arg, summary)
    script.finish_test(failures == 0)
    run.at = math.huge
    return
  end
  local wait, again = step()
  if not again then run.step = run.step + 1 end
  run.at = event.tick + (wait or 1)
end)
