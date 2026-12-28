-- Lightning looks for something to strike, and figures are nothing to it. Otherwise a row of them would take the bolts meant for the buildings beside them, and be a
-- cheap lightning rod. Whatever planet has lightning, from any mod.
for _, kind in ipairs({"planet", "surface"}) do
  for _, place in pairs(data.raw[kind] or {}) do
    local properties = place.lightning_properties
    if properties then
      properties.exemption_rules = properties.exemption_rules or {}
      for _, set in ipairs(require("prototypes.compat.figure-sets")) do
        table.insert(properties.exemption_rules, {type = "id", string = set.name})
      end
    end
  end
end
