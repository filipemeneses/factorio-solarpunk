-- Our numbers that Krastorio 2 changes, for the tests to expect: without it and with it (research/krastorio-2.md). Written out
-- here and not read from the prototypes, or a wrong number would pass.
local K2 = script.active_mods["Krastorio2"] ~= nil

return
{
  k2 = K2,
  told = K2 and "-krastorio" or "",       -- the end of the keys of texts that have a second version
  panel = K2 and 100e3 or 60e3,           -- W: the game's solar panel, and the most a sunflower tracker makes
  roof = K2 and 100e3 / 3 or 20e3,        -- W: the solar locomotive's
  post = K2 and 10e6 / 3 or 1e6,          -- W: the charging post
  battery = K2 and 133333333 or 40e6,      -- J: the solar locomotive's
  steam = K2 and 2 / 3 or 1,              -- what sun boilers make and steam thrusters use, against without K2
  gas = K2 and 12 or 20,                  -- biogas from a piece of wood
  refining = K2 and {36, 4} or {30, 5},   -- biogas to petroleum gas
  cut = K2 and 16 or 2,                   -- wood from a pole of the daisugi grove
  stack = K2 and 200 or 100,              -- wood
  fuel = K2 and "kr-fuel" or "coal",      -- that a car takes
  -- Seconds of a solar locomotive with three wagons over 960 tiles, by level of electric traction. Measured.
  trips = K2 and {[0] = 26.3, 24.3, 22.9, 21.3} or {[0] = 32.1, 27.3, 24.3, 20.9},
}
