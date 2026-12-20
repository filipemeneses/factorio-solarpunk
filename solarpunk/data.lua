-- Prototypes: base content first, then optional-mod content behind mods[] checks.
-- Base files must never reference Space Age or Recycler prototypes (see DESIGN.md).

-- Base game. One file per feature under prototypes/base/, for example:
-- require("prototypes.base.garden-tiles")

if mods["recycler"] then
  require("prototypes.compat.recycler")
end

if mods["space-age"] then
  require("prototypes.compat.space-age")
end
