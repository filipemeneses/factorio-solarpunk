"""Makes the grids under the mouse that show what a planter box or a beehive in the hand would reach.

  python art/make_survey_grids.py

They lie over the colours that scripts/garden-overlay.lua gives the ground. So the cells are bright, and the edge nearly white, or nobody
would see where the reach ends.
"""
from pathlib import Path
import numpy as np
from PIL import Image

ENTITY = Path(__file__).resolve().parents[1] / "solarpunk/graphics/entity"
TILE, EDGE_WIDTH = 48, 4        # pixels
CELL, EDGE = 110, 230           # alpha of white


def grid(reach, is_round):
    n = 2 * reach
    d = np.arange(n) + 0.5 - reach
    inside = d[None] ** 2 + d[:, None] ** 2 <= reach ** 2 if is_round else np.ones((n, n), bool)
    alpha = np.zeros((n * TILE, n * TILE), np.uint8)
    around = np.pad(inside, 1)
    span = (slice(0, EDGE_WIDTH), slice(None), slice(-EDGE_WIDTH, None))
    for y, x in np.argwhere(inside):
        tile = alpha[y * TILE:(y + 1) * TILE, x * TILE:(x + 1) * TILE]
        tile[1:-1, 1:-1] = CELL
        for dy in range(3):
            for dx in range(3):     # the middle one is the tile itself
                if not around[y + dy, x + dx]:
                    tile[span[dy], span[dx]] = EDGE
    return Image.fromarray(np.dstack([np.full_like(alpha, 255)] * 3 + [alpha]))


grid(6, True).save(ENTITY / "solarpunk-planter-box/survey-grid.png", optimize=True)     # planter-garden.lua: reach
grid(13, False).save(ENTITY / "solarpunk-beehive/survey-grid.png", optimize=True)       # forage.lua: side
