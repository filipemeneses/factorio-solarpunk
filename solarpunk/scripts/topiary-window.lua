-- The topiary's window, where the player picks what it is clipped into.
return require("scripts.choice-window")
{
  entity = "solarpunk-topiary", window = "solarpunk-topiary-window",
  choice = require("scripts.topiary-shape"), prefix = "topiary-",
  windows = "topiary_windows", copied = "copied_topiaries",
}
