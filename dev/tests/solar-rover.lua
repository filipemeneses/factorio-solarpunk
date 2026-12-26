-- The solar rover's battery: charged when built, filled by the light a solar panel beside it gets, held at
-- its reserve when flat, at a quarter of its power, and off reserve again at 10%. And its wreck.

local ROVER = "solarpunk-solar-rover"
local FULL = 12e6
local RATIO = 200e3 / require("numbers").panel -- the canopy's kW in full sun against a solar panel's

return function(say, expect, lab_surface)
  local R = {}

  local function charge() return R.rover.burner.remaining_burning_fuel end
  local function close(a, b, slack) return math.abs(a - b) <= slack end

  local steps =
  {
    function()
      R.surface = lab_surface("solar-rover")
      R.rover = assert(R.surface.create_entity{name = ROVER, position = {0, 0}, force = "player", raise_built = true})
      expect(charge() == FULL, "a new rover is charged", charge())
      R.surface.create_entity{name = "solar-panel", position = {20.5, 0.5}, force = "player"}
      R.surface.create_entity{name = "small-electric-pole", position = {22.5, 0.5}, force = "player"}
      R.sink = R.surface.create_entity{name = "solarpunk-tests-sink", position = {22.5, 1.5}, force = "player"}
      return 20
    end,
  }

  -- Against the panel, by day, on both ramps and at night.
  local s = {day = function() return 0 end}
  for i, share in ipairs{0.9, 0.65, 0.35, 0.1} do
    s["evening " .. share] = function(surface) return surface.evening - share * (surface.evening - surface.dusk) end
    s["morning " .. share] = function(surface) return surface.morning + share * (surface.dawn - surface.morning) end
  end
  s.night = function(surface) return (surface.evening + surface.morning) / 2 end
  for label, time in pairs(s) do
    table.insert(steps, function()
      R.surface.daytime = time(R.surface)
      R.rover.burner.remaining_burning_fuel = FULL / 2
      return 10 -- the panel's output follows the light a tick later
    end)
    table.insert(steps, function()
      R.before, R.sink.energy = charge(), 0
      return 100
    end)
    table.insert(steps, function()
      local rover, panel = (charge() - R.before) * 60 / 100, R.sink.energy * 60 / 100
      say(label, "rover", rover / 1000, "kW, panel", panel / 1000, "kW")
      expect(close(rover, panel * RATIO, 200e3 * 0.015), "charges as a panel does", label, rover, panel * RATIO)
    end)
  end

  for _, step in ipairs{
    -- Flat at night: held at 5%, on reserve power.
    function()
      R.surface.daytime = 0.5
      R.rover.burner.remaining_burning_fuel = 1000
      return 20
    end,
    function()
      expect(close(charge(), FULL * 0.05, 1), "held at 5%", charge())
      expect(R.rover.effectivity_modifier == 0.25 and R.rover.custom_status, "on reserve power", R.rover.effectivity_modifier)
      local copy = R.rover.clone{position = {10, 0}}
      expect(copy.effectivity_modifier == 1 and not copy.custom_status, "a clone is charged, so at full power", copy.effectivity_modifier)
      copy.destroy()
      R.surface.daytime = 0
      return 150 -- 3 seconds of full sun bring it to 10%
    end,
    function()
      expect(R.rover.effectivity_modifier == 0.25, "still on reserve below 10%", charge() / FULL)
      return 50
    end,
    function()
      expect(charge() > FULL * 0.10 and R.rover.effectivity_modifier == 1 and not R.rover.custom_status, "off reserve above 10%", charge() / FULL)
      R.rover.burner.remaining_burning_fuel = FULL - 1000
      return 20
    end,
    function()
      expect(charge() == FULL, "and it stops at full", charge())
      R.rover.color = {0.2, 0.5, 0.9}
      R.rover.die()
      local wrecks = R.surface.find_entities_filtered{type = "corpse", name = ROVER .. "-remnants"}
      expect(#wrecks == 1, "leaves its own wreck", #wrecks)
    end,
  } do table.insert(steps, step) end

  return {["solar-rover"] = steps}
end
