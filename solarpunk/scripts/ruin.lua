-- Tools to lay out an abandoned place: streets, houses, gardens and belts, on a map of letters measured in tiles from its
-- middle. The larger ones of scripts/abandoned-workshops.lua are drawn with them. All wear comes from the place of a tile, so
-- a layout is the same on every map and every machine.
--
-- Letters: see TILES. "," is natural ground that is cleared of trees, "." natural ground that is left alone.
local CLUTTER = require("prototypes.base.clutter-looks")
local NORTH, EAST, SOUTH, WEST = defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west

local TILES =
{
  r = "solarpunk-overgrown-refined-concrete", R = "refined-concrete", H = "refined-hazard-concrete-left",
  o = "solarpunk-overgrown-concrete", O = "concrete", h = "hazard-concrete-left",
  b = "solarpunk-stone-brick-path", B = "stone-path", x = "solarpunk-hexagon-pavers", l = "solarpunk-flagstone-lawn", p = "solarpunk-gravel-path",
  g = "solarpunk-garden-grass", m = "solarpunk-flower-meadow", c = "solarpunk-cottage-garden", f = "solarpunk-flower-garden",
  n = "grass-1", -- round every garden: that one would end in squares as it grows
}
local GARDEN, NATURAL = {g = true, m = true, c = true, f = true}, {["."] = true, [","] = true, n = true}
-- What grows through a floor, and how much room things need beside it.
local SAPLINGS = {"tree-08", "dead-dry-hairy-tree", "tree-02", "tree-04", "dead-grey-trunk", "tree-08", "tree-09"}
local SMALL = {["transport-belt"] = true, ["stone-wall"] = true, ["wall-remnants"] = true, ["small-lamp"] = true, ["solarpunk-lamp-post-pole"] = true,
  ["solarpunk-garden-clutter"] = true, ["solarpunk-timber-fence"] = true, ["transport-belt-remnants"] = true, ["pipe-remnants"] = true}
local HUGE = {["solarpunk-retired-rocket-silo"] = true, ["solarpunk-retired-cargo-landing-pad"] = true}
local OVERGROWN = {R = "r", O = "o", B = "b"} -- what a whole floor turns into where plants have come through

-- A number from 0 to 1 that belongs to a tile. Whole numbers only, below 2^53, so that every machine gets the same.
local function chance(x, y, salt)
  local n = (x + 512) * 7919 + (y + 512) * 104729 + (salt or 0) * 1299709
  n = (n % 65521) * 40503 % 4294967296
  n = (n - n % 1024) / 1024 % 65521 * 69069 % 4294967296
  return (n - n % 4096) / 4096 % 1000 / 1000
end

-- The same, but alike for tiles that lie close together: what wears away in patches.
local function patch(x, y, size, salt)
  local left, top = math.floor(x / size), math.floor(y / size)
  local right, down = x / size - left, y / size - top
  right, down = right * right * (3 - 2 * right), down * down * (3 - 2 * down)
  local upper = chance(left, top, salt) * (1 - right) + chance(left + 1, top, salt) * right
  local lower = chance(left, top + 1, salt) * (1 - right) + chance(left + 1, top + 1, salt) * right
  return upper * (1 - down) + lower * down
end

