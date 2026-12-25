-- Keeps a solid, hidden piece of wall under each leg of every hedge arch, and takes both away with it. See
-- prototypes/base/hedge-arch.lua for why. Its foot is changed together with the hedge's, in scripts/hedge.lua.

local built = require("scripts.built")
local orders = require("scripts.orders")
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

-- storage.hedge_arches = {sets = {[an arch's unit number] = {arch = it, legs = {two walls}}}, legs = {[a leg's unit number] = its arch's}}
local function forget(unit)
  local all = storage.hedge_arches
  local set = all.sets[unit]
  if not set then return end
  all.sets[unit] = nil
  for _, leg in pairs(set.legs) do
    if leg.unit then all.legs[leg.unit] = nil end
    if leg.entity.valid then leg.entity.destroy() end
  end
end

local function stand(arch)
  local all, unit = storage.hedge_arches, arch.unit_number
  forget(unit)
  local set = {arch = arch, legs = {}}
  all.sets[unit] = set
  script.register_on_object_destroyed(arch)
  for _, place in pairs(ends(arch)) do
    -- The legs of an arch that this one has just replaced still stand, and would keep the new ones out.
    for _, old in pairs(arch.surface.find_entities_filtered{name = LEGS, position = {place[2], place[3]}}) do old.destroy() end
    local leg = arch.surface.create_entity
    {
      name = arch.name .. "-leg-" .. place[1], position = {place[2], place[3]}, force = arch.force,
      create_build_effect_smoke = false,
    }
    if leg then
      set.legs[#set.legs + 1] = {entity = leg, unit = leg.unit_number}
      all.legs[leg.unit_number] = unit
      script.register_on_object_destroyed(leg)
    end
  end
end

-- Gives every arch its two legs afresh: after a mod update, or when added to a save.
local function rebuild()
  storage.hedge_arches = {sets = {}, legs = {}}
  for _, surface in pairs(game.surfaces) do
    for _, leg in pairs(surface.find_entities_filtered{name = LEGS}) do leg.destroy() end
    for _, arch in pairs(surface.find_entities_filtered{name = NAMES}) do stand(arch) end
  end
end

-- Gives an arch or a ghost of one another foot.
function arches.set_foot(entity, foot)
  if arches.foot_of(entity) == foot then return end
  local surface, user = entity.surface, entity.last_user
  local spec =
  {
    name = NAMES[foot], position = entity.position, direction = entity.direction, force = entity.force, quality = entity.quality,
    create_build_effect_smoke = false,
  }
  local health, ordered
  if entity.type == "entity-ghost" then
    spec.name, spec.inner_name, spec.tags = "entity-ghost", NAMES[foot], entity.tags
  else
    health, ordered = entity.health, orders.of(entity)
    forget(entity.unit_number)
  end
  entity.destroy()
  local new = surface.create_entity(spec)
  if not new then return end
  if user then new.last_user = user end
  if not health then return end
  new.health = health
  stand(new)
  orders.give(new, ordered)
end

local names = {}
for _, list in pairs({NAMES, LEGS}) do for _, name in pairs(list) do names[#names + 1] = name end end

local events = built.events(names, function(entity, event)
  if not storage.hedge_arches then rebuild() end
  if FOOT[entity.name] then stand(entity)
  elseif event.name == defines.events.on_entity_cloned then entity.destroy() end -- the cloned arch gets legs of its own
end)

local function again(event)
  local entity = event.entity
  if entity.valid and FOOT[entity.name] and storage.hedge_arches then stand(entity) end
end
events[defines.events.on_player_rotated_entity] = again
events[defines.events.on_player_flipped_entity] = again
events[defines.events.script_raised_teleported] = again -- another mod moved it

-- The arch is gone, and so are its legs. Or a leg was destroyed: the arch falls.
events[defines.events.on_object_destroyed] = function(event)
  local all = storage.hedge_arches
  if not all or event.type ~= defines.target_type.entity then return end
  local unit = event.useful_id
  if all.sets[unit] then return forget(unit) end
  local of = all.legs[unit]
  if not of then return end
  local arch = all.sets[of].arch
  forget(of)
  if arch.valid then arch.die() end
end

arches.lib = {on_init = rebuild, on_configuration_changed = rebuild, events = events}
return arches
