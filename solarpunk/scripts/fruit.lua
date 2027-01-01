-- What a fruit does for whoever eats it: hands that craft FASTER for TICKS. Another one starts the time anew and adds nothing. A picture of the fruit in the
-- corner of the screen counts the minutes. It ends with the life of the character that ate.
--
-- storage.fruit = {[player's index] = {character, till, away = true once the player left the game meanwhile}}

local own_turn = require("scripts.own-turn")

local FRUIT, BAR = "solarpunk-fruit", "solarpunk-fruit-eaten"
local FASTER, TICKS = 0.5, 10 * 3600 -- as its tooltip says (prototypes/base/orchard.lua)

local function erase(player)
  local picture = player.gui.top[BAR]
  if picture then picture.destroy() end
end

local function show(player, meal)
  local minutes = math.max(1, math.ceil((meal.till - game.tick) / 3600))
  local picture = player.gui.top[BAR]
  if picture and picture.number == minutes then return end
  picture = picture or player.gui.top.add{type = "sprite-button", name = BAR, style = "slot_button", sprite = "item/" .. FRUIT}
  picture.number = minutes
  picture.tooltip = {"solarpunk.fruit-working", tostring(FASTER * 100), tostring(minutes)}
end

local function slow_down(character)
  local now = character.character_crafting_speed_modifier
  if now >= FASTER then character.character_crafting_speed_modifier = now - FASTER end -- unless another mod has set it to something of its own
end

-- Returns whether it goes on.
local function goes_on(player, meal)
  if not meal.character.valid then
    if not player.connected then return true end
    -- Back in the game with the same hands, or dead since.
    local character = meal.away and player.character
    if not (character and character.character_crafting_speed_modifier >= FASTER) then return false end
    meal.character = character
  end
  meal.away = not player.connected or nil
  if game.tick < meal.till then return true end
  slow_down(meal.character)
  return false
end

local lib = {events = {
  [defines.events.on_player_used_capsule] = function(event)
    if event.item.name ~= FRUIT then return end
    local player = game.get_player(event.player_index)
    local character = player.character
    if not character then return end
    storage.fruit = storage.fruit or {}
    local meal = storage.fruit[player.index]
    if not (meal and meal.character == character) then
      meal = {character = character}
      storage.fruit[player.index] = meal
      character.character_crafting_speed_modifier = character.character_crafting_speed_modifier + FASTER
    end
    meal.till = event.tick + TICKS
    show(player, meal)
  end,
  [defines.events.on_player_removed] = function(event)
    if storage.fruit then storage.fruit[event.player_index] = nil end
  end,
}}

lib.on_nth_tick = own_turn.add(60, 41, function()
  if not (storage.fruit and next(storage.fruit)) then return end
  for index, meal in pairs(storage.fruit) do
    local player = game.get_player(index)
    if goes_on(player, meal) then
      show(player, meal)
    else
      storage.fruit[index] = nil
      erase(player)
    end
  end
end)

return lib
