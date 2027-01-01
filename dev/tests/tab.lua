-- The Solarpunk tab (prototypes/tab-list.lua): everything of ours that a menu or a list shows is in it, in the order of the list, and nothing of anyone else's.
-- A new item without its line in the list fails here.

local rows = require("__solarpunk__/prototypes/tab-list")
local GROUP = "solarpunk"

return function(say, expect)
  return {tab = {
    function()
      local place, all = {}, script.active_mods["space-age"] and not script.active_mods["Krastorio2"]
      for i, row in ipairs(rows) do
        for k = 2, #row do
          local name = "solarpunk-" .. row[k]
          expect(not place[name], name, "is in the list once")
          place[name] = {row = GROUP .. "-" .. row[1], at = i * 100 + k}
          expect(not all or prototypes.item[name] or prototypes.recipe[name], name, "is in the list but not in the game")
        end
      end

      local function check(kind, things, skip)
        local shown, count = {}, 0
        for name, thing in pairs(things) do
          local ours = name:find("^solarpunk%-") and not name:find("^solarpunk%-tests%-") or name:find("^empty%-solarpunk%-")
          if not ours then expect(thing.group.name ~= GROUP, kind, name, "is not ours but in our tab")
          elseif not (thing.hidden or name:find("%-barrel$") or skip and skip(thing)) then
            count = count + 1
            local at = place[name]
            expect(thing.group.name == GROUP, kind, name, "is in the tab", thing.group.name)
            expect(kind == "entity" or at and thing.subgroup.name == at.row, kind, name, "is in the row of the list", thing.subgroup.name)
            shown[#shown + 1] = thing
          end
        end
        if kind ~= "entity" then -- the game sorts by these in turn
          table.sort(shown, function(a, b)
            if a.subgroup.name ~= b.subgroup.name then return a.subgroup.order < b.subgroup.order end
            return a.order < b.order
          end)
          for i = 2, #shown do
            local a, b = place[shown[i - 1].name], place[shown[i].name]
            expect(a and b and a.at < b.at, shown[i - 1].name, "comes before", shown[i].name)
          end
        end
        say(count, "in the tab, kind:", kind)
        return count
      end
      expect(check("item", prototypes.item) > 60, "the items are there")
      expect(check("recipe", prototypes.recipe) > 60, "and the recipes")
      -- What the planners list: each building stands where its item does.
      check("entity", prototypes.entity, function(entity) return not (entity.items_to_place_this and entity.items_to_place_this[1]) end)

      local group, before, after = prototypes.item_group[GROUP], prototypes.item_group["combat"], prototypes.item_group["fluids"]
      expect(before.order < group.order and group.order < after.order, "the tab stands after the game's for things to build", before.order, group.order, after.order)
      return 1
    end,
  }}
end
