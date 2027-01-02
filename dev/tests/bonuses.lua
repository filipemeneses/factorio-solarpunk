-- Beside the game's Bonuses window: the researches whose effects are done by a script, with the sum of their levels. The window is opened
-- for real, so this also finds out if the game stops telling the mod about it.
return function(say, expect)
  local HARDY, TRACTION = "solarpunk-hardy-plants-", "solarpunk-electric-traction-"
  local player, force

  local function window() return player.gui.relative["solarpunk-bonuses"] end
  -- Every line it shows: the key of a text, and its number.
  local function lines()
    local found = {}
    local function look(element)
      if element.type == "label" then found[element.caption[1]] = element.caption[2] or true end
      for _, child in pairs(element.children) do look(child) end
    end
    if window() then look(window()) end
    return found
  end
  local function opened()
    player.opened = defines.gui_type.bonus
    expect(player.opened_gui_type == defines.gui_type.bonus, "the Bonuses window is open", player.opened_gui_type)
  end

  return {["bonuses"] = {
    function()
      player, force = game.players[1], game.forces.player
      player.force = force
      opened()
      return 2
    end,
    function()
      expect(not window(), "nothing beside it before any research")
      player.opened = nil
      force.technologies[HARDY .. 1].researched = true
      opened()
      return 2
    end,
    function()
      local shown = lines()
      expect(shown["solarpunk.hardy-plants-effect"] == "30", "one level of Hardy plants", shown["solarpunk.hardy-plants-effect"])
      expect(not shown["solarpunk.traction-top-speed"], "and no traction yet")
      player.opened = nil
      return 2
    end,
    function()
      expect(not window(), "it closes with the game's window")
      force.technologies[HARDY .. 4].level = 6 -- two levels of the endless one
      for level = 2, 3 do force.technologies[HARDY .. level].researched = true end
      for level = 1, 2 do force.technologies[TRACTION .. level].researched = true end
      opened()
      return 2
    end,
    function()
      local shown = lines()
      expect(shown["solarpunk.hardy-plants-effect"] == "150", "five levels of Hardy plants", shown["solarpunk.hardy-plants-effect"])
      expect(shown["solarpunk.traction-acceleration"] == "50%" and shown["solarpunk.traction-top-speed"] == "10%", "two levels of traction",
        shown["solarpunk.traction-acceleration"], shown["solarpunk.traction-top-speed"])

      -- While it is open.
      force.technologies[TRACTION .. 3].researched = true
      expect(lines()["solarpunk.traction-acceleration"] == "100%", "a research that is finished meanwhile shows at once", lines()["solarpunk.traction-acceleration"])
      force.technologies[HARDY .. 3].researched = false
      expect(lines()["solarpunk.hardy-plants-effect"] == "120", "and one that is lost too", lines()["solarpunk.hardy-plants-effect"])
      player.opened = nil
    end,
  }}
end
