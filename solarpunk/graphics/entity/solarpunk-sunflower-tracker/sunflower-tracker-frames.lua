-- The Sunflower tracker's animations, cut from its sheets of 48 frames: 0-31 are the day's idle
-- loop (a small sway and one glint of the sun), 32-47 the petals folding shut, 47 the night's
-- still picture.
--
--   local tracker = require("sunflower-tracker-frames")(graphics)   -- graphics: the packer's table
--   tracker.dress(e)                 -- a simple-entity-with-owner: the cone in the objects' layer, the
--                                    -- head above it, so a player walks under the petals; a script
--                                    -- sets entity.graphics_variation = tracker.variation.folding
--   e.picture = tracker.picture(0)   -- one frame, standing still
--
-- The game runs these animations on its own clock: at tick t each shows frame t / TICKS of its
-- sequence. `folding` and `unfolding` are PERIOD ticks long, so set them when
-- game.tick % PERIOD == 0 and they start at their first frame. Each plays its move in FOLD_TICKS
-- and holds the end for twice as long (then it goes back, so that it loops):
--   dusk:     folding at a multiple of PERIOD, folded PERIOD / 2 ticks later
--   sunrise:  unfolding at a multiple of PERIOD, an idle loop PERIOD / 2 ticks later (idle 1 is at
--             its first frame then, so it takes over without a jump)
-- The four idle loops are the same one a quarter apart, so a field of trackers doesn't glint as
-- one: give each tracker its own, by its position for instance.

local FRAMES, IDLE = 48, 32
local SPEED = 0.2                      -- frames a tick
local TICKS = 5                        -- ticks a frame
local SEQUENCE = 64                    -- frames in the folding and unfolding sequences
local PHASES = 4

-- frames first..last (0-based, either way) appended to a 1-based frame_sequence, `times` over
local function add(sequence, first, last, times)
  for _ = 1, times or 1 do
    for f = first, last, first <= last and 1 or -1 do
      sequence[#sequence + 1] = f + 1
    end
  end
  return sequence
end

-- one layer of the packer's animation, held at frame f (a still Sprite)
local function at_frame(layer, f)
  local s = table.deepcopy(layer)
  if (layer.frame_count or 1) > 1 then
    local ll = layer.line_length or layer.frame_count
    local row = math.floor(f / ll)
    if layer.filenames then
      local per = layer.lines_per_file or 1
      s.filename = layer.filenames[math.floor(row / per) + 1]
      row = row % per
    end
    s.x = (f % ll) * layer.width
    s.y = row * layer.height
  elseif layer.filenames then
    s.filename = layer.filenames[1]
  end
  s.filenames, s.lines_per_file, s.frame_count, s.repeat_count = nil, nil, nil, nil
  s.line_length, s.animation_speed, s.frames = nil, nil, nil
  return s
end

return function(graphics)
  local M =
  {
    TICKS = TICKS,
    IDLE_TICKS = IDLE * TICKS,                -- 160
    FOLD_TICKS = (FRAMES - IDLE) * TICKS,     -- 80: how long the petals take
    PERIOD = SEQUENCE * TICKS,                -- 320
    variation = { idle = { 1, 2, 3, 4 }, folding = 5, folded = 6, unfolding = 7 },
  }

  function M.picture(f)
    assert(f >= 0 and f < FRAMES, "the sunflower tracker's sheets hold " .. FRAMES .. " frames")
    local layers = {}
    for i, layer in ipairs(graphics.animation.layers) do
      layers[i] = at_frame(layer, f)
    end
    return { layers = layers }
  end

  -- every frame as SpriteVariations (variation v is frame v - 1)
  function M.pictures()
    local v = {}
    for f = 0, FRAMES - 1 do
      v[f + 1] = M.picture(f)
    end
    return v
  end

  -- the head's sheets played in the order of a 1-based frame_sequence
  function M.sequence(sequence)
    local layers = {}
    for _, layer in ipairs(graphics.animation.layers) do
      if (layer.frame_count or 1) > 1 then
        local a = table.deepcopy(layer)
        a.frame_sequence = sequence
        a.animation_speed = SPEED
        layers[#layers + 1] = a
      end
    end
    return { layers = layers }
  end

  -- the day's loop; phase 0 to 3 starts it that many quarters later
  function M.idle(phase)
    local from = (phase or 0) * IDLE / PHASES
    local s = add({}, from, IDLE - 1)
    if from > 0 then add(s, 0, from - 1) end
    return M.sequence(s)
  end

  function M.folding()
    local s = add({}, IDLE, FRAMES - 1)
    add(s, FRAMES - 1, FRAMES - 1, SEQUENCE / 2)
    return M.sequence(add(s, FRAMES - 1, IDLE))
  end

  function M.folded()
    return M.sequence({ FRAMES })
  end

  function M.unfolding()
    local s = add({}, FRAMES - 1, IDLE)
    add(s, 0, 0, SEQUENCE / 2)
    return M.sequence(add(s, IDLE, FRAMES - 1))
  end

  -- all seven as AnimationVariations, in the order of `variation`
  function M.animations()
    return { M.idle(0), M.idle(1), M.idle(2), M.idle(3), M.folding(), M.folded(), M.unfolding() }
  end

  -- the cone, its grass and its shadow, which never move
  function M.cone()
    local layers = {}
    for _, layer in ipairs(graphics.animation.layers) do
      if (layer.frame_count or 1) == 1 then layers[#layers + 1] = at_frame(layer, 0) end
    end
    return { layers = layers }
  end

  function M.dress(e)
    e.animations = M.animations()
    e.render_layer = "higher-object-under"
    e.lower_pictures = {}                  -- one for each variation, or the cone would vanish
    for v = 1, #e.animations do
      e.lower_pictures[v] = M.cone()
    end
    e.lower_render_layer = "object"
  end

  return M
end
