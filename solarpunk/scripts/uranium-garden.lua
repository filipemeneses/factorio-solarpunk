-- A uranium garden's first ore opens Uranium processing, as the first ore from a mine does (prototypes/base/uranium-garden.lua).

local OURS, THEIRS = "solarpunk-grown-uranium", "uranium-processing"

local function pass_on(force)
  local theirs = force.technologies[THEIRS] -- another mod may have removed it, or have it researched with science packs
  if not theirs or theirs.researched or not theirs.enabled then return false end
  if not theirs.prototype.research_trigger then return false end
  theirs.researched = true
  return theirs.researched
end

return
{
  events =
  {
    [defines.events.on_research_finished] = function(event)
      local technology = event.research
      if technology.name ~= OURS then return end
      local force = technology.force
      if not pass_on(force) or event.by_script then return end
      force.print({"solarpunk.grown-uranium", "[technology=" .. THEIRS .. "]"}, {sound = defines.print_sound.never})
      force.play_sound{path = "utility/research_completed"}
    end,
  },
}
