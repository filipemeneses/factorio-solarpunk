-- A list in storage worked through a few records at a time, round and round, so the work per tick
-- stays the same however many there are. Plain tables only: storage can't hold functions.
local queue = {}

function queue.new() return {list = {}, index = {}, at = 0} end

-- Adds a record under a key; a key already there keeps its record.
function queue.add(q, key, record)
  if q.index[key] then return end
  record.key = key
  q.list[#q.list + 1] = record
  q.index[key] = #q.list
end

local function remove(q, i)
  local last = q.list[#q.list]
  q.index[q.list[i].key] = nil
  if last ~= q.list[i] then
    q.list[i] = last
    q.index[last.key] = i
  end
  q.list[#q.list] = nil
end

-- Takes a record off before its turn, if there is one under the key.
function queue.drop(q, key)
  if q.index[key] then remove(q, q.index[key]) end
end

-- How many records to visit per step for a whole round to take `steps` steps.
function queue.share(q, steps) return math.ceil(#q.list / steps) end

-- How many records to visit in this step, for a round to take exactly `steps` of them. Every record keeps its pace however
-- few there are: with share, a lone record would be visited in every step.
function queue.part(q, step, steps)
  local n = #q.list
  step = step % steps
  return math.floor((step + 1) * n / steps) - math.floor(step * n / steps)
end

-- Calls visit(record, with) for the next `count` records at most. A visit that returns false drops its record.
-- The length is read once: past 1024 records #list is slow.
function queue.step(q, count, visit, with)
  local list = q.list
  local n = #list
  for _ = 1, math.min(count, n) do
    local at = q.at % n + 1
    q.at = at
    if visit(list[at], with) == false then
      remove(q, at)
      q.at = at - 1 -- the record moved into the gap is next
      n = #list
      if n == 0 then return end
    end
  end
end

return queue
