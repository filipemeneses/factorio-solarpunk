-- The shapes of the garden pond, and how it grows: prototypes/base/garden-pond.lua, scripts/garden-pond.lua.
-- Saves and blueprints keep a shape as its place in this list: only ever add new ones at the end.
return
{
  shapes = {"rectangle", "bean", "round"},
  stages = 4, -- from bare water to full rafts of lilies
}
