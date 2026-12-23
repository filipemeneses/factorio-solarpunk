-- The gardens' night voices, as far as a headless run can tell: frogs only sit where garden meets water, and
-- what looking for them costs. What is really heard is recorded with dev/listen.py.

local frogs = require("__solarpunk__/scripts/frogs")

return function(say, expect, lab_surface)
  return {
    ["night-sounds"] = {
      function()
        expect(helpers.is_valid_sound_path("solarpunk-garden-frog"), "the frogs have a sound")
        local surface = lab_surface("night-sounds")
        local tiles = {}
        local function lay(name, x0, x1)
          for x = x0, x1 do for y = -20, 20 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
        end
        lay("grass-1", -40, -21)
        lay("water", -20, -11)               -- a lake with vanilla grass on its west shore
        lay("solarpunk-garden-grass", -10, 9) -- and garden on its east shore
        lay("solarpunk-flower-carpet", 10, 19)
        lay("water-shallow", 20, 24)
        surface.set_tiles(tiles, true, false, true, true)

        local function spot(x) return frogs.water_by(surface, x + 0.5, 0.5) end
        local at = spot(-9)
        expect(at and at.x < -10 and at.x > -14, "a frog in the lake by the lawn", at and at.x)
        expect(spot(18), "a frog in shallow water by the flower carpet")
        expect(not spot(0), "no frog in the middle of the garden")
        expect(not spot(-22), "no frog by vanilla grass")
        expect(not spot(-15), "no frog out on the lake")
        expect(not frogs.water_by(surface, 5000, 5000), "no frog where the map ends")

        local timer, spots = helpers.create_profiler(), 0
        for _ = 1, 10000 do
          if frogs.water_by(surface, math.random(-26, 26), math.random(-18, 18)) then spots = spots + 1 end
        end
        timer.stop()
        log({"", "TEST: 10,000 spots, ", spots, " with a frog: ", timer})
        return 1
      end,
    },
  }
end
