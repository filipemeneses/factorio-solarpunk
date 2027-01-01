-- The scene of the tip "Trees in blueprints" (tips.lua), run by the game inside its window: a player copies
-- a planter box, a bench and the trees round them, and pastes them; robots build and plant the copy, over and
-- over. The pretend mouse is moved step by step by the game's own story library, as in its copy and paste page.
require("__core__/lualib/story")

local BOX, BENCH, SAPLING = "solarpunk-planter-box", "solarpunk-timber-bench", "solarpunk-sapling"
local FROM, TO = {-9.5, -4.5}, {-2, 3.5}   -- the corners of what is copied
local PASTE = {6, 0}
local COPY = {{1, -9}, {13, 9}}            -- where the copy stands, to clear it

local simulation, surface, force = game.simulation, game.surfaces[1], game.forces.player
for x = -1, 0 do for y = -1, 0 do surface.set_chunk_generated_status({x, y}, defines.chunk_generated_status.entities) end end
for _, entity in pairs(surface.find_entities_filtered{}) do entity.destroy() end
local ground = {}
for x = -32, 31 do
  for y = -32, 31 do ground[#ground + 1] = {name = "grass-1", position = {x, y}} end
end
surface.set_tiles(ground)
surface.destroy_decoratives{}

player = simulation.create_test_player{name = "kovarex"} -- the story library looks for this global
player.teleport{-1, 6}
simulation.camera_player = player
simulation.camera_position = {0, 0}
simulation.camera_zoom = 1.4
simulation.camera_player_cursor_position = player.position

force.recipes[SAPLING].enabled = true -- blueprints can take trees along only then
remote.call("solarpunk-tree-blueprints", "press", player.index)
force.worker_robots_speed_modifier = 3

local function build(name, x, y)
  return surface.create_entity{name = name, position = {x, y}, force = "player", raise_built = true}
end
build(BOX, -6, 0)
build(BENCH, -6, 2.5)
for _, tree in pairs({{"tree-04", -8.6, -1.8}, {"tree-02", -3.2, -2.4}, {"tree-05", -3.4, 1.4}}) do
  surface.create_entity{name = tree[1], position = {tree[2], tree[3]}}
end

-- The robots live out of view. Their port comes only once the hand is empty, or the ground would be covered
-- with its area while the player pastes.
local chest = build("passive-provider-chest", 8.5, -20.5)
local port
local function send_robots()
  port = build("roboport", 4, -20)
  port.energy = port.electric_buffer_size -- enough for a round
  port.insert{name = "construction-robot", count = 5}
end

local function move(position)
  return function() return simulation.move_cursor{position = position} end
end
local function press(control, notify)
  simulation.control_press{control = control, notify = notify == true and player.input_method ~= defines.input_method.game_controller}
end
-- A mouse holds the button while it drags; a controller presses once at each corner.
local function corner(pressed)
  return function()
    if player.input_method == defines.input_method.game_controller then return press("select-for-blueprint") end
    simulation[pressed and "control_down" or "control_up"]{control = "select-for-blueprint", notify = false}
  end
end

tip_story_init({{
  {
    name = "start",
    init = function()
      for name, count in pairs({[BOX] = 1, [BENCH] = 1, [SAPLING] = 3}) do
        count = count - chest.get_item_count(name)
        if count > 0 then chest.insert{name = name, count = count} end
      end
    end,
    condition = story_elapsed_check(1),
    action = function() press("copy", true) end,
  },
  {condition = move(FROM), action = corner(true)},
  {condition = move(TO), action = corner(false)},
  {condition = move(PASTE)},
  {condition = story_elapsed_check(0.75), action = function() press("build") end},
  {condition = story_elapsed_check(0.5), action = function() player.clear_cursor() send_robots() end},
  {condition = move({-1, 5})},
  {
    condition = story_elapsed_check(8),
    action = function()
      port.destroy()
      for _, robot in pairs(surface.find_entities_filtered{name = "construction-robot"}) do robot.destroy() end
      for _, entity in pairs(surface.find_entities(COPY)) do entity.destroy() end
    end,
  },
  {condition = story_elapsed_check(1), action = function() story_jump_to(storage.story, "start") end},
}})
