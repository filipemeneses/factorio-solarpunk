-- The timber bench's window, where the player picks its look. A click on a pet that naps there is meant for the pet.
local look, pets = require("scripts.bench-look"), require("scripts.pets")

local lib = require("scripts.choice-window")
{
  entity = "solarpunk-timber-bench", entities = look.entities, window = "solarpunk-bench-window",
  choice = look, prefix = "bench-",
  windows = "bench_windows", copied = "copied_bench_looks",
  leaves = function(player, position) return position and pets.at(player, position) ~= nil end,
}

lib.add_remote_interface = function()
  remote.add_interface("solarpunk-bench-look", {set = look.set, get = look.get}) -- for tests, and for other mods
end

return lib
