-- What opens step by step (prototypes/steps.lua). The game counts what is made and opens each step by itself. This only
-- tells the players of the steps that the research screen leaves out, and lets older saves keep what they had.

local lib = {}

lib.events =
{
  [defines.events.on_research_finished] = function(event)
    local technology = event.research
    if event.by_script or not technology.prototype.hidden or not prototypes.mod_data["solarpunk-steps"].data[technology.name] then return end
    local made = {""}
    for i, effect in ipairs(technology.prototype.effects) do made[i + 1] = (i > 1 and ", " or "") .. (prototypes.item[effect.recipe] and "[item=" or "[recipe=") .. effect.recipe .. "]" end
    technology.force.print({"solarpunk.new-to-craft", made}, {sound = defines.print_sound.never})
  end,
}

-- was: the technologies that opened a step's recipes until 0.16.0, none for what was there from the start, or the machine a
-- retired one came with.
local function had(force, was)
  if type(was) == "string" then return force.recipes[was] and force.recipes[was].enabled end
  for _, name in pairs(was) do
    local technology = force.technologies[name]
    if technology and not technology.researched then return false end
  end
  return true
end

function lib.on_init() storage.steps = true end

function lib.on_configuration_changed()
  if storage.steps then return end -- a save from before the steps lacks it
  storage.steps = true
  for name, was in pairs(prototypes.mod_data["solarpunk-steps"].data) do
    for _, force in pairs(game.forces) do
      local technology = force.technologies[name]
      if technology and not technology.researched and had(force, was) then technology.researched = true end
    end
  end
end

return lib
