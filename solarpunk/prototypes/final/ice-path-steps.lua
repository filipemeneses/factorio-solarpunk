-- The lit ice path answers the steps of every character there is by now: other mods copy the game's, or bring their own. A character that floats takes no steps,
-- and wheels leave no light. The rest is in prototypes/compat/aquilo.lua.
local TILE = "solarpunk-ice-path"
local function known(triggers)
  for _, trigger in pairs(triggers) do
    for _, tile in pairs(trigger.tiles or {}) do if tile == TILE then return true end end
  end
end
for _, character in pairs(data.raw["character"]) do
  local triggers = character.synced_footstep_particle_triggers or {}
  if not known(triggers) then -- characters may share one list
    triggers[#triggers + 1] = {
      type = "create-particle", tiles = {TILE}, particle_name = "solarpunk-ice-path-step",
      initial_height = 0.02, only_when_visible = true, -- from where it falls: one that starts on the ground never lands
    }
    character.synced_footstep_particle_triggers = triggers
  end
end
