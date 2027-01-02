-- Beside the game's Bonuses window: what the researches add whose effects are done by a script. The game lists only effects that it knows
-- itself, so without this Hardy plants and Electric traction would be missing there. The lines are those of the technology screen, with the
-- sum of all levels in place of what one adds.
local garden = require("prototypes.base.planter-garden")
local clean_air_limit = require("scripts.clean-air")
local traction_of = require("scripts.solar-locomotive").traction_of

local WINDOW = "solarpunk-bonuses"
local LOCO = "solarpunk-solar-locomotive"

local function percent(multiplier) return string.format("%.0f%%", (multiplier - 1) * 100) end

-- What a force has so far, each {its technology's name, icon, lines}.
local BONUSES =
{
  function() -- the best team's levels hold for everyone: scripts/hardy-plants.lua
    local level = storage.hardy or 0
    if level == 0 then return end
    local more = string.format("%.0f", clean_air_limit() * garden.hardier * level)
    return {name = "solarpunk-hardy-plants", icon = "item/solarpunk-planter-box", lines = {{"solarpunk.hardy-plants-effect", more}}}
  end,
  function(force)
    local level = traction_of(force)
    if level == 0 then return end
    local charge = prototypes.item[LOCO .. "-charge-" .. level]
    return {name = "solarpunk-electric-traction", icon = "item/" .. LOCO, lines =
    {
      {"solarpunk.traction-acceleration", percent(charge.fuel_acceleration_multiplier)},
      {"solarpunk.traction-top-speed", percent(charge.fuel_top_speed_multiplier)},
    }}
  end,
}

local function close(player)
  local window = player.gui.relative[WINDOW]
  if window then window.destroy() end
end

local function open(player)
  close(player)
  local content
  for _, bonus in ipairs(BONUSES) do
    local one = bonus(player.force)
    if one then
      if not content then
        content = player.gui.relative.add
        {
          type = "frame",
          name = WINDOW,
          caption = {"item-group-name.solarpunk"},
          anchor = {gui = defines.relative_gui_type.bonus_gui, position = defines.relative_gui_position.right},
        }.add{type = "frame", direction = "vertical", style = "inside_shallow_frame_with_padding"}
      end
      local card = content.add{type = "flow", direction = "horizontal"}
      card.style.horizontal_spacing = 8
      card.style.bottom_margin = 8
      local icon = card.add{type = "sprite", sprite = one.icon, resize_to_sprite = false}
      icon.style.size = 32
      local texts = card.add{type = "flow", direction = "vertical"}
      texts.add{type = "label", caption = {"technology-name." .. one.name}, style = "semibold_label"}
      for _, line in ipairs(one.lines) do
        local label = texts.add{type = "label", caption = line}
        label.style.single_line = false
        label.style.maximal_width = 260
      end
    end
  end
end

local events = {}

events[defines.events.on_gui_opened] = function(event)
  if event.gui_type == defines.gui_type.bonus then open(game.get_player(event.player_index)) end
end

events[defines.events.on_gui_closed] = function(event)
  if event.gui_type == defines.gui_type.bonus then close(game.get_player(event.player_index)) end
end

-- A research that is done or undone while someone looks at the window: the game brings its own numbers up to date as well.
local function changed()
  for _, player in pairs(game.connected_players) do
    if player.opened_gui_type == defines.gui_type.bonus then open(player) end
  end
end
events[defines.events.on_research_finished] = changed
events[defines.events.on_research_reversed] = changed

return {events = events}
