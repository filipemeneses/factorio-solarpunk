-- The solar rover's soil sprayer: built into every rover, fed with the same soil tonic as the one in the hand
-- (soil-sprayer.lua). The spray bar is part of the rover's own picture, as nothing may shade its canopy. Its jet is quicker, so that it keeps ahead of the rover, and wide enough to leave a strip of
-- green behind it. scripts/soil-sprayer.lua has how much each jet waters.
local sprayer = "solarpunk-soil-sprayer"
local name = "solarpunk-solar-rover-sprayer"

local gun = table.deepcopy(data.raw["gun"][sprayer])
gun.name = name
gun.hidden = true
gun.auto_recycle = false
gun.stack_size = 1
gun.order = gun.order .. "-r[" .. name .. "]"
local attack = gun.attack_parameters
attack.ammo_consumption_modifier = 0.5 -- a canister lasts ten seconds, twice as long as in the hand
attack.movement_slow_down_factor = nil
-- The water starts at the spray bar on the front bumper. Aimed elsewhere it starts as far from the middle on that side.
attack.gun_center_shift = {0, -0.46}
attack.gun_barrel_length = 1.3

local stream = table.deepcopy(data.raw["stream"][sprayer .. "-stream"])
stream.name = name .. "-stream"
stream.particle_horizontal_speed = 0.6
stream.particle_spawn_interval = 2 -- each drop that lands costs the script an event, and one every other tick is enough
stream.target_position_deviation = 1.5
stream.particle.scale = 1
local WIDER = 1.7
for _, effect in pairs(stream.action.action_delivery.target_effects) do
  if effect.type == "script" then
    effect.effect_id = stream.name
  else
    effect.repeat_count = (effect.repeat_count or 1) * 2
    for _, corner in pairs(effect.offset_deviation) do corner[1], corner[2] = corner[1] * WIDER, corner[2] * WIDER end
  end
end

data:extend({gun, stream})
