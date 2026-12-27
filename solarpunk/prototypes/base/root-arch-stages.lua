-- How far a root arch has grown, a prototype for each stage. For the prototypes and for scripts/root-arch.lua.
local NAME = "solarpunk-root-arch"
return
{
  names = {NAME, NAME .. "-2", NAME .. "-3", NAME .. "-4"},
  seconds = {0, 600, 1500, 3600}, -- until each stage
}
