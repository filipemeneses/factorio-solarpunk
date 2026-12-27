-- Keeps a solid, hidden piece of wall under each leg of every hedge arch (scripts/hidden-parts.lua). See
-- prototypes/base/hedge-arch.lua for why. Its foot is changed together with the hedge's, in scripts/hedge.lua.

local hidden_parts = require("scripts.hidden-parts")
local STYLES = require("scripts.hedge-styles")

local ARCH = "solarpunk-hedge-arch"
local REACH = 1.5 -- tiles from the middle of the arch to that of each leg

local NAMES, FOOT, LEGS = {}, {}, {} -- the arches' names, the number of each one's foot, and the legs' names
for i, foot in ipairs(STYLES.feet) do
  NAMES[i], FOOT[ARCH .. foot.coat] = ARCH .. foot.coat, i
  for _, side in pairs({"west", "east", "north", "south"}) do LEGS[#LEGS + 1] = NAMES[i] .. "-leg-" .. side end
end

local arches = {ITEM = ARCH, NAMES = NAMES}

local function name_of(entity) return entity.type == "entity-ghost" and entity.ghost_name or entity.name end

-- The number of an arch's foot, or of the foot of a ghost of one. Nil for anything else.
function arches.foot_of(entity) return FOOT[name_of(entity)] end

local function ends(entity)
  local x, y, way = entity.position.x, entity.position.y, entity.direction
  if way == defines.direction.east or way == defines.direction.west then return {{"north", x, y - REACH}, {"south", x, y + REACH}} end
  return {{"west", x - REACH, y}, {"east", x + REACH, y}}
end
arches.ends = ends -- {side, x, y} of both legs

-- The arch of a force with a leg on the tile around (x, y), or a ghost of one.
function arches.at(surface, force, x, y)
  local here = {math.floor(x) + 0.5, math.floor(y) + 0.5}
  for _, filter in ipairs({"name", "ghost_name"}) do
    for _, arch in pairs(surface.find_entities_filtered{[filter] = NAMES, force = force, position = here}) do
      for _, leg in pairs(ends(arch)) do
        if math.abs(leg[2] - here[1]) < 0.5 and math.abs(leg[3] - here[2]) < 0.5 then return arch end
      end
    end
  end
end

local parts = hidden_parts("hedge_arches", NAMES, LEGS, function(arch)
  local places = ends(arch)
  for _, place in pairs(places) do place[1] = arch.name .. "-leg-" .. place[1] end
  return places
end)

-- Gives an arch or a ghost of one another foot.
function arches.set_foot(entity, foot)
  if arches.foot_of(entity) ~= foot then parts.swap(entity, NAMES[foot]) end
end

arches.lib = parts
return arches
