-- Headless tests, run by dev/run.ps1 -Mode test -Test <name> (--test-save with --test-arg).
-- Each test is a list of steps. A step returns the ticks to wait before the next one, and true as
-- a second value to run again after that wait instead.
-- Results go to the log as "TEST:" lines, and the run ends with script.finish_test.

local TRACKER = "solarpunk-sunflower-tracker"
local POWER = "solarpunk-sunflower-tracker-power"
local CONE = "solarpunk-sunflower-tracker-cone"
local SINK = "solarpunk-tests-sink"
local N = require("numbers")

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
  return N.panel / 60 * (s + (full - s) * gap / 3)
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

-- Checks that every tracker's petals show one of the variations from `first` to `last`.
local function check_petals(label, first, last)
  for _, entity in pairs(T.surface.find_entities_filtered{name = TRACKER}) do
    local got = entity.graphics_variation
    expect(got >= first and got <= last, label, "graphics_variation", got, "want", first, "to",
      last, "at", serpent.line(entity.position))
  end
end
local function check_idle(label) check_petals(label, 1, 4) end
local function check_folding(label) check_petals(label, 5, 5) end
local function check_folded(label) check_petals(label, 6, 6) end
local function check_unfolding(label) check_petals(label, 7, 7) end

-- Checks that each tracker has exactly one of each hidden part, and that no part is left over.
local function check_parts(label)
  local trackers = T.surface.find_entities_filtered{name = TRACKER}
  for _, part in pairs{POWER, CONE} do
    local count = T.surface.count_entities_filtered{name = part}
    expect(count == #trackers, label, count, part, "want", #trackers)
    for _, entity in pairs(trackers) do
      expect(T.surface.find_entity(part, entity.position), label, "no", part, "at",
        serpent.line(entity.position))
    end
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
    -- A vanilla panel on its own network, to compare with a packed tracker.
    T.surface.create_entity{name = "solar-panel", position = {100.5, 0.5}, force = "player"}
    T.surface.create_entity{name = "small-electric-pole", position = {102.5, 0.5}, force = "player"}
    T.panel_sink = T.surface.create_entity{name = SINK, position = {102.5, 1.5}, force = "player"}
    local count = T.surface.count_entities_filtered{name = TRACKER}
    expect(count == 18, "trackers", count, "want 18")
    check_parts("built")
    return 130
  end,

  function()
    local K = T.surface.find_entity(POWER, T.K.position)
    local network = T.pole.electric_network_id
    expect(K and K.electric_network_id ~= nil and K.electric_network_id == network,
      "corner tile connection", K and K.electric_network_id, network)
    local conditions = prototypes.entity[TRACKER].surface_conditions
    if script.active_mods["space-age"] then
      expect(conditions and conditions[1].property == "gravity" and conditions[1].min == 0.1,
        "gravity condition", serpent.line(conditions))
    else
      expect(conditions == nil, "no surface conditions without Space Age", serpent.line(conditions))
    end
    -- Noon: everything at full power.
    check_all("noon", {A0 = 0, B0 = 0, G = 0, K = 0, M = 0})
    check_idle("noon")
    expect(status_label(T.A0) == "solarpunk.tracker-status", "day status", status_label(T.A0))
    local surface = T.surface
    surface.daytime = (surface.evening + surface.morning) / 2
    return 70
  end,

  function()
    check_all("night", {A0 = 0, B3 = 3, G = 3})
    local label = status_label(T.A0)
    expect(label == "solarpunk.waiting-for-sunrise", "night status", label)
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
    check_parts("middle mined")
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
    expect(near(got, N.panel / 60), "delivered per tick at noon", got, "want", N.panel / 60)
    return 1
  end,
}

-- Sunflower tracker: petals, walking and building ------------------------------------------------

local PERIOD = 320 -- the petals start to move when the tick is a multiple of this

-- Ticks until `after` ticks past the next start.
local function to_start(after) return PERIOD - game.tick % PERIOD + after end

-- Lets the clock run from `lead` ticks before the time of day `at`.
local function run_clock(at, lead)
  local surface = T.surface
  surface.daytime = at - lead / surface.ticks_per_day
  surface.freeze_daytime = false
end

-- Waits for the petals of T.A to show `variation`, then checks they began within half a period of
-- the time of day `at`.
local function wait_for_petals(label, variation, at)
  if T.A.graphics_variation ~= variation then
    T.waited = (T.waited or 0) + 1
    if T.waited < 1200 then return 1, true end
  end
  local surface = T.surface
  local late = (surface.daytime - at) * surface.ticks_per_day
  expect(T.A.graphics_variation == variation and math.abs(late) <= PERIOD / 2 + 2, label,
    "started", late, "ticks after")
  say(label, "started", late, "ticks after")
  T.waited = nil
  surface.freeze_daytime = true
  return 1
end

-- Walks a character from x to x (tiles from T.A) at y; T.walk collects how it went.
local function walk(y, from, to)
  if not T.walk then
    T.walk = {tick = game.tick, aside = 0, inside = false}
    T.man.teleport({T.A.position.x + from, T.A.position.y + y})
  end
  local dx, dy = T.man.position.x - T.A.position.x, T.man.position.y - T.A.position.y
  T.walk.x = dx
  T.walk.aside = math.max(T.walk.aside, math.abs(dy - y))
  if math.abs(dx) < 0.5 and dy > -0.05 and dy < 0.75 then T.walk.inside = true end
  if game.tick - T.walk.tick < 48 then
    T.man.walking_state = {
      walking = true, direction = to > from and defines.direction.east or defines.direction.west,
    }
    return 1, true
  end
  T.walked, T.walk = T.walk, nil
  return 1
end

