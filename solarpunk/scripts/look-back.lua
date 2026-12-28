-- Looking back: whoever sits on a timber bench under the journey tree at dusk is asked, and one key shows them their journey
-- as a short film: the places that scripts/journey.lua remembers, in their order, and at the end the tree they sit under.
-- The key again ends it, and so does any harm to the bench. Nobody is ever put into a film without asking for it.
--
-- The game's film camera stays on one planet, and moving a player to another would take them out of their body: if the mod
-- went during that, they would never get it back. So the film runs where the bench stands, and what lies on other planets or
-- on ships shows in a camera window over the whole screen. The game ends the film and gives the body back by itself, and a
-- window goes with its mod, so nothing is left behind whatever happens.
--
-- Every place is shown by day, whatever the hour there, as one wants to see what one built. The hour itself is everybody's: solar
-- panels, lightning and other players go by it. So nothing is changed there, and a light lies over the place that only this player sees.
-- Under the tree, where the film begins and ends, it stays evening.
--
-- The body stays in its seat all the while. A picture that moves needs every tick, so this listens to on_tick, but while nobody
-- sits under a tree it only looks whether storage.look_back is there. Never set on or off with script.on_event: that would
-- throw out the trains and the pets, which listen to it too.

local journey = require("scripts.journey")
local bench_look = require("scripts.bench-look")

local TREE, SEAT, KEY = "solarpunk-journey-tree", "solarpunk-timber-bench-seat", "solarpunk-look-back"
local UNDER = 8 -- tiles from the tree's middle to the bench's
local ASK_TICKS = 30
local SCENE, SHORTEST, ALL = 300, 180, 3600 -- ticks of a scene, and of all of them: with many planets each is shorter
local STAY, RETURN = 150, 210 -- the tree at the end, and the way down to the bench
local FADE, SHADES = 24, 12 -- ticks to black, and the steps of prototypes/base/look-back.lua
local RESPAWN = 600 -- ticks, as after any other death
local BAR = 0.11 -- of the screen's height, above and below
local DAY, DAY_SCALE = KEY .. "-day", 256 * 32 / 10 -- the light of a scene, 256 tiles wide: more than the widest screen shows. Its picture is 10 pixels
local FILM, BODY = defines.controllers.cutscene, defines.controllers.character

-- How each kind is looked at: tiles from the top of the screen to the bottom, and where the camera drifts from and to.
local VIEWS =
{
  garden = {high = 24, from = {-5, 1}, to = {5, -1}},
  turbine = {high = 28, from = {0, 3}, to = {0, -4}},
  landing = {high = 44, from = {-7, 3}, to = {7, -3}},
  ship = {high = 50, from = {0, 9}, to = {0, -9}},
  edge = {high = 32, from = {0, 3}, to = {0, -12}},
  dome = {high = 28, from = {0, -11}, to = {0, -1}}, -- the edge too, with a garden dome aboard: along the deck, and it ends on the tree
}
local TREE_VIEW = 30

-- storage.look_back = {guests, films}, by player index, or nothing while nobody sits under a tree.
--   a guest: {seat, tree, asked = the question is on their screen, nothing = there is nothing to show,
--     seen = they saw it this evening. The end of it should be quiet, so they are asked again at the next dusk, or when they sit down anew}
--   a film: {seat, zoom = the player's own, home = its surface, scenes, length = of each, first, last, ends = ticks, at = the scene, parts, day = its light,
--     stood = where they stood before they sat down}

local lib = {}

-- The screen --------------------------------------------------------------------------------------

local function screen_of(player)
  local size, scale = player.display_resolution, player.display_scale
  return math.ceil(size.width / scale), math.ceil(size.height / scale)
end

local function add(player, part, spec)
  local name = KEY .. "-" .. part
  local screen = player.gui.screen
  if screen[name] then screen[name].destroy() end
  spec.name, spec.ignored_by_interaction = name, true
  return screen.add(spec)
end

local function question(player, on)
  local old = player.gui.screen[KEY .. "-question"]
  if old then old.destroy() end
  if not on then return end
  local wide, high = screen_of(player)
  local box = add(player, "question", {type = "frame", direction = "vertical"})
  box.style.width, box.style.horizontal_align = 440, "center"
  box.location = {(wide - 440) / 2 * player.display_scale, high * 0.7 * player.display_scale}
  local text = box.add{type = "label", caption = {"solarpunk.look-back-question"}, ignored_by_interaction = true}
  text.style.single_line, text.style.horizontal_align = false, "center"
end

