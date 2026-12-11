"""Plinko Miner v0.11 SOFT sound effects: marimba, bells and muffled thumps instead of
chiptune square waves (players found the old ones harsh). Original and procedural.

    python3 tools/make_sfx_soft.py   -> art/sfx_soft/*.ogg (needs numpy, scipy, ffmpeg)
"""
import os
import subprocess
import wave

import numpy as np
from scipy.signal import butter, lfilter

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "sfx_soft")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(5)


def t(d):
    return np.arange(int(SR * d)) / SR


def env(d, a=0.004, k=8.0):
    x = t(d)
    e = np.exp(-x * k)
    na = max(1, int(SR * a))
    e[:na] *= np.linspace(0, 1, na)
    return e


def lp(x, hz):
    b, a = butter(2, hz / (SR / 2))
    return lfilter(b, a, x)


def marimba(f, d=0.35, k=14):
    x = t(d)
    w = np.sin(2 * np.pi * f * x) + 0.25 * np.sin(2 * np.pi * f * 4 * x) * np.exp(-x * 40)
    return w * env(d, 0.003, k)


def bell(f, d=0.9, k=4.5):
    x = t(d)
    w = np.sin(2 * np.pi * f * x) + 0.4 * np.sin(2 * np.pi * f * 2.76 * x) * np.exp(-x * 6) + 0.2 * np.sin(2 * np.pi * f * 5.4 * x) * np.exp(-x * 12)
    return w * env(d, 0.004, k)


def noise(d, hz, k=10):
    return lp(rng.uniform(-1, 1, int(SR * d)), hz) * env(d, 0.005, k)


def mixat(parts, d):
    out = np.zeros(int(SR * d))
    for at, x, v in parts:
        i = int(at * SR)
        n = min(len(x), len(out) - i)
        out[i:i + n] += x[:n] * v
    return out


def note(m):
    return 440 * 2 ** ((m - 69) / 12)


def save(name, x, peak):
    x = lp(x, 6000)
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    fade = int(0.01 * SR)
    x[-fade:] *= np.linspace(1, 0, fade)
    wav = os.path.join(OUT, name + ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32000).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(wav)


def main():
    # ore hit: a tiny soft wooden "tok" (pitched per row by the game)
    save("hit", marimba(note(72), 0.18, 22), 0.35)
    # nugget into cart: soft glassy tick
    save("nugget", bell(note(91), 0.25, 18), 0.22)
    # pickaxe drop: soft low pluck
    save("drop", mixat([(0, marimba(note(55), 0.2, 20), 1), (0, noise(0.08, 900, 40), 0.2)], 0.2), 0.3)
    # pickaxe breaks: muffled crumble
    save("shatter", mixat([(0, noise(0.18, 1200, 22), 1), (0, marimba(note(50), 0.12, 30), 0.4)], 0.18), 0.3)
    # explosion: low warm thump
    x = t(0.45)
    thump = np.sin(2 * np.pi * (90 - 50 * x / 0.45) * x) * env(0.45, 0.003, 9)
    save("boom", thump + noise(0.45, 500, 9) * 0.5, 0.55)
    # buy: two soft bells
    save("buy", mixat([(0, bell(note(79), 0.5, 7), 1), (0.07, bell(note(84), 0.6, 6), 0.8)], 0.7), 0.4)
    # level up: gentle rising arpeggio
    save("levelup", mixat([(i * 0.09, bell(note(m), 0.9, 4.5), 1 - i * 0.1) for i, m in enumerate((72, 76, 79, 84))], 1.3), 0.45)
    # jackpot: sparkly chime run
    save("jackpot", mixat([(i * 0.06, bell(note(m), 1.0, 4), 0.9) for i, m in enumerate((79, 83, 86, 91, 95, 98))], 1.5), 0.5)
    # new zone: warm swelling chord
    x = t(2.0)
    sw = sum(np.sin(2 * np.pi * note(m) * x) for m in (60, 64, 67, 72)) * np.minimum(1, x / 0.4) * np.exp(-x * 1.5)
    save("zone", sw + mixat([(0.2, bell(note(84), 1.5, 3), 0.6)], 2.0), 0.5)
    # golem hit: soft low knock
    save("golem", mixat([(0, marimba(note(43), 0.3, 12), 1), (0, noise(0.12, 700, 30), 0.3)], 0.3), 0.45)
    # rainbow nugget: shimmer
    save("rainbow", mixat([(i * 0.03, bell(note(m), 0.6, 7), 0.6) for i, m in enumerate((84, 88, 91, 96, 100))], 0.9), 0.4)
    # fever: soft rising pad
    x = t(1.2)
    f = 300 + 300 * x / 1.2
    save("fever", np.sin(2 * np.pi * np.cumsum(f) / SR) * np.minimum(1, x / 0.3) * np.exp(-x * 1.2) + mixat([(0.5, bell(note(88), 0.7, 5), 0.5)], 1.2), 0.4)
    # chest: music-box two notes
    save("chest", mixat([(0, bell(note(84), 0.7, 6), 1), (0.12, bell(note(91), 0.8, 5), 0.9)], 1.0), 0.4)
    # skill: airy whoosh + bell
    save("skill", noise(0.4, 1500, 6) * 0.5 + mixat([(0.05, bell(note(81), 0.5, 7), 0.7)], 0.4), 0.4)
    print("wrote soft sfx to", os.path.abspath(OUT))


if __name__ == "__main__":
    main()