local petal_steps =
{
  function()
    T.surface = lab_surface("petal-test")
    for i = 0, 5 do
      for j = 0, 5 do T[i .. "," .. j] = tracker(20.5 + 3 * i, 20.5 + 3 * j) end
    end
    T.A = tracker(0.5, 0.5)
    check_idle("just built by day")
    check_parts("built")
    -- A packed field uses all four idle loops, and few neighbours share one.
    local loops, shared = {}, 0
    for i = 0, 5 do
      for j = 0, 5 do
        local loop = T[i .. "," .. j].graphics_variation
        loops[loop] = true
        if i > 0 and T[(i - 1) .. "," .. j].graphics_variation == loop then shared = shared + 1 end
        if j > 0 and T[i .. "," .. (j - 1)].graphics_variation == loop then shared = shared + 1 end
      end
    end
    expect(table_size(loops) == 4 and shared <= 12, "idle loops", serpent.line(loops), "with",
      shared, "of 60 neighbours alike")
    local surface = T.surface
    surface.daytime = (surface.evening + surface.morning) / 2
    return to_start(-1)
  end,

  -- Dusk: nothing until the game's clock is at the start of the fold, then every tracker at once.
  function()
    check_idle("before the fold")
    return 2
  end,
  function()
    check_folding("fold")
    T.late = tracker(0.5, 10.5)
    expect(T.late.graphics_variation == 5, "built in mid-fold", T.late.graphics_variation)
    return 78
  end,
  function()
    check_folding("petals still moving")
    return 125
  end,
  function()
    check_folded("night")
    T.night = tracker(0.5, 15.5)
    expect(T.night.graphics_variation == 6, "built at night", T.night.graphics_variation)
    T.surface.daytime = 0
    return to_start(1)
  end,

  -- Sunrise.
  function()
    check_unfolding("unfold")
    return 78
  end,
  function()
    check_unfolding("petals still moving")
    return 125
  end,
  function()
    check_idle("day again")
    run_clock(T.surface.evening, 600)
    return 1
  end,

  -- With the clock running, the petals move at last and first light.
  function() return wait_for_petals("fold at last light", 5, T.surface.evening) end,
  function()
    run_clock(T.surface.morning, 600)
    return 330
  end,
  function() return wait_for_petals("unfold at first light", 7, T.surface.morning) end,
  function()
    -- Always day: open, whatever the clock says.
    T.surface.daytime = (T.surface.evening + T.surface.morning) / 2
    T.surface.always_day = true
    return 700
  end,
  function()
    check_idle("always day")
    T.surface.always_day = false
    T.surface.daytime = 0

    -- Clones bring no parts of their own.
    T.clone = T.A.clone{position = {-9.5, 0.5}}
    T.surface.clone_area{
      source_area = {{-1, -1}, {2, 2}}, destination_area = {{-21, -1}, {-18, 2}},
      clone_tiles = false, clone_decoratives = false,
    }
    expect(T.surface.find_entity(TRACKER, {-19.5, 0.5}), "cloned area")
    check_parts("cloned")

    -- Destroyed: a wreck, and no parts.
    T.clone.die()
    expect(T.surface.count_entities_filtered{name = TRACKER .. "-remnants"} == 1, "wreck")
    return 2
  end,
  function()
    check_parts("one destroyed")

    -- Buildings and cars keep off the footprint, a second tracker fits beside it.
    local surface = T.surface
    local function fits(name, x, y)
      return surface.can_place_entity{name = name, position = {x, y}, force = "player"}
    end
    expect(not fits("iron-chest", -0.5, -0.5), "a chest fits under the petals")
    expect(not fits("transport-belt", 1.5, 1.5), "a belt fits under the petals")
    expect(not fits("car", 0.5, -0.5), "a car fits under the petals")
    expect(fits("iron-chest", 2.5, 0.5), "no chest fits beside a tracker")
    expect(fits(TRACKER, 3.5, 0.5), "no tracker fits beside a tracker")

    -- A tracker built over a player moves them out of the cone.
    T.man = surface.create_entity{name = "character", position = {0.5, -20}, force = "player"}
    expect(fits(TRACKER, 0.5, -20.5), "a player blocks a tracker")
    tracker(0.5, -20.5)
    local x, y = T.man.position.x - 0.5, T.man.position.y + 20.5
    expect(not (math.abs(x) < 0.5 and y > -0.05 and y < 0.75), "still in the cone at", x, y)
    return 1
  end,

  -- Walking: behind the cone, in front of it, and into it.
  function() return walk(-0.75, -2.6, 2.6) end,
  function()
    expect(T.walked.x > 2.3 and T.walked.aside < 0.05, "behind the cone", serpent.line(T.walked))
    return 1
  end,
  function() return walk(1.2, 2.6, -2.6) end,
  function()
    expect(T.walked.x < -2.3 and T.walked.aside < 0.05, "before the cone", serpent.line(T.walked))
    return 1
  end,
  function() return walk(0.35, -2.6, 2.6) end,
  function()
    expect(T.walked.aside > 0.2 and not T.walked.inside, "into the cone", serpent.line(T.walked))

    -- Fast replacing, both ways.
    local surface = T.surface
    surface.create_entity{name = "solar-panel", position = {60.5, 0.5}, force = "player"}
    local function replaces(name, x, y)
      return surface.can_fast_replace{name = name, position = {x, y}, force = "player"}
    end
    expect(replaces(TRACKER, 60.5, 0.5), "a tracker can't replace a solar panel")
    expect(replaces("solar-panel", 0.5, 0.5), "a solar panel can't replace a tracker")
    for _, swap in pairs{{TRACKER, 60.5}, {"solar-panel", 0.5}} do
      local new = surface.create_entity{
        name = swap[1], position = {swap[2], 0.5}, force = "player", fast_replace = true,
        spill = false, raise_built = true,
      }
      expect(new and #surface.find_entities_filtered{
        name = {TRACKER, "solar-panel"}, position = {swap[2], 0.5}} == 1, "replaced by", swap[1])
    end
    return 2
  end,

  -- A blueprint of nine trackers, taken from the field and built by robots.
  function()
    check_parts("replaced")
    local surface = T.surface
    local items = game.create_inventory(1)
    items.insert("blueprint")
    items[1].create_blueprint{
      surface = surface, force = "player", area = {{19.5, 19.5}, {27.5, 27.5}},
    }
    local names = {}
    for _, entity in pairs(items[1].get_blueprint_entities()) do
      names[entity.name] = (names[entity.name] or 0) + 1
    end
    expect(names[TRACKER] == 9 and table_size(names) == 1, "blueprint", serpent.line(names))
    items[1].build_blueprint{
      surface = surface, force = "player", position = {-40.5, -40.5},
      build_mode = defines.build_mode.forced,
    }
    items.destroy()
    local ghosts = surface.count_entities_filtered{ghost_name = TRACKER}
    expect(ghosts == 9, "ghosts", ghosts)
    local port = surface.create_entity{name = "roboport", position = {-30, -40}, force = "player"}
    port.energy = port.electric_buffer_size
    port.insert{name = "construction-robot", count = 20}
    surface.create_entity{
      name = "electric-energy-interface", position = {-30, -36}, force = "player",
    }
    surface.create_entity{name = "substation", position = {-33, -36}, force = "player"}
    surface.create_entity{
      name = "passive-provider-chest", position = {-30.5, -43.5}, force = "player",
    }.insert{name = TRACKER, count = 20}
    T.waited = 0
    return 60
  end,
  function()
    T.waited = T.waited + 1
    if T.surface.count_entities_filtered{ghost_name = TRACKER} > 0 and T.waited < 60 then
      return 60, true
    end
    local count = T.surface.count_entities_filtered{
      name = TRACKER, area = {{-46, -46}, {-35, -35}},
    }
    expect(count == 9, "robots built", count, "want 9")
    check_parts("robots built")
    check_idle("robots built")
    return 1
  end,
}

