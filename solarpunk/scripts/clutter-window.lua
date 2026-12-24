-- The window of garden clutter, where the player picks its look.
return require("scripts.choice-window")
{
  entity = "solarpunk-garden-clutter", window = "solarpunk-clutter-window",
  choice = require("scripts.clutter-look"), prefix = "clutter-",
  windows = "clutter_windows", copied = "copied_clutter",
}
