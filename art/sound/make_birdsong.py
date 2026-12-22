"""Synthesize the garden tiles' birdsong: five birds, three calls each.

A bird's whistle is close to a pure tone whose pitch glides fast, so every call here is a short score
of notes, each a pitch curve and a loudness curve, sung by one oscillator with faint overtones, a
little breath and small random wobbles. An outdoor echo then puts the bird some way off. No samples,
no service and no key: the same script always gives the same sounds.

Each call is levelled to vanilla's daytime tree critters (world-tree-critters-day, -23.7 LUFS) and
written to solarpunk/sound/ as 44.1 kHz stereo Ogg Vorbis. The volume in game is set in
prototypes/base/garden-tiles.lua. Also writes, next to this script, spectrograms.png and
garden-preview.ogg: all fifteen calls, then a minute and a half each of plain garden grass and of a
garden with all five tiers, spaced about as the game would (the game picks its own timing).

Needs numpy, scipy, Pillow and ffmpeg.

    python art/sound/make_birdsong.py
"""
import re
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.interpolate import PchipInterpolator
from scipy.signal import butter, fftconvolve, sosfilt, spectrogram

HERE = Path(__file__).parent
OUT = HERE.parents[1] / "solarpunk" / "sound"
RATE = 44100
TARGET_LUFS, PEAK_MAX = -23.7, -6.0


# A note: (start s, length s, [pitches in Hz, evenly spaced along the note], loudness 0-1, extras).
# Extras: vib = (rate Hz, depth in semitones), attack = share of the note spent rising.
def n(t, dur, pitches, amp=1.0, **extra):
    return t, dur, pitches, amp, extra


def run(t, count, gap, dur, pitches, amp=1.0, step=1.0, gap_step=1.0, amp_step=1.0, **extra):
    """The same note repeated, each one's pitch, spacing and loudness scaled from the last."""
    notes = []
    for i in range(count):
        notes.append(n(t, dur, [p * step ** i for p in pitches], amp * amp_step ** i, **extra))
        t += gap * gap_step ** i
    return notes


CALLS = {
    # Contact calls: one to three soft chips, the everyday sound of a lawn.
    "chirp": [
        [n(0, .085, [3100, 3900, 3300], .8), n(.24, .095, [3200, 4050, 3250], 1)],
        [n(0, .11, [3700, 3450, 2900], 1)],
        [n(0, .07, [3000, 3600, 3200], .7), n(.17, .07, [3050, 3700, 3250], .9),
         n(.47, .10, [3300, 3900, 3000], 1)],
    ],
    # A tit: two clear whistled notes, high then low, said over two or three times.
    "tit": [
        run(0, 3, .40, .12, [4150, 4200, 4100], .85) + run(.17, 3, .40, .15, [3250, 3200, 3150], 1),
        run(0, 2, .46, .17, [3950, 3900, 3850], 1) + run(.21, 2, .46, .13, [3050, 3150, 3100], .8),
        [n(0, .26, [3900, 3850, 3780], .9), n(.34, .32, [3270, 3280, 3220], 1)],
    ],
    # A willow warbler: a falling run of sweet slurs that slows and fades.
    "warbler": [
        run(0, 9, .135, .095, [4300, 4000, 3400], .55, step=.945, gap_step=1.05, amp_step=1.05),
        run(0, 4, .14, .10, [3700, 4250, 3800], .6, step=.97)
        + run(.60, 5, .19, .14, [3800, 3350, 2850], 1, step=.93, gap_step=1.05, amp_step=.88),
        run(0, 6, .165, .12, [3300, 3900, 3000], .7, step=.95, gap_step=1.08, amp_step=1.03)
        + [n(1.28, .24, [2900, 2650, 2300], .8)],
    ],
    # A robin: thin, wistful phrases that hold a note, spill down and stop short.
    "robin": [
        [n(0, .30, [3900, 4000, 3950], .55), n(.36, .10, [4500, 3700, 3100], .8),
         n(.49, .09, [3000, 3600, 3300], .8), n(.61, .09, [3500, 2900, 2600], .9),
         n(.76, .30, [2700, 2850, 2500], 1, vib=(24, .35)), n(1.14, .12, [3300, 3800, 3500], .45)],
        [n(0, .09, [3200, 4000, 3600], .6), n(.12, .09, [3500, 4300, 3800], .7),
         n(.27, .36, [3350, 3300, 3380], .9, vib=(9, .25)), n(.72, .08, [4100, 3400, 2900], .8),
         n(.83, .08, [3900, 3200, 2700], .8), n(.94, .22, [2600, 2400, 2550], 1)],
        [n(0, .22, [2900, 3100, 3500], .8), n(.29, .28, [4050, 4000, 3950], .5),
         n(.66, .07, [3600, 3000, 2700], .8), n(.76, .07, [3400, 2850, 2550], .85),
         n(.86, .07, [3200, 2700, 2400], .9), n(1.02, .34, [2750, 2700, 2300], .9, vib=(7, .3))],
    ],
    # A blackbird: low, unhurried flute notes, each phrase ending in a soft high twitter.
    "blackbird": [
        [n(0, .24, [1950, 2150, 2100], .9), n(.30, .18, [2500, 2450, 2250], 1),
         n(.52, .34, [1850, 1900, 1750], 1, vib=(6, .3)), n(.94, .22, [2200, 2550, 2300], .9),
         n(1.24, .06, [3600, 4200, 3700], .22), n(1.32, .06, [3900, 3500, 3800], .2),
         n(1.41, .07, [3500, 4100, 3300], .16)],
        [n(0, .16, [2300, 2100, 1950], .8), n(.20, .16, [2050, 2300, 2350], .9),
         n(.42, .42, [2000, 2050, 1700], 1, vib=(5.5, .25)), n(.95, .20, [1750, 2100, 2400], .9),
         n(1.20, .28, [2350, 2250, 2300], .8, vib=(18, .4)), n(1.55, .07, [3300, 3900, 3400], .18)],
        [n(0, .34, [1800, 1850, 2050], .9, vib=(5, .2)), n(.42, .20, [2400, 2650, 2350], .9),
         n(.68, .14, [2100, 1900, 1800], .9), n(.86, .36, [1950, 2250, 2150], 1),
         n(1.30, .06, [3700, 3300, 3600], .2), n(1.39, .06, [3400, 3900, 3500], .17)],
    ],
}
FAR = {"chirp": .8, "tit": 1.0, "warbler": 1.1, "robin": 1.0, "blackbird": 1.25}   # how much echo


