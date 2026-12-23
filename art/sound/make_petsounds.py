"""Synthesize the pets' voices: meows, purrs and soft barks.

Same way of working as make_birdsong.py, whose echo and level meter this borrows: no samples, no service
and no key, and the same script always gives the same sounds.

- A voice is a buzz from the throat, rich in overtones, coloured by the hollows of the mouth (formants).
  A meow opens and closes the mouth on the way: "m-i-a-o-w". Its pitch rises, then falls.
- A bark is the same with a low, short, rough buzz that jumps up and drops, and a puff of breath.
- A purr is a soft low flutter, 25 beats a second, a little stronger breathing in than out.

Writes solarpunk/sound/pet-*.ogg and, next to this script, pet-spectrograms.png. Volumes in game are set
in prototypes/base/pets.lua.

    python art/sound/make_petsounds.py
"""
import numpy as np
from PIL import Image
from scipy.interpolate import PchipInterpolator
from scipy.signal import butter, lfilter, sosfilt, spectrogram

from make_birdsong import HERE, OUT, RATE, encode, finish, outdoors, smooth_noise

LUFS = {"meow": -25.0, "bark": -24.0, "purr": -30.0}


def curve(points, size): return PchipInterpolator(np.linspace(0, 1, len(points)), points)(np.linspace(0, 1, size))


def buzz(pitch, rng, tilt=1.1, rough=0.0):
    """Overtones of a gliding pitch up to 9 kHz, each fainter than the last; rough adds a growl an octave down."""
    size = len(pitch); f = pitch * (1 + .008 * smooth_noise(size, 30, rng) + .004 * smooth_noise(size, 90, rng))
    phase = 2 * np.pi * np.cumsum(f) / RATE; x = np.zeros(size)
    for k in range(1, 40):
        x += np.sin(k * phase + k * k * .3) * k ** -tilt * np.clip((9000 - k * f) / 2000, 0, 1)
    return x * (1 + rough * np.sin(phase / 2) + rough * .6 * smooth_noise(size, 140, rng))


def mouth(x, formants):
    """Two-pole hollows whose pitch moves: [(centres in Hz along the sound), width in Hz, loudness]."""
    out, block = np.zeros(len(x)), 256
    for points, width, amp in formants:
        c = curve(points, len(x)); z = np.zeros(2); y = np.zeros(len(x)); r = np.exp(-np.pi * width / RATE)
        for i in range(0, len(x), block):
            w = 2 * np.pi * c[i] / RATE
            y[i:i + block], z = lfilter([(1 - r) * np.sqrt(1 - 2 * r * np.cos(2 * w) + r * r)], [1, -2 * r * np.cos(w), r * r], x[i:i + block], zi=z)
        out += amp * y
    return out


def meow(rng, dur, pitch, open_at=.45):
    size = int(dur * RATE); u = np.linspace(0, 1, size)
    x = buzz(curve(pitch, size), rng, 1.0)
    x += .10 * rng.normal(0, 1, size) * np.abs(x)                                    # breath in the voice
    y = mouth(x, [([420, 620, 980, 1000, 760, 480], 160, 1.0), ([2300, 2500, 1900, 1650, 1250, 950], 240, .75), ([3500, 3700, 3500, 3300, 3100, 2900], 420, .35)])
    env = curve([0, .35, .85, 1, .8, .42, .12, 0], size) * np.clip((1 - u) / .06, 0, 1)
    return y * env


def bark(rng, pitch):
    size = int(rng.uniform(.13, .17) * RATE); u = np.linspace(0, 1, size)
    x = buzz(curve([pitch * .75, pitch * 1.25, pitch * 1.1, pitch * .8, pitch * .55], size), rng, .9, rough=.45)
    x = x / x.std() + .8 * rng.normal(0, 1, size) * np.exp(-u * 5)
    y = mouth(x, [([520, 900, 780, 560], 190, 1.0), ([1300, 1750, 1500, 1200], 260, .7), ([2700, 2900, 2700, 2500], 500, .22)])
    return y * np.clip(u / .06, 0, 1) * np.exp(-(np.clip(u - .25, 0, 1) * 3.2) ** 1.5)


def purr(rng, breaths=3):
    parts = []
    for i in range(breaths):
        for rate, dur, amp in ((26.5, .95, 1.0), (24.0, 1.10, .72)):                  # in, out
            size = int(dur * RATE); t = np.arange(size) / RATE
            beat = 2 * np.pi * np.cumsum(rate * (1 + .03 * smooth_noise(size, 6, rng))) / RATE
            pulse = np.exp(-((beat / (2 * np.pi)) % 1) * 7)
            n = rng.normal(0, 1, size)
            low = sosfilt(butter(2, [90, 420], "bandpass", fs=RATE, output="sos"), n)
            high = sosfilt(butter(2, [700, 2200], "bandpass", fs=RATE, output="sos"), n) * .16
            hum = .35 * np.sin(beat * 4) + .22 * np.sin(beat * 6 + 1)
            env = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** .45
            parts.append(amp * (low / low.std() + high / low.std() + hum) * pulse * env); parts.append(np.zeros(int(.05 * RATE)))
    return np.concatenate(parts)


def join(*voices):
    x = np.zeros(max(int(t * RATE) + len(v) for t, v in voices))
    for t, v in voices: x[int(t * RATE):int(t * RATE) + len(v)] += v
    return x


def main():
    g = np.random.default_rng
    calls = {
        "meow-1": meow(g(1), .62, [560, 640, 720, 690, 610, 520]),
        "meow-2": meow(g(2), .42, [600, 700, 760, 700, 640]),
        "meow-3": meow(g(3), .80, [520, 590, 680, 700, 640, 560, 470]),
        "bark-1": bark(g(4), 330), "bark-3": bark(g(6), 300),
        "bark-2": join((0, bark(g(5), 340)), (.27, .85 * bark(g(7), 315))),
        "purr-1": purr(g(8)), "purr-2": purr(g(9)),
    }
    strips = []
    for name, dry in calls.items():
        kind = name.split("-")[0]; dry = dry / np.abs(dry).max()
        x = outdoors(dry, .35 if kind == "purr" else .45, g(20), low=70); x = finish(x, LUFS[kind]); encode(x, OUT / f"pet-{name}.ogg")
        f, t, s = spectrogram(x.mean(-1) if x.ndim > 1 and x.shape[-1] == 2 else x.mean(0), RATE, nperseg=1024, noverlap=896)
        d = np.clip((10 * np.log10(s[:186] + 1e-14) + 110) / 60, 0, 1)
        strips.append(Image.fromarray((d[::-1] * 255).astype(np.uint8)).resize((400, 186)))
        print(f"{name}: {len(dry) / RATE:.2f} s, peak {20 * np.log10(np.abs(x).max()):.1f} dB")
    sheet = Image.new("L", (1620, 2 * 196), 90)
    for i, s in enumerate(strips): sheet.paste(s, (i % 4 * 405, i // 4 * 196))
    sheet.save(HERE / "pet-spectrograms.png")


if __name__ == "__main__": main()