-- Solar locomotive and charging post --------------------------------------------------------------

local LOCO = "solarpunk-solar-locomotive"
local POST = "solarpunk-charging-post"
local FULL = N.battery
local L = {}

local function burner_charge(loco) return loco.burner.remaining_burning_fuel end

local function rails(surface, y, from, to, force)
  for x = from, to, 2 do
    surface.create_entity{name = "straight-rail", position = {x, y}, direction = defines.direction.east, force = force or "player"}
  end
end

local function locomotive(x, y, direction)
  return L.surface.create_entity{
    name = LOCO, position = {x, y}, direction = direction or defines.direction.east, force = "player", raise_built = true,
  }
end

local function post(x, y)
  return L.surface.create_entity{name = POST, position = {x, y}, force = "player", raise_built = true}
end

local function hums() return L.surface.count_entities_filtered{name = POST .. "-hum"} end
local function interface(p) return L.surface.find_entity(POST .. "-power", p.position) end

-- Script-drawn objects of the mod on the test surface, and how many of them are cable lines.
local function drawn()
  local all, lines = 0, 0
  for _, object in pairs(rendering.get_all_objects("solarpunk")) do
    if object.surface == L.surface then
      all = all + 1
      if object.type == "line" then lines = lines + 1 end
    end
  end
  return all, lines
end
local LINES = 54 -- one cable: 3 strokes of 18 pieces

-- The lit charge lights of a train, which show only while a plug is in its socket.
local function plugged(loco)
  for _, object in pairs(rendering.get_all_objects("solarpunk")) do
    if object.type == "sprite" and object.target.entity == loco then return true end
  end
  return false
end

-- Where the drawn plug is, or nothing when no cable is out.
local function plug_at()
  for _, object in pairs(rendering.get_all_objects("solarpunk")) do
    if object.surface == L.surface and object.type == "sprite" and object.sprite:find(LOCO .. "-plug-", 1, true) then
      return object.target.position
    end
  end
end

local function source(x, y, watts)
  local s = L.surface.create_entity{name = "electric-energy-interface", position = {x, y}, force = "player"}
  s.power_production = watts / 60
  s.electric_buffer_size = watts / 60
  return s
end