def smooth_noise(size, hz, rng):
    """Slow random wander, about -1 to 1, changing hz times a second."""
    count = max(4, int(size / RATE * hz) + 3)
    return PchipInterpolator(np.linspace(0, size - 1, count), rng.normal(0, .5, count))(np.arange(size))


def sing(note, rng):
    _, dur, pitches, amp, extra = note
    size = int(dur * RATE * rng.uniform(.95, 1.05))
    u = np.linspace(0, 1, size)
    semis = 12 * np.log2(np.array(pitches) * 2 ** (rng.normal(0, .15) / 12))
    curve = PchipInterpolator(np.linspace(0, 1, len(semis)), semis)(u)
    if "vib" in extra:
        rate, depth = extra["vib"]
        curve = curve + depth * np.sin(2 * np.pi * rate * u * dur) * np.sin(np.pi * u) ** .5
    curve = curve + .08 * smooth_noise(size, 60, rng)
    phase = 2 * np.pi * np.cumsum(2 ** (curve / 12)) / RATE
    tone = np.sin(phase) + .045 * np.sin(2 * phase + .6) + .014 * np.sin(3 * phase)
    # Breath: noise carried on the note itself, so it follows the pitch as a hiss around it.
    breath = sosfilt(butter(2, 350, fs=RATE, output="sos"), rng.normal(0, 1, size)) * np.sin(phase + 1)
    attack = extra.get("attack", .28)
    env = np.where(u < attack, np.sin(np.pi / 2 * u / attack) ** 2,
                   np.cos(np.pi / 2 * np.clip((u - attack) / (1 - attack), 0, .9999)) ** 1.3)
    env = np.clip(env, 0, 1) * (1 + .12 * smooth_noise(size, 45, rng))
    return amp * rng.uniform(.93, 1.07) * env * (tone + .25 * breath)


def outdoors(dry, far, rng, low=700):
    """A few reflections off trunks and walls, then a short diffuse tail that loses its highs."""
    size = int(.9 * RATE)
    t = np.arange(size) / RATE
    pan = rng.uniform(-.35, .35)                       # the game pans too, so stay near the middle
    wet = []
    for side in (-1, 1):
        ir = np.zeros(size)
        for _ in range(9):
            at = rng.uniform(.012, .11)
            ir[int(at * RATE)] += rng.choice([-1, 1]) * .16 * np.exp(-at / .06)
        tail = rng.normal(0, 1, size) * np.exp(-t / .16) * np.clip(t / .03, 0, 1) * .0045
        ir = sosfilt(butter(1, 3800, fs=RATE, output="sos"), ir + tail) * far
        wet.append(fftconvolve(dry, ir) + (1 + side * pan * .5) * np.pad(dry, (0, size - 1)))
    x = np.stack(wet, axis=1)
    x = sosfilt(butter(1, 7000 / far, fs=RATE, output="sos"), x, axis=0)          # air over distance
    return sosfilt(butter(2, low, "highpass", fs=RATE, output="sos"), x, axis=0)


