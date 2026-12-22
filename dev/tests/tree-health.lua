-- Trees thinned by pollution heal in clean air at the set pace. Not in dirty air, and not the dead, the
-- wild thin or the burnt ones; the setting turns it off. Half an hour of clean air passes for real,
-- to check the pace, and the rest is skipped. Needs 120,000 ticks (-Ticks).

return function(say, expect)
  local C = {}
  local DIRTY = {5 * 32, 0} -- a chunk of its own, far from the clean ones
  local HOUR = 60 * 60 * 60

  local function call(name, ...) return remote.call("solarpunk-trees", name, ...) end
  local function withering(t) return (t.tree_stage_index - 1) * 4 + t.tree_gray_stage_index end
  -- A grove of 60 trees in one chunk, on both sides of its quarters' edges.
  local function grove(x, y, name, stage, gray)
    local all = {}
    for i = 0, 59 do
      local t = C.surface.create_entity{name = name, position = {x + 2 + i % 10 * 3, y + 1 + math.floor(i / 10) * 5}}
      t.tree_stage_index, t.tree_gray_stage_index = stage, gray
      all[#all + 1] = t
    end
    return all
  end
  local function mean(all)
    local sum = 0
    for _, t in pairs(all) do sum = sum + withering(t) end
    return sum / #all
  end
  local function all_at(all, stage, gray)
    for _, t in pairs(all) do if t.tree_stage_index ~= stage or t.tree_gray_stage_index ~= gray then return false end end
    return true
  end
  local function hold_dirt() C.surface.set_pollution(DIRTY, 100) end
  -- Keeps the dirty chunk dirty for a while: a step that repeats.
  local function wait(ticks)
    local passed = 0
    return function()
      hold_dirt()
      passed = passed + 300
      return 300, passed < ticks
    end
  end
  local function untouched(label)
    expect(all_at(C.dead, 4, 5), label, "dead trees stay dead")
    expect(all_at(C.edge, 3, 3), label, "and those just past the limit", mean(C.edge))
    expect(all_at(C.wild, 3, 0), label, "thin trees in full colour stay as they grew")
    expect(all_at(C.trunks, 1, 6), label, "bare trunks stay")
  end

  local steps =
  {
    function()
      C.surface = game.create_surface("tree-health", {width = 512, height = 512})
      local surface = C.surface
      surface.request_to_generate_chunks({0, 0}, 8)
      surface.force_generate_chunk_requests()
      for _, e in pairs(surface.find_entities_filtered{}) do e.destroy() end
      local tiles = {}
      for x = -160, 223 do for y = -64, 63 do tiles[#tiles + 1] = {name = "grass-1", position = {x, y}} end end
      surface.set_tiles(tiles)
      local planted = script.active_mods["space-age"] and "tree-plant" or "tree-04"
      C.worst = grove(-128, 0, "tree-01", 1, 10) -- as withered as a tree that isn't dead can be
      C.thin = grove(-96, 0, "tree-02", 2, 6)
      C.planted = grove(-64, 0, planted, 3, 2)
      C.dead = grove(-128, -64, "tree-03", 4, 5)
      C.edge = grove(-96, -64, "tree-05", 3, 3)
      C.wild = grove(-64, -64, "tree-07", 3, 0)
      C.trunks = grove(-32, -64, "dead-grey-trunk", 1, 6)
      C.dirty = grove(DIRTY[1], DIRTY[2], "tree-09", 2, 4)
      -- A fire that is put out: the leaves go, the colour stays.
      C.burnt = {}
      for i = 1, 4 do
        C.burnt[i] = surface.create_entity{name = "tree-0" .. i, position = {4 + i * 6, 16}}
        surface.create_entity{name = "fire-flame-on-tree", position = C.burnt[i].position}
      end
      hold_dirt()
      return 10
    end,
    function()
      -- Which tree catches fire first is chance.
      C.tries, C.scorched = (C.tries or 0) + 1, nil
      for _, t in pairs(C.burnt) do if t.valid and t.tree_stage_index > 1 then C.scorched = t end end
      if not C.scorched and C.tries < 1500 then
        if C.tries % 100 == 0 then -- it went out without catching
          for _, t in pairs(C.burnt) do if t.valid then C.surface.create_entity{name = "fire-flame-on-tree", position = t.position} end end
        end
        return 10, true
      end
      for _, e in pairs(C.surface.find_entities_filtered{type = "fire"}) do e.destroy() end
      expect(C.scorched and C.scorched.tree_gray_stage_index == 0, "fire takes leaves and no colour")
      C.scorched_stage = C.scorched and C.scorched.tree_stage_index
      return 1
    end,
    function()
      -- Which chunks the script looks at is chance too, and a few take very long: time the healing from when all are known.
      hold_dirt()
      call("hurry", 100)
      C.looks = (C.looks or 0) + 1
      return 60, call("chunks") < 3 and C.looks < 600
    end,
    wait(HOUR / 2),
    function()
      say("after half an hour, steps of withering left: worst", mean(C.worst), "of 10, thin", mean(C.thin), "of 10, planted", mean(C.planted), "of 10")
      expect(mean(C.worst) > 6.5 and mean(C.worst) < 9, "a quarter healed after half an hour", mean(C.worst))
      expect(call("chunks") == 3, "only the chunks with trees to heal are known", call("chunks"))
      expect(mean(C.dirty) >= 8, "no healing in dirty air", mean(C.dirty))
      untouched("after half an hour:")
      local function skip(hours)
        for _ = 1, hours * 15 do -- rounds of 4 minutes
          hold_dirt()
          call("age", HOUR / 15)
          call("hurry", 60)
        end
      end
      skip(2)
      say("after 2.5 hours: worst", mean(C.worst), "thin", mean(C.thin), "planted", mean(C.planted))
      expect(mean(C.worst) < 1.5 and mean(C.thin) < 1, "nearly all are whole after 2.5 hours", mean(C.worst), mean(C.thin))
      skip(4) -- a tree's steps come by chance, so a few take longer
      expect(all_at(C.worst, 1, 0) and all_at(C.thin, 1, 0) and all_at(C.planted, 1, 0), "all are whole in the end")
      expect(mean(C.dirty) >= 8, "still no healing in dirty air", mean(C.dirty))
      expect(C.scorched and C.scorched.valid and C.scorched.tree_stage_index == C.scorched_stage, "a burnt tree grows no new leaves")
      untouched("after 6.5 hours:")
      -- Turned off, nothing heals and nothing is kept.
      for _, t in pairs(C.thin) do t.tree_gray_stage_index = 5 end
      call("set_heals", false)
      call("hurry", 2000)
      expect(call("chunks") == 0 and all_at(C.thin, 1, 5), "turned off")
      call("set_heals", true)
      -- The dirty chunk, once its air is clean.
      C.surface.clear_pollution()
      for _, t in pairs(C.dirty) do t.tree_stage_index, t.tree_gray_stage_index = 2, 4 end
      for _ = 1, 100 do if call("chunks") < 2 then call("hurry", 1000) end end
      expect(call("chunks") >= 2, "found again", call("chunks"))
      call("age", 36 * 60 * 60)
      call("hurry", 200)
      say("three steps at once: from 8 to", mean(C.dirty), "and from 5 to", mean(C.thin))
      expect(math.abs(mean(C.thin) - 2) < 0.2, "a late visit makes up for the time", mean(C.thin))
      expect(mean(C.dirty) < 6, "healing once the air is clean", mean(C.dirty))
      for _ = 1, 4 do call("age", 36 * 60 * 60); call("hurry", 200) end
      expect(all_at(C.dirty, 1, 0) and all_at(C.thin, 1, 0), "all whole")
      expect(call("chunks") <= 1, "and healed chunks are forgotten", call("chunks"))
      -- Dirty air again: the record goes, the trees stay as they are.
      for _, t in pairs(C.dirty) do t.tree_gray_stage_index = 5 end
      for _ = 1, 100 do if call("chunks") < 1 then call("hurry", 1000) end end
      local known = call("chunks")
      hold_dirt()
      call("age", HOUR)
      call("hurry", 50)
      expect(call("chunks") == known - 1 and all_at(C.dirty, 1, 5), "dirty air ends it", known, call("chunks"))
      untouched("at the end:")
    end,
  }
  return {["tree-health"] = steps}
end
