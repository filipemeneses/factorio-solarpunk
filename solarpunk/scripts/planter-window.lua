-- The planter box's window, where the player picks what grows in it.
return require("scripts.choice-window")
{
  entity = "solarpunk-planter-box", window = "solarpunk-planter-window",
  choice = require("scripts.planting"), prefix = "planting-",
  windows = "planter_windows", copied = "copied_plantings",
}
