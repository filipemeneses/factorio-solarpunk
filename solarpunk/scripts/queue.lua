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

-- How many records to visit per step for a whole round to take `steps` steps.
function queue.share(q, steps) return math.ceil(#q.list / steps) end

-- Calls visit(record) for the next `count` records at most. A visit that returns false drops its record.
function queue.step(q, count, visit)
  for _ = 1, math.min(count, #q.list) do
    q.at = q.at % #q.list + 1
    if visit(q.list[q.at]) == false then
      remove(q, q.at)
      q.at = q.at - 1 -- the record moved into the gap is next
      if #q.list == 0 then return end
    end
  end
end

return queue
