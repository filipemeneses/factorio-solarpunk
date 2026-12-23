-- The solar locomotive on a rail ramp: it climbs, comes to rest on the elevated track and comes down again.
-- Its slope stays inside the pictures it has, and a charging post only plugs in a train on the ground.
-- Needs Elevated Rails (setup space-age). data-final-fixes.lua checks the pictures themselves.

local LOCO, POST = "solarpunk-solar-locomotive", "solarpunk-charging-post"
local STEEPEST = 25 -- degrees: the last frame of the sheets

return function(say, expect, lab_surface)
  local R = {}
  local east = defines.direction.east

  local function build(name, x, y, direction)
    return assert(R.surface.create_entity{
      name = name, position = {x, y}, direction = direction, force = "player", raise_built = true,
    }, name)
  end

  -- The eastern end of a rail.
  local function east_end(rail)
    local a, b = rail.get_rail_end(defines.rail_direction.front), rail.get_rail_end(defines.rail_direction.back)
    return a.location.position.x > b.location.position.x and a or b
  end

  local function extend(rail, name, planner)
    for _, extension in pairs(east_end(rail).get_rail_extensions(planner)) do
      if extension.name == name then
        return build(name, extension.position.x, extension.position.y, extension.direction)
      end
    end
    error("no " .. name .. " here")
  end

  local function plugged()
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.surface == R.surface and object.type == "line" then return true end
    end
    return false
  end

  -- Drives until done(draw_data), watching the slope and the cables on the way.
  local function drive(speed, done)
    R.loco.train.speed = speed
    local data = R.loco.draw_data
    local degrees = math.deg(math.atan(math.abs(data.slope) * math.sqrt(2))) -- slope is in screen tiles
    R.steepest = math.max(R.steepest, degrees)
    R.ticks = R.ticks + 1
    if data.height > 0 and plugged() then R.crossed = R.crossed + 1 end
    if not done(data) and R.ticks < 1500 then return 1, true end
    R.loco.train.speed = 0
    return 90
  end

  local steps =
  {
    function()
      R.surface = lab_surface("rail-ramp")
      R.steepest, R.crossed, R.ticks = 0, 0, 0
      local rail
      for x = -39, 1, 2 do rail = build("straight-rail", x, 1, east) end
      R.ramp = extend(rail, "rail-ramp", "rail-ramp")
      rail = R.ramp
      for _ = 1, 12 do rail = extend(rail, "elevated-straight-rail", "rail-ramp") end
      R.top = rail.position.x
      R.loco = build(LOCO, -15, 1, east)
      -- One post by the parked train's sockets, others all along the ramp and the elevated track.
      build(POST, -17.5, 4.5)
      for x = 4.5, R.top, 4 do build(POST, x, 5.5) end
      return 60
    end,
    function()
      expect(R.loco.draw_data.height == 0 and plugged(), "plugged in on the ground")
      return 1
    end,
    function() return drive(0.2, function(data) return data.position.x >= R.ramp.position.x end) end,
    function()
      local data = R.loco.draw_data
      expect(data.height > 1 and data.height < 2, "stands half way up", data.height)
      expect(not plugged(), "a post plugs in a train on the ramp")
      return 1
    end,
    function() return drive(0.2, function(data) return data.position.x >= R.top - 8 end) end,
    function()
      local data = R.loco.draw_data
      expect(data.height == 3 and data.slope == 0, "level on the elevated track", data.height, data.slope)
      expect(not plugged(), "a post plugs in a train on the elevated track")
      return 1
    end,
    function() return drive(-0.2, function(data) return data.position.x <= -15 end) end,
    function()
      local data = R.loco.draw_data
      expect(data.height == 0 and data.slope == 0, "level on the ground again", data.height, data.slope)
      expect(plugged(), "plugged in again")
      expect(R.ticks < 1500, "the drive took too long", R.ticks)
      expect(R.crossed == 0, "ticks plugged in above the ground", R.crossed)
      expect(R.steepest > 15 and R.steepest <= STEEPEST, "the slope is within the sheets", R.steepest)
      say("steepest", R.steepest, "degrees of", STEEPEST)
      return 1
    end,
  }
  return {["rail-ramp"] = script.active_mods["elevated-rails"] and steps or nil}
end
