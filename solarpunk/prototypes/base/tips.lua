-- The section "Solarpunk" in the game's Tips and tricks window: a title page, and the other pages under it.
--
-- They are in the list from the start, and the game never suggests them: without a trigger there is no
-- notification. A page can't follow map settings or the other mods, so the texts must hold in every setup.
-- The scenes run the mod's own scripts, sped up through their remote interfaces, so they show the real thing.

local pages =
{
  {name = "solarpunk", is_title = true},
  {name = "solarpunk-first-garden", tag = "[item=solarpunk-planter-box]", scene = "first-garden"},
  {name = "solarpunk-gardens-in-bloom", tag = "[item=solarpunk-flower-carpet]"},
  {name = "solarpunk-living-land", tag = "[item=solarpunk-garden-grass]", scene = "living-land"},
  {name = "solarpunk-greening-the-desert", tag = "[item=solarpunk-soil-sprayer]"},
  {name = "solarpunk-trees-in-blueprints", tag = "[item=solarpunk-sapling]", scene = "trees-in-blueprints"},
  {name = "solarpunk-charging-trains", tag = "[item=solarpunk-charging-post]", scene = "charging-trains"},
}

data:extend({{type = "tips-and-tricks-item-category", name = "solarpunk", order = "n-[solarpunk]"}}) -- after the game's own

for i, page in ipairs(pages) do
  data:extend({{
    type = "tips-and-tricks-item",
    name = page.name,
    tag = page.tag,
    category = "solarpunk",
    order = string.char(96 + i), -- a, b, c
    is_title = page.is_title,
    indent = page.is_title and 0 or 1,
    starting_status = "unlocked",
    simulation = page.scene and
    {
      mods = {"solarpunk"},
      init_file = "__solarpunk__/prototypes/base/tips-" .. page.scene .. ".lua",
    } or nil,
  }})
end
