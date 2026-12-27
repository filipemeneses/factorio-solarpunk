-- Which plant grows in an ash hollow comes by chance as it is placed. An upgrade to another quality keeps it.
if not script.active_mods["space-age"] then return {} end

local built = require("scripts.built")
local upgrade = require("scripts.upgrade")

local HOLLOW = "solarpunk-ash-hollow"

upgrade.remember(HOLLOW, function(hollow) return hollow.graphics_variation end)

return {events = built.events(HOLLOW, function(hollow)
  local plant = upgrade.taken(hollow)
  if plant then hollow.graphics_variation = plant end
end)}
