-- Bottleneck Lite puts a status light on every crafting machine and mining drill in its data-final-fixes, which run before
-- ours. It leaves out those with this field, and clears it. Garden pieces and the hot spring's tap go without a light;
-- machines that make things keep theirs.
local function leave_out(kind, name)
  local piece = (data.raw[kind] or {})["solarpunk-" .. name]
  if piece then piece.bottleneck_ignore = true end
end

for _, name in ipairs({"sprinkler", "rainwater-collector", "warm-pool", "daisugi-grove", "restoration-port", "garden-dome", "orchard-tree"}) do
  leave_out("assembling-machine", name)
end
leave_out("mining-drill", "spring-tap")
