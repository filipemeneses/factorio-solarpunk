"""Shrinks the mod's heaviest sprite sheets, the way vanilla keeps its own big animations small.

- Turning rotors are drawn at scale 0.6 instead of 0.5, as vanilla's biters and worms are.
- Moving shadows are stored at half size (scale 1). They are soft, and the game keeps only their
  darkness, in a coarse format (BC4, Friday Facts 281).
  Not the bicycle's: half size saves 0.1 MB of video memory and blurs the spokes. Nor the timber gate's, which
  lies beside the fence's sharp shadow. Fireflies stay whole too: their bright core turns into a cross.
- Shadows, fireflies and garden ponds lose their haze: an opacity of 1 or 2 in 255, all over the frame. Nobody sees it, but
  the game crops a sprite to its first pixel that isn't fully clear, so it kept up to 3 times the area needed.
- The lights of the solar rover and the beetle suit get a clear background instead of a black one, for the same reason. They are added
  to the picture, so black and clear look the same.
  (Empty borders cost nothing: a big frame around a small glow, like the train's headlamps, is fine as it is.)

Each frame is shrunk by itself, so frames never bleed into each other, and padded evenly, so its shift
stays. The new size and scale go in the sheet's sidecar (<sheet>.lua), which its -graphics.lua and
art/preview/make_previews.py read. A sheet whose sidecar has a scale is done already and is skipped:
run this again after packing new art from factorio-art.

    python art/shrink_sheets.py        needs Pillow and numpy
"""
import re
from pathlib import Path

import numpy as np
from PIL import Image

ENTITY = Path(__file__).resolve().parent.parent / "solarpunk" / "graphics" / "entity"
ROTOR, SHADOW = (5, 6), (1, 2)  # new size / old size
SHEETS = {
    "wind-turbine/anim": ROTOR, "wind-turbine-2/anim": ROTOR, "timber-wind-turbine/anim": ROTOR,
    "wind-turbine/anim-shadow": SHADOW, "wind-turbine-2/anim-shadow": SHADOW, "timber-wind-turbine/anim-shadow": SHADOW,
    "wind-pole/anim-shadow": SHADOW, "sunflower-tracker/anim-shadow": SHADOW, "solar-rover/shadow": SHADOW,
    "biogas-digester/shadow": SHADOW, "biogas-digester/east-shadow": SHADOW,
    "biogas-digester/south-shadow": SHADOW, "biogas-digester/west-shadow": SHADOW,
}

GRAPHICS = ENTITY.parent
HAZY = ("entity/solarpunk-solar-locomotive/*-shadow-*.png", "entity/solarpunk-timber-fence/*-shadow.png", "entity/solarpunk-timber-wall/*-shadow.png",
        "entity/solarpunk-planter-box/*shadow-*.png", "ambient/fireflies-*.png",
        "entity/solarpunk-garden-pond/*.png", "entity/solarpunk-timber-signpost/*-shadow.png", "pets/*-shadow.png")
LIGHTS = ("entity/solarpunk-solar-rover/solarpunk-solar-rover-glow-*.png", "entity/solarpunk-beetle-suit/*glow.png",
          "entity/solarpunk-beetle-suit/*light.png", "entity/solarpunk-beetle-suit/*shine.png")
HAZE = 2  # the most opacity, of 255, that counts as none


def padded(size, ratio):
    """The next size up, by an even number of pixels, that shrinks to a whole even number."""
    while size * ratio[0] % (2 * ratio[1]):
        size += 2
    return size


def shrink(frame, size):
    """A frame, as a premultiplied float array, resized: transparent pixels don't tint the edges."""
    bands = [np.asarray(Image.fromarray(frame[..., c]).resize(size, Image.LANCZOS)) for c in range(4)]
    return np.stack(bands, axis=-1)


