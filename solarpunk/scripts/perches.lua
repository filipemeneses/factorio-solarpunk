-- Where songbirds can stand: on wind poles, on the timber furniture and on retired machines. scripts/ambient-life.lua sends them there.
--
-- Each kind has:
--   names: the entities it covers, or for signposts, walls, gates and retired machines, of which there are hundreds, their type: the game looks up every
--     name in a search, and that costs more than the search
--   spots(entity): where birds stand on it as it is drawn now, in tiles from its middle, and a word for that look.
--     Nothing if they can't. When the word changes, the birds leave: the thing under them moved.
--   height: how high the spots are above the ground, in tiles, unless a spot has a height of its own
--   layer: what the birds are drawn in, the furniture's own, so that what stands before it hides them too
--   tall: it turns see-through with the game's "Toggle visibility of tall entities", and its birds with it
--   most: birds in a flock; reach: how far round a random spot the script looks for one (furniture only)

local FENCE, GATE = "solarpunk-timber-fence", "solarpunk-timber-fence-gate"
local WALL, TALL_GATE = "solarpunk-timber-wall", "solarpunk-timber-wall-gate"

-- Which of its four pictures the game draws a pole with. Scripts can't ask, but it follows from the wires:
-- each votes for the picture nearest its own line, and against the others by how far they are turned from
-- it, an eighth or a quarter of a turn. The first of the best wins. (Worked out in 2.1.25 from 152 poles
-- with one to three wires, copper and red. It matched them all.)
local AGAINST = {[0] = 0, 1, 3, 1}
local function picture_of(pole)
  local costs, from = {0, 0, 0, 0}, pole.position
  for _, connector in pairs(pole.get_wire_connectors(false)) do
    for _, connection in pairs(connector.real_connections) do
      local to = connection.target.owner.position
      local line = math.floor(math.atan2(to.x - from.x, from.y - to.y) / math.pi * 4 + 0.5)
      for picture = 1, 4 do costs[picture] = costs[picture] + AGAINST[(line - picture + 1) % 4] end
    end
  end
  local best = 1
  for picture = 2, 4 do if costs[picture] < costs[best] then best = picture end end
  return best
end

-- On the crossarms, by the pole's picture.
local CROSSARMS = {}
for picture, spots in ipairs({
  {{66, 136}, {122, 135}, {48, 134}, {141, 134}},
  {{51, 109}, {66, 121}, {117, 155}, {127, 109}},
  {{135, 130}, {79, 152}, {109, 162}, {118, 130}},
  {{118, 148}, {138, 107}, {70, 155}, {86, 146}},
}) do
  CROSSARMS[picture] = {}
  for i, spot in ipairs(spots) do CROSSARMS[picture][i] = {x = (spot[1] - 94) / 64, y = (spot[2] - 324) / 64} end
end

-- Along the top of the back, on an armrest, or on the seat where it shows, by the way a sitter would face.
local BENCH =
{
  [defines.direction.north] = {{x = -0.73, y = -0.89}, {x = 0.74, y = -0.89}, {x = 0.1, y = -0.68}},
  [defines.direction.east] = {{x = -0.44, y = -0.9}, {x = 0.2, y = -1.28}, {x = 0.2, y = 0.06}},
  [defines.direction.south] = {{x = -0.55, y = -1.22}, {x = 0.5, y = -1.22}, {x = 0.15, y = -0.25}},
  [defines.direction.west] = {{x = 0.43, y = -1.1}, {x = -0.2, y = -1.3}, {x = -0.2, y = 0.05}},
}

-- Which of those are left when half 1, half 2 or both are taken (scripts/timber-bench.lua).
local BESIDE =
{
  [defines.direction.north] = {{1}, {2}},
  [defines.direction.east] = {{2}, {3}},
  [defines.direction.south] = {{2, 3}, {1}},
  [defines.direction.west] = {{3}, {2}},
}

local function bench_spots(bench)
  local way = bench.direction
  local seat = storage.bench_seats and storage.bench_seats[bench.unit_number]
  local one, two = seat and seat.sitters[1], seat and seat.sitters[2]
  if one and two then return end
  local pet = storage.pet_seats and storage.pet_seats[bench.unit_number] -- it lies on the seat (scripts/pets.lua): the back is free
  if not (one or two) then return pet and {BENCH[way][1], BENCH[way][2]} or BENCH[way], way end
  local half, spots = one and 1 or 2, {}
  for i, spot in ipairs(BESIDE[way][half]) do spots[i] = BENCH[way][spot] end
  return spots, way .. "-" .. half
end

-- On the roof's north and south beams, clear of the climbing plants in all four growths.
local ROOF = {{x = -2.3, y = -5.45}, {x = 1.9, y = -5.45}, {x = 1.3, y = 0.38}, {x = 2.3, y = 0.38}}

-- On the post, and on the top rail to a neighbour in the west or east.
local POST, WEST, EAST = {x = 0.01, y = -0.55}, {x = -0.45, y = -0.37}, {x = 0.45, y = -0.37}
local BOARDS = {{x = 0.01, y = -1.17, height = 1.2}} -- the tall wall's post stands above its boards
local FENCES = {post = {POST}, west = {POST, WEST}, east = {POST, EAST}, both = {POST, WEST, EAST}}

local function fence_spots(fence, name)
  local west, east
  for side, other in pairs(fence.wall_neighbours) do
    if other.type == "gate" then return end -- the stout gatepost is drawn over this one
    if other.name:find("^solarpunk%-timber%-") then west, east = west or side == "west", east or side == "east" end
  end
  if name == WALL then return BOARDS, "boards" end
  local look = west and east and "both" or west and "west" or east and "east" or "post"
  return FENCES[look], look
