-- The timber fence and gate under snow. Walls and gates can't freeze in the engine, so on a planet cold enough to freeze
-- buildings (Aquilo) each one built becomes its snowy twin, and a twin built anywhere else, from a blueprint, thaws.
-- The snow stays beside heat.

if not script.active_mods["space-age"] then return {} end

local built = require("scripts.built")

local FROZEN = {
  ["solarpunk-timber-fence"] = "solarpunk-frozen-timber-fence",
  ["solarpunk-timber-fence-gate"] = "solarpunk-frozen-timber-fence-gate",
}
local THAWED = {}
for thawed, frozen in pairs(FROZEN) do THAWED[frozen] = thawed end

local function dress(entity)
  local name = entity.name
  if not (FROZEN[name] or THAWED[name]) then return end
  local surface = entity.surface
  local planet = surface.planet
  local cold = planet and planet.prototype.entities_require_heating
  local twin = (cold and FROZEN or THAWED)[name]
  if not twin then return end
  local spec =
  {
    name = twin,
    position = entity.position,
    direction = entity.direction,
    force = entity.force,
    quality = entity.quality,
    create_build_effect_smoke = false,
  }
  local health, user = entity.health, entity.last_user
  entity.destroy()
  local new = surface.create_entity(spec)
  if not new then return end
  new.health = health
  if user then new.last_user = user end
end

return {events = built.events(dress)}