-- Over one another in this order: the window to other places, the dark between scenes, the bars, the words on them.
local function make_parts(player, elsewhere)
  local parts = {}
  if elsewhere then parts.window = add(player, "window", {type = "camera", position = {0, 0}, visible = false}) end
  for _, part in ipairs({"shade", "top", "bottom"}) do
    parts[part] = add(player, part, {type = "sprite", sprite = KEY .. "-shade-" .. SHADES, resize_to_sprite = false, visible = part ~= "shade"})
    parts[part].style.stretch_image_to_widget_size = true
  end
  parts.words = add(player, "words", {type = "flow", direction = "vertical"})
  parts.words.style.horizontal_align, parts.words.style.vertical_spacing = "center", 0
  parts.title = parts.words.add{type = "label", ignored_by_interaction = true}
  parts.title.style.font = KEY .. "-title"
  parts.hour = parts.words.add{type = "label", ignored_by_interaction = true}
  parts.hour.style.font = KEY .. "-hour"
  parts.skip = add(player, "skip", {type = "label", caption = {"skip-cutscene"}}) -- the game's own words
  parts.skip.style.horizontal_align, parts.skip.style.font_color = "center", {0.6, 0.6, 0.6}
  return parts
end

local function put(part, scale, x, y, wide, high)
  part.style.width, part.style.height = wide, high
  part.location = {math.floor(x * scale), math.floor(y * scale)}
end

-- open: how far the bars have come in, from 0 to 1.
local function set_bars(player, film, open)
  local parts, scale, wide, high = film.parts, player.display_scale, screen_of(player)
  local bar = math.max(1, math.floor(high * BAR * open))
  put(parts.top, scale, 0, 0, wide, bar)
  put(parts.bottom, scale, 0, high - bar, wide, bar)
  film.open = open
end

local function fit(player, film)
  local parts, scale, wide, high = film.parts, player.display_scale, screen_of(player)
  if parts.window then put(parts.window, scale, 0, 0, wide, high) end
  put(parts.shade, scale, 0, 0, wide, high)
  local bar = math.floor(high * BAR)
  put(parts.words, scale, 0, high - bar * 0.85, wide, math.floor(bar * 0.8))
  put(parts.skip, scale, 0, bar * 0.35, wide, 24)
  set_bars(player, film, film.open or 0)
end

local function zoom_for(player, tiles) return math.max(0.1, player.display_resolution.height / 32 / tiles) end

-- The film ----------------------------------------------------------------------------------------

local function seat_holds(seat)
  if not seat.valid then return false end
  for _, record in pairs(storage.bench_seats or {}) do
    if record.car == seat then return record.bench.valid end
  end
  return false
end

local function dark_again(film)
  if film.day and film.day.valid then film.day.destroy() end
  film.day = nil
end

local function close(player, film)
  dark_again(film)
  for _, part in pairs(film.parts) do if part.valid then part.destroy() end end
  storage.look_back.films[player.index] = nil
  if player.controller_type == BODY then player.zoom = film.zoom end -- the film leaves its own
end

-- Back to the bench at once.
local function stop(player)
  local film = storage.look_back and storage.look_back.films[player.index]
  if not film then return end
  if player.controller_type == FILM then player.exit_cutscene() end
  -- Whoever died during a film would stay a ghost for good: the game sets no time to come back (tried in 2.1.28).
  if player.controller_type == defines.controllers.ghost and not player.ticks_to_respawn then player.ticks_to_respawn = RESPAWN end
  close(player, film)
  -- The seat went before the film did. The bench's script can't reach anyone who is in a film, so the body was left lying in
  -- the middle of the bench. Back to where they stood, as that script does it.
  local body = player.character
  if body and film.stood and not film.seat.valid and not player.vehicle and player.surface == film.home then
    local at = player.surface.find_non_colliding_position(body.name, film.stood, 8, 0.1)
    if at then player.teleport(at) end
  end
end

-- The bench may be gone.
local function check_seats()
  local state = storage.look_back
  for index, film in pairs(state and state.films or {}) do
    if not seat_holds(film.seat) then stop(game.get_player(index)) end
  end
end

