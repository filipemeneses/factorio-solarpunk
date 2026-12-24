-- Gives the achievements (prototypes/base/achievements.lua) to players. The feature where something happens calls
-- `player`, `force` or `everyone`, as often as it likes: each player gets each achievement once.
--
-- The game gives an achievement only to someone who is playing, so whoever is away gets theirs when they are back.
-- One who joins after a first can still earn it with the next.

local GIVE_TICKS = 103 -- no other feature's

-- storage.achievements = {given = {[name] = {[player index] = true}}, owed = the same, looked_back = true}
local function state()
  storage.achievements = storage.achievements or {given = {}, owed = {}}
  return storage.achievements
end

local function earn(name, index)
  local all = state()
  local given = all.given[name]
  if not given then
    given = {}
    all.given[name] = given
  end
  if given[index] then return end
  given[index] = true
  all.owed[name] = all.owed[name] or {}
  all.owed[name][index] = true
end

local lib = {}

function lib.player(name, player) earn(name, player.index) end

function lib.force(name, force)
  for _, player in pairs(force.players) do earn(name, player.index) end
end

function lib.everyone(name)
  for index in pairs(game.players) do earn(name, index) end
end

local function give()
  local owed = storage.achievements and storage.achievements.owed
  if not (owed and next(owed)) then return end
  for name, players in pairs(owed) do
    for index in pairs(players) do
      local player = game.get_player(index)
      if not player then
        players[index] = nil
      elseif player.connected then
        players[index] = nil
        if prototypes.achievement[name] then player.unlock_achievement(name) end -- another mod may have removed it
      end
    end
    if not next(players) then owed[name] = nil end
  end
end

-- Once, in a save from before there were achievements: what its players have done already counts.
local function look_back()
  local all = state()
  if all.looked_back then return end
  all.looked_back = true
  for _, record in pairs(storage.beehives and storage.beehives.list or {}) do
    if record.settled and record.hive.valid then lib.force("solarpunk-moving-in", record.hive.force) end
  end
  for index, pet in pairs(storage.pets or {}) do
    local player = pet.claimed and type(index) == "number" and game.get_player(index)
    if player then lib.player("solarpunk-who-adopted-whom", player) end
  end
  for _, surface in pairs(game.surfaces) do -- nobody can craft a flower carpet, so one that lies there has grown
    if surface.count_tiles_filtered{name = "solarpunk-flower-carpet", limit = 1} > 0 then
      return lib.everyone("solarpunk-in-full-bloom")
    end
  end
end

lib.on_init = look_back
lib.on_configuration_changed = look_back
lib.events = {[defines.events.on_player_removed] = function(event)
  for _, players in pairs(state().given) do players[event.player_index] = nil end -- the game gives the number to someone else
end}
lib.on_nth_tick = {[GIVE_TICKS] = give}

return lib