local loco_steps =
{
  function()
    L.surface = lab_surface("solar-locomotive")
    L.surface.daytime = 0.5 -- midnight: only the post charges
    rails(L.surface, 1, -101, 101)
    rails(L.surface, 41, -101, 101)
    -- A parked train facing east: its sockets are 2.7 tiles west of its middle.
    L.a = locomotive(0, 1)
    expect(L.a, "locomotive placed")
    expect(near(burner_charge(L.a), FULL * 0.10), "a new battery holds 10%", burner_charge(L.a))
    L.near = post(-2.5, 3.5)
    L.far = post(5.5, 3.5) -- its area starts at x = 2: the nose of the train, not its sockets
    L.source = source(-2, 6, 5e6)
    return 120
  end,

  function()
    local _, lines = drawn()
    expect(lines == LINES, "one cable drawn", lines)
    expect(interface(L.near), "the post has its interface")
    L.before, L.tick = burner_charge(L.a), game.tick
    return 600
  end,

  function()
    local watts = (burner_charge(L.a) - L.before) * 60 / (game.tick - L.tick)
    say("charging at", watts / 1e6, "MW")
    expect(math.abs(watts / N.post - 1) < 0.03, "charges at full power", watts)
    expect(L.far and near(interface(L.far).energy, N.post / 5), "a free post draws nothing", interface(L.far).energy)
    -- Take the power away.
    L.source.destroy()
    return 60
  end,

  function()
    L.before = burner_charge(L.a)
    return 300
  end,

  function()
    expect(near(burner_charge(L.a), L.before), "no power, no charge", burner_charge(L.a) - L.before)
    -- The sun alone. It is looked at once a second.
    L.surface.daytime = 0
    return 70
  end,

  function()
    L.before = burner_charge(L.a)
    return 600
  end,

  function()
    local watts = (burner_charge(L.a) - L.before) / 10
    say("the roof gives", watts / 1e3, "kW")
    expect(math.abs(watts / N.roof - 1) < 0.025, "the roof gives its power", watts)
    L.surface.daytime = 0.5
    L.source = source(-2, 6, 5e6)
    L.a.burner.remaining_burning_fuel = FULL - 1e6
    return 180
  end,

  function()
    expect(near(burner_charge(L.a), FULL), "fills up and stops", burner_charge(L.a))
    expect(hums() == 0, "a full train ends the hum", hums())
    expect(near(interface(L.near).energy, N.post / 5), "a full train draws nothing", interface(L.near).energy)
    -- Drain it, so the post is humming when it goes.
    L.a.burner.remaining_burning_fuel = 20e6
    return 30
  end,

  function()
    expect(hums() == 1, "charging hums", hums())
    -- Losing the post takes the cable and the hidden interface with it.
    L.near.destroy()
    return 30
  end,

  function()
    local all, lines = drawn()
    expect(lines == 0 and all == 1, "the cable goes with the post", all, lines) -- the far post's hung cable
    expect(hums() == 0, "and the hum", hums())
    expect(L.surface.count_entities_filtered{name = POST .. "-power"} == 1, "and so does its interface")
    L.a.destroy()
    -- A schedule between two stops with a post at each, starting from the west.
    L.stops = {}
    for i, x in ipairs{-40, 60} do
      local stop = L.surface.create_entity{
        name = "train-stop", position = {x, 43}, direction = defines.direction.east, force = "player",
      }
      stop.backer_name = "S" .. i
      L.stops[i] = stop
      L["post" .. i] = post(x - 5.5, 43.5)
      source(x - 5, 47, 5e6)
    end
    L.b = locomotive(-60, 41)
    L.c = L.surface.create_entity{
      name = LOCO, position = {-67, 41}, direction = defines.direction.west, force = "player", raise_built = true,
    }
    expect(L.b.train == L.c.train, "a train with a locomotive at each end")
    L.b.burner.remaining_burning_fuel = FULL / 2
    L.c.burner.remaining_burning_fuel = FULL / 2
    local wait = {{type = "time", ticks = 300, compare_type = "and"}}
    L.b.train.schedule = {current = 1, records = {{station = "S1", wait_conditions = wait}, {station = "S2", wait_conditions = wait}}}
    L.b.train.manual_mode = false
    L.seen, L.arrivals, L.crossed = {}, 0, 0
    return 1
  end,

  function()
    -- Watch every tick of the trip: a moving train is never plugged in.
    L.watch = (L.watch or 0) + 1
    local train = L.b.train
    local _, lines = drawn()
    if train.speed ~= 0 and (plugged(L.b) or plugged(L.c)) then L.crossed = L.crossed + 1 end
    if train.station and (plugged(L.b) or plugged(L.c)) then L.seen[train.station.backer_name] = lines end
    if not (L.seen.S1 and L.seen.S2) and L.watch < 3000 then return 1, true end
    expect(L.seen.S1 == LINES and L.seen.S2 == LINES, "plugged in at both stops", L.seen.S1, L.seen.S2, train.state, train.speed)
    expect(L.crossed == 0, "ticks moving while plugged in", L.crossed)
    say("the round took", L.watch, "ticks")
    L.b.train.manual_mode = true
    return 30
  end,

  function()
    L.b.destroy() L.c.destroy()
    -- A flat battery: how fast it goes, against a charged one, on the same track.
    L.d = locomotive(-90, 41)
    L.surface.create_entity{name = "straight-rail", position = {103, 41}, direction = defines.direction.east, force = "player"}
    L.d.burner.remaining_burning_fuel = 0
    return 31
  end,

  function()
    expect(L.d.burner.currently_burning.name.name == LOCO .. "-flat", "burns the reserve", L.d.burner.currently_burning.name.name)
    say("top speed: flat", L.d.train.max_forward_speed)
    L.flat_speed = L.d.train.max_forward_speed
    L.d.train.schedule = {current = 1, records = {{station = "S1", wait_conditions = {{type = "time", ticks = 6000}}}}}
    L.d.train.manual_mode = false
    L.watch = 0
    return 1
  end,

  function()
    L.watch = L.watch + 1
    if not L.d.train.station and L.watch < 3000 then return 1, true end
    expect(L.d.train.station, "a flat train still reaches its post", L.d.position.x)
    say("50 tiles on a flat battery took", L.watch, "ticks")
    return 400
  end,

  function()
    expect(burner_charge(L.d) > FULL * 0.10, "and charges there", burner_charge(L.d))
    expect(L.d.burner.currently_burning.name.name == LOCO .. "-charge", "the crawl ends")
    expect(L.flat_speed < 0.4 * L.d.train.max_forward_speed, "flat is slow", L.flat_speed, L.d.train.max_forward_speed)
    say("top speed: charged", L.d.train.max_forward_speed)
    -- Destroying a plugged-in locomotive clears its cable.
    L.d.destroy()
    return 60
  end,

  function()
    local _, lines = drawn()
    expect(lines == 0, "no cable is left behind", lines)
    -- A post that is shot down leaves its own wreck, and nothing hidden.
    L.wrecked = post(-80, 60)
    return 30
  end,

  function()
    L.at = L.wrecked.position
    expect(interface(L.wrecked), "the post to wreck has its interface")
    L.wrecked.die()
    return 30
  end,

  function()
    local area = {{L.at.x - 2, L.at.y - 2}, {L.at.x + 2, L.at.y + 2}}
    local corpses = L.surface.find_entities_filtered{type = "corpse", area = area}
    expect(#corpses == 1 and corpses[1].name == POST .. "-remnants", "leaves its own wreck", #corpses, corpses[1] and corpses[1].name)
    expect(not L.surface.find_entity(POST .. "-power", L.at), "and no hidden interface")
    return 1
  end,
}

-- The cable's swing: smooth both ways, no charge before the plug lands, and what cuts it short.
local function wait_for_plug(state)
  return function()
    L.watch = (L.watch or 0) + 1
    if (plug_at() ~= nil) ~= state and L.watch < 100 then return 1, true end
    expect(L.watch < 100, state and "the cable goes out" or "the cable comes home")
    L.watch, L.path = 0, {}
    return 0
  end
end

local function check_smooth(label, path)
  local longest, total = 0, 0
  for i = 2, #path do
    local step = math.sqrt((path[i].x - path[i - 1].x) ^ 2 + (path[i].y - path[i - 1].y) ^ 2)
    longest, total = math.max(longest, step), total + step
  end
  say(label, #path, "ticks,", total, "tiles, longest step", longest)
  expect(#path > 15 and total > 0.5 and longest < 3 * total / #path, label, "is smooth", #path, total, longest)
end

local cable_steps =
{
  function()
    remote.call("solarpunk-view", "always", true) -- a headless game has no players to draw for
    L.surface = lab_surface("cable")
    L.surface.daytime = 0.5
    rails(L.surface, 1, -101, 101)
    L.a = locomotive(0, 1)
    L.near = post(-2.5, 3.5)
    source(-2, 6, 5e6)
    return 1
  end,
  wait_for_plug(true),
  function()
    L.path[#L.path + 1] = plug_at()
    if not plugged(L.a) and #L.path < 100 then
      expect(near(burner_charge(L.a), FULL * 0.10) and hums() == 0, "no charge on the way", #L.path)
      return 1, true
    end
    check_smooth("the way out", L.path)
    return 20
  end,
  function()
    expect(burner_charge(L.a) > FULL * 0.10 and hums() == 1, "charges once plugged in", burner_charge(L.a))
    -- Off it goes, by hand: the cable must let go and come home while the train rolls away.
    L.a.train.speed = 0.2
    L.socket, L.path, L.watch = plug_at(), {}, 0
    return 1
  end,
  function()
    L.watch = L.watch + 1
    local at = plug_at()
    if at and (at.x ~= L.socket.x or at.y ~= L.socket.y) then
      L.path[#L.path + 1] = at
      expect(not plugged(L.a) and hums() == 0, "lets go before it swings back")
    end
    if at and L.watch < 100 then return 1, true end
    check_smooth("the way back", L.path)
    local all, lines = drawn()
    expect(all == 1 and lines == 0, "only the hung cable is left", all, lines)
    -- A train that leaves while the plug is on its way.
    L.a.destroy()
    L.a = locomotive(0, 1)
    return 1
  end,
  wait_for_plug(true),
  function() return 15 end,
  function()
    expect(plug_at() and not plugged(L.a), "on its way")
    L.a.train.speed = 0.2
    return 0
  end,
  wait_for_plug(false),
  function()
    local all, lines = drawn()
    expect(all == 1 and lines == 0 and near(burner_charge(L.a), FULL * 0.10), "turned back without charging", all, lines, burner_charge(L.a))
    L.a.destroy()
    L.a = locomotive(0, 1)
    return 1
  end,
  -- A train that is gone while the plug is on its way.
  wait_for_plug(true),
  function() return 15 end,
  function() L.a.destroy() return 0 end,
  wait_for_plug(false),
  function()
    local all, lines = drawn()
    expect(all == 1 and lines == 0, "turned back from a lost train", all, lines)
    -- A post that is lost with its cable out, and one lost with its cable on the way back.
    L.a = locomotive(0, 1)
    return 1
  end,
  wait_for_plug(true),
  function() return 15 end,
  function() L.near.destroy() return 2 end,
  function()
    expect(drawn() == 0, "a lost post takes its swinging cable", drawn())
    L.near = post(-2.5, 3.5)
    return 90
  end,
  function()
    expect(plugged(L.a), "a new post takes the train")
    L.a.destroy()
    return 20
  end,
  function()
    expect(plug_at(), "on its way back")
    L.near.die()
    return 2
  end,
  function()
    expect(drawn() == 0, "a wrecked post takes its returning cable", drawn())
    -- Another mod wipes every drawing halfway.
    L.near = post(-2.5, 3.5)
    L.a = locomotive(0, 1)
    return 1
  end,
  wait_for_plug(true),
  function() return 10 end,
  function() rendering.clear("solarpunk") return 60 end,
  function()
    expect(burner_charge(L.a) > FULL * 0.10, "charges all the same", burner_charge(L.a))
    L.a.destroy()
    return 60
  end,
  function()
    local all, lines = drawn()
    expect(all == 1 and lines == 0, "and hangs its cable again", all, lines)
    return 1
  end,
}

-- Where nobody looks, a swinging cable isn't drawn anew every tick. Everything else goes on as ever.
local unseen_steps =
{
  function()
    L.surface = lab_surface("unseen")
    L.surface.daytime = 0.5
    rails(L.surface, 1, -101, 101)
    source(-2, 6, 5e6)
    L.near = post(-2.5, 3.5)
    L.a = locomotive(0, 1)
    return 1
  end,
  wait_for_plug(true),
  function() L.at = plug_at() return 15 end,
  function()
    local at = plug_at()
    expect(at.x == L.at.x and at.y == L.at.y and not plugged(L.a), "not drawn on its way")
    return 30
  end,
  function()
    local at = plug_at()
    local _, lines = drawn()
    expect(plugged(L.a) and (at.x ~= L.at.x or at.y ~= L.at.y) and lines == LINES, "but drawn in its socket", lines)
    expect(burner_charge(L.a) > FULL * 0.10, "charges unseen", burner_charge(L.a))
    L.a.train.speed = 0.2
    return 100
  end,
  function()
    local all, lines = drawn()
    expect(all == 1 and lines == 0, "the cable is home, unseen", all, lines)
    L.a.destroy()
    -- Two trains with a post each, and one more train that finds both taken.
    L.a, L.b = locomotive(0, 1), locomotive(20, 1)
    L.second = post(17.5, 3.5)
    return 90
  end,
  function()
    expect(plugged(L.a) and plugged(L.b), "one post each")
    L.c = locomotive(-20, 1)
    return 90
  end,
  function()
    expect(not plugged(L.c), "no post, no plug")
    L.third = post(-22.5, 3.5) -- a post that comes after its train
    return 90
  end,
  function()
    expect(plugged(L.c), "a new post is found")
    return 1
  end,
}

-- The solar locomotive against the game's own, each with three wagons, over 960 tiles; and what the
-- motor's energy does to a train, to check the script's braking constant.
local function line_up(name, y, force)
  force = force or "player"
  rails(L.surface, y, -499, 499, force)
  local stop = L.surface.create_entity{name = "train-stop", position = {480, y + 2}, direction = defines.direction.east, force = force}
  stop.backer_name = "E" .. y
  local loco = L.surface.create_entity{name = name, position = {-470, y}, direction = defines.direction.east, force = force, raise_built = true}
  for i = 1, 3 do
    L.surface.create_entity{name = "cargo-wagon", position = {-470 - 7 * i, y}, direction = defines.direction.east, force = force}
  end
  return {loco = loco, station = stop.backer_name, top = 0}
end

local energy_steps =
{
  function()
    L.surface = lab_surface("energy")
    L.surface.request_to_generate_chunks({0, 0}, 16)
    L.surface.force_generate_chunk_requests()
    L.surface.daytime = 0.5
    L.solar, L.coal = line_up(LOCO, 1), line_up("locomotive", 21)
    L.coal.loco.insert{name = "coal", count = 50}
    return 20
  end,
  function()
    L.solar.loco.burner.remaining_burning_fuel = FULL * 0.9
    return 10
  end,
  function()
    for _, r in pairs{L.solar, L.coal} do
      local train = r.loco.train
      expect(#train.carriages == 4, "carriages", #train.carriages)
      train.schedule = {current = 1, records = {{station = r.station, wait_conditions = {{type = "time", ticks = 60000}}}}}
      train.manual_mode = false
    end
    L.start, L.t0, L.low = burner_charge(L.solar.loco), game.tick, FULL
    return 60
  end,
  function()
    local train, used = L.solar.loco.train, L.start - burner_charge(L.solar.loco)
    L.k = used / (train.weight * train.speed)
    say("after 1 s: used", used, "J, speed", train.speed, "J per weight*speed", L.k, "(friction included)")
    return 1
  end,
  function()
    local t = game.tick - L.t0
    for _, r in pairs{L.solar, L.coal} do
      local train = r.loco.train
      r.top = math.max(r.top, train.speed)
      if t % 600 == 0 and not train.station then say(r.loco.name, "at", t / 60, "s: speed", train.speed, "x", r.loco.position.x) end
      if train.station and not r.time then r.time = t end
    end
    L.low = math.min(L.low, burner_charge(L.solar.loco))
    if not (L.solar.time and L.coal.time) and t < 8000 then return 1, true end
    local weight = L.solar.loco.train.weight
    local back = burner_charge(L.solar.loco) - L.low
    local spent = 1000 * weight * L.solar.top
    say("960 tiles, 3 wagons: solar", L.solar.time, "ticks, top", L.solar.top, "; coal", L.coal.time, "ticks, top", L.coal.top)
    say("used", (L.start - burner_charge(L.solar.loco)) / 1e6, "MJ; braking gave back", back / 1e6, "MJ,", back / spent, "of the energy in its speed")
    expect(L.solar.time and L.coal.time, "both arrived")
    expect(L.k > 1000, "the motor spends at least the braking constant", L.k)
    expect(back / spent < 0.34 and back / spent > 0.25, "braking gives back a third", back / spent)
    expect(L.solar.time < 1.35 * L.coal.time, "not much slower than a locomotive", L.solar.time / L.coal.time)
    return 1
  end,
}

-- Electric traction: one force at each level, on the same 960-tile trip; then levels that come and go
-- while a train moves, stands plugged in, or is flat.
local TRACTION = "solarpunk-electric-traction-"
local EXPECTED = N.trips -- without Krastorio 2 measured with a bare copy of the locomotive

local function burning(loco) return loco.burner.currently_burning.name.name end
local function research(force, level)
  for i = 1, 3 do game.forces[force].technologies[TRACTION .. i].researched = i <= level end
end
local function go(r)
  r.loco.train.schedule = {current = 1, records = {{station = r.station, wait_conditions = {{type = "time", ticks = 60000}}}}}
  r.loco.train.manual_mode = false
end

local traction_steps =
{
  function()
    L.surface = lab_surface("traction")
    L.surface.request_to_generate_chunks({0, 0}, 16)
    L.surface.force_generate_chunk_requests()
    L.surface.daytime = 0.5
    L.runs = {}
    for level = 0, 3 do
      local force = "level-" .. level
      game.create_force(force)
      L.runs[level] = line_up(LOCO, 1 + 20 * level, force)
      expect(burning(L.runs[level].loco) == LOCO .. "-charge", "starts without traction", burning(L.runs[level].loco))
      research(force, level)
    end
    return 20
  end,
  function()
    for level, r in pairs(L.runs) do
      local item = LOCO .. "-charge" .. (level > 0 and "-" .. level or "")
      expect(burning(r.loco) == item, "each force burns its own level", level, burning(r.loco))
      expect(near(burner_charge(r.loco), FULL * 0.10), "a new level keeps the charge", level, burner_charge(r.loco))
      r.loco.burner.remaining_burning_fuel = FULL * 0.9
      go(r)
    end
    L.t0 = game.tick
    return 1
  end,
  function()
    local open = false
    for _, r in pairs(L.runs) do
      local train = r.loco.train
      r.top = math.max(r.top, train.speed)
      if not r.time then
        r.low = math.min(r.low or FULL, burner_charge(r.loco))
        if train.station then r.time = game.tick - L.t0 else open = true end
      end
    end
    if open and game.tick - L.t0 < 3000 then return 1, true end
    for level, r in pairs(L.runs) do
      local back = burner_charge(r.loco) - r.low
      local motor = 1000 * r.loco.train.weight * r.top / prototypes.item[burning(r.loco)].fuel_acceleration_multiplier
      say("level", level, "trip", (r.time or 0) / 60, "s, top", r.top * 216, "km/h, used", (FULL * 0.9 - burner_charge(r.loco)) / 1e6, "MJ, braking", back / motor)
      expect(r.time and math.abs(r.time / 60 - EXPECTED[level]) < 0.5, "trip time", level, r.time)
      expect(back / motor > 0.25 and back / motor < 0.34, "braking gives back a third", level, back / motor)
    end
    -- The next level while on the move.
    L.r = line_up(LOCO, 101)
    return 10
  end,
  function()
    L.r.loco.burner.remaining_burning_fuel = FULL * 0.9
    go(L.r)
    return 300
  end,
  function()
    local train = L.r.loco.train
    L.before, L.max = burner_charge(L.r.loco), train.max_forward_speed
    expect(train.speed > 0, "on the move")
    research("player", 3)
    return 90 -- looked up once a second, and a train on its way is visited every half
  end,
  function()
    local train = L.r.loco.train
    expect(burning(L.r.loco) == LOCO .. "-charge-3", "the level comes in on the move", burning(L.r.loco))
    expect(near(train.max_forward_speed, L.max * 1.15), "and the top speed", train.max_forward_speed / L.max)
    expect(L.before - burner_charge(L.r.loco) < FULL / 40, "and the charge stays", L.before, burner_charge(L.r.loco))
    -- Undone, one level at a time.
    game.forces.player.technologies[TRACTION .. 3].researched = false
    return 90
  end,
  function()
    expect(burning(L.r.loco) == LOCO .. "-charge-2", "undone research steps down", burning(L.r.loco))
    -- Flat: every level crawls alike, and comes back at its own.
    L.r.loco.burner.remaining_burning_fuel = 0
    return 31
  end,
  function()
    expect(burning(L.r.loco) == LOCO .. "-flat", "flat", burning(L.r.loco))
    expect(L.r.loco.custom_status, "shows it is flat")
    research("player", 3)
    return 90
  end,
  function()
    expect(burning(L.r.loco) == LOCO .. "-flat", "a new level doesn't end the crawl", burning(L.r.loco))
    L.r.loco.burner.remaining_burning_fuel = FULL * 0.2
    return 31
  end,
  function()
    expect(burning(L.r.loco) == LOCO .. "-charge-3", "back at its own level", burning(L.r.loco))
    expect(not L.r.loco.custom_status, "and no longer flat")
    -- Plugged in.
    research("player", 0)
    rails(L.surface, 121, -21, 21)
    L.a = locomotive(0, 121)
    post(-2.5, 123.5)
    source(-2, 126, 5e6)
    return 90
  end,
  function()
    local _, lines = drawn()
    expect(lines == LINES and burning(L.a) == LOCO .. "-charge", "charging without traction", lines, burning(L.a))
    L.before = burner_charge(L.a)
    research("player", 1)
    return 600
  end,
  function()
    local watts = (burner_charge(L.a) - L.before) / 10
    expect(burning(L.a) == LOCO .. "-charge-1", "the level comes in while charging", burning(L.a))
    expect(math.abs(watts / N.post - 1) < 0.03, "and the charging goes on", watts)
    -- Built after the research.
    rails(L.surface, 141, -21, 21)
    L.b = locomotive(0, 141)
    expect(burning(L.b) == LOCO .. "-charge-1", "built at its level", burning(L.b))
    if script.active_mods.quality then
      research("player", 3)
      rails(L.surface, 161, -21, 21)
      L.c = L.surface.create_entity{name = LOCO, position = {0, 161}, direction = defines.direction.east, force = "player", quality = "legendary", raise_built = true}
    end
    return 11
  end,
  function()
    if L.c then
      local ratio = L.c.train.max_forward_speed / L.b.train.max_forward_speed
      expect(math.abs(ratio - 1.15) < 0.001, "legendary quality raises the top speed", ratio)
    end
    return 1
  end,
}

-- A flat battery at midnight: every train crawls on, however long, and none goes as fast as a charged one.
local flat_steps =
{
  function()
    L.surface = lab_surface("flat")
    L.surface.request_to_generate_chunks({0, 0}, 16)
    L.surface.force_generate_chunk_requests()
    L.surface.daytime = 0.5
    L.runs = {}
    for i, wagons in ipairs{0, 1, 3, 5, 8} do
      local y = i * 20 - 39
      rails(L.surface, y, -499, 499)
      L.surface.create_entity{name = "train-stop", position = {480, y + 2}, direction = defines.direction.east, force = "player"}.backer_name = "F" .. y
      local loco = locomotive(-400, y)
      for n = 1, wagons do
        L.surface.create_entity{name = "cargo-wagon", position = {-400 - 7 * n, y}, direction = defines.direction.east, force = "player"}
      end
      expect(#loco.train.carriages == wagons + 1, "carriages", #loco.train.carriages)
      L.runs[i] = {loco = loco, station = "F" .. y, wagons = wagons, charged = loco.train.max_forward_speed}
      loco.burner.remaining_burning_fuel = 0
    end
    return 31
  end,
  function()
    for _, r in pairs(L.runs) do
      expect(burning(r.loco) == LOCO .. "-flat", "flat", burning(r.loco))
      expect(near(r.loco.train.max_forward_speed, r.charged / 4), "a quarter of the top speed", r.loco.train.max_forward_speed)
      r.x = r.loco.position.x
      go(r)
    end
    return 1200
  end,
  function()
    for _, r in pairs(L.runs) do
      local tiles, speed = r.loco.position.x - r.x, r.loco.train.speed
      say("flat,", r.wagons, "wagons:", tiles, "tiles in 20 s,", speed * 216, "km/h")
      expect(burning(r.loco) == LOCO .. "-flat", "still flat", burning(r.loco))
      expect(tiles > 100, "crawls on with", r.wagons, "wagons", tiles)
      expect(speed <= r.charged / 4 + 1e-6, "no faster than a crawl", speed)
    end
    return 1
  end,
}

-- Batches: wind machines, gauges and floor decals, whose scripts work through a few at a time -------

local TURBINE, TURBINE_2 = "solarpunk-wind-turbine", "solarpunk-wind-turbine-2"
local TIMBER_TURBINE = "solarpunk-timber-wind-turbine"
local ROTOR = "solarpunk-wind-pole-rotor"
local COLLECTOR = "solarpunk-rainwater-collector"

-- What share of its rating each machine of a kind gives, lowest and highest.
local function shares(name)
  local low, high, peak = math.huge, -math.huge, prototypes.entity[name].get_max_energy_production()
  for _, entity in pairs(T.surface.find_entities_filtered{name = name}) do
    local share = entity.power_production / peak
    low, high = math.min(low, share), math.max(high, share)
  end
  return low, high
end

-- Every machine has followed the wind in the last two seconds: all are close, and none kept its old output.
local function check_wind(label)
  local lows, highs = {}, {}
  for i, name in pairs{TURBINE, TIMBER_TURBINE, TURBINE_2, ROTOR} do lows[i], highs[i] = shares(name) end
  local low, high = math.min(table.unpack(lows)), math.max(table.unpack(highs))
  expect(low >= 0.1 - 1e-9 and high <= 1 and high - low < 0.03, label, "wind shares", low, "to", high)
  return low
end

local function gauges()
  local shown, all = 0, rendering.get_all_objects("solarpunk")
  for _, object in pairs(all) do
    if object.visible then shown = shown + 1 end
  end
  return #all, shown
end

local batch_steps =
{
  function()
    T.surface = lab_surface("batch-test")
    local function build(name, x, y)
      return T.surface.create_entity{name = name, position = {x, y}, force = "player", raise_built = true}
    end
    for i = 0, 19 do
      build(TURBINE, -90 + i * 6, -60)
      build(TURBINE_2, -90 + i * 6, -50)
      build(TIMBER_TURBINE, -90 + i * 6, -70)
      T["pole" .. i] = build("solarpunk-wind-pole", -90 + i * 6, -40)
    end
    -- More than two updates' worth of collectors.
    for i = 0, 119 do T["rain" .. i] = build(COLLECTOR, -90 + i % 20 * 4, i / 20 - i / 20 % 1 + 4 * math.floor(i / 20)) end
    expect(T.surface.count_entities_filtered{name = ROTOR} == 20, "a rotor each")
    expect(gauges() == 240, "gauges", gauges())
    script.raise_script_built{entity = T.pole0} -- told twice about one pole and one collector
    script.raise_script_built{entity = T.rain0}
    expect(T.surface.count_entities_filtered{name = ROTOR} == 20 and gauges() == 240, "built twice")
    T.wind = check_wind("built")
    return 900
  end,
  function()
    local wind = check_wind("after 15 seconds")
    expect(math.abs(wind - T.wind) > 0.02, "the wind changed", T.wind, wind)
    local _, unseen = gauges()
    expect(unseen == 0, "gauges that nobody sees rest", unseen)
    remote.call("solarpunk-view", "always", true)
    return 30
  end,
  function()
    local all, shown = gauges()
    expect(shown == all, "every gauge shows water", shown, "of", all)
    -- Emptied collectors, lost poles, and gauges another mod wiped.
    for i = 0, 119 do T["rain" .. i].clear_fluid(1) end
    for i = 0, 9 do T["pole" .. i].destroy() end
    for i = 10, 19 do T["rain" .. i].destroy() end
    rendering.clear("solarpunk")
    return 70
  end,
  function()
    expect(T.surface.count_entities_filtered{name = ROTOR} == 10, "a lost pole takes its rotor")
    expect(gauges() == 220, "gauges drawn again", gauges())
    check_wind("after losses")
    -- Overgrown concrete's decals go when another mod lays a floor over them.
    local tiles = {}
    for x = 40, 49 do for y = 40, 49 do tiles[#tiles + 1] = {name = "solarpunk-overgrown-concrete", position = {x, y}} end end
    T.surface.set_tiles(tiles, true, false, true, true)
    local decals = {}
    for i, tile in pairs(tiles) do
      decals[i] = {name = "solarpunk-overgrown-concrete-decal", position = tile.position, amount = 1}
      tile.name = "stone-path"
    end
    T.surface.create_decoratives{check_collision = false, decoratives = decals}
    local find = {name = "solarpunk-overgrown-concrete-decal", area = {{40, 40}, {50, 50}}}
    expect(#T.surface.find_decoratives_filtered(find) > 0, "decals to clear")
    T.surface.set_tiles(tiles, true, false, false, true)
    expect(#T.surface.find_decoratives_filtered(find) == 0, "decals left", #T.surface.find_decoratives_filtered(find))
    -- Over the corner of four chunks, left of and above zero too. Only two of the chunks have decals. A tile further on is laid
    -- as what it already is, and keeps its own. It stands apart, as clearing a tile takes those of the tile beside it too.
    local CONCRETE, REFINED = "solarpunk-overgrown-concrete", "solarpunk-overgrown-refined-concrete"
    tiles = {}
    for x = -36, -29 do for y = -4, 3 do tiles[#tiles + 1] = {name = "stone-path", position = {x, y}} end end
    T.surface.set_tiles(tiles, true, false, true, false)
    T.surface.set_tiles({{name = CONCRETE, position = {-36, -4}}, {name = REFINED, position = {-20, 3}}, {name = REFINED, position = {-32, 3}}},
      true, false, true, false)
    local function decals_at(x, y)
      return #T.surface.find_decoratives_filtered{position = {x, y}, name = {CONCRETE .. "-decal", REFINED .. "-decal"}}
    end
    for _, decal in pairs(T.surface.find_decoratives_filtered{area = {{-36, -4}, {-19, 4}}, name = {CONCRETE .. "-decal", REFINED .. "-decal"}}) do
      T.surface.destroy_decoratives{position = decal.position}
    end
    T.surface.create_decoratives{check_collision = false, decoratives = {
      {name = CONCRETE .. "-decal", position = {-36, -4}, amount = 1}, {name = REFINED .. "-decal", position = {-20, 3}, amount = 1},
      {name = REFINED .. "-decal", position = {-32, 3}, amount = 1},
    }}
    expect(decals_at(-36, -4) == 1 and decals_at(-20, 3) == 1 and decals_at(-32, 3) == 1, "three decals to look after")
    tiles[#tiles + 1] = {name = REFINED, position = {-20, 3}}
    T.surface.set_tiles(tiles, true, false, false, true)
    expect(decals_at(-36, -4) == 0 and decals_at(-32, 3) == 0, "decals left over a corner of chunks")
    expect(decals_at(-20, 3) >= 1, "a tile that stays keeps its own")
    return 1
  end,
}

local tests =
{
  ["solar-locomotive"] = loco_steps,
  ["charging-cable"] = cable_steps,
  ["unseen-cable"] = unseen_steps,
  ["solar-locomotive-energy"] = energy_steps,
  ["electric-traction"] = traction_steps,
  ["flat-trains"] = flat_steps,
  ["batches"] = batch_steps,
  ["sunflower-tracker"] = tracker_steps,
  ["sunflower-petals"] = petal_steps,
}
for name, steps in pairs(require("clones")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("moved")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("waiting-trains")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("biogas")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("rail-ramp")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("replanting")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("port-fertilizer")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("port-upgrade")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("port-progress")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("beehive")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("garden-overlay")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("beehive-quality")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("orchard")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("planter-garden")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("sprinkler")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("ambient-life")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("night-sounds")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("bicycle")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("solar-rover")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("timber-canopy")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("timber-bench")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("look-back")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("whole-journey")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("garden-clutter")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("timber-signpost")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("pets")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("pet-waits")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("timber-boardwalk")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("garden-floors")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("garden-pond")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("topiary")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("journey-tree")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("garden-dome")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("retired-machines")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("retrofit")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("sun-lily")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("offshore-wind")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("solar-canopy")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("half-moon")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("living-wall")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("vulcanus-decor")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("gleba-decor")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("feeding-mycelium")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("culture-tank")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("journey-mycelium")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("aquilo-decor")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("fulgora-decor")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("electric-launcher")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("launcher-orders")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("green-bridge")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("figures")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("timber-fence")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("paint-brush")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("hedge")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("hedge-arch")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("steam-propulsion")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("soil-sprayer")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("rover-sprayer")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("steam-edge")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("early-thrusters")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("land-health")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("tree-health")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("garden-trees")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("garden-plots")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("sapling")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("pocket-forest")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("hardy-plants")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("bonuses")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("tree-blueprints")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("unlocks")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("tab")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("steps")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("quality-power")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("average-output")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("planter-chunk")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("planter-tooltip")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("balance")(say, expect, lab_surface)) do tests[name] = steps end
if script.active_mods["Krastorio2"] then for name, steps in pairs(require("krastorio")(say, expect, lab_surface)) do tests[name] = steps end end
if script.active_mods["alien-biomes"] then for name, steps in pairs(require("alien-biomes")(say, expect)) do tests[name] = steps end end
for name, steps in pairs(require("nest-slime")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("daisugi-grove")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("hot-springs")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("beetle-suit")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("weather-vane")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("solar-furnace")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("solar-foundry")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("planet-wind")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("dry-start")(say, expect)) do tests[name] = steps end
for name, steps in pairs(require("circuit-wires")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("turning")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("upgrades")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("waiting-upgrades")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("locomotive-swap")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("charging-post")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("quick-charging-post")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("solar-recharge")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("kept-ground")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("achievements")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("windows")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("rough-play")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("tall-entities")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("journey")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("abandoned-workshops")(say, expect, lab_surface)) do tests[name] = steps end
for name, steps in pairs(require("abandoned-cities")(say, expect, lab_surface)) do tests[name] = steps end

-- Runner -----------------------------------------------------------------------------------------

local run = {step = 1, at = 1}

script.on_event(defines.events.on_tick, function(event)
  if script.test_arg == "list" then -- dev/check.py asks what there is to run
    for name in pairs(tests) do say("NAME", name) end
    return script.finish_test(true)
  end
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