return function(name, left, top, width, height)
  local rows, parts, holes = {}, {}, {}
  for y = 1, height do
    rows[y] = {}
    for x = 1, width do rows[y][x] = "." end
  end
  local plan = {name = name, tiles = TILES, left = left, top = top, parts = parts}
  local lay = {plan = plan, chance = chance}

  local function get(x, y) return (rows[y - top + 1] or {})[x - left + 1] end
  local function set(x, y, letter) if get(x, y) then rows[y - top + 1][x - left + 1] = letter end end
  lay.get, lay.set = get, set

  -- One thing, by its middle. more: type, goods, variation, as scripts/abandoned-workshops.lua reads them.
  function lay.put(part, x, y, direction, more)
    local one = {name = part, position = {x, y}, direction = direction}
    for key, value in pairs(more or {}) do one[key] = value end
    parts[#parts + 1] = one
    return one
  end
  function lay.retired(machine, x, y, direction) lay.put("solarpunk-retired-" .. machine, x, y, direction) end
  function lay.clutter(look, side, x, y)
    for place, one in ipairs(CLUTTER.names) do
      if one == look then lay.put("solarpunk-garden-clutter", x, y, nil, {variation = (place - 1) * CLUTTER.sides + side}) end
    end
  end
  -- What fell here and stays: creatures, scorched ground, and somebody who still has their things with them.
  function lay.fallen(kind, x, y, direction) lay.put(kind .. "-corpse", x, y, direction, {stays = true}) end
  function lay.scorched(size, x, y) lay.put(size .. "-scorchmark-tintable", x, y, nil, {stays = true}) end
  function lay.engineer(pose, x, y, goods) lay.put("solarpunk-lost-engineer-" .. pose, x, y, nil, {goods = goods, slots = #goods}) end

  -- A floor from one tile to another. worn: how much of it is gone, in patches; plants: where they have come through.
  function lay.floor(x1, y1, x2, y2, letter, worn, plants)
    for y = y1, y2 do
      for x = x1, x2 do
        if patch(x, y, 4, 1) * 0.92 + chance(x, y, 2) * 0.08 >= (worn or 0) * 1.4 then
          set(x, y, OVERGROWN[letter] and patch(x, y, 5, 3) * 0.7 + chance(x, y, 4) * 0.3 < (plants or 0) and OVERGROWN[letter] or letter)
        elseif NATURAL[get(x, y)] then
          set(x, y, ",")
          holes[#holes + 1] = {x, y, OVERGROWN[letter] or letter}
        end
      end
    end
  end
  -- Clears an oval of trees, with a ragged edge.
  local function oval(x, y, across, down, act)
    for ty = math.floor(y - down - 1), math.ceil(y + down + 1) do
      for tx = math.floor(x - across - 1), math.ceil(x + across + 1) do
        local far = ((tx + 0.5 - x) / across) ^ 2 + ((ty + 0.5 - y) / down) ^ 2
        if get(tx, ty) and far < 0.72 + patch(tx, ty, 3, 5) * 0.5 then act(tx, ty, far) end
      end
    end
  end
  function lay.clear(x, y, across, down)
    oval(x, y, across, down, function(tx, ty) if get(tx, ty) == "." then set(tx, ty, ",") end end)
  end
  -- A garden gone wild: grass at the edge, and the given gardens in patches within. It keeps off the floors.
  function lay.garden(x, y, across, down, kinds)
    oval(x, y, across, down, function(tx, ty, far)
      if not NATURAL[get(tx, ty)] then return end
      local at = far > 0.75 and 1 or math.min(#kinds, 1 + math.floor((patch(tx, ty, 3, 6) * 0.8 + chance(tx, ty, 7) * 0.2) * #kinds))
      set(tx, ty, kinds:sub(at, at))
    end)
  end

  -- Belts along a way of corners, a tile each. goods: {name, count on each belt}. gap: the tile that is missing.
  -- last: which way the last one runs, when it is not straight on.
  function lay.belts(way, goods, gap, last)
    local x, y = way[1][1], way[1][2]
    for i = 2, #way do
      local to_x, to_y = way[i][1], way[i][2]
      local step_x, step_y = to_x > x and 1 or to_x < x and -1 or 0, to_y > y and 1 or to_y < y and -1 or 0
      local direction = step_x == 1 and EAST or step_x == -1 and WEST or step_y == 1 and SOUTH or NORTH
      while x ~= to_x or y ~= to_y do
        if not (gap and gap[1] == x and gap[2] == y) then
          lay.put("transport-belt", x + 0.5, y + 0.5, direction, goods and {goods = {name = goods[1], count = goods[2]}})
        end
        x, y = x + step_x, y + step_y
      end
      if i == #way and last ~= "closed" then lay.put("transport-belt", x + 0.5, y + 0.5, last or direction) end
    end
  end

  -- Walls along a line of tiles, some of them fallen.
  function lay.wall(x1, y1, x2, y2, gone, keep)
    for y = y1, y2 do
      for x = x1, x2 do
        local luck = patch(x, y, 3, 8) * 0.6 + chance(x, y, 9) * 0.4
        if luck >= gone or keep then lay.put("stone-wall", x + 0.5, y + 0.5)
        elseif luck > gone * 0.45 then lay.put("wall-remnants", x + 0.5, y + 0.5) end
      end
    end
  end
  -- A house of which walls and floor are left. doors: tiles in its walls without one.
  function lay.house(x1, y1, x2, y2, floor, gone, doors)
    lay.floor(x1, y1, x2, y2, floor, 0.12, 0.45)
    for y = y1, y2 do
      for x = x1, x2 do
        local door = false
        for _, at in pairs(doors or {}) do door = door or at[1] == x and at[2] == y end
        if (x == x1 or x == x2 or y == y1 or y == y2) and not door then lay.wall(x, y, x, y, gone) end
      end
    end
  end
  function lay.fence(x1, y1, x2, y2, gone)
    for y = y1, y2 do
      for x = x1, x2 do
        if patch(x, y, 3, 10) >= gone then lay.put("solarpunk-timber-fence", x + 0.5, y + 0.5) end
      end
    end
  end
  function lay.tree(kind, x, y)
    for ty = math.floor(y) - 1, math.floor(y) do if get(math.floor(x), ty) == "." then set(math.floor(x), ty, ",") end end
    lay.put(kind, x, y)
  end
  -- Rails from west to east. x and y are odd: rails lie on a grid of two tiles, which every chunk keeps.
  function lay.rails(from, to, y, gone)
    for x = from, to, 2 do
      lay.put(chance(x, y, 11) < gone and "straight-rail-remnants" or "straight-rail", x, y, EAST)
    end
  end

  -- The plan, with trees in the holes of the floors, no tree of the map in the way of anything, and grass round every garden.
  function lay.done(more)
    for _, hole in ipairs(holes) do -- a lone tile that is gone looks like a mistake
      local x, y = hole[1], hole[2]
      if not (NATURAL[get(x - 1, y)] or NATURAL[get(x + 1, y)] or NATURAL[get(x, y - 1)] or NATURAL[get(x, y + 1)]) then set(x, y, hole[3]) end
    end
    local built = #parts
    for i, hole in ipairs(holes) do
      local x, y = hole[1] + 0.5, hole[2] + 0.5
      local free = NATURAL[get(hole[1], hole[2])] and chance(hole[1], hole[2], 13) < 0.3
      for at = 1, free and #parts or 0 do
        local part = parts[at]
        local room = at > built and 4 or SMALL[part.name] and 1.3 or HUGE[part.name] and 7 or 3.6
        if math.abs(part.position[1] - x) < room and math.abs(part.position[2] - y) < room then free = false break end
      end
      if free then lay.put(SAPLINGS[i % #SAPLINGS + 1], x, y) end
    end
    for _, part in ipairs(parts) do
      local x, y, room = part.position[1], part.position[2], SMALL[part.name] and 1 or 2
      for ty = math.floor(y - room), math.floor(y + room) do
        for tx = math.floor(x - room), math.floor(x + room) do
          if get(tx, ty) == "." then set(tx, ty, ",") end
        end
      end
    end
    local grass = {}
    for y = top, top + height - 1 do
      for x = left, left + width - 1 do
        if get(x, y) == "." or get(x, y) == "," then
          local near, next_to = false, false
          for dy = -2, 2 do
            for dx = -2, 2 do
              if GARDEN[get(x + dx, y + dy) or ""] then near, next_to = true, next_to or math.abs(dx) <= 1 and math.abs(dy) <= 1 end
            end
          end
          if next_to or near and chance(x, y, 12) < 0.6 then grass[#grass + 1] = {x, y} end
        end
      end
    end
    for _, at in pairs(grass) do set(at[1], at[2], "n") end
    plan.ground = {}
    for y = 1, height do plan.ground[y] = table.concat(rows[y]) end
    for key, value in pairs(more) do plan[key] = value end
    return plan
  end
  return lay
end
