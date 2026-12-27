-- STAND-IN: the game's own silo, made smaller, until the launcher has pictures of its own.
local BY = 7 / 9

local function shrink(value)
  if type(value) ~= "table" then return end
  if value.filename or value.filenames or value.stripes or value.layers then
    if value.filename or value.filenames or value.stripes then value.scale = (value.scale or 1) * BY end
    if value.shift then
      local shift = value.shift
      value.shift = {(shift[1] or shift.x) * BY, (shift[2] or shift.y) * BY}
    end
  end
  for key, inner in pairs(value) do if not tostring(key):find("sound") then shrink(inner) end end
end

return function(launcher, parcel, remnants)
  local connector = launcher.circuit_connector
  launcher.circuit_connector = nil
  for _, thing in ipairs({launcher, parcel, remnants}) do shrink(thing) end
  launcher.hole_clipping_box = {{-2.75 * BY, -1.15 * BY}, {2.75 * BY, 2.25 * BY}}
  launcher.robot_door = nil
  launcher.working_sound = nil
  launcher.circuit_connector = connector
end
