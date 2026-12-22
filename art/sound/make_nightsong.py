"""Synthesize the gardens' night voices: three crickets, a nightjar, a nightingale, an owl and frogs.

Same way of working as make_birdsong.py, whose singer, echo and level meter this borrows: no samples,
no service and no key, and the same script always gives the same sounds.

- Whistlers (nightingale, owl) are scores of gliding notes, as the day birds.
- Trillers (crickets, nightjar) are one steady tone switched on and off in pulses, as wings and
  throats do it. Pitch and pulse rate tell them apart.
- Frogs are a train of clicks ringing in two hollows, the throat and the vocal sac.

The pitches keep clear of vanilla's forest at night: rasps round 2.2 kHz, dry ticks round 5 kHz and
purrs under 1 kHz. Every call is levelled to TARGET_LUFS and written to solarpunk/sound/ as 44.1 kHz stereo Ogg
Vorbis. Volumes in game are set in prototypes/base/garden-tiles.lua and prototypes/base/frogs.lua.
Also writes night-spectrograms.png next to this script.

Needs numpy, scipy, Pillow and ffmpeg.

    python art/sound/make_nightsong.py
"""
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from PIL import Image, ImageDraw
from scipy.signal import butter, lfilter, sosfilt, spectrogram

from make_birdsong import HERE, OUT, RATE, encode, finish, loudness, n, outdoors, run, sing, smooth_noise

TARGET_LUFS = -26.0


def mix(voices):
    """Lay (start in seconds, samples) pairs over each other."""
    x = np.zeros(max(int(t * RATE) + len(v) for t, v in voices) + int(.1 * RATE))
    for t, v in voices:
        x[int(t * RATE):int(t * RATE) + len(v)] += v
    return x


def swell(size, rise, fall):
    """A gentle beginning and end, in seconds."""
    t = np.arange(size) / RATE
    return np.sin(np.pi / 2 * np.clip(np.minimum(t / rise, t[::-1] / fall), 0, 1)) ** 2


def pulse(dur, hz, rng, amp=1.0, noise=0.0):
    """One stroke of a wing: a short tone that rises faster than it dies."""
    size = int(dur * RATE)
    u = np.linspace(0, 1, size)
    phase = 2 * np.pi * hz * (1 - .012 * u) * u * dur
    tone = np.sin(phase) + .03 * np.sin(2 * phase)
    if noise:
        band = butter(2, [hz * .75, min(hz * 1.35, 15000)], "bandpass", fs=RATE, output="sos")
        rough = sosfilt(band, rng.normal(0, 1, size + 400))[400:]
        tone = tone * (1 - noise) + rough / rough.std() * .7 * noise
    return amp * rng.uniform(.9, 1.1) * tone * np.sin(np.pi * u ** .7) ** 1.2


def field_cricket(rng, chirps, hz, gap):
    """Four strokes to a chirp, each louder than the last, about three chirps a second."""
    voices, t = [], 0
    for i in range(chirps):
        shape = min(1, .45 + .2 * i, .4 + .25 * (chirps - i))    # it starts and stops softly
        for k, amp in enumerate((.35, .7, .95, 1)):
            voices.append((t + k * .034, pulse(.019, hz * rng.uniform(.997, 1.003), rng, amp * shape)))
        t += gap * rng.uniform(.95, 1.06)
    return mix(voices)


def tree_cricket(rng, notes, hz, length):
    """Long mellow trills, low for a cricket."""
    voices, t = [], 0
    for _ in range(notes):
        size = int(length * rng.uniform(.9, 1.12) * RATE)
        s = np.arange(size) / RATE
        phase = 2 * np.pi * np.cumsum(hz * (1 + .0015 * smooth_noise(size, 8, rng))) / RATE
        beat = np.clip(np.sin(2 * np.pi * 46 * s), 0, 1) ** .8
        voices.append((t, (np.sin(phase) + .03 * np.sin(2 * phase)) * beat * swell(size, .16, .12)))
        t += size / RATE + rng.uniform(.30, .42)
    return mix(voices)


