-- What there is, read the same way before and after the update.
local P = "solarpunk-"
local look = {}

function look.say(...)
  local t = {}
  for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end
  log("TEST: " .. table.concat(t, " "))
end

local PASSING = {projectile = true, stream = true, ["particle-source"] = true, corpse = true, explosion = true, fire = true, smoke = true}
local function ours()
  local all = {}
  for _, s in pairs(game.surfaces) do for _, e in pairs(s.find_entities_filtered{}) do
    if e.name:find("^solarpunk") and not PASSING[e.type] then all[#all + 1] = e end
  end end
  return all
end

function look.counts()
  local n = {}
  for _, e in pairs(ours()) do local k = e.surface.name .. "/" .. e.name n[k] = (n[k] or 0) + 1 end
  return n
end

function look.tiles()
  local n = {}
  for _, s in pairs(game.surfaces) do for name in pairs(prototypes.tile) do
    if name:find("^solarpunk") then local c = s.count_tiles_filtered{name = name} if c > 0 then n[s.name .. "/" .. name] = c end end
  end end
  return n
end

-- Each building a player placed: what it is, how it stands and looks, and what is in it.
function look.buildings()
  local all = {}
  for _, e in pairs(ours()) do
    if e.unit_number and (not e.prototype.hidden or e.type == "car") then
      local items = {}
      for i = 1, e.get_max_inventory_index() do
        local inventory = e.get_inventory(i)
        for _, c in pairs(inventory and inventory.get_contents() or {}) do items[#items + 1] = c.count .. " " .. c.name end
      end
      table.sort(items)
      local ok, variation = pcall(function() return e.graphics_variation end)
      all[e.unit_number] = {name = e.surface.name .. "/" .. e.name, direction = e.direction, variation = ok and variation or 0,
        items = table.concat(items, ", "), text = e.type == "display-panel" and e.display_panel_text or "", fluids = e.get_fluid_contents()}
    end
  end
  return all
end

function look.forces()
  local all = {}
  for name, force in pairs(game.forces) do
    local one = {techs = {}, recipes = {}}
    for k, t in pairs(force.technologies) do if t.researched then one.techs[k] = true end end
    for k, r in pairs(force.recipes) do if r.enabled then one.recipes[k] = true end end
    all[name] = one
  end
  return all
end

function look.workshop()
  local all = {}
  for name, m in pairs(storage.workshop) do all[name] = {made = m.products_finished, busy = m.is_crafting()} end
  return all
end

-- What a machine is doing, in words, for a failure.
function look.status(machine)
  local status = "?"
  for name, value in pairs(defines.entity_status) do if value == machine.status then status = name end end
  local held = {}
  for i = 1, machine.get_max_inventory_index() do
    local inventory = machine.get_inventory(i)
    for _, c in pairs(inventory and inventory.get_contents() or {}) do held[#held + 1] = c.count .. " " .. c.name end
  end
  return string.format("%s, %.0f%% done, holds %s", status, machine.crafting_progress * 100, table.concat(held, ", "))
end

-- Drawings on something, by its name, and drawings in the air, by their picture.
function look.drawn()
  local on, loose = {}, {}
  for _, o in pairs(rendering.get_all_objects("solarpunk")) do
    local target = o.type == "line" and o.from or o.type ~= "line" and o.target
    local entity = target and target.entity
    local what = o.type == "animation" and o.animation or o.type == "sprite" and o.sprite or o.type
    local list, key = loose, what
    if entity and entity.valid then list, key = on, entity.surface.name .. "/" .. entity.name end
    list[key] = (list[key] or 0) + 1
  end
  return on, loose
end

-- Patches of slime left on the desert and round the port at rest.
function look.slime()
  local function count(area) return #game.surfaces.nauvis.find_decoratives_filtered{area = area, name = {"enemy-decal", "enemy-decal-transparent"}} end
  return {desert = count{{-180, 95}, {-120, 155}}, rest = count{{160, 125}, {240, 205}}}
end

-- Whether each part of the mod is at work: one number for each.
function look.work()
  local e, s = storage.e, game.surfaces.nauvis
  local _, loose = look.drawn()
  local function sum(pattern) local n = 0 for k, v in pairs(loose) do if k:find(pattern) then n = n + v end end return n end
  local drones = 0
  for _, x in pairs(s.find_entities_filtered{type = "projectile"}) do if x.name:find("drone") then drones = drones + 1 end end
  return
  {
    drones = drones, flights = e.ports[1].products_finished + e.ports[2].products_finished,
    cables = loose.line or 0, birds = sum("bird%-"), insects = sum("butterfly") + sum("bee"), fireflies = sum("fireflies"),
    honey = e.hive.get_item_count(P .. "honey") + e.hive2.get_item_count(P .. "honey"),
    digested = e.digester.products_finished, furnaces = e.furnace.products_finished + e.kiln.products_finished,
    steam = e.boiler and math.floor(e.boiler.get_fluid_count("steam")) or nil,
    garden = s.count_tiles_filtered{name = {P .. "garden-grass", P .. "flower-meadow", P .. "cottage-garden", P .. "flower-garden", P .. "flower-carpet"}},
  }
end

return look
