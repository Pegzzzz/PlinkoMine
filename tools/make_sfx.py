"""Plinko Miner chiptune sound effects (original, procedural).

    python3 tools/make_sfx.py   -> writes .ogg files into art/sfx/ (needs numpy + ffmpeg)
"""
import os
import subprocess
import wave

import numpy as np

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "sfx")
SR = 44100
os.makedirs(OUT, exist_ok=True)


def t(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, r=None):
    e = np.ones(n)
    na = max(1, int(SR * a))
    e[:na] = np.linspace(0, 1, na)
    if r is None:
        e *= np.linspace(1, 0, n) ** 2
    return e


def square(f, d, duty=0.5):
    x = t(d)
    ph = np.cumsum(np.full(len(x), 1.0) * (f if np.isscalar(f) else 0) / SR) if np.isscalar(f) else np.cumsum(f / SR)
    return np.where((ph % 1) < duty, 1.0, -1.0)


def tone(f0, f1, d, kind="square", duty=0.5):
    n = int(SR * d)
    f = np.linspace(f0, f1, n)
    ph = np.cumsum(f / SR)
    if kind == "square":
        w = np.where((ph % 1) < duty, 1.0, -1.0)
    elif kind == "tri":
        w = 2 * np.abs(2 * (ph % 1) - 1) - 1
    else:
        w = np.sin(2 * np.pi * ph)
    return w * env(n)


def noise(d, lp=1.0):
    n = int(SR * d)
    w = np.random.default_rng(3).uniform(-1, 1, n)
    if lp < 1:
        for i in range(1, n):
            w[i] = w[i - 1] + lp * (w[i] - w[i - 1])
    return w * env(n)


def seq(notes, d, kind="square", duty=0.5, gap=0.0):
    out = []
    for f in notes:
        out.append(tone(f, f, d, kind, duty))
        if gap:
            out.append(np.zeros(int(SR * gap)))
    return np.concatenate(out)


def mix(*parts):
    n = max(len(p) for p in parts)
    o = np.zeros(n)
    for p in parts:
        o[: len(p)] += p
    return o


def save(name, x, vol=0.35):
    x = x / max(1e-9, np.max(np.abs(x))) * vol
    wav = os.path.join(OUT, name + ".wav")
    with wave.open(wav, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(wav)


N = lambda k: 440 * 2 ** ((k - 69) / 12)  # midi note -> Hz

# soft "bloop" when a pickaxe is dropped
save("drop", tone(260, 520, 0.08, "sine") * np.exp(-np.linspace(0, 4, int(SR * 0.08))), 0.22)
# marimba-like "tok" (the game pitches it per row, so a falling pickaxe plays a little tune)
_x = t(0.22)
save("hit", (np.sin(2 * np.pi * 659 * _x) + 0.35 * np.sin(2 * np.pi * 659 * 4 * _x) * np.exp(-_x * 40)) * np.exp(-_x * 18) * np.minimum(1, _x / 0.002), 0.3)
# tiny glassy "tink" when a nugget lands in a cart
_y = t(0.12)
save("nugget", (np.sin(2 * np.pi * 1568 * _y) + 0.3 * np.sin(2 * np.pi * 3136 * _y)) * np.exp(-_y * 35), 0.2)
save("buy", seq([N(76), N(83), N(88)], 0.05, "square", 0.5), 0.3)
save("chest", seq([N(72), N(76), N(79), N(84), N(88)], 0.07, "square", 0.25), 0.35)
save("skill", mix(tone(200, 1600, 0.35, "square", 0.3), tone(400, 3200, 0.35, "sine") * 0.4), 0.3)
save("zone", mix(seq([N(60), N(64), N(67), N(72)], 0.12, "square", 0.5), seq([N(48), N(52), N(55), N(60)], 0.12, "tri")), 0.4)
save("levelup", seq([N(72), N(76), N(79), N(84), N(79), N(84), N(88)], 0.06, "square", 0.25), 0.35)
save("golem", mix(tone(140, 50, 0.25, "square", 0.5), noise(0.18, 0.2) * 0.6), 0.45)
save("shatter", mix(noise(0.12, 0.6), tone(600, 200, 0.1, "square", 0.25) * 0.3), 0.25)
save("fever", mix(seq([N(72), N(76), N(79), N(83), N(84), N(88), N(91), N(96)] * 2, 0.045, "square", 0.25), tone(100, 400, 0.72, "tri") * 0.5), 0.4)
save("boom", mix(noise(0.45, 0.15), tone(120, 30, 0.45, "square", 0.5) * 0.7), 0.5)
save("jackpot", seq([N(84), N(88), N(91), N(96), N(91), N(96), N(100)], 0.05, "square", 0.5), 0.35)
save("rainbow", seq([N(n) for n in (72, 74, 76, 79, 81, 84, 86, 88, 91, 93, 96)], 0.035, "square", 0.25), 0.35)
print("wrote", len(os.listdir(OUT)), "sounds")
