![Solarpunk in reclaimed steel with solar panels, ferns and a spinning fan](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/solarpunk.gif)

# Solarpunk

![A smelting row of solar furnaces fed by belts and inserters, wind poles turning on the power line, lamp-posts along a stone road and the solar rover driving past, all on garden tiles](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/factory.gif)

A hopeful, green layer for Nauvis: gardens, wind and sun. A Vanilla+ mod for Factorio 2.1 that
works with or without Space Age. It adds to vanilla and never replaces it. Biters stay as they
are, and nothing judges how you play: no penalties, guilt meters or moral scores.

**Work in progress.** Everything shown here is in the mod, but recipes and numbers are
placeholders and the art is still being tuned, so expect changes between versions.

*The previews are put together from the mod's own sprites, not captured in the game.*

## Garden tiles

![The five garden tiers side by side: garden grass, flower meadow, cottage garden, flower garden and flower carpet](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/garden-tiles.png)

Floors you lay down like landfill. They absorb pollution like vanilla's best grass. Each tier is
made from ten of the tier before, plus one wood.

| Tier | Tile | Looks like |
|---|---|---|
| 1 | Garden grass | A tended lawn with daisies, buttercups and clover |
| 2 | Flower meadow | Longer grass, thick with wildflowers |
| 3 | Cottage garden | Beds of lupins, foxgloves and cosmos among herbs and ferns |
| 4 | Flower garden | Bigger, denser beds over a lawn starred with tiny blossoms |
| 5 | Flower carpet | Only flowers, in drifts gathered by colour |

## Lamp-post pole

![Two lamp-post poles by a stone path, from day through night, their amber lanterns lighting the ground](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/lamp-post-pole.gif)

A timber pole with a caged amber lantern. It wires like a medium electric pole and lights the
ground around it at night. The lantern needs no power of its own.
Unlocked by **Electric energy distribution 1**.

## Wind pole

![A wind pole: a lattice tower carrying a power line, with a helical rotor turning on top](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/wind-pole.gif)

A big electric pole with a small wind rotor on top. It carries power just as far and adds up to
30 kW of its own, rising and falling with the wind. Not on space platforms, where there is no
air to turn it.
Unlocked by **Electric energy distribution 1**.

## Solar furnace

![A stone kiln under a tilted Fresnel lens that tracks the sun, its mouth glowing as it smelts](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/solar-furnace.gif)

A 3×3 stone kiln under a sun-tracking lens. By day it smelts as fast as a steel furnace, with no
fuel and no smoke. At night it rests, waiting for sunlight.
Unlocked by **Solar energy**.

## Solar rover

![The solar rover, an open-frame buggy under a glass solar canopy, turning through all its directions](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/solar-rover.gif)

An open-frame buggy under a solar shade, in your player colour. Slower than the car, with a
smaller cargo bed and no gun, but it never needs fuel.
Unlocked by **Solar energy**.

## Coming next

A two-tier wind turbine, seed bombs, planter boxes, biogas, rainwater collectors, birdsong and
gardens that bloom over time. The plan and the reasons behind it are in
[DESIGN.md](https://github.com/filipemeneses/factorio-solarpunk/blob/main/DESIGN.md).

---

## Developing

### Layout

```
DESIGN.md                    philosophy, decisions, feature list, conventions
art/README.md                art style and asset list (art is made in the factorio-art repo)
art/preview/                 the README's previews and make_previews.py, which builds them
solarpunk/                   the mod itself (this folder is what ships)
  info.json                  base >= 2.1; optional recycler and space-age
  thumbnail.png              the mod portal and in-game mod list picture
  data.lua                   base prototypes, then compat behind mods[] checks
  control.lua                runtime, using the engine's event_handler libraries
  prototypes/base/           one file per base-game feature
  prototypes/compat/         recycler.lua, space-age.lua
  prototypes/unlock.lua      adds a recipe to a vanilla technology
  scripts/                   runtime feature libraries (wind pole rotors, solar furnace daylight)
  graphics/, sound/          sprites, icons, terrain and sounds
  locale/en/solarpunk.cfg
dev/run.ps1                  isolated test profiles (base / recycler / space-age)
```

### Test profiles

`dev/run.ps1` gives each setup its own write-data folder in `dev/profiles/` (gitignored), with
its own mods, saves and logs. It links the `solarpunk/` folder in with a junction, so your
normal Factorio install and mods folder stay untouched. Factorio's path defaults to the Steam
install on D:. Set `FACTORIO_EXE` or pass `-Factorio` to change it.

Smoke-test both setups (load, create a map, run 600 ticks headless):

```powershell
powershell -ExecutionPolicy Bypass -File dev\run.ps1 -Setup base -Mode smoke
```

```powershell
powershell -ExecutionPolicy Bypass -File dev\run.ps1 -Setup space-age -Mode smoke
```

Play with a profile:

```powershell
powershell -ExecutionPolicy Bypass -File dev\run.ps1 -Setup space-age
```

Dump `data.raw` to check prototypes:

```powershell
powershell -ExecutionPolicy Bypass -File dev\run.ps1 -Setup base -Mode dump-data
```

### Previews

`art/preview/make_previews.py` rebuilds the sprite previews and `solarpunk/thumbnail.png` from the
mod's sprites, with vanilla belts, inserters and stone path read from the game's data folder. It
needs Python with Pillow and numpy, ffmpeg, and optionally ImageMagick to shrink the GIFs. Set
`FACTORIO_DATA` if the game is not in the Steam folder.

```powershell
python art\preview\make_previews.py
```

The images link to GitHub's raw files on `main`, so the text above the line also works pasted
into the mod portal's description. They show once they are pushed.
