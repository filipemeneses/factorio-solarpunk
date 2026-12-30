-- How our things open (prototypes/steps.lua). The game does it all by itself. This only tells the players of the retired machines, which the
-- research screen leaves out, and sees to it that an update takes nothing away: what an older save had open stays open, whatever it costs now.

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

local function known(force, technologies)
  for _, name in pairs(technologies) do
    local technology = force.technologies[name]
    if technology and not technology.researched then return false end
  end
  return true
end

local function made(force, item, count)
  if not prototypes.item[item] then return false end
  for _, surface in pairs(game.surfaces) do
    local statistics = force.get_item_production_statistics(surface)
    for quality in pairs(prototypes.quality) do count = count - statistics.get_input_count{name = item, quality = quality} end
  end
  return count <= 0
end

-- until 0.16.0, before there were steps: the technologies that opened it, or the machine a retired one came with
local function had(force, was)
  if type(was) == "string" then return force.recipes[was] and force.recipes[was].enabled end
  return known(force, was)
end

-- from 0.17.0 to 0.21.2, when most of what costs science now was a free step, or came with a technology of the game
local function kept(force, by) return known(force, by.needs or {}) and (not by.after or made(force, by.after, by.count)) end

-- Has all that a free step waits for been researched and made? The game only looks when something is made, so whoever made a foundry
-- before the update that brought a step after it would have to make another one. Asked only of steps newer than the save (since): in a
-- game that had this mod added half way, older ones still wait for the next such thing, to open one by one.
local function earned(force, technology)
  local trigger = technology.prototype.research_trigger
  for _, first in pairs(technology.prerequisites) do if not first.researched then return false end end
  return made(force, trigger.item.name, trigger.count)
end

function lib.on_init() storage.steps = true end

function lib.on_configuration_changed(change)
  storage.gardening = nil -- until 0.27.0: the tiles grown round planter boxes, which earned Gardening
  -- Added to a game that is under way, the mod opens as in a new one.
  local ours = change.mod_changes["solarpunk"]
  if ours and not ours.old_version then return end
  local stepless = not storage.steps -- a save from before the steps lacks it
  storage.steps = true
  local function older(version) return ours and helpers.compare_versions(ours.old_version, version) < 0 end
  local function due(force, technology, before)
    if stepless and before.was then return had(force, before.was) end
    if not stepless and before.kept and older("0.22.0") then return kept(force, before.kept) end
    return before.since and older(before.since) and earned(force, technology)
  end
  -- Technologies that open what was there from the start.
  local function start()
    for name, before in pairs(prototypes.mod_data["solarpunk-steps"].data) do
      if before.start and older(before.start) then
        for _, force in pairs(game.forces) do
          if force.technologies[name] then force.technologies[name].researched = true end
        end
      end
    end
  end
  if older("0.0.26") then start() end -- until then all that waits for Gardening was there from the start too
  local more = true
  while more do -- one may wait for another
    more = false
    for name, before in pairs(prototypes.mod_data["solarpunk-steps"].data) do
      for _, force in pairs(game.forces) do
        local technology = force.technologies[name]
        if technology and not technology.researched and due(force, technology, before) then
          technology.researched = true
          more = more or technology.researched
        end
      end
    end
  end
  start() -- in later saves last: who hadn't earned Gardening doesn't get what waited for it
end

return lib
