-- Orchard trees: the years as a sapling, the crop and what shows of it, the pick of a kind, bees, copies, better trees, the trunk; and the fruit: eaten, digested, made
-- into nutrients.
return function(say, expect, lab_surface)
  local TREE, TRUNK, FRUIT = "solarpunk-orchard-tree", "solarpunk-orchard-tree-trunk", "solarpunk-fruit"
  local CROP_TICKS = 36000
  local S = {}
  local s

  local function put(name, x, y, more)
    local spec = {name = name, position = {x, y}, force = "player", raise_built = true}
    for key, value in pairs(more or {}) do spec[key] = value end
    return assert(s.create_entity(spec), name)
  end
  local function recipe(tree)
    local now = tree.get_recipe()
    return now and now.name:gsub("^solarpunk%-orchard%-", "") or "none"
  end
  -- What is laid over a tree: the end of the picture's name, without the number of the tree, or nothing.
  local function look(tree)
    local found
    for _, object in pairs(rendering.get_all_objects("solarpunk")) do
      if object.type == "sprite" and object.visible and object.target.entity == tree then
        expect(not found, "one picture over a tree", object.sprite)
        found = object.sprite:gsub("^solarpunk%-orchard%-tree%-", ""):gsub("%-%d$", "")
      end
    end
    return found
  end
  local function status(tree)
    local label = tree.custom_status and tree.custom_status.label
    return label and label[1]:gsub("^solarpunk%.orchard%-", ""), label and label[2]
  end
  local function shows(tree, what, kind, over, says)
    expect(recipe(tree) == kind, what, "recipe", recipe(tree), "want", kind)
    expect(look(tree) == over, what, "picture", look(tree), "want", over)
    expect(status(tree) == says, what, "status", status(tree), "want", says)
  end
  local function start(name)
    for _, technology in pairs({"solarpunk-orchard", "solarpunk-biogas", "solarpunk-fruit-nutrients"}) do
      local one = game.forces.player.technologies[technology]
      if one then one.researched = true end -- a machine does nothing with a recipe its team doesn't know
    end
    return lab_surface(name)
  end
  local function fruit(tree) return tree.get_item_count(FRUIT) end
  local function near(a, b, off) return math.abs(a - b) <= off end
  local function trunks(x, y) return s.find_entities_filtered{name = TRUNK, position = {x, y}} end
  local function player()
    local one = game.players[1]
    if one.controller_type == defines.controllers.cutscene then one.exit_cutscene() end -- the landing
    one.teleport({0, 30}, s)
    if not one.character then one.create_character() end
    return one
  end
  -- A tree past its first crop, picked empty, at a share of its next one.
  local function grown(x, y, progress)
    local tree = put(TREE, x, y)
    tree.crafting_progress = 0.9999
    return tree, function()
      tree.get_output_inventory().clear()
      tree.crafting_progress = progress or 0
    end
  end

  return
  {
    ["orchard"] =
    {
      function()
        s = start("orchard")
        local opens = {}
        for _, effect in pairs(prototypes.technology["solarpunk-orchard"].effects) do opens[effect.recipe] = true end
        expect(opens[TREE] and opens["solarpunk-orchard-apple"] and opens["solarpunk-orchard-orange"] and opens["solarpunk-orchard-pear"], "Orchard opens the tree and its kinds")
        if script.active_mods["space-age"] then
          local conditions = prototypes.entity[TREE].surface_conditions
          expect(conditions and conditions[1].min == 1000 and conditions[1].max == 1000, "Nauvis only", serpent.line(conditions))
        end
        S.alone = put(TREE, 0.5, 0.5)
        S.picked = put(TREE, 10.5, 0.5)
        put("burner-inserter", 10.5, 2.5, {direction = defines.direction.north}).insert{name = "coal", count = 5}
        S.chest = put("steel-chest", 10.5, 3.5)
        S.kinds = {}
        for i, kind in ipairs({"orange", "pear"}) do
          S.kinds[kind] = put(TREE, 20.5 + 4 * i, 0.5, {recipe = "solarpunk-orchard-" .. kind})
        end
        S.ways = {}
        for i = 1, 30 do
          local tree = put(TREE, 4 * i - 60.5, 40.5)
          S.ways[tree.direction] = true
        end
        expect(table_size(S.ways) == 3, "an orchard has three different trees", table_size(S.ways))
        shows(S.alone, "just planted", "apple-young", nil, "young")
        expect(select(2, status(S.alone)) == "10", "ten minutes to go", select(2, status(S.alone)))
        expect(recipe(S.kinds.pear) == "pear-young", "a tree from a blueprint of a grown one is a sapling too", recipe(S.kinds.pear))
        expect(#trunks(0.5, 0.5) == 1, "a trunk", #trunks(0.5, 0.5))
        -- Nothing is built under its crown. People walk there, but not through the trunk.
        expect(not s.can_place_entity{name = "wooden-chest", position = {1.5, 1.5}, force = "player"}, "no chest under it")
        expect(s.can_place_entity{name = "character", position = {1.6, 1.4}}, "one walks under it")
        expect(not s.can_place_entity{name = "character", position = {0.5, 0.5}}, "but not through the trunk")
        expect(s.can_place_entity{name = TREE, position = {3.5, 0.5}, force = "player"}, "the next one stands right beside it")
        return CROP_TICKS / 2 + 400
      end,
      function()
        shows(S.alone, "half-grown", "apple-young", "apple-young", "young")
        expect(look(S.kinds.pear) == "pear-young", "a half-grown pear", look(S.kinds.pear))
        expect(select(2, status(S.alone)) == "5", "five minutes to go", select(2, status(S.alone)))
        -- A player picks another kind for a young tree: it stays young and loses no time.
        S.alone.set_recipe("solarpunk-orchard-orange")
        return 200
      end,
      function()
        shows(S.alone, "an orange now", "orange-young", "orange-young", "young")
        expect(near(S.alone.crafting_progress, 0.5 + 600 / CROP_TICKS, 0.01), "and no time lost", S.alone.crafting_progress)
        return CROP_TICKS / 2 - 200
      end,
      function()
        shows(S.alone, "first crop", "orange", "orange-fruit-1", "without-bees")
        expect(fruit(S.alone) == 15, "15 fruit", fruit(S.alone))
        expect(near(S.alone.crafting_progress, 400 / CROP_TICKS, 0.01), "the next one is on its way", S.alone.crafting_progress)
        -- A grown tree can't be made young again, such as by pasting.
        S.kinds.pear.set_recipe("solarpunk-orchard-orange-young")
        return CROP_TICKS / 4
      end,
      function()
        expect(recipe(S.kinds.pear) == "orange", "a grown tree stays grown", recipe(S.kinds.pear))
        expect(S.chest.get_item_count(FRUIT) == 15, "the inserter has picked it", S.chest.get_item_count(FRUIT))
        shows(S.picked, "picked empty", "apple", "apple-blossom", "without-bees")
        return CROP_TICKS / 4
      end,
      function()
        shows(S.picked, "after the blossom", "apple", nil, "without-bees")
        return CROP_TICKS / 2
      end,
      function()
        shows(S.alone, "second crop", "orange", "orange-fruit-2", "without-bees")
        expect(fruit(S.alone) == 30, "30 fruit", fruit(S.alone))
        return CROP_TICKS * 2
      end,
      function()
        shows(S.alone, "full", "orange", "orange-fruit-3", "full")
        expect(fruit(S.alone) == 45, "45 fruit, and no more", fruit(S.alone))
        expect(S.chest.get_item_count(FRUIT) > 45, "the fourth crop is on its way to the chest", S.chest.get_item_count(FRUIT))
        -- A player takes the fruit off: it shows at once.
        S.alone.get_output_inventory().clear()
        script.raise_event(defines.events.on_player_fast_transferred, {player_index = 1, entity = S.alone, from_player = false, is_split = false})
        expect(look(S.alone) ~= "orange-fruit-3", "picked by hand", look(S.alone))
        -- Mined: the trunk and the picture go with it. The next tree there is young.
        S.alone.destroy()
        return 5
      end,
      function()
        expect(#trunks(0.5, 0.5) == 0, "no trunk left", #trunks(0.5, 0.5))
        S.again = put(TREE, 0.5, 0.5)
        shows(S.again, "planted anew", "apple-young", nil, "young")
        -- Felled at the trunk.
        trunks(0.5, 0.5)[1].die()
        return 5
      end,
      function()
        expect(not S.again.valid, "a tree without its trunk falls")
        expect(s.count_entities_filtered{name = "tree-01-stump", position = {0.5, 0.5}, radius = 1} == 1, "and leaves a stump")
        return 200
      end,
    },

    ["orchard-bees"] =
    {
      function()
        s = start("orchard-bees")
        s.request_to_generate_chunks({0, 0}, 9)
        s.force_generate_chunk_requests()
        s.show_clouds = false
        remote.call("solarpunk-gardens", "set_growth_speed", 0)
        S.tree, S.pick = grown(0.5, 0.5)
        S.far, S.pick_far = grown(40.5, 0.5)
        S.hive = put("solarpunk-beehive", 10, 0)
        S.hive.insert{name = "solarpunk-beeswax", count = 1}
        return 700
      end,
      function()
        expect(S.hive.custom_status.label[1] == "solarpunk.beehive-empty", "no swarm without blossom", S.hive.custom_status.label[1])
        S.pick() S.pick_far()
        return 800
      end,
      function()
        expect(look(S.tree) == "apple-blossom", "in blossom", look(S.tree))
        expect(S.hive.custom_status.label[1] == "solarpunk.beehive-swarm-lured", "one tree in blossom draws a swarm", S.hive.custom_status.label[1])
        return 3000
      end,
      function()
        expect(S.hive.custom_status.label[1] == "solarpunk.beehive-foraging", "the bees moved in", S.hive.custom_status.label[1])
        expect(status(S.tree) == "with-bees", "and call on the tree", status(S.tree))
        expect(near(S.tree.productivity_bonus, 1, 0.001), "twice the fruit", S.tree.productivity_bonus)
        expect(status(S.far) == "without-bees" and S.far.productivity_bonus == 0, "not on one out of reach", status(S.far), S.far.productivity_bonus)
        -- A neighbour, and a machine of the game's beside it, get nothing from this tree's bees.
        S.machine = put("assembling-machine-2", 3.5, 0.5, {recipe = "copper-cable"})
        S.tree.crafting_progress, S.tree.bonus_progress = 0, 0
        S.far.crafting_progress = 0
        return CROP_TICKS + 400
      end,
      function()
        expect(S.machine.productivity_bonus == 0, "the bees stay with their tree", S.machine.productivity_bonus)
        expect(fruit(S.tree) == 30, "30 fruit with bees", fruit(S.tree))
        expect(look(S.tree) == "apple-fruit-2", "and it shows", look(S.tree))
        expect(fruit(S.far) == 15, "15 without", fruit(S.far))
        -- The trunk is set up anew: the bees are still there.
        S.tree.rotate{raise_event = true}
        return 200
      end,
      function()
        expect(#trunks(0.5, 0.5) == 1, "one trunk after a turn", #trunks(0.5, 0.5))
        expect(near(S.tree.productivity_bonus, 1, 0.001), "a turned tree keeps its bees", S.tree.productivity_bonus)
        S.hive.destroy()
        return CROP_TICKS + 400
      end,
      function()
        expect(status(S.tree) ~= "with-bees" and S.tree.productivity_bonus == 0, "without a hive they stay away after a crop", status(S.tree), S.tree.productivity_bonus)
        return 1
      end,
    },

    ["orchard-copies"] =
    {
      function()
        s = start("orchard-copies")
        S.tree = grown(0.5, 0.5)
        S.young = put(TREE, 10.5, 0.5)
        S.young.crafting_progress = 0.7
        S.better, S.pick = grown(20.5, 0.5)
        return 200
      end,
      function()
        expect(recipe(S.tree) == "apple", "grown", recipe(S.tree))
        S.tree.crafting_progress = 0.5
        -- Land that another mod copies, trees and all.
        s.clone_area{source_area = {{-3, -3}, {13, 4}}, destination_area = {{-3, 27}, {13, 34}}}
        S.copy, S.young_copy = s.find_entity(TREE, {0.5, 30.5}), s.find_entity(TREE, {10.5, 30.5})
        -- A blueprint of a grown tree.
        local inventory = game.create_inventory(1)
        inventory[1].set_stack{name = "blueprint"}
        inventory[1].create_blueprint{surface = s, force = "player", area = {{-1, -1}, {2, 2}}}
        local entities = inventory[1].get_blueprint_entities()
        expect(entities and #entities == 1 and entities[1].name == TREE and entities[1].recipe == "solarpunk-orchard-apple", "a blueprint holds the tree alone, with its kind",
          serpent.line(entities))
        local ghost = inventory[1].build_blueprint{surface = s, force = "player", position = {40.5, 0.5}}[1]
        local _, tree = ghost.revive{raise_revive = true}
        S.built = tree
        inventory.destroy()
        -- Another mod moves a tree.
        S.tree.teleport({0.5, -19.5})
        script.raise_event(defines.events.script_raised_teleported, {entity = S.tree, old_position = {0.5, 0.5}, old_surface_index = s.index})
        -- A player puts a better one over a grown one.
        S.better.set_recipe("solarpunk-orchard-pear")
        return 200
      end,
      function()
        expect(#trunks(0.5, 0.5) == 0 and #trunks(0.5, -19.5) == 1, "a moved tree takes its trunk along", #trunks(0.5, 0.5), #trunks(0.5, -19.5))
        expect(look(S.tree) == "apple-fruit-1", "and its fruit", look(S.tree))
        expect(recipe(S.copy) == "apple" and near(S.copy.crafting_progress, 0.5, 0.02), "a copied tree is as old as the first", recipe(S.copy), S.copy.crafting_progress)
        expect(fruit(S.copy) == 15 and look(S.copy) == "apple-fruit-1", "with its fruit", fruit(S.copy), look(S.copy))
        expect(#trunks(0.5, 30.5) == 1, "and one trunk", #trunks(0.5, 30.5))
        shows(S.young_copy, "a copied sapling", "apple-young", "apple-young", "young")
        expect(recipe(S.built) == "apple-young", "a tree from a blueprint starts out young", recipe(S.built))
        expect(recipe(S.better) == "pear", "a pear", recipe(S.better))
        if not script.feature_flags.quality then return 1 end
        S.better.crafting_progress = 0.6
        S.better.get_output_inventory().insert{name = FRUIT, count = 15}
        local one = player()
        one.teleport({20.5, 6}, s)
        one.cursor_stack.set_stack{name = TREE, count = 1, quality = "legendary"}
        expect(one.can_build_from_cursor{position = {20.5, 0.5}}, "a better tree goes over the old one")
        one.build_from_cursor{position = {20.5, 0.5}}
        one.clear_cursor()
        local now = s.find_entity(TREE, {20.5, 0.5}) or s.find_entity({name = TREE, quality = "legendary"}, {20.5, 0.5})
        expect(now and now.quality.name == "legendary", "a legendary tree", now and now.quality.name)
        expect(now and recipe(now) == "pear" and near(now.crafting_progress, 0.6, 0.01), "goes on where the old one was", now and recipe(now), now and now.crafting_progress)
        expect(now and fruit(now) == 15, "with its fruit", now and fruit(now))
        expect(#trunks(20.5, 0.5) == 1, "on one trunk", #trunks(20.5, 0.5))
        expect(near(now.crafting_speed, 2.5, 0.001), "and grows faster", now.crafting_speed)
        return 1
      end,
    },

    ["orchard-fruit"] =
    {
      function()
        s = start("orchard-fruit")
        local one = player()
        S.before = one.character_crafting_speed_modifier
        one.cursor_stack.set_stack{name = FRUIT, count = 3}
        one.use_from_cursor(one.position)
        return 30
      end,
      function()
        local one = game.players[1]
        expect(one.cursor_stack.valid_for_read and one.cursor_stack.count == 2, "one eaten", one.cursor_stack.valid_for_read and one.cursor_stack.count)
        expect(near(one.character_crafting_speed_modifier, S.before + 0.5, 1e-6), "hands craft faster", one.character_crafting_speed_modifier)
        local picture = one.gui.top["solarpunk-fruit-eaten"]
        expect(picture and picture.number == 10, "and the screen says for how long", picture and picture.number)
        return 18000
      end,
      function()
        local one = game.players[1]
        one.use_from_cursor(one.position)
        return 60
      end,
      function()
        local one = game.players[1]
        expect(near(one.character_crafting_speed_modifier, S.before + 0.5, 1e-6), "a second one adds nothing", one.character_crafting_speed_modifier)
        local picture = one.gui.top["solarpunk-fruit-eaten"]
        expect(picture and picture.number == 10, "but starts the time anew", picture and picture.number)
        return 36100
      end,
      function()
        local one = game.players[1]
        expect(near(one.character_crafting_speed_modifier, S.before, 1e-6), "then it is over", one.character_crafting_speed_modifier)
        expect(not one.gui.top["solarpunk-fruit-eaten"], "on the screen too")
        -- The next one, and a death: the new life starts without it, and nothing is taken from it later.
        one.use_from_cursor(one.position)
        return 60
      end,
      function()
        local one = game.players[1]
        expect(near(one.character_crafting_speed_modifier, S.before + 0.5, 1e-6), "a third one works again", one.character_crafting_speed_modifier)
        one.character.destroy()
        one.create_character()
        return 120
      end,
      function()
        local one = game.players[1]
        expect(near(one.character_crafting_speed_modifier, 0, 1e-6), "gone with the old life", one.character_crafting_speed_modifier)
        expect(not one.gui.top["solarpunk-fruit-eaten"], "from the screen too")
        -- Fruit in the machines.
        put("electric-energy-interface", 0, 0)
        put("substation", 4, 0)
        S.digester = put("solarpunk-biogas-digester", 9, 0)
        S.digester.insert{name = FRUIT, count = 50}
        if script.active_mods["space-age"] then
          S.assembler = put("assembling-machine-1", 3.5, 4.5, {recipe = "solarpunk-nutrients-from-fruit"})
          S.assembler.insert{name = FRUIT, count = 2, spoil_percent = 0.9} -- old, but not rotten
          S.chamber = put("biochamber", 7.5, 4.5, {recipe = "solarpunk-nutrients-from-fruit"})
          S.chamber.insert{name = FRUIT, count = 2}
          S.chamber.insert{name = "nutrients", count = 1}
          -- Fruit of which a thousandth of its time is left, 864 ticks: on a tree, in a chest, and in two machines that wait for power. One of these has an
          -- inserter that takes spoilage out.
          expect(prototypes.item[FRUIT].get_spoil_ticks() == 4 * 3600 * 60, "fruit keeps four hours", prototypes.item[FRUIT].get_spoil_ticks())
          S.tree, S.ripe = grown(-20.5, 0.5, 0.5)
          S.chest = put("steel-chest", -24.5, 0.5)
          S.waits = {}
          for i = 1, 2 do
            S.waits[i] = put("assembling-machine-1", -40.5, 10 * i + 0.5, {recipe = "solarpunk-nutrients-from-fruit"})
            S.waits[i].insert{name = FRUIT, count = 2, spoil_percent = 0.999}
          end
          put("inserter", -38.5, 10.5, {direction = defines.direction.west}).set_filter(1, "spoilage")
          S.rot = put("steel-chest", -37.5, 10.5)
          local needs = {}
          for _, pack in pairs(prototypes.technology["solarpunk-fruit-nutrients"].research_unit_ingredients) do needs[pack.name] = true end
          expect(needs["agricultural-science-pack"] and needs["space-science-pack"], "the recipe takes Gleba's science", serpent.line(needs))
        else
          expect(prototypes.item[FRUIT].get_spoil_ticks() == 0, "without Space Age nothing spoils")
        end
        return 400
      end,
      function()
        expect(S.digester.products_finished >= 3, "a digester takes fruit", S.digester.products_finished)
        expect(S.digester.get_recipe() and S.digester.get_recipe().name == "solarpunk-biogas-from-solarpunk-fruit", "by its recipe")
        if S.assembler then
          expect(S.assembler.get_output_inventory().get_item_count("nutrients") == 2, "a nutrient from a fruit", S.assembler.get_output_inventory().get_item_count("nutrients"))
          expect(S.chamber.get_output_inventory().get_item_count("nutrients") == 3, "half as many again in a biochamber", S.chamber.get_output_inventory().get_item_count("nutrients"))
          local made = S.assembler.get_output_inventory()[1]
          expect(made.spoil_percent < 0.1, "old fruit makes fresh nutrients", made.spoil_percent) -- six seconds of five minutes are 0.02
          S.ripe()
          S.tree.get_output_inventory().insert{name = FRUIT, count = 15, spoil_percent = 0.999}
          S.chest.insert{name = FRUIT, count = 15, spoil_percent = 0.999}
        end
        return 1000
      end,
      function()
        if not S.tree then return 1 end
        expect(fruit(S.tree) == 15 and S.tree.get_output_inventory()[1].spoil_percent < 0.001, "fruit on a tree stays fresh", fruit(S.tree), S.tree.get_output_inventory()[1].spoil_percent)
        expect(S.chest.get_item_count(FRUIT) == 0 and S.chest.get_item_count("spoilage") == 15, "fruit in a chest doesn't", serpent.line(S.chest.get_inventory(1).get_contents()))
        put("electric-energy-interface", -44, 16)
        put("substation", -38, 16)
        for i = 1, 2 do S.waits[i].insert{name = FRUIT, count = 2} end
        return 600
      end,
      function()
        if not S.tree then return 1 end
        expect(S.waits[1].products_finished == 2 and S.rot.get_item_count("spoilage") == 2, "rotten fruit is taken out, and the machine goes on", S.waits[1].products_finished, S.rot.get_item_count("spoilage"))
        expect(S.waits[2].products_finished == 0, "without that inserter it stands still, as the texts say", S.waits[2].products_finished)
        return 1
      end,
    },
  }
end
