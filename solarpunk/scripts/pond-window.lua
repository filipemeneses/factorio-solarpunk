-- The garden pond's window, where the player picks its shape.
return require("scripts.choice-window")
{
  entity = "solarpunk-garden-pond", window = "solarpunk-pond-window",
  choice = require("scripts.pond-shape"), prefix = "pond-",
  windows = "pond_windows", copied = "copied_ponds",
}