def shrink_sheet(name, ratio):
    entity, layer = name.split("/")
    base = ENTITY / f"solarpunk-{entity}" / f"solarpunk-{entity}-{layer}"
    sidecar, png = Path(f"{base}.lua"), Path(f"{base}.png")
    text = sidecar.read_text(encoding="utf-8")
    if "scale" in text:
        print(f"{name}: done already")
        return
    w, h, columns = (int(re.search(rf"\b{key} = (\d+)", text)[1]) for key in ("width", "height", "line_length"))
    parts = [Path(f"{base}{end}") for end in re.findall(r'"(-\d+\.png)"', text)] or [png]       # a tall sheet comes in pieces
    sheet = np.concatenate([np.asarray(Image.open(part).convert("RGBA")) for part in parts]).astype(np.float32)
    rows = sheet.shape[0] // h
    assert sheet.shape[:2] == (rows * h, columns * w), f"{name}: the sidecar doesn't fit the sheet"
    sheet[..., :3] *= sheet[..., 3:] / 255
    pw, ph = padded(w, ratio), padded(h, ratio)
    nw, nh = pw * ratio[0] // ratio[1], ph * ratio[0] // ratio[1]
    left, top = (pw - w) // 2, (ph - h) // 2
    out = np.zeros((rows * nh, columns * nw, 4), np.float32)
    for r in range(rows):
        for c in range(columns):
            frame = np.zeros((ph, pw, 4), np.float32)
            frame[top:top + h, left:left + w] = sheet[r * h:(r + 1) * h, c * w:(c + 1) * w]
            out[r * nh:(r + 1) * nh, c * nw:(c + 1) * nw] = shrink(frame, (nw, nh))
    alpha = np.clip(out[..., 3:], 0, 255)
    colour = np.where(alpha > 0.5, out[..., :3] * 255 / np.maximum(alpha, 0.5), 0)
    out = np.concatenate([np.clip(colour, 0, 255), alpha], axis=-1)
    assert out.shape[0] <= 8192, f"{name}: still too tall for one file"
    for part in parts:
        part.unlink()
    Image.fromarray((out + 0.5).astype(np.uint8), "RGBA").save(png, optimize=True)
    text = re.sub(r"\n *filenames = \{.*?\},|\n *lines_per_file = \d+,", "", text, flags=re.S)
    scale = 0.5 * ratio[1] / ratio[0]
    text = re.sub(r"\bwidth = \d+", f"width = {nw}", text)
    text = re.sub(r"\bheight = \d+", f"height = {nh}", text)
    text = re.sub(r"(\n *)(line_length = )", rf"\g<1>scale = {scale:g},\g<1>\g<2>", text)
    sidecar.write_text(text, encoding="utf-8", newline="\n")
    print(f"{name}: {w}x{h} to {nw}x{nh} a frame, {rows * columns * w * h * 4 / 1e6:.1f} to "
          f"{rows * columns * nw * nh * 4 / 1e6:.1f} MB")


def clear_haze(png):
    """Makes nearly clear pixels, or palette colours, fully clear. No other pixel changes."""
    image = Image.open(png)
    if image.mode == "RGBA":
        pixels = np.array(image)
        haze = (pixels[..., 3] > 0) & (pixels[..., 3] <= HAZE)
        if not haze.any():
            print(f"{png.stem}: done already")
            return
        pixels[haze] = 0
        Image.fromarray(pixels, "RGBA").save(png, optimize=True)
        print(f"{png.stem}: haze cleared")
        return
    assert image.mode == "P", f"{png.name} has neither opacity nor a palette"
    alpha = image.info.get("transparency", b"")
    clean = bytes(0 if a <= HAZE else a for a in alpha)
    if clean == alpha:
        print(f"{png.stem}: done already")
        return
    image.save(png, transparency=clean, optimize=True)
    print(f"{png.stem}: haze cleared")


def clear_black(png):
    """Makes the black around lights clear. A brightness of 1 or 2 in 255 counts as black."""
    image = Image.open(png)
    if "transparency" in image.info or image.mode == "RGBA" and image.getchannel("A").getextrema()[0] < 255:
        print(f"{png.stem}: done already")
        return
    if image.mode == "P":  # no pixel changes, only what the dark colours of the palette are
        palette = image.getpalette("RGB")
        clear = bytes(255 if max(palette[i:i + 3]) > HAZE else 0 for i in range(0, len(palette), 3))
        image.save(png, transparency=clear, optimize=True)
        print(f"{png.stem}: black cleared")
        return
    colour = np.asarray(image.convert("RGB"))
    lit = colour.max(axis=2, keepdims=True) > HAZE
    Image.fromarray(np.concatenate([colour * lit, lit * np.uint8(255)], axis=2), "RGBA").save(png, optimize=True)
    print(f"{png.stem}: black cleared")


if __name__ == "__main__":
    for sheet_name, sheet_ratio in SHEETS.items():
        shrink_sheet(sheet_name, sheet_ratio)
    for pattern in HAZY:
        for sheet in sorted(GRAPHICS.glob(pattern)):
            clear_haze(sheet)
    for pattern in LIGHTS:
        for sheet in sorted(GRAPHICS.glob(pattern)):
            clear_black(sheet)
