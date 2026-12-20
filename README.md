![Solarpunk in reclaimed steel with solar panels, ferns and a spinning fan](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/solarpunk.gif)

# Solarpunk

![A smelting row of solar furnaces and solar kilns fed by belts and inserters, wind poles turning on the power line, lamp-posts along a stone road and the solar rover driving past, all on garden tiles](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/factory.gif)

A hopeful, green layer for Nauvis: gardens, wind and sun. A Vanilla+ mod for Factorio 2.1 that
works with or without Space Age. It adds to vanilla and never replaces it. Biters stay as they
are, and nothing judges how you play: no penalties, guilt meters or moral scores.

**Work in progress.** Everything shown here is in the mod, but recipes and numbers are
placeholders and the art is still being tuned, so expect changes between versions.

*The factory and lamp-post GIFs were captured in Factorio. The other item previews use the mod's sprites.*

## Garden tiles

![The five garden tiers side by side: garden grass, flower meadow, cottage garden, flower garden and flower carpet](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/garden-tiles.png)

Lay a lawn along your paths or grow a carpet of flowers. Each upgrade costs **1 wood per 10 tiles**.

![Each recipe takes 0.5 s. 1 wood yields 10 garden grass. Combine 10 tiles of the preceding tier with 1 wood to make 10 flower meadow, then 10 cottage garden, then 10 flower garden, then 10 flower carpet.](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/recipe-garden-tiles.png)

All five tiers absorb pollution at the same rate as vanilla Nauvis grass (`grass-1`).
Pick your favourite colours without losing any absorption.

**Unlock** · Available from the start

## Lamp-post pole

![Two lamp-post poles by a stone path, from day through night, their LED floodlights lighting the ground](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/lamp-post-pole.gif)

Wire this timber pole into your network and its LED floodlight lights the path at night, as
brightly as a vanilla lamp.

![4 wood + 1 lamp + 2 copper cables → 1 lamp-post pole (0.5 s)](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/recipe-lamp-post-pole.png)

| At night | Lamp-post pole | Medium electric pole + lamp |
|---|---|---|
| Power draw | **0 kW** | 5 kW |
| Light | as bright as a lamp | lamp |
| Wire reach | 9 tiles | 9 tiles |
| Supply area | 7×7 | 7×7 |
| Ground space | **1 tile** | 2 tiles |

**Unlock** · Electric energy distribution 1

## Wind pole

![A wind pole: a lattice tower carrying a power line, with a helical rotor turning on top](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/wind-pole.gif)

Generate power along a long-distance line, even at night. The rotor needs air, so you
can't place it on space platforms.

![1 big electric pole + 5 iron gear wheels + 10 copper cables → 1 wind pole (1 s)](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/recipe-wind-pole.png)

| Power line | Wind pole | Big electric pole |
|---|---|---|
| Generation | **3–30 kW** with the wind | 0 kW |
| Power draw | 0 kW | 0 kW |
| Wire reach | 32 tiles | 32 tiles |
| Supply area | 4×4 | 4×4 |

**Unlock** · Electric energy distribution 1

## Solar kiln and solar furnace

Two sun-powered furnaces, a small one and a big one, like vanilla's stone and steel furnaces.
Both smelt by daylight with no fuel and no smoke. Smelting pauses after dark and resumes when
sunlight returns. With Space Age you can build them on every planet, but not on space platforms,
since they need air. On Aquilo they freeze unless heated, like vanilla's electric furnace, and
snow and icicles cover them until heat reaches them: the kiln needs 50 kW of heat, the furnace
100 kW.