def bush_cricket(rng, calls, hz):
    """A short dry "tsit" from a shrub, and now and then one that answers further off."""
    voices, t = [], 0
    for i in range(calls):
        amp = 1 if i % 2 == 0 else .5
        for k in range(3):
            voices.append((t + k * .026, pulse(.022, hz * (1 if i % 2 == 0 else 1.07), rng, amp * (.6, .85, 1)[k], .55)))
        t += rng.uniform(.42, .62)
    return mix(voices)


def nightjar(rng, stretches, hz):
    """A far, even churr that drops to a slower gear and climbs back."""
    rate, pitch = [], []
    for seconds, fast in stretches:
        size = int(seconds * RATE)
        rate.append(np.full(size, 39.0 if fast else 27.0))
        pitch.append(np.full(size, hz if fast else hz * .89))
    rate, pitch = np.concatenate(rate), np.concatenate(pitch)
    slide = np.hanning(int(.06 * RATE))                          # the change of gear takes 60 ms
    slide /= slide.sum()
    pad = len(slide)
    rate, pitch = (np.convolve(np.pad(v, pad, "edge"), slide, "same")[pad:-pad] for v in (rate, pitch))
    beat = np.clip(.25 + np.sin(2 * np.pi * np.cumsum(rate) / RATE), 0, None) ** 1.1
    phase = 2 * np.pi * np.cumsum(pitch * (1 + .004 * smooth_noise(len(pitch), 20, rng))) / RATE
    return (np.sin(phase) + .10 * np.sin(2 * phase)) * beat * swell(len(pitch), .7, .6)


def frog(rng, croaks, throat, rate, length, gap):
    """Clicks in a train that quickens a little, ringing in the throat and in the vocal sac."""
    voices, t = [], 0
    for i in range(croaks):
        size = int(length * rng.uniform(.92, 1.08) * RATE)
        u = np.linspace(0, 1, size)
        beats = np.cumsum(rate * (.9 + .25 * u) * (1 + .03 * smooth_noise(size, 30, rng))) / RATE
        clicks = np.diff(np.floor(beats), prepend=0) * rng.uniform(.8, 1.1, size)
        voice = 0
        for hz, ring, amp in ((throat, .011, 1), (throat * 2.35, .006, .45), (throat * .5, .012, .3)):
            w, r = 2 * np.pi * hz * rng.uniform(.98, 1.02) / RATE, np.exp(-1 / (ring * RATE))
            voice = voice + amp * lfilter([np.sin(w)], [1, -2 * r * np.cos(w), r * r], clicks)
        voices.append((t, voice * np.sin(np.pi * u ** .8) ** .8 * (.75 + .25 * (i > 0))))
        t += gap * rng.uniform(.93, 1.1)
    return mix(voices)


def song(rng, notes):
    return mix([(note[0], sing(note, rng)) for note in notes])


# The owl: a long hoot, a rest, a short one and a last that quavers. Over in four seconds.
def hoots(hz, *parts):
    notes = []
    for t, dur, amp, quaver in parts:
        if quaver:
            notes += run(t, 5, .085, .10, [hz * .97, hz, hz * .98], amp * .45, amp_step=1.16)
            t += .43
        notes.append(n(t, dur, [hz * .94, hz, hz, hz * .985, hz * .93], amp, attack=.22, vib=(5, .12)))
    return notes


# The nightingale: slow whistles that swell, and rich quick figures, each phrase apart.
NIGHTINGALE = [
    run(0, 6, .30, .24, [2750, 2650, 2500], .30, amp_step=1.25) + run(1.92, 7, .095, .07, [2300, 3000, 2100], .85),
    run(0, 4, .20, .13, [1900, 2500, 2050], .7, amp_step=1.1) + run(.92, 9, .072, .055, [3300, 2700, 2300], .7, step=.99)
    + [n(1.66, .22, [2500, 3300, 2900], .6)],
    run(0, 5, .34, .28, [2350, 2300, 2180], .28, amp_step=1.3) + run(1.80, 3, .17, .13, [1800, 2700, 1900], 1),
    [n(0, .10, [3100, 2500, 2700], .6), n(.16, .12, [2200, 2900, 2500], .8)]
    + run(.42, 6, .125, .095, [1750, 2350, 1850], .95, step=1.015) + run(1.26, 6, .06, .045, [3500, 2900, 2500], .5, amp_step=.88),
]

