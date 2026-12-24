-- Achievements for firsts, not for totals. The scripts give them (scripts/achievements.lua), so all are of the plain kind.
-- The last has no description on purpose, as the game's own secret one.
-- Art: factorio-art examples/solarpunk-achievements.

for i, name in ipairs({"moving-in", "in-full-bloom", "who-adopted-whom", "greener-pastures", "good-company"}) do
  data:extend({{
    type = "achievement",
    name = "solarpunk-" .. name,
    order = "s[solarpunk]-" .. string.char(96 + i) .. "[" .. name .. "]", -- a, b, c
    icon = "__solarpunk__/graphics/achievement/" .. name .. ".png",
    icon_size = 128,
  }})
end
