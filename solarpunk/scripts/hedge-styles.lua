-- The hedge's looks: each shape on each foot, in the order the keys go through them. An entity is named after both, by their
-- `coat`s; the item places the first of each.
local styles =
{
  shapes = {{name = "flat", coat = ""}, {name = "cloud", coat = "-cloud"}, {name = "stilts", coat = "-stilts"}},
  feet = {{name = "steel", coat = ""}, {name = "stone", coat = "-stone"}, {name = "grown", coat = "-grown"}},
  looks = {}, -- {name = the entity's, shape = its number, foot = its number}
}
for shape, one in ipairs(styles.shapes) do
  for foot, other in ipairs(styles.feet) do
    styles.looks[#styles.looks + 1] = {name = "solarpunk-hedge" .. one.coat .. other.coat, shape = shape, foot = foot}
  end
end
return styles
