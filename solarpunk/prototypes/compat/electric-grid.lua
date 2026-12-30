-- Electric Grid. With it only small poles and substations supply machines, the others just carry power, and there are rules for which pole may be
-- wired to which. It puts copies of its own ("eg-...") in the place of the game's four poles and switches off the recipes of those. Its rules go by a
-- list of names in its pole_rules.lua, where ours have to stand too.
--
-- Loaded last, when it has made its poles and the recycler its recipes.

local raw = data.raw
local poles = raw["electric-pole"]

-- Whatever of ours is made of one of the game's poles, gives one back or waits for one, takes the copy: nobody can make the original.
local THEIRS = {}
for _, name in pairs({"small-electric-pole", "medium-electric-pole", "big-electric-pole", "substation"}) do
  if raw["item"]["eg-" .. name] then THEIRS[name] = "eg-" .. name end
end
for name, recipe in pairs(raw["recipe"]) do
  if name:find("^solarpunk%-") then
    for _, parts in pairs({recipe.ingredients or {}, recipe.results or {}}) do
      for _, part in pairs(parts) do part.name = THEIRS[part.name] or part.name end
    end
  end
end
for name, technology in pairs(raw["technology"]) do
  local trigger = name:find("^solarpunk%-") and technology.research_trigger
  if trigger and trigger.type == "craft-item" then trigger.item = THEIRS[trigger.item] or trigger.item end
end

-- Which of its poles each of ours is wired like. The offshore substation is the start of a high-voltage line, so its technology waits for the huge
-- pole's. The lamp-post pole and the charging post keep their supply area, as its small pole has one.
for name, like in pairs({
  ["solarpunk-lamp-post-pole"] = "eg-small-electric-pole", ["solarpunk-charging-post"] = "eg-small-electric-pole",
  ["solarpunk-sun-lily"] = "eg-small-electric-pole", ["solarpunk-wind-pole"] = "eg-big-electric-pole",
  ["solarpunk-offshore-substation"] = "eg-huge-electric-pole",
}) do
  local building, pole = poles[name] or raw["simple-entity-with-owner"][name], poles[like]
  if pole then
    building.custom_tooltip_fields = building.custom_tooltip_fields or {}
    table.insert(building.custom_tooltip_fields, {name = {"solarpunk.wired-like"}, value = pole.localised_name or {"entity-name." .. like}})
  end
end
if raw["technology"]["eg-tech-1"] then table.insert(raw["technology"]["solarpunk-offshore-wind"].prerequisites, "eg-tech-1") end

-- The wind pole is a big pole, so it reaches as far as theirs and supplies as little. Its rotor feeds the network all the same.
local wind, big = poles["solarpunk-wind-pole"], poles["eg-big-electric-pole"]
if big then wind.supply_area_distance, wind.maximum_wire_distance = big.supply_area_distance, big.maximum_wire_distance end

-- The game would wire a lily to the nearest pole, whatever that is, and a new pole to the nearest lily. So it leaves lilies alone, and scripts/sun-lily.lua
-- lays their wires.
poles["solarpunk-sun-lily-pole"].auto_connect_up_to_n_wires = 0
