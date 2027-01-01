-- What a technology of the mod unlocks can be made with it and what comes before it, and with what had to be made for it.
-- Nothing that is there from the start waits for research.

return function(say, expect)
  -- Mined, pumped, grown or gathered without a recipe.
  local FOUND = {"iron-ore", "copper-ore", "stone", "coal", "wood", "water", "crude-oil", "raw-fish", "steam", "spoilage",
    "solarpunk-garden-grass", "solarpunk-honey", "solarpunk-beeswax",
    "scrap", "yumako", "jellynut", "pentapod-egg", "carbonic-asteroid-chunk", "tungsten-ore", "calcite", "lava", -- from Fulgora, Gleba, space and Vulcanus
    "ammoniacal-solution", "lithium-brine", "fluorine", -- from Aquilo
    "promethium-asteroid-chunk", "biter-egg", "space-science-pack"} -- from past the edge, a captive nest and, without Space Age, a satellite

  local function missing(force, recipe, made)
    local have, more = {[made or ""] = true}, true
    if recipe.name:find("^solarpunk%-retrofit%-") then -- the machine it rebuilds is one the player has outgrown, whenever that is
      for _, i in pairs(recipe.ingredients) do have[i.name] = i.type == "item" and prototypes.item[i.name].place_result ~= nil or nil end
    end
    for _, name in pairs(FOUND) do have[name] = true end
    -- A digester lists all it takes, as it does honey, whether or not there are trees to pick it from yet.
    if recipe.name == "solarpunk-biogas-from-solarpunk-fruit" then have["solarpunk-fruit"] = true end
    local function lacks(r)
      for _, i in pairs(r.ingredients) do if not have[i.name] then return i.name end end
    end
    while more do
      more = false
      for _, r in pairs(force.recipes) do
        if r.enabled and not r.hidden and not lacks(r) then
          for _, p in pairs(r.products) do if not have[p.name] then have[p.name], more = true, true end end
        end
      end
    end
    return lacks(recipe)
  end

  return {unlocks = {
    function()
      local force = game.create_force("unlocks")
      local count = 0
      for name, recipe in pairs(force.recipes) do
        if recipe.enabled and not recipe.hidden and name:find("^solarpunk%-") then
          count = count + 1
          expect(not missing(force, recipe), name, "is there from the start but needs", missing(force, recipe))
        end
      end
      say(count, "recipes from the start")

      local function research(technology)
        for _, p in pairs(technology.prerequisites) do if not p.researched then research(p) end end
        technology.researched = true
      end
      for name, technology in pairs(force.technologies) do
        local ours = {}
        for _, effect in pairs(technology.prototype.effects) do
          local recipe = effect.type == "unlock-recipe" and effect.recipe
          if recipe and recipe:find("^solarpunk%-") and not recipe:find("%-barrel$") and not recipe:find("%-recycling$") then ours[#ours + 1] = recipe end
        end
        if ours[1] then
          for _, t in pairs(force.technologies) do t.researched = false end
          research(technology)
          local trigger = technology.prototype.research_trigger
          local made = trigger and trigger.type == "craft-item" and (type(trigger.item) == "table" and trigger.item.name or trigger.item)
          for _, recipe in pairs(ours) do
            local lack = force.recipes[recipe].enabled and missing(force, force.recipes[recipe], made)
            expect(not lack, recipe, "comes with", name, "but needs", lack)
            count = count + 1
          end
        end
      end
      say(count, "recipes in all")

      -- A bomb's trees give about 30 wood, so it must not be much cheaper than Space Age's seeds.
      local wood = 0
      for _, i in pairs(prototypes.recipe["solarpunk-seed-bomb"].ingredients) do
        wood = wood + (i.name == "wood" and i.amount or i.name == "tree-seed" and 2 * i.amount or 0)
      end
      expect(wood == 10, "a seed bomb costs 10 wood, or as much in seeds:", wood)

      -- With all of it researched, everything of the mod can be picked for an inserter's filter or a logistic request.
      -- What no recipe makes needs the flag "always-show".
      force.research_all_technologies(true)
      local items = 0
      for name, item in pairs(prototypes.item) do
        if name:find("^solarpunk%-") and not name:find("^solarpunk%-tests%-") and not item.hidden then
          items = items + 1
          expect(force.is_visible{type = "item", name = name}, name, "is missing from the game's lists of items")
        end
      end
      say(items, "items in the lists")
      return 1
    end,
  }}
end
