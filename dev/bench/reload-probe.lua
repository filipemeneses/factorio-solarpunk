-- Writes down the state of the mod, for dev/check.py reload. It is added to a copy of the mod as one more library, as only
-- the mod itself can read its storage. check.py puts the line with SAVE_AT, AFTER, END and PLANT above this one.

-- A number in full, and an object of the game by its kind and number.
local function show(value)
  if type(value) == "number" then return string.format("%.17g", value) end
  if type(value) ~= "userdata" then return (tostring(value):gsub("[\r\n]", " ")) end
  local ok, valid = pcall(function() return value.valid end)
  if not (ok and valid) then return "gone" end
  for _, key in ipairs{"unit_number", "id", "index", "name"} do
    local known, id = pcall(function() return value[key] end)
    if known and id then return value.object_name .. ":" .. tostring(id) end
  end
  return value.object_name
end

local function walk(list, path, out, seen)
  if seen[list] then out[#out + 1] = path .. "=the same as " .. seen[list] return end
  seen[list] = path
  local keys = {}
  for key, value in pairs(list) do keys[#keys + 1] = {show(key), value} end
  table.sort(keys, function(a, b) return a[1] < b[1] end) -- so that the first path to a shared table is always the same
  for _, key in ipairs(keys) do
    local at = path .. "." .. key[1]
    if type(key[2]) == "table" then walk(key[2], at, out, seen) else out[#out + 1] = at .. "=" .. show(key[2]) end
  end
end

-- How many there are of each entity, and the sums of their places and health. Whole numbers: the order of the entities
-- may change with a reload, and sums of fractions would change with it.
local function count(out)
  for _, surface in pairs(game.surfaces) do
    local kinds = {}
    for _, entity in pairs(surface.find_entities_filtered{}) do
      local kind, at = kinds[entity.name] or {0, 0, 0}, entity.position
      kinds[entity.name] = kind
      kind[1] = kind[1] + 1
      kind[2] = kind[2] + math.floor(at.x * 256) + math.floor(at.y * 256) * 7
      kind[3] = kind[3] + math.floor((entity.health or 0) * 256)
    end
    for name, kind in pairs(kinds) do
      out[#out + 1] = "entities." .. surface.name .. "." .. name .. "=" .. table.concat(kind, " ")
    end
  end
  local drawn = {}
  for _, object in pairs(rendering.get_all_objects("solarpunk")) do drawn[object.type] = (drawn[object.type] or 0) + 1 end
  for kind, n in pairs(drawn) do out[#out + 1] = "drawn." .. kind .. "=" .. n end
end

local ticks = 0 -- the planted fault: it starts again after a load

return {on_nth_tick = {[1] = function(event)
  local tick = event.tick
  ticks = ticks + 1
  if PLANT then storage.planted = ticks end
  if game.speed < 100 then game.speed = 100 end
  if tick == AFTER or tick == END then
    local out = {}
    walk(storage, "storage", out, {})
    count(out)
    helpers.write_file("probe-" .. tick .. ".txt", table.concat(out, "\n"))
    log("PROBE " .. tick)
  elseif tick == SAVE_AT then
    game.server_save("middle")
  end
end}}
