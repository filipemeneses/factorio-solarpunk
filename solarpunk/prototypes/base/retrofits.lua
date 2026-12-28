-- What the retrofit workbench makes: ours, out of a machine you have outgrown.
--
-- One rule for all the numbers: the old machine takes the place of the parts it is made of, and the rest is paid as in the
-- normal recipe. So an old machine is worth as much as its parts, and nobody saves metal by making a new one for the bench.
-- Only the stone furnace counts for a little more than it is made of: its 5 stone stand for 5 of the 10 bricks, which take 10 stone
-- and a furnace's time. So a kiln made of a new furnace costs 0.86 of a normal one; without the other 5 bricks it was 0.56.
-- That closes no loop: a recycled kiln gives 2.5 bricks.

local function retrofit(made, old, parts, suffix)
  local plain = data.raw["recipe"][made]
  local product, machine = data.raw["item"][made], data.raw["item"][old]
  local ingredients = {{type = "item", name = old, amount = 1}}
  for _, part in ipairs(parts) do ingredients[#ingredients + 1] = {type = "item", name = part[1], amount = part[2]} end
  data:extend({{
    type = "recipe",
    name = made:gsub("^solarpunk%-", "solarpunk-retrofit-") .. (suffix or ""),
    icons =
    {
      {icon = product.icon, icon_size = product.icon_size},
      {icon = machine.icon, icon_size = machine.icon_size, scale = 0.25, shift = {-8, 8}, draw_background = true}, -- what it was
    },
    subgroup = product.subgroup,
    order = product.order .. "-r[retrofit]" .. (suffix or ""),
    categories = {"solarpunk-retrofitting"},
    enabled = false, -- opened by a step: prototypes/steps.lua
    energy_required = plain.energy_required,
    ingredients = ingredients,
    results = {{type = "item", name = made, amount = 1}},
    -- The recycler names a recipe after what it takes apart, so this one would replace the normal one's: every solar furnace
    -- would give back a quarter of an electric furnace, circuits and all.
    auto_recycle = false,
    allow_decomposition = false, -- "Total raw" counts the normal recipe
  }})
end

retrofit("solarpunk-solar-kiln", "stone-furnace", -- its stones, for 5 of the 10 bricks
  {{"stone-brick", 5}, {"iron-plate", 5}, {"copper-plate", 5}, {"iron-gear-wheel", 2}})
retrofit("solarpunk-solar-furnace", "steel-furnace", -- 6 of the 10 steel, and the lining
  {{"steel-plate", 4}, {"copper-plate", 10}, {"iron-gear-wheel", 5}}, "-from-steel-furnace")
retrofit("solarpunk-solar-furnace", "electric-furnace", -- all of the steel, and the lining
  {{"copper-plate", 10}, {"iron-gear-wheel", 5}}, "-from-electric-furnace")
retrofit("solarpunk-lamp-post-pole", "medium-electric-pole", -- the steel and the cable
  {{"wood", 4}, {"small-lamp", 1}})

return retrofit -- for compat/solar-foundry.lua
