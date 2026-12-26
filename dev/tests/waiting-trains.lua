-- Solar trains that wait are visited once a second only, and look for a charging post once: nothing they need may come late.
-- Used by control.lua, which passes its helpers.
return function(say, expect, lab_surface)
  local LOCO, POST = "solarpunk-solar-locomotive", "solarpunk-charging-post"
  local N = require("numbers")
  local EAST, FULL = defines.direction.east, N.battery
  local state = defines.train_state
  local s
  local W = {}

  local function put(name, x, y, direction)
    return assert(s.create_entity{name = name, position = {x, y}, direction = direction, force = "player", raise_built = true}, name)
  end
  -- A train at the middle of a track of its own that waits for a schedule: automatic, and it stands.
  local function waiting(y, share)
    for x = -81, 81, 2 do put("straight-rail", x, y, EAST) end
    local loco = put(LOCO, 0, y, EAST)
    loco.burner.remaining_burning_fuel = FULL * share
    loco.train.manual_mode = false
    return loco
  end
  local function charge(loco) return loco.burner.remaining_burning_fuel end
  -- What the script has drawn on a locomotive: its lights and plug, if it hangs on a post.
  local function plugged(loco)
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.type ~= "line" and object.target.entity == loco then return true end
    end
    return false
  end
  local function cables(y) -- those that are not on their hook, near a track
    local count = 0
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.type == "sprite" and object.sprite:find("gauge", 1, true) and object.surface == s
        and math.abs(object.target.entity.position.y - y) < 5 then count = count + 1 end
    end
    return count
  end

  return {["waiting-trains"] = {
    function()
      s = lab_surface("waiting-trains")
      s.daytime = 0
      for _, y in pairs{27, 52, 67, 87, 107} do
        put("electric-energy-interface", -2, y)
        put("substation", 2, y)
      end
      W.sun = waiting(1, 0.5)
      W.late = waiting(21, 0.5)
      W.first, W.second = waiting(41, 0.5), waiting(47, 0.5) -- one post between them
      W.between = put(POST, -2.5, 44.5)
      W.mined = waiting(61, 0.995)
      put(POST, -2.5, 63.5)
      W.hand = waiting(81, 0.995)
      put(POST, -2.5, 83.5)
      W.driven = waiting(121, 0.5) -- by hand, and away from its post
      W.driven.train.manual_mode = true
      put(POST, 37.5, 123.5)
      W.two = waiting(101, 0.5)
      W.near, W.far = put(POST, -2.5, 103.5), nil
      expect(W.sun.train.state == state.no_schedule, "it waits", W.sun.train.state)
      return 130
    end,
    function()
      W.before, W.tick = charge(W.sun), game.tick
      expect(not plugged(W.late), "no post yet")
      W.post = put(POST, -2.5, 23.5)
      expect(plugged(W.first) ~= plugged(W.second), "one post takes one of two trains", plugged(W.first), plugged(W.second))
      if plugged(W.second) then W.first, W.second = W.second, W.first end
      W.other = charge(W.second)
      W.far = put(POST, -2.5, 98.5) -- the train has a post, so this one stays free
      return 60
    end,
    function()
      expect(plugged(W.late), "a new post takes a train that has long been waiting")
      W.lone = charge(W.late)
      W.first.destroy() -- frees the post
      W.near.destroy()
      return 90
    end,
    function()
      expect(plugged(W.second), "a post set free takes the next train")
      expect(plugged(W.two), "a train that lost its post takes the other")
      expect(charge(W.late) > W.lone + 1.4 * N.post, "and it charges at full power", (charge(W.late) - W.lone) / 1.5e6, "MW")
      return 450
    end,
    function()
      local watts = (charge(W.sun) - W.before) * 60 / (game.tick - W.tick)
      say("the roof of a waiting train gives", watts / 1e3, "kW")
      expect(math.abs(watts / N.roof - 1) < 0.105, "a waiting train gets its sun", watts)
      -- Both are full by now, and visited once a second.
      for _, name in pairs{"mined", "hand"} do
        expect(plugged(W[name]) and charge(W[name]) == FULL, name, "full at its post", charge(W[name]))
      end
      expect(cables(61) == 1, "its post shows it", cables(61))
      W.mined.destroy()
      W.hand.train.manual_mode = true
      W.hand.train.speed = 0.3
      return 3
    end,
    function()
      expect(cables(61) == 0, "a post lets go of a mined locomotive at once", cables(61))
      return 9
    end,
    function()
      expect(W.hand.train.speed > 0 and not plugged(W.hand), "a train taken over by hand is let go", W.hand.train.speed)
      expect(not plugged(W.driven), "out of reach of its post")
      W.driven.train.speed = 0.5
      return 1
    end,
    function()
      local x, train = W.driven.position.x, W.driven.train
      if x < 39.7 and train.speed > 0 then
        train.speed = 0.5
        return 1, true
      end
      expect(math.abs(x - 40) < 1, "driven to the post", x)
      train.speed = 0
      return 50 -- its visit, and the plug on its way
    end,
    function()
      expect(plugged(W.driven), "a train driven to a post by hand is plugged in when it stops")
      return 1
    end,
  }}
end
