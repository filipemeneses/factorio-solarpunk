"""Synthesize the retrofit workbench's own sounds: its small motor, and its timber wheel as it turns.

The motor is a low, even hum that loops: a coil on the grid, its overtones, and a slow breath of air. The wheel is a sixth of a turn, 0.93 s: a soft rumble of wood that swells and dies as the
wheel speeds up and slows down, with a dull knock for each of the four teeth that pass the pinion, never quite alike in the three takes. No samples: the same script gives the same sounds.
The arm, the panel that goes home and the old one that lands are the game's own sounds.

Levels are vanilla's: the hum as loud as the assembling machine 1's (assembling-machine-t1-1, -31.6 LUFS), the wheel as its accents (assembling-machine-t1-mech-movement, -30.6).
The volumes in the game are in prototypes/base/retrofit-workbench.lua. Needs numpy, scipy and ffmpeg.

    python art/sound/make_workbench.py
"""
import numpy as np
from scipy.signal import butter, sosfilt

from make_birdsong import OUT, RATE, encode, loudness

HUM, TURN = -31.6, -30.6


def band(x, low, high, order=2):
    return sosfilt(butter(order, [low, high], "bandpass", fs=RATE, output="sos"), x)


def noise(seed, n):
    return np.random.default_rng(seed).standard_normal(n)


def level(x, target):
    x = np.repeat(x[:, None], 2, axis=1) if x.ndim == 1 else x
    long = np.concatenate([x] * 3)                         # the meter wants more than a second
    return x * 10 ** ((target - loudness(long)) / 20)


def motor(seconds=4):
    """Everything in it repeats after `seconds`, so it loops without a seam."""
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    sway = 1 + .10 * np.sin(2 * np.pi * t / seconds) + .05 * np.sin(2 * np.pi * 3 * t / seconds + 1)
    tones = sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in ((50, .5, 0), (100, 1, .4), (150, .22, 1.1), (200, .34, 2), (300, .10, .7), (400, .05, 1.9)))
    f = np.fft.rfftfreq(n, 1 / RATE)                       # noise made in the spectrum repeats by itself
    phase = np.random.default_rng(4).uniform(0, 2 * np.pi, len(f))
    air = np.fft.irfft(np.exp(1j * phase) * np.exp(-((np.log2(np.maximum(f, 1) / 230)) / 1.1) ** 2), n)
    x = tones * sway + 1.1 * air / air.std() * (1 + .12 * np.sin(2 * np.pi * 2 * t / seconds + 2))
    return np.stack([x, np.roll(x, 90)], axis=1)           # 2 ms apart: a little width


def wheel(seed, seconds=.93):
    n, tail = int(seconds * RATE), int(.16 * RATE)
    u = np.linspace(0, 1, n)
    speed = np.concatenate([(6 * u * (1 - u) / 1.5) ** 1.3, np.zeros(tail)])
    rumble = band(noise(seed, n + tail), 70, 260) + .30 * band(noise(seed + 50, n + tail), 300, 700)
    x = .8 * rumble / rumble.std() * speed * (1 + .25 * band(noise(seed + 90, n + tail), 5, 14, 1) * 12)
    angle = u * u * (3 - 2 * u)
    rng = np.random.default_rng(seed + 7)
    for k in range(4):                                     # a tooth of the wheel meets one of the pinion
        i = int(np.searchsorted(angle, (k + .5) / 4) + rng.integers(-300, 300))
        length = int(.12 * RATE)
        s = np.arange(length) / RATE
        knock = sum(a * np.sin(2 * np.pi * f * rng.uniform(.96, 1.04) * s) * np.exp(-s * d) for f, a, d in ((190, 1, 42), (330, .6, 60), (610, .22, 95)))
        knock *= np.minimum(1, s / .003) * rng.uniform(.75, 1.1) * (.5 + .5 * speed[i])
        end = min(len(x), i + length)
        x[i:end] += 2.6 * knock[:end - i]
    x = sosfilt(butter(2, 2400, "lowpass", fs=RATE, output="sos"), x)
    x[-tail:] *= np.linspace(1, 0, tail) ** 2
    left = np.concatenate([x, np.zeros(130)])
    return np.stack([left, .94 * np.roll(left, 130)], axis=1)


if __name__ == "__main__":
    encode(level(motor(), HUM), OUT / "retrofit-workbench-motor.ogg")
    for k in range(3):
        encode(level(wheel(11 + k), TURN), OUT / f"retrofit-workbench-wheel-{k + 1}.ogg")
    for path in sorted(OUT.glob("retrofit-workbench-*.ogg")):
        print(path.name, path.stat().st_size, "bytes")