local function start(player, guest)
  local scenes = journey.of(player.force)
  if not scenes[1] then return end
  local home, at, zoom, tick = player.surface, player.position, player.zoom, game.tick
  local length = math.max(SHORTEST, math.min(SCENE, math.floor(ALL / #scenes)))
  -- A cut takes the game one tick, so what follows it is one shorter.
  local points, elsewhere = {{position = at, zoom = zoom, transition_time = 0, time_to_wait = FADE}}, false
  for _, scene in ipairs(scenes) do
    local view = VIEWS[scene.dome and "dome" or scene.kind]
    scene.zoom = zoom_for(player, view.high)
    scene.from, scene.to = {x = scene.x + view.from[1], y = scene.y + view.from[2]}, {x = scene.x + view.to[1], y = scene.y + view.to[2]}
    if scene.surface == home then
      points[#points + 1] = {position = scene.from, zoom = scene.zoom * 0.94, transition_time = 0, time_to_wait = 0}
      points[#points + 1] = {position = scene.to, zoom = scene.zoom, transition_time = length - 1, time_to_wait = 0}
    else
      elsewhere = true
      points[#points + 1] = {position = at, zoom = zoom, transition_time = 0, time_to_wait = length}
    end
  end
  local tree = guest.tree.position
  points[#points + 1] = {position = {tree.x, tree.y - 2}, zoom = zoom_for(player, TREE_VIEW), transition_time = 0, time_to_wait = STAY}
  points[#points + 1] = {position = at, zoom = zoom, transition_time = RETURN, time_to_wait = 0}

  question(player, false)
  guest.asked, guest.seen = nil, true
  -- The bench draws its sitters in their colour, and a body without its player has none (scripts/timber-bench.lua).
  if player.character then player.character.color = player.color end
  player.set_controller{type = FILM, waypoints = points, start_position = at, start_zoom = zoom}
  if player.controller_type ~= FILM then return end -- another mod would not have it
  local first = tick + FADE
  local last = first + #scenes * length
  local film = {
    seat = guest.seat, zoom = zoom, home = home, scenes = scenes, length = length, first = first, last = last,
    ends = last + STAY + RETURN + 1, at = 0, parts = make_parts(player, elsewhere),
    stood = storage.bench_stood and storage.bench_stood[player.index],
  }
  storage.look_back.films[player.index] = film
  fit(player, film)
end

local function shade(film, dark)
  local step = math.floor(math.max(0, math.min(1, dark)) * SHADES + 0.5)
  if step == film.dark then return end
  film.dark = step
  film.parts.shade.visible = step > 0
  if step > 0 then film.parts.shade.sprite = KEY .. "-shade-" .. step end
end

local function enter(player, film, number)
  film.at = number
  dark_again(film)
  local scene, parts = film.scenes[number], film.parts
  if not scene then -- home again
    if parts.window then parts.window.visible = false end
    parts.title.caption, parts.hour.caption = {"solarpunk.look-back-home"}, ""
    return
  end
  scene.gone = not scene.surface.valid -- deleted since the film began: its time stays dark
  local away = not scene.gone and scene.surface ~= film.home
  if parts.window then
    if away then parts.window.surface_index = scene.surface.index end
    parts.window.visible = away
  end
  scene.away = away
  if scene.gone then
    parts.title.caption, parts.hour.caption = "", ""
    return
  end
  film.day = rendering.draw_light{sprite = DAY, scale = DAY_SCALE, target = {scene.x, scene.y}, surface = scene.surface, players = {player}, time_to_live = film.length}
  local text = "solarpunk.look-back-" .. (scene.rocket and "rocket" or scene.kind) .. (scene.first and "" or "-later")
  if scene.kind == "edge" then text = "solarpunk.look-back-edge" end
  parts.title.caption = {text, scene.name or scene.surface.planet and scene.surface.planet.prototype.localised_name or scene.surface.name}
  parts.hour.caption = scene.tick and {"solarpunk.look-back-hour", math.floor(scene.tick / 216000) + 1} or ""
end

local function play(index, film, tick)
  local player = game.get_player(index)
  if not player then
    storage.look_back.films[index] = nil
    return
  end
  if player.controller_type ~= FILM or tick > film.ends + 2 then return close(player, film) end
  if not (player.cutscene_character and seat_holds(film.seat) and film.parts.shade.valid) then return stop(player) end
  if tick <= film.first then
    local part = 1 - (film.first - tick) / FADE
    shade(film, part)
    return set_bars(player, film, part)
  end
  local number = math.min(math.floor((tick - film.first - 1) / film.length), #film.scenes) + 1
  if number ~= film.at then enter(player, film, number) end
  local scene, since = film.scenes[number], tick - film.first - 1 - (number - 1) * film.length
  if not scene then
    shade(film, 1 - (since - 1) / FADE)
    local left = film.ends - tick
    if left <= FADE then
      film.parts.words.visible, film.parts.skip.visible = false, false
      set_bars(player, film, math.max(0, left / FADE))
    end
    return
  end
  shade(film, scene.gone and 1 or math.max(1 - (since - 1) / FADE, 1 - (film.length - 1 - since) / FADE))
  if scene.away and scene.surface.valid then -- as the game moves its own camera: slow, quicker, slow
    local s = since / (film.length - 1)
    s = s * s * (3 - 2 * s)
    local window, from, to = film.parts.window, scene.from, scene.to
    window.position = {from.x + (to.x - from.x) * s, from.y + (to.y - from.y) * s}
    window.zoom = scene.zoom * (0.94 + 0.06 * s)
  end
end

-- Before it ---------------------------------------------------------------------------------------

-- Where the clock stands still or it is always day no dusk ever comes, so any time will do.
local function is_dusk(surface)
  if surface.always_day or surface.freeze_daytime then return true end
  local now = surface.daytime
  return now >= surface.dusk and now < surface.evening
end

local function look_at(index, guest)
  local state = storage.look_back
  if state.films[index] then return end
  local player = game.get_player(index)
  local stays = player and player.connected and guest.seat.valid and guest.tree.valid and player.physical_vehicle == guest.seat
  local dusk = stays and is_dusk(player.surface)
  if not dusk then guest.seen = nil end
  local ask = dusk and player.controller_type == BODY and not guest.nothing and not guest.seen
  if ask and not guest.asked and not journey.of(player.force)[1] then guest.nothing, ask = true, false end
  if player and (guest.asked or false) ~= ask then
    question(player, ask)
    guest.asked = ask or nil
  end
  if not stays then state.guests[index] = nil end
end

local function on_tick(event)
  local state = storage.look_back
  if not state then return end
  local tick = event.tick
  for index, film in pairs(state.films) do play(index, film, tick) end
  if tick % ASK_TICKS == 0 then
    for index, guest in pairs(state.guests) do look_at(index, guest) end
  end
  if not next(state.guests) and not next(state.films) then storage.look_back = nil end
end

local function sit(player)
  local seat = prototypes.entity[TREE] and player.vehicle
  if not (seat and seat.name == SEAT) then return end
  local trees = seat.surface.find_entities_filtered{name = TREE, position = seat.position, radius = UNDER}
  local tree = seat.surface.get_closest(seat.position, trees)
  if not tree then return end
  storage.look_back = storage.look_back or {guests = {}, films = {}}
  storage.look_back.guests[player.index] = {seat = seat, tree = tree}
end

local function press(player)
  local state = storage.look_back
  if not state then return end
  if state.films[player.index] then return stop(player) end
  local guest = state.guests[player.index]
  if guest and guest.asked and guest.seat.valid and guest.tree.valid and player.vehicle == guest.seat then start(player, guest) end
end

local function resize(event)
  local player, state = game.get_player(event.player_index), storage.look_back
  if not state then return end
  local film, guest = state.films[player.index], state.guests[player.index]
  if film then fit(player, film) elseif guest and guest.asked then question(player, true) end
end

lib.events =
{
  [defines.events.on_tick] = on_tick,
  [KEY] = function(event) press(game.get_player(event.player_index)) end,
  [defines.events.on_player_driving_changed_state] = function(event)
    local seat = event.entity
    if seat and seat.valid and seat.name == SEAT then sit(game.get_player(event.player_index)) end
  end,
  -- These two hear of it before the bench does, as control.lua lists this first: the film gives the body back, and then everyone is got up.
  [defines.events.on_object_destroyed] = check_seats,
  [defines.events.on_entity_damaged] = function(event)
    local state, hurt = storage.look_back, event.entity
    if not (state and next(state.films) and hurt.valid and (hurt.name == SEAT or bench_look.get(hurt))) then return end
    for index, film in pairs(state.films) do
      local seat = film.seat
      if seat.valid and seat.surface == hurt.surface and seat.position.x == hurt.position.x and seat.position.y == hurt.position.y then
        stop(game.get_player(index))
      end
    end
  end,
  [defines.events.on_pre_player_left_game] = function(event) stop(game.get_player(event.player_index)) end,
  [defines.events.on_player_display_resolution_changed] = resize,
  [defines.events.on_player_display_scale_changed] = resize,
}
local hurt = {{filter = "name", name = SEAT}}
for _, name in pairs(bench_look.entities) do hurt[#hurt + 1] = {filter = "name", name = name} end
lib.wants = {[defines.events.on_entity_damaged] = hurt}

lib.add_remote_interface = function()
  remote.add_interface("solarpunk-look-back", { -- for tests, which have no keyboard
    press = function(index) press(game.get_player(index)) end,
    journey = function(force) return journey.of(game.forces[force]) end,
    look_anew = journey.look_anew,
    state = function(index)
      local state = storage.look_back
      local guest, film = state and state.guests[index], state and state.films[index]
      return {watches = state ~= nil, asked = guest and guest.asked or false, film = film}
    end,
  })
end

return lib
