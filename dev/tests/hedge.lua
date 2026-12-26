-- The hedge: cars, tanks and rovers break through at speed, or slowly with a foot on the gas; a slow car that rolls and a bicycle don't, biters leave it alone, and nothing but
-- clippings is left. The nine looks join each other and nothing else, cost and give one item, and stay in blueprints. R, N,
-- Shift+R and Shift+N, and what a hedge placed by hand looks like. (There are no keys here: the script is loaded a second time and told of them.)

local N = defines.direction.north
local hedge = require("__solarpunk__/scripts/hedge")
local styles = require("__solarpunk__/scripts/hedge-styles")
local HEDGE = "solarpunk-hedge"
local FLAT, CLOUD, STILTS = HEDGE, HEDGE .. "-cloud", HEDGE .. "-stilts"

local FUEL = require("numbers").fuel
return function(say, expect, lab_surface)
  local s, C = nil, {}
  local function build(name, x, y)
    return assert(s.create_entity{name = name, position = {x, y}, force = "player", raise_built = true}, name)
  end
  local function at(x, y)
    local here = s.find_entities_filtered{type = {"wall", "entity-ghost"}, position = {x, y}}
    expect(#here == 1, "one piece at", x, y, #here)
    return here[1]
  end
  local function is(x, y, name)
    local entity = at(x, y)
    local got = entity and (entity.type == "entity-ghost" and entity.ghost_name or entity.name)
    expect(got == name, x, y, name, "expected, got", got)
  end

  local vehicles =
  {
    -- where the row is, how fast it comes (tiles a tick), from how far south, and whether it breaks through
    {name = "car", x = -30, speed = 0.09, y = 2.4, breaks = false}, -- 19 km/h
    {name = "car", x = -20, speed = 0.25, y = 2.4, breaks = true}, -- 54 km/h
    {name = "solarpunk-solar-rover", x = -10, speed = 0.25, y = 2.6, breaks = true},
    {name = "tank", x = 0, speed = 0.05, y = 2.8, breaks = true}, -- 11 km/h
    {name = "solarpunk-bicycle", x = 10, speed = 0.2, y = 2.2, breaks = false},
    {name = "car", x = 20, speed = 0, y = 2.4, breaks = true, driven = true}, -- from a standstill, as far as it takes
  }

  return {["hedge"] =
  {
    function()
      s = lab_surface("hedge")
      expect(not game.forces.player.recipes[HEDGE].enabled, "waits for its step") -- tested in steps
      for _, v in ipairs(vehicles) do
        for x = v.x - 3, v.x + 3 do build(CLOUD, x + 0.5, 0.5) end
        v.entity = assert(s.create_entity{name = v.name, position = {v.x + 0.5, v.y}, direction = N, force = "player"}, v.name)
        v.health = v.entity.health
        if v.driven then
          v.entity.insert{name = FUEL, count = 5}
          v.entity.set_driver(s.create_entity{name = "character", position = {v.x + 3, 6}, force = "player"})
          v.entity.riding_state = {acceleration = defines.riding.acceleration.accelerating, direction = defines.riding.direction.straight}
        end
        v.entity.speed = v.speed
      end
      s.create_entity{name = "straight-rail", position = {1, 51}, direction = N, force = "player"}
      expect(not s.can_place_entity{name = HEDGE, position = {0.5, 50.5}, force = "player"}, "no hedge on rails, so trains never meet one")
      for x = 40, 48 do build(FLAT, x + 0.5, -19.5) end
      for i = 1, 5 do s.create_entity{name = "small-biter", position = {40 + 1.5 * i, -16.5}, force = "enemy"} end
      return 120
    end,
    function()
      for _, v in ipairs(vehicles) do
        local left = s.count_entities_filtered{name = CLOUD, area = {{v.x - 3, 0}, {v.x + 4, 1}}}
        expect((left < 7) == v.breaks, v.name, "at", v.speed, "leaves", left, "of 7")
        if v.name ~= "solarpunk-bicycle" then expect(v.entity.valid and v.entity.health > v.health - 5, v.name, "hardly hurt") end
        if v.breaks then
          local area = {{v.x - 3, 0}, {v.x + 4, 1}}
          expect(s.count_entities_filtered{name = HEDGE .. "-remnants", area = area} == 7 - left, "clippings where it broke")
        end
      end
      expect(s.count_entities_filtered{type = "item-entity"} == 0, "nothing drops")
      expect(s.count_entities_filtered{name = FLAT, area = {{40, -20}, {49, -19}}} == 9, "biters leave it alone")
      return 1000
    end,
    function()
      for _, e in pairs(s.find_entities_filtered{name = CLOUD, area = {{-33, 0}, {-26, 1}}}) do
        expect(e.health == e.max_health, "what a slow car bent grows back", e.health)
      end

      -- Every look is there, is a hedge like the others, and gives the one item.
      expect(#styles.looks == 9, "nine looks", #styles.looks)
      for i, look in ipairs(styles.looks) do
        local x, y = 0.5 + i, 34.5
        local entity = build(look.name, x, y)
        expect(entity.max_health == 10, look.name, "10 health")
        expect(i == 1 or entity.wall_neighbours.west == at(x - 1, y), look.name, "joins the one before")
        local items = entity.prototype.items_to_place_this
        expect(#items == 1 and items[1].name == HEDGE, look.name, "is placed by the hedge")
        local products = entity.prototype.mineable_properties.products
        expect(#products == 1 and products[1].name == HEDGE, look.name, "gives the hedge")
      end

      -- Styles join each other, not stone walls or fences, and take each other's place.
      build(FLAT, 0.5, 30.5) build(CLOUD, 1.5, 30.5) build(STILTS, 2.5, 30.5)
      expect(at(1.5, 30.5).wall_neighbours.west == at(0.5, 30.5) and at(1.5, 30.5).wall_neighbours.east == at(2.5, 30.5), "styles join")
      expect(s.can_fast_replace{name = CLOUD, position = {0.5, 30.5}, force = "player"}, "one style over another")
      expect(not s.can_fast_replace{name = "stone-wall", position = {0.5, 30.5}, force = "player"}, "no stone wall over a hedge")
      expect(not s.can_fast_replace{name = "solarpunk-timber-fence", position = {0.5, 30.5}, force = "player"}, "nor a fence")

      -- Every style mined gives the hedge, and a blueprint asks for it and keeps the styles.
      local stack = game.create_inventory(2)
      stack[1].set_stack("blueprint")
      stack[1].create_blueprint{surface = s, force = "player", area = {{0, 30}, {3, 31}}}
      local cost = stack[1].cost_to_build
      expect(#cost == 1 and cost[1].name == HEDGE and cost[1].count == 3, "a blueprint costs hedges", serpent.line(cost))
      stack[1].build_blueprint{surface = s, force = "player", position = {1.5, 40.5}, build_mode = defines.build_mode.forced}
      is(0.5, 40.5, FLAT) is(1.5, 40.5, CLOUD) is(2.5, 40.5, STILTS)
      for x = 0.5, 2.5 do at(x, 40.5).revive{raise_revive = true} end
      is(0.5, 40.5, FLAT) is(1.5, 40.5, CLOUD) is(2.5, 40.5, STILTS)
      at(2.5, 40.5).mine{inventory = stack}
      expect(stack.get_item_count(HEDGE) == 1, "stilts mined give a hedge")
      stack.destroy()
      return 1
    end,

    function()
      local player = game.players[1]
      expect(player, "a player") if not player then return end
      if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end -- the landing
      player.teleport({62.5, 33.5}, s)
      if not player.character then player.create_character() end
      player.clear_cursor()
      local function press(which, x, y)
        player.selected = at(x, y)
        expect(player.selected, "selected at", x, y)
        hedge.events[HEDGE .. "-" .. which]{player_index = player.index}
      end

      -- An L of five with a ghost in it, and a hedge that touches it only at a corner.
      for x = 60.5, 62.5 do build(FLAT, x, 30.5) end
      build(FLAT, 60.5, 31.5)
      s.create_entity{name = "entity-ghost", inner_name = FLAT, position = {63.5, 30.5}, force = "player"}
      build(FLAT, 64.5, 31.5)
      build("stone-wall", 59.5, 30.5)
      at(61.5, 30.5).damage(4, "enemy", "physical")
      local function all(name) for _, p in ipairs{{60.5, 30.5}, {61.5, 30.5}, {62.5, 30.5}, {63.5, 30.5}, {60.5, 31.5}} do is(p[1], p[2], name) end end
      press("restyle-run", 62.5, 30.5)
      all(CLOUD)
      expect(math.abs(at(61.5, 30.5).health - 6) < 0.1, "a new style keeps the damage", at(61.5, 30.5).health)
      expect(at(63.5, 30.5).type == "entity-ghost", "a ghost stays one")
      is(64.5, 31.5, FLAT) is(59.5, 30.5, "stone-wall")
      press("restyle-run", 63.5, 30.5)
      all(STILTS)
      press("restyle-run", 60.5, 31.5)
      all(FLAT)
      press("restyle-one", 61.5, 30.5)
      is(61.5, 30.5, CLOUD) is(60.5, 30.5, FLAT) is(62.5, 30.5, FLAT)

      -- N changes the foot and leaves the shapes, here a cloud between flat ones, and R changes the shape and leaves the feet.
      press("foot-run", 60.5, 30.5)
      is(60.5, 30.5, FLAT .. "-stone") is(61.5, 30.5, CLOUD .. "-stone") is(63.5, 30.5, FLAT .. "-stone")
      press("foot-one", 62.5, 30.5)
      is(62.5, 30.5, FLAT .. "-grown") is(60.5, 30.5, FLAT .. "-stone")
      press("restyle-run", 61.5, 30.5)
      is(61.5, 30.5, STILTS .. "-stone") is(62.5, 30.5, STILTS .. "-grown") is(60.5, 30.5, STILTS .. "-stone")
      press("foot-run", 62.5, 30.5) -- the last foot, so back to the first
      all(STILTS)
      press("restyle-run", 62.5, 30.5) press("restyle-one", 61.5, 30.5)
      is(60.5, 30.5, FLAT) is(61.5, 30.5, CLOUD)

      -- With something else in the hand, R is for that.
      player.cursor_stack.set_stack{name = "wooden-chest", count = 1}
      press("restyle-run", 61.5, 30.5)
      is(61.5, 30.5, CLOUD)

      -- Placed by hand: like the one beside it, like the one it replaces, and otherwise flat.
      player.cursor_stack.set_stack{name = HEDGE, count = 20}
      build(STILTS .. "-stone", 60.5, 36.5)
      player.build_from_cursor{position = {61.5, 36.5}}
      player.build_from_cursor{position = {62.5, 36.5}}
      is(61.5, 36.5, STILTS .. "-stone") is(62.5, 36.5, STILTS .. "-stone")
      player.build_from_cursor{position = {65.5, 36.5}}
      is(65.5, 36.5, FLAT)
      s.create_entity{name = "entity-ghost", inner_name = CLOUD, position = {60.5, 38.5}, force = "player"}
      player.build_from_cursor{position = {60.5, 38.5}}
      is(60.5, 38.5, CLOUD)
      player.clear_cursor()
      return 1
    end,
  }}
end
