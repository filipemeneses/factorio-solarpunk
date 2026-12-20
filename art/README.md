# Art

The mod uses **custom art from the start** (decided 2026-12-19). This folder is for art planning
and source files (Blender scenes, paint files), which don't ship with the mod. Exported sprites
go in `solarpunk/graphics/`.

The art direction (palette, motifs, readability rules) is still being brainstormed. See
[DESIGN.md](../DESIGN.md) for the features these assets belong to.

## MVP assets

Status: 💡 idea · 🚧 in progress · ✅ done

| Asset | Feature | Pieces | Effort | Status | Notes |
|---|---|---|---|---|---|
| Garden tiles, 3 tiers of rising variety | Garden tiles | One tile sheet per tier, in vanilla's layout | Medium | 🚧 | Made with the factorio-art soil kit, which reuses vanilla's transition masks. **Tier 1, garden grass, is in the mod** (from `examples/garden-grass`). Tiers 2 and 3 are being made |
| Seed bomb | Seed bomb capsule | Icon, thrown sprite, small burst | Low | 💡 | |
| Planter box (2×2) | Planter box | Building, working-state detail, shadow | Low–medium | 💡 | Planned style-test piece |
| Rainwater collector | Rainwater collector | Building, shadow | Low | 💡 | |
| Lanterns | Warm light at night | Lamp sprite, light layer | Low | 💡 | Warm amber light |
| Biogas digester | Biogas digester | Dome, working animation, glow | Medium | 💡 | |
| Wind turbine | Wind turbine | Tower, animated rotor, animated shadow | **High** | 💡 | The showcase piece. Do it once the style is settled. The pressure condition keeps it off Aquilo, so it needs no frozen variant |
| Living wall | Planter box / living wall | Full set of wall connection pieces (~10+) | **High** | 💡 | Candidate to move after the MVP |
| Icons | All of the above | ~15 item and technology icons | Low each | 💡 | Many of them, so budget time |

## Suggested order

1. **Style test:** a planter box on a garden tile, next to a vanilla assembler. It covers
   materials, greenery, readability and fitting in with vanilla.
2. Garden tiles and flower decoratives
3. Seed bomb, rainwater collector, lanterns
4. Biogas digester
5. Wind turbine
6. Living wall, if it stays in the MVP

## What every asset needs

- **Match vanilla's camera and sun direction**, so new buildings sit naturally next to vanilla ones.
- **High-res sprites drawn at `scale = 0.5`**, which is 64 px per tile, as vanilla does.
- **Shadows in a separate layer.** Add glow or light layers where something lights up at night.
- **Icons:** 64 px for items and 256 px for technologies.
- **Frozen variants** only for buildings that can be placed on Aquilo (Space Age). Use surface
  conditions to keep a building off Aquilo when the frozen art isn't worth drawing.

## Open questions

- Who makes the art? Options: Blender 3D for buildings, 2D painting for tiles, decoratives and
  icons, kitbashing free assets, or commissioning an artist.
- Should solarpunk pieces **contrast** with vanilla or **blend in** with green accents?
- Which **signature motif** repeats on every building? For example a sun disk or sunflower,
  leaf-vein stained glass, copper vine filigree, or a small bird.