![Unheated on Aquilo, in game: vanilla's electric furnace, then the solar kiln and the solar furnace, frozen, their lenses glazed with ice](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/solar-furnaces-aquilo.png)

### Solar kiln

![A small stone kiln under a tilted Fresnel lens that tracks the sun, its mouth glowing as it smelts](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/solar-kiln.gif)

A sun-tracking lens heats this smokeless stone kiln. It's cheap and arrives early, with the
first red-science technologies.

![10 stone bricks + 5 iron plates + 5 copper plates + 2 iron gear wheels → 1 solar kiln (2 s)](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/recipe-solar-kiln.png)

| Smelting | Solar kiln | Stone furnace |
|---|---|---|
| Energy | **Sunlight**, no fuel | 90 kW from fuel |
| Pollution | **None** | 2/m |
| Crafting speed | 1 | 1 |
| Working hours | Daylight only | Day and night |
| Footprint | 2×2 | 2×2 |

**Unlock** · Lamp

### Solar furnace

![An old steel tank in worn blue-grey, cut down and patched with salvaged plate, under a tilted Fresnel lens that tracks the sun, its studded firebox glowing as it smelts](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/solar-furnace.gif)

An old storage tank, cut down and patched with salvaged plate, under the same lens. It wears the
electric furnace's worn blue-grey, with a studded door and riveted girders like its own. It smelts
twice as fast as the solar kiln and takes two modules.

![10 steel plates + 10 stone bricks + 10 copper plates + 5 iron gear wheels → 1 solar furnace (5 s)](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/recipe-solar-furnace.png)

| Smelting | Solar furnace | Electric furnace |
|---|---|---|
| Energy | **Sunlight**, no fuel or grid | 180 kW from the grid |
| Pollution | **None** | 1/m |
| Crafting speed | 2 | 2 |
| Module slots | 2, no beacons | 2 |
| Working hours | Daylight only | Day and night |
| Footprint | 3×3 | 3×3 |

**Unlock** · Solar energy

## Solar rover

![The solar rover, an open-frame buggy under a glass solar canopy with wired battery cells between its wheels, turning through all its directions](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/solar-rover.gif)

Explore in an open-frame buggy in your player colour. Its canopy charges eight battery cells
between the wheels by day, so it never needs fuel, and the fuel bar shows the charge. A full
charge lasts a Nauvis night of driving. If it runs flat, the rover carries on at half speed
until the sun is back.

![5 steel plates + 1 solar panel + 8 batteries + 8 electric engine units → 1 solar rover (2 s)](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/recipe-solar-rover.png)

| On the road | Solar rover | Car |
|---|---|---|
| Motor rating | **100 kW** | 150 kW |
| Grid draw | 0 kW | 0 kW |
| Fuel | **None**: a 12 MJ battery, charged by sunlight | Burner fuel |
| Charging | Up to 200 kW in full sun | N/A |
| When empty | Half speed until the sun is back | Stops |
| Cargo slots | 40 | 80 |
| Weapon | Unarmed | Machine gun |

**Unlock** · Solar rover, after Solar energy, Battery and Electric engine

## Coming next

A two-tier wind turbine, seed bombs, planter boxes, biogas, rainwater collectors, birdsong and
gardens that bloom over time. The plan and the reasons behind it are in
[DESIGN.md](https://github.com/filipemeneses/factorio-solarpunk/blob/main/DESIGN.md).

---

## Developing

### Item showcase template

Copy this block above **Coming next**. Use an absolute preview URL on `main`. For a family
of tiers, list each recipe in preview order and share the fields that apply to every tier.
Check quantities and unlocks in `prototypes/base/`, runtime limits in `scripts/` and vanilla
values in the base profile's `data-raw-dump.json`. Use 0 kW for zero draw and N/A when
power doesn't apply.

```markdown
## Item name

![Describe the item in use](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/item-name.gif)

Explain what the player can do with it and when it works.

![2 ingredient A + 1 ingredient B → 1 item name (1 s)](https://raw.githubusercontent.com/filipemeneses/factorio-solarpunk/main/art/preview/recipe-item-name.png)

| Feature | Item name | Vanilla counterpart |
|---|---|---|
| Power draw | **X kW** | Y kW |
| Practical difference | Item value | Vanilla value |

**Unlock** · Technology name or available from the start
```

Give generation and motor rating their own rows where relevant. For items without
a vanilla counterpart, drop the last column and keep the item's stats.

### Recipe panels

`art/preview/recipes.cjs` lays out the game's and the mod's icons using the recipes in the base
profile's data dump, so refresh the dump first (see **Test profiles**). It writes only the
recipe PNGs. From the repository root, with Node.js:

```powershell
npm install --no-save @napi-rs/canvas
```

```powershell
node art\preview\recipes.cjs
```

Set `FACTORIO_DATA` if the game is not in the Steam folder. Keep the ingredients, yield and
crafting time in each image's alt text.

### Layout

```
DESIGN.md                    philosophy, decisions, feature list, conventions
art/README.md                art style and asset list (art is made in the factorio-art repo)
art/preview/                 README previews: capture.py (in game), make_previews.py (sprites), recipes.cjs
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

Run `python art\preview\capture.py` on Windows with the Factorio 2.1 graphical client and
ffmpeg on PATH. Set `FACTORIO_EXE` if the game is outside the default Steam path in
`dev/run.ps1`. The script launches a base-game scenario in `dev/profiles/preview`, captures
the working factory and a six-second day on the lamp-post path, then closes its client.
The original PNG frames stay in the profile's `script-output` folder.

`art/preview/make_previews.py` leaves both captures untouched. It rebuilds the remaining item
previews and `solarpunk/thumbnail.png` using the mod's sprites and the game's stone path. It
needs Python with Pillow and numpy, ffmpeg, and optionally ImageMagick to shrink the GIFs. Set
`FACTORIO_DATA` if the game is not in the Steam folder.

```powershell
python art\preview\make_previews.py
```

The images link to GitHub's raw files on `main`, so the text above the line also works pasted
into the mod portal's description. They show once they are pushed.
