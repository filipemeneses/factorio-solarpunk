-- What opens step by step (prototypes/steps.lua). The game counts what is made and opens each step by itself. This only
-- tells the players of the steps that the research screen leaves out, and opens what an older save has already earned.

local lib = {}

lib.events =
{
  [defines.events.on_research_finished] = function(event)
    local technology = event.research
    if event.by_script or not technology.prototype.hidden or prototypes.mod_data["solarpunk-steps"].data[technology.name] == nil then return end
    local made = {""}
    for i, effect in ipairs(technology.prototype.effects) do
      local kind = prototypes.item[effect.recipe] and "item" or "recipe" -- a retrofit is a second way to an item
      made[i + 1] = (i > 1 and ", " or "") .. "[" .. kind .. "=" .. effect.recipe .. "]"
    end
    technology.force.print({"solarpunk.new-to-craft", made}, {sound = defines.print_sound.never})
  end,
}

-- was: the technologies that opened a step's recipes until 0.16.0, none for what was there from the start, the machine a
-- retired one came with, or {since = version} for what came later.
local function had(force, was)
  if was.since then return false end
  if type(was) == "string" then return force.recipes[was] and force.recipes[was].enabled end
  for _, name in pairs(was) do
    local technology = force.technologies[name]
    if technology and not technology.researched then return false end
  end
  return true
end

-- Has all that the step waits for been researched and made? The game only looks when something is made, so whoever made an
-- assembling machine before the update that brought a step after it would have to make another one. Asked only of steps newer than
-- the save (since): in a game that had this mod added half way, older ones still wait for the next such thing, to open one by one,
-- and an update must not open them all at once.
local function earned(force, technology)
  local trigger = technology.prototype.research_trigger
  if trigger.type ~= "craft-item" then return false end
  for _, first in pairs(technology.prerequisites) do if not first.researched then return false end end
  local count = 0
  for _, surface in pairs(game.surfaces) do
    local made = force.get_item_production_statistics(surface)
    for quality in pairs(prototypes.quality) do count = count + made.get_input_count{name = trigger.item.name, quality = quality} end
  end
  return count >= trigger.count
end

function lib.on_init() storage.steps = true end

function lib.on_configuration_changed(change)
  -- Added to a game that is under way, the mod opens step by step as in a new one, each when the next such thing is made.
  local ours = change.mod_changes["solarpunk"]
  if ours and not ours.old_version then return end
  local old = not storage.steps -- a save from before the steps lacks it
  storage.steps = true
  local function newer(was) return ours and was.since and helpers.compare_versions(ours.old_version, was.since) < 0 end
  local more = true
  while more do -- one step may wait for another
    more = false
    for name, was in pairs(prototypes.mod_data["solarpunk-steps"].data) do
      for _, force in pairs(game.forces) do
        local technology = force.technologies[name]
        if technology and not technology.researched and (old and had(force, was) or newer(was) and earned(force, technology)) then
          technology.researched = true
          more = more or technology.researched
        end
      end
    end
  end
end

return lib
