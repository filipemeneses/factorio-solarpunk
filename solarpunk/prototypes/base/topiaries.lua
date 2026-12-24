-- The shapes of the topiary, and how it withers: prototypes/base/topiary.lua, scripts/topiary.lua.
-- Saves and blueprints keep a shape as its place in this list: only ever add new ones at the end. The game holds no more than
-- 255 pictures for one entity, so 63 shapes.
return
{
  shapes =
  {
    "bush", "spidertron", "locomotive", "rocket", "gear", "inserter", "tank", "pipe-to-ground", "pipe-elbow", "flask",
    "fish", "cat", "dog", "bee", "beehive", "spiral", "balls", "cone", "peacock",
  },
  stages = 4, -- healthy, thinning, brown, bare
}
