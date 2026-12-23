-- The garden pond is made of concrete and garden grass, so its recipe waits for the technologies of both, whichever
-- comes last. Each lists the pond among its effects, and a technology opens a recipe by itself, so this closes it
-- again until the other is there.
local RECIPE = "solarpunk-garden-pond"
local TECHNOLOGIES = {"concrete", "solarpunk-gardening"}

local function update(force)
  local recipe = force.recipes[RECIPE]
  if not recipe then return end
  local ready = true
  for _, name in pairs(TECHNOLOGIES) do
    local technology = force.technologies[name] -- another mod may have removed it
    if technology and not technology.researched then ready = false end
  end
  if recipe.enabled ~= ready then recipe.enabled = ready end
end

local function on_technology(event)
  for _, name in pairs(TECHNOLOGIES) do
    if event.research.name == name then return update(event.research.force) end
  end
end

return
{
  on_configuration_changed = function() for _, force in pairs(game.forces) do update(force) end end,
  events =
  {
    [defines.events.on_research_finished] = on_technology,
    [defines.events.on_research_reversed] = on_technology,
    [defines.events.on_technology_effects_reset] = function(event) update(event.force) end,
    [defines.events.on_forces_merged] = function(event) update(event.destination) end,
  },
}
