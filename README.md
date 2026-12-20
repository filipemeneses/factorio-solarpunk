# Solarpunk (working title)

A Vanilla+ Factorio 2.1 mod that gives Nauvis a hopeful, green, solarpunk layer. It works with
or without Space Age. Read [DESIGN.md](DESIGN.md) for the philosophy, decisions and feature plan.

## Layout

```
DESIGN.md                    philosophy, decisions, feature list, conventions
art/README.md                MVP art asset list, order and requirements (art sources live in art/)
solarpunk/                   the mod itself (this folder is what ships)
  info.json                  base >= 2.1; optional recycler and space-age
  data.lua                   base prototypes, then compat behind mods[] checks
  control.lua                runtime, using the engine's event_handler libraries
  prototypes/base/           one file per base-game feature (created with the first feature)
  prototypes/compat/         recycler.lua, space-age.lua
  scripts/                   runtime feature libraries (created with the first script)
  locale/en/solarpunk.cfg
dev/run.ps1                  isolated test profiles (base / recycler / space-age)
```

## Developing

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
