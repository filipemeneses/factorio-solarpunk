-- The window of a scrap figure, where the player picks its look.
return require("scripts.choice-window")
{
  entity = "solarpunk-scrap-figures", window = "solarpunk-figure-window",
  choice = require("scripts.figure-look"), prefix = "figure-",
  windows = "figure_windows", copied = "copied_figure",
}