# name: (how much echo, the lowest pitch kept, takes)
VOICES = {
    "cricket": (.55, 1500, [lambda r, a=a: field_cricket(r, *a) for a in
                            ((6, 4350, .34), (8, 4420, .32), (5, 4280, .37), (7, 4500, .33), (9, 4330, .31))]),
    "tree-cricket": (.6, 1200, [lambda r, a=a: tree_cricket(r, *a) for a in
                                ((3, 3050, .75), (2, 3110, 1.0), (4, 3000, .55), (3, 3150, .65))]),
    "bush-cricket": (.5, 2500, [lambda r, a=a: bush_cricket(r, *a) for a in
                                ((1, 7300), (3, 7100), (2, 7500), (4, 7250))]),
    "nightjar": (1.3, 700, [lambda r, a=a: nightjar(r, *a) for a in
                            ((((2.2, 1), (.7, 0), (1.6, 1)), 1720), (((1.4, 1), (.9, 0), (2.4, 1), (.5, 0)), 1690),
                             (((3.6, 1), (.8, 0)), 1750))]),
    "nightingale": (1.25, 700, [lambda r, s=s: song(r, s) for s in NIGHTINGALE]),
    "owl": (1.7, 350, [lambda r, s=s: song(r, s) for s in (
        hoots(790, (0, .75, .85, 0), (2.0, .16, .4, 0), (2.45, .95, 1, 1)),
        hoots(760, (0, .85, 1, 0), (2.2, .80, .8, 1)),
        hoots(820, (0, .18, .4, 0), (.42, 1.0, 1, 1)))]),
    "frog": (.8, 280, [lambda r, a=a: frog(r, *a) for a in
                       ((3, 960, 58, .15, .25), (2, 900, 52, .19, .32), (5, 1010, 64, .12, .20), (1, 860, 46, .26, .3),
                        (4, 940, 60, .13, .23), (2, 1050, 66, .16, .28))]),
}


def make(voice, index, take):
    far, low, _ = VOICES[voice]
    rng = np.random.default_rng([sum(map(ord, voice)), index])
    x = finish(outdoors(take(rng), far, rng, low), TARGET_LUFS)
    encode(x, OUT / f"garden-night-{voice}-{index}.ogg")
    return f"{voice}-{index}", x


def sheet(calls):
    img = Image.new("RGB", (6 * 330, len(VOICES) * 180), (20, 20, 20))
    draw = ImageDraw.Draw(img)
    for name, x in calls.items():
        voice, index = name.rsplit("-", 1)
        mono = np.pad(x.mean(axis=1), (0, max(0, int(4 * RATE) - len(x))))
        f, _, s = spectrogram(mono, RATE, nperseg=1024, noverlap=832)
        s = 10 * np.log10(s[f <= 10000] + 1e-14)
        s = (np.clip((s - s.max() + 60) / 60, 0, 1)[::-1] * 255).astype(np.uint8)
        px, py = (int(index) - 1) * 330, list(VOICES).index(voice) * 180
        img.paste(Image.fromarray(s).resize((322, 156)), (px + 4, py + 20))
        draw.text((px + 6, py + 4), f"{name}  {len(x) / RATE:.2f} s  (0-10 kHz)", fill=(230, 230, 230))
    img.save(HERE / "night-spectrograms.png")


def main():
    jobs = [(voice, i, take) for voice, (_, _, takes) in VOICES.items() for i, take in enumerate(takes, 1)]
    with ThreadPoolExecutor(6) as pool:
        calls = dict(pool.map(lambda j: make(*j), jobs))
        levels = list(pool.map(loudness, calls.values()))
    for (name, x), lufs in zip(calls.items(), levels):
        print(f"{name}: {len(x) / RATE:.2f} s, {lufs:.1f} LUFS, peak {20 * np.log10(np.abs(x).max()):.1f} dBFS")
    sheet(calls)


if __name__ == "__main__":
    main()