end

-- On a closed gate's top rail or, seen from its end, its hinge post.
local GATES =
{
  [GATE] = {across = {{x = -0.2, y = -0.41}, {x = 0.25, y = -0.41}}, along = {{x = 0, y = -0.97}}},
  [GATE .. "-right-1"] = {across = {{x = 0.2, y = -0.41}, {x = -0.25, y = -0.41}}, along = {{x = 0, y = -0.09}}},
}
GATES[GATE .. "-left-1-5"], GATES[GATE .. "-left-2"] = GATES[GATE], GATES[GATE]
GATES[GATE .. "-right-1-5"], GATES[GATE .. "-right-2"] = GATES[GATE .. "-right-1"], GATES[GATE .. "-right-1"]
-- On the tall gate, on the ends of its boards.
local high = {across = {{x = -0.2, y = -0.99, height = 1}, {x = 0.25, y = -0.99, height = 1}}, along = {{x = 0, y = -1.43, height = 1}}}
local high_right = {across = {{x = 0.2, y = -0.99, height = 1}, {x = -0.25, y = -0.99, height = 1}}, along = {{x = 0, y = -0.55, height = 1}}}
for part, spots in pairs{[""] = high, ["-left-1-5"] = high, ["-left-2"] = high, ["-right-1"] = high_right, ["-right-1-5"] = high_right, ["-right-2"] = high_right} do
  GATES[TALL_GATE .. part] = spots
end
-- Paint changes nothing for them.
local BARE = {[FENCE] = FENCE, [WALL] = WALL}
for name in pairs(GATES) do BARE[name] = name end
local bare = {}
for name in pairs(BARE) do bare[#bare + 1] = name end
for _, name in pairs(bare) do
  for _, paint in pairs(require("scripts.timber-signpost-paints")) do BARE[name .. "-paint-" .. paint.name] = name end
end

-- On a signpost's topmost board: the end of the post, and the board's upper edge on the side away from its point if it is level.
local SIGNPOST, signposts = "solarpunk-timber-signpost", {}
for _, paint in pairs(require("scripts.timber-signpost-paints")) do
  for place, up in pairs{btop = 1.00, ctop = 1.60, d = 2.20} do -- the middle of the board, as in its prototypes
    local top, edge = {x = 0, y = -up - 0.27}, -up - 0.08
    local left, right = {x = -0.36, y = edge}, {x = 0.36, y = edge}
    for aim, spots in pairs{[1] = {top}, [2] = {top, left}, [3] = {top}, [5] = {top}, [6] = {top, right}, [7] = {top}, s = {top, left, right}} do
      signposts[SIGNPOST .. "-" .. paint.name .. "-" .. place .. "-" .. aim] = spots
    end
  end
end

-- On the top edge of a retired machine, by the way it faces if it turns.
local RETIRED, retired = "solarpunk-retired-", {}
for machine, spots in pairs(require("scripts.retired-perches")) do retired[RETIRED .. machine] = spots end
local WAYS = {[defines.direction.north] = "north", [defines.direction.east] = "east", [defines.direction.south] = "south", [defines.direction.west] = "west"}

-- Things in one layer are drawn in the order of the ground they stand on, and the game takes a drawing's target for that
-- ground. So a bird on furniture aims at the ground just before it, with a picture that sits this many tiles higher.
-- prototypes/base/ambient-life.lua makes one for each of these.
local LIFTS = {0, 0.6, 1.4, 5.6, 2.6, 3.9, 9.7} -- (new ones go last: saves keep their numbers)

local kinds =
{
  pole =
  {
    names = "solarpunk-wind-pole", height = 3, layer = "higher-object-above", most = 4,
    spots = function(pole)
      local picture = picture_of(pole)
      return CROSSARMS[picture], picture
    end,
  },
  bench =
  {
    names = require("scripts.bench-look").entities, height = 0.8, layer = "object", most = 2, reach = 8,
    spots = bench_spots,
  },
  canopy =
  {
    names = {"solarpunk-timber-canopy", "solarpunk-solar-canopy"}, height = 2.5, layer = "above-inserters", tall = true, most = 3, reach = 8,
    spots = function() return ROOF, "roof" end,
  },
  signpost =
  {
    type = "display-panel", height = 1.6, layer = "object", most = 2, reach = 8,
    spots = function(board) return signposts[board.name], board.name end,
  },
  retired =
  {
    type = "simple-entity-with-owner", height = 1, layer = "object", most = 2, reach = 8,
    spots = function(machine)
      local spots = retired[machine.name]
      if not spots then return end
      local way = WAYS[machine.direction]
      return spots[1] and spots or spots[way], way
    end,
  },
  fence =
  {
    type = {"wall", "gate"}, height = 0.5, layer = "object", most = 2, reach = 3,
    spots = function(piece)
      local name = BARE[piece.name]
      if not name then return end
      if piece.type == "wall" then return fence_spots(piece, name) end
      if not piece.is_closed() then return end
      local across = piece.direction == defines.direction.east or piece.direction == defines.direction.west
      return GATES[name][across and "across" or "along"], "closed"
    end,
  },
}

return
{
  kinds = kinds,
  lifts = LIFTS,
  -- The animation for a bird facing 1, 2 or 3 at a spot, and how far south of the spot to draw it.
  picture = function(kind, at, facing)
    local step = 1
    if kind ~= kinds.pole then
      step = nil
      for i, lift in ipairs(LIFTS) do
        if at.y + lift >= 0.03 and (not step or lift < LIFTS[step]) then step = i end
      end
    end
    return "solarpunk-bird-perched-" .. facing .. "-" .. step, LIFTS[step]
  end,
}