def ffmpeg(args, x):
    return subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-y", "-f", "f32le", "-ar", str(RATE),
                           "-ac", "2", "-i", "-", *args], input=x.astype(np.float32).tobytes(),
                          capture_output=True, check=True).stderr.decode(errors="replace")


def loudness(x):
    # The meter needs 400 ms of sound; a shorter chirp is padded, as ebur128 gates out the silence.
    pad = np.zeros((int(.4 * RATE), 2))
    log = ffmpeg(["-af", "ebur128", "-f", "null", "-"], np.concatenate([pad, x, pad]))
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", log)[-1])


def encode(x, path):
    ffmpeg(["-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
            "-c:a", "libvorbis", "-q:a", "4", str(path)], x)


def finish(x, target):
    """Trim, fade and level a take."""
    loud = np.nonzero(np.abs(x).max(axis=1) > np.abs(x).max() * 10 ** (-52 / 20))[0]
    x = x[:loud[-1] + 1]                               # end where the echo is 52 dB down
    fade_in, fade_out = int(.004 * RATE), min(len(x) // 3, int(.15 * RATE))
    x[:fade_in] *= np.linspace(0, 1, fade_in)[:, None]
    x[-fade_out:] *= np.cos(np.linspace(0, np.pi / 2, fade_out))[:, None] ** 2
    x = x * 10 ** ((target - loudness(x)) / 20)
    x *= min(1, 10 ** (PEAK_MAX / 20) / np.abs(x).max())
    return x


def make(bird, index, notes):
    rng = np.random.default_rng([sum(map(ord, bird)), index])
    dry = np.zeros(int((max(m[0] + m[1] for m in notes) + .1) * RATE))
    for note in notes:
        voice = sing(note, rng)
        at = int((note[0] + (rng.uniform(0, .008) if note[0] else 0)) * RATE)
        dry[at:at + len(voice)] += voice
    x = finish(outdoors(dry, FAR[bird], rng), TARGET_LUFS)
    encode(x, OUT / f"garden-bird-{bird}-{index}.ogg")
    return f"{bird}-{index}", x


def preview(calls):
    """Every call in turn, then plain garden grass and a full-grown garden at in-game spacing."""
    rng = np.random.default_rng(7)
    parts = []
    for x in calls.values():
        parts += [x, np.zeros((int(.7 * RATE), 2))]
    # Mean gap in seconds for each bird, as average_pause_seconds in garden-tiles.lua.
    for gaps in ({"chirp": 40}, {"chirp": 40, "tit": 34, "warbler": 28, "robin": 22, "blackbird": 18}):
        scene = np.zeros((90 * RATE, 2))
        for bird, gap in gaps.items():
            t = rng.uniform(1, gap)
            while t < 85:
                x = calls[f"{bird}-{rng.integers(1, 4)}"] * rng.uniform(.5, 1)
                scene[int(t * RATE):int(t * RATE) + len(x)] += x[:len(scene) - int(t * RATE)]
                t += len(x) / RATE + gap * rng.uniform(.5, 1.5)
        parts += [np.zeros((2 * RATE, 2)), scene]
    encode(np.concatenate(parts), HERE / "garden-preview.ogg")


def sheet(calls):
    img = Image.new("RGB", (3 * 480, 5 * 200), (20, 20, 20))
    draw = ImageDraw.Draw(img)
    for i, (name, x) in enumerate(calls.items()):
        mono = np.pad(x.mean(axis=1), (0, max(0, int(2.6 * RATE) - len(x))))
        f, _, s = spectrogram(mono, RATE, nperseg=1024, noverlap=832)
        s = 10 * np.log10(s[f <= 10000] + 1e-14)
        s = (np.clip((s - s.max() + 70) / 70, 0, 1)[::-1] * 255).astype(np.uint8)
        px, py = i % 3 * 480, i // 3 * 200
        img.paste(Image.fromarray(s).resize((470, 175)), (px + 5, py + 20))
        peak = 20 * np.log10(np.abs(x).max())
        draw.text((px + 8, py + 4), f"{name}  {len(x) / RATE:.2f} s  peak {peak:.1f} dBFS  (0-10 kHz)",
                  fill=(230, 230, 230))
    img.save(HERE / "spectrograms.png")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    jobs = [(bird, i, notes) for bird, takes in CALLS.items() for i, notes in enumerate(takes, 1)]
    with ThreadPoolExecutor(4) as pool:
        calls = dict(pool.map(lambda j: make(*j), jobs))
        levels = list(pool.map(loudness, calls.values()))
    for (name, x), lufs in zip(calls.items(), levels):
        print(f"{name}: {len(x) / RATE:.2f} s, {lufs:.1f} LUFS, peak {20 * np.log10(np.abs(x).max()):.1f} dBFS")
    preview(calls)
    sheet(calls)


if __name__ == "__main__":
    main()
