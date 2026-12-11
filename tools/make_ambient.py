"""Plinko Miner v0.10 music: calm, relaxing loops (adventure-harp, aquatic ambient,
music box, ocarina...). One original procedural track per zone and per world.

    python3 tools/make_ambient.py            -> art/music2/zone_1.ogg .. zone_15.ogg, world_*.ogg
    python3 tools/make_ambient.py 3 backrooms -> only those

No drums, soft attacks, lots of reverb, slow tempos. Every loop is seamless
(the reverb tail is folded back onto the start). Needs numpy, scipy, ffmpeg.
"""
import os
import subprocess
import sys
import wave

import numpy as np
from scipy.signal import lfilter, butter

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "music2")
SR = 32000
os.makedirs(OUT, exist_ok=True)

MODES = {
    "major": [0, 2, 4, 5, 7, 9, 11],
    "minor": [0, 2, 3, 5, 7, 8, 10],
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "lydian": [0, 2, 4, 6, 7, 9, 11],
    "mixo": [0, 2, 4, 5, 7, 9, 10],
    "penta": [0, 2, 4, 7, 9],
}

# style: harp | aquatic | musicbox | ocarina | warm | backrooms | brainrot
TRACKS = {
    "zone_1": dict(root=60, mode="major", bpm=78, prog=[0, 3, 4, 0, 5, 3, 1, 4], style="harp"),
    "zone_2": dict(root=57, mode="dorian", bpm=70, prog=[0, 3, 0, 6, 0, 3, 5, 4], style="aquatic"),
    "zone_3": dict(root=64, mode="lydian", bpm=72, prog=[0, 1, 0, 4, 5, 1, 3, 4], style="musicbox"),
    "zone_4": dict(root=62, mode="major", bpm=80, prog=[0, 4, 5, 3, 0, 4, 3, 4], style="harp"),
    "zone_5": dict(root=55, mode="dorian", bpm=74, prog=[0, 6, 3, 4, 0, 6, 5, 4], style="warm"),
    "zone_6": dict(root=53, mode="mixo", bpm=84, prog=[0, 3, 0, 6, 0, 3, 4, 4], style="ocarina"),
    "zone_7": dict(root=62, mode="minor", bpm=72, prog=[0, 5, 3, 6, 0, 5, 3, 4], style="ocarina"),
    "zone_8": dict(root=55, mode="dorian", bpm=76, prog=[0, 3, 6, 4, 0, 3, 5, 4], style="warm"),
    "zone_9": dict(root=59, mode="minor", bpm=64, prog=[0, 5, 2, 6, 0, 5, 3, 4], style="aquatic"),
    "zone_10": dict(root=57, mode="lydian", bpm=70, prog=[0, 1, 4, 0, 5, 1, 3, 4], style="musicbox"),
    "zone_11": dict(root=65, mode="major", bpm=82, prog=[0, 3, 4, 0, 5, 3, 1, 4], style="harp"),
    "zone_12": dict(root=60, mode="dorian", bpm=76, prog=[0, 0, 5, 5, 3, 3, 4, 4], style="aquatic"),
    "zone_13": dict(root=63, mode="major", bpm=62, prog=[0, 5, 3, 4, 0, 5, 1, 4], style="musicbox"),
    "zone_14": dict(root=54, mode="minor", bpm=72, prog=[0, 6, 5, 4, 0, 6, 5, 4], style="warm"),
    "zone_15": dict(root=60, mode="lydian", bpm=66, prog=[0, 5, 1, 4, 3, 5, 1, 4], style="ocarina"),
    "world_backrooms": dict(root=58, mode="major", bpm=68, prog=[0, 5, 3, 4, 0, 5, 3, 4], style="backrooms"),
    "world_brainrot": dict(root=62, mode="mixo", bpm=96, prog=[0, 3, 4, 0, 0, 3, 6, 4], style="brainrot"),
    "world_blocklands": dict(root=60, mode="lydian", bpm=62, prog=[0, 4, 5, 3, 0, 4, 1, 4], style="warm"),
    "world_pixel": dict(root=64, mode="major", bpm=86, prog=[0, 3, 4, 0, 5, 3, 4, 4], style="musicbox"),
    "world_orbit": dict(root=57, mode="lydian", bpm=56, prog=[0, 1, 0, 4, 5, 1, 4, 4], style="aquatic"),
    "world_obby": dict(root=62, mode="major", bpm=84, prog=[0, 4, 5, 3, 0, 4, 3, 4], style="harp"),
}


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def adsr(n, a, d, s, r):
    e = np.full(n, s, dtype=np.float64)
    na = max(1, min(n, int(a * SR)))
    e[:na] = np.linspace(0, 1, na)
    nd = max(0, min(n - na, int(d * SR)))
    if nd:
        e[na:na + nd] = np.linspace(1, s, nd)
    nr = max(1, min(n, int(r * SR)))
    e[n - nr:] *= np.linspace(1, 0, nr)
    return e


def lp(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    return lfilter([1 - a], [1, -a], x)


def pluck(m, dur, bright=0.5, rng=None):
    """Karplus-Strong string: harp / guitar-ish."""
    f = hz(m)
    n = int(dur * SR)
    p = max(2, int(SR / f))
    rng = rng or np.random.default_rng(int(m * 7))
    buf = rng.uniform(-1, 1, p)
    buf = lp(lp(buf, 900 + 3000 * bright), 900 + 3000 * bright)
    out = np.zeros(n)
    decay = 0.996 + 0.003 * (1 - bright)
    # vectorised in chunks of one period
    cur = buf.copy()
    i = 0
    while i < n:
        k = min(p, n - i)
        out[i:i + k] = cur[:k]
        nxt = 0.5 * (cur + np.roll(cur, -1)) * decay
        cur = nxt
        i += p
    return out * adsr(n, 0.006, 0.05, 1, 0.08)


def kalimba(m, dur):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = hz(m)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 3.5) + 0.35 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 14)
    return x * adsr(n, 0.002, 0.01, 1, 0.05)


def musicbox(m, dur):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = hz(m + 12)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 2.2) + 0.25 * np.sin(2 * np.pi * f * 3.01 * t) * np.exp(-t * 6) + 0.12 * np.sin(2 * np.pi * f * 6.2 * t) * np.exp(-t * 12)
    return x * adsr(n, 0.001, 0.01, 1, 0.05)


def flute(m, dur, vib=5.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = hz(m) * (1 + 0.006 * np.sin(2 * np.pi * vib * t) * np.clip(t / 0.4, 0, 1))
    ph = np.cumsum(f) / SR
    x = np.sin(2 * np.pi * ph) + 0.18 * np.sin(4 * np.pi * ph) + 0.06 * np.sin(6 * np.pi * ph)
    breath = lp(np.random.default_rng(int(m)).uniform(-1, 1, n), 2500) * 0.05
    return (x + breath) * adsr(n, 0.09, 0.2, 0.8, min(0.25, dur * 0.4))


def pad(ms, dur, cutoff=900, detune=0.004):
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for m in ms:
        for d in (-detune, 0, detune):
            ph = (t * hz(m) * (1 + d)) % 1
            x += 2 * ph - 1
    x = lp(lp(x, cutoff), cutoff)
    return x / (3 * len(ms)) * adsr(n, min(1.2, dur * 0.3), 0.5, 0.85, min(1.2, dur * 0.3))


def soft_bass(m, dur):
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * hz(m) * t) + 0.15 * np.sin(4 * np.pi * hz(m) * t)
    return x * adsr(n, 0.04, 0.3, 0.7, 0.2)


def epiano(m, dur):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = hz(m)
    mod = np.sin(2 * np.pi * f * t) * 1.2 * np.exp(-t * 3)
    x = np.sin(2 * np.pi * f * t + mod) * np.exp(-t * 1.6)
    return x * adsr(n, 0.003, 0.05, 1, 0.1)


def marimba(m, dur):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = hz(m)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 7) + 0.3 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 20)
    return x * adsr(n, 0.001, 0.01, 1, 0.03)


def bubble(rng):
    dur = rng.uniform(0.05, 0.12)
    n = int(dur * SR)
    t = np.arange(n) / SR
    f0 = rng.uniform(500, 1400)
    f = f0 * (1 + 3.5 * t / dur)
    ph = np.cumsum(f) / SR
    return np.sin(2 * np.pi * ph) * np.exp(-t * 30) * 0.6


def reverb(x, mix=0.35, size=1.0):
    """Schroeder reverb: 4 combs + 2 allpasses."""
    out = np.zeros_like(x)
    for d, g in ((1557, 0.84), (1617, 0.83), (1491, 0.85), (1422, 0.86)):
        d = int(d * size * SR / 44100)
        a = np.zeros(d + 1)
        a[0], a[d] = 1, -g
        out += lfilter([1], a, lp(x, 5000))
    out /= 4
    for d, g in ((225, 0.5), (556, 0.5)):
        d = int(d * SR / 44100)
        b = np.zeros(d + 1)
        b[0], b[d] = -g, 1
        a = np.zeros(d + 1)
        a[0], a[d] = 1, -g
        out = lfilter(b, a, out)
    return x * (1 - mix) + out * mix


def put(buf, x, at, vol):
    i = int(at * SR)
    j = min(len(buf), i + len(x))
    if j > i:
        buf[i:j] += x[: j - i] * vol


def scale_note(root, mode, deg, octave=0):
    sc = MODES[mode]
    o, k = divmod(deg, len(sc))
    return root + sc[k] + 12 * (o + octave)


def chord(root, mode, deg):
    return [scale_note(root, mode, deg + k) for k in (0, 2, 4)]


def melody(rng, root, mode, prog, bars, beats=4):
    """Gentle melody: chord tones on strong beats, steps between, long notes, rests."""
    notes = []  # (beat, dur, midi)
    sc_len = len(MODES[mode])
    deg = 7 + prog[0]
    phrase = []
    for bar in range(8):
        cdeg = prog[bar % len(prog)]
        b = 0.0
        while b < beats:
            r = rng.random()
            dur = 2.0 if r < 0.35 else (1.0 if r < 0.8 else 0.5)
            dur = min(dur, beats - b)
            if rng.random() < 0.18 and b > 0:
                b += dur
                continue
            if b == 0 or dur >= 2:
                # land on a chord tone near the current note
                options = [cdeg + 7 + k for k in (0, 2, 4, 7)]
                deg = min(options, key=lambda o: abs(o - deg) + rng.random() * 1.5)
            else:
                deg += rng.choice([-1, 1, 1, -2, 2])
            deg = max(4, min(15, deg))
            phrase.append((bar * beats + b, dur, scale_note(root, mode, deg)))
            b += dur
    # A A' B A : second half repeats the first with small changes
    for bar0 in range(0, bars, 8):
        for (bt, du, m) in phrase:
            if bar0 == 8 and rng.random() < 0.3:
                m += rng.choice([-2, 2, 3, -3])
            notes.append((bar0 * beats + bt, du, m))
    return notes


def render(name, cfg):
    rng = np.random.default_rng(abs(hash(name)) % (2 ** 32))
    bpm, root, mode, prog, style = cfg["bpm"], cfg["root"], cfg["mode"], cfg["prog"], cfg["style"]
    beat = 60.0 / bpm
    bars = 16
    total = bars * 4 * beat
    tail = 4.0
    buf = np.zeros(int((total + tail) * SR))
    mel = melody(rng, root, "penta" if style in ("musicbox", "brainrot") else mode, prog, bars)

    for bar in range(bars):
        t0 = bar * 4 * beat
        cdeg = prog[bar % len(prog)]
        ch = chord(root - 12, mode, cdeg)
        # pads under everything (not in brainrot)
        if style in ("harp", "warm", "ocarina", "musicbox"):
            put(buf, pad(ch, 4 * beat + 0.6, cutoff=700 if style == "warm" else 1100), t0, 0.22)
        if style == "aquatic":
            put(buf, pad([n + 12 for n in ch], 4 * beat + 1.0, cutoff=600, detune=0.007), t0, 0.28)
        if style == "backrooms":
            put(buf, pad(ch, 4 * beat + 0.5, cutoff=500, detune=0.012), t0, 0.16)
        # bass: one soft note per bar (two in brainrot)
        if style == "brainrot":
            put(buf, marimba(ch[0] - 12, 0.4), t0, 0.5)
            put(buf, marimba(ch[0] - 5, 0.4), t0 + 2 * beat, 0.4)
        else:
            put(buf, soft_bass(ch[0] - 12, 4 * beat), t0, 0.32 if style != "backrooms" else 0.18)
        # accompaniment
        if style in ("harp", "ocarina"):
            arp = [ch[0], ch[1], ch[2], ch[1] + 12, ch[2] + 12, ch[1] + 12, ch[2], ch[1]]
            for k, m in enumerate(arp):
                put(buf, pluck(m + 12, 1.6, bright=0.45, rng=rng), t0 + k * beat / 2, 0.30)
        elif style == "aquatic":
            for k in range(4):
                if rng.random() < 0.7:
                    m = ch[rng.integers(0, 3)] + 24
                    put(buf, kalimba(m, 1.5), t0 + k * beat + rng.choice([0, beat / 2]), 0.22)
            for _ in range(rng.integers(1, 4)):
                put(buf, bubble(rng), t0 + rng.uniform(0, 4 * beat), 0.10)
        elif style == "musicbox":
            for k in range(8):
                if k % 2 == 0 or rng.random() < 0.4:
                    put(buf, musicbox(ch[k % 3] + 12, 1.4), t0 + k * beat / 2, 0.16)
        elif style == "warm":
            for k in (0, 1.5, 2, 3):
                put(buf, epiano(ch[int(k) % 3] + 12, 1.4), t0 + k * beat, 0.20)
        elif style == "backrooms":
            for k in (0, 1, 2, 3):
                put(buf, epiano(ch[k % 3] + 12, 1.0), t0 + k * beat + 0.03 * rng.random(), 0.12)
        elif style == "brainrot":
            for k in range(8):
                if k % 2 == 1:
                    put(buf, pluck(ch[(k // 2) % 3] + 12, 0.3, bright=0.5, rng=rng), t0 + k * beat / 2, 0.35)

    # melody
    lead_vol = {"harp": 0.30, "ocarina": 0.34, "aquatic": 0.26, "musicbox": 0.30, "warm": 0.28, "backrooms": 0.18, "brainrot": 0.34}[style]
    for (bt, du, m) in mel:
        if style in ("harp", "warm") and bt < 16:
            continue  # first 4 bars: accompaniment only, melody enters gently
        d = du * beat
        if style in ("ocarina", "warm"):
            x = flute(m, d + 0.15)
        elif style == "harp":
            x = flute(m, d + 0.15, vib=4.5) * 0.85
            put(buf, pluck(m + 12, d + 0.8, rng=rng), bt * beat, lead_vol * 0.25)
        elif style == "aquatic":
            x = flute(m + 12, d + 0.3, vib=3.5) * 0.7
        elif style == "musicbox":
            x = musicbox(m, d + 1.0)
        elif style == "backrooms":
            x = epiano(m + 12, d + 0.4)
        else:
            x = marimba(m + 12, d + 0.3)
        put(buf, x, bt * beat, lead_vol)

    if style == "backrooms":
        # fluorescent light hum + slow wobble ("far away muzak")
        t = np.arange(len(buf)) / SR
        hum = (np.sin(2 * np.pi * 120 * t) + 0.4 * np.sin(2 * np.pi * 240 * t) + 0.2 * np.sign(np.sin(2 * np.pi * 120 * t))) * 0.035
        buf = lp(buf, 1800) * (1 + 0.15 * np.sin(2 * np.pi * 0.11 * t)) + hum
    if style == "aquatic":
        buf = lp(buf, 2600)
    bb, aa = butter(4, 5200 / (SR / 2))
    buf = lfilter(bb, aa, buf)

    mix = {"aquatic": 0.55, "backrooms": 0.5, "musicbox": 0.45, "brainrot": 0.2}.get(style, 0.38)
    buf = reverb(buf, mix=mix, size=1.3 if style in ("aquatic", "backrooms") else 1.0)
    # seamless loop: fold the tail back onto the start
    n = int(total * SR)
    loop = buf[:n].copy()
    rest = buf[n:]
    loop[: len(rest)] += rest
    # gentle master
    loop = loop / (np.max(np.abs(loop)) + 1e-9) * 0.7
    loop = np.tanh(loop * 1.2) / np.tanh(1.2)
    return loop


def save(name, x):
    wav = os.path.join(OUT, name + ".wav")
    ogg = os.path.join(OUT, name + ".ogg")
    pcm = (np.clip(x, -1, 1) * 32000).astype(np.int16)
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "3", ogg], check=True)
    os.remove(wav)
    print("wrote", ogg, f"{len(x) / SR:.1f}s")


def main():
    want = sys.argv[1:]
    for name, cfg in TRACKS.items():
        short = name.replace("zone_", "").replace("world_", "")
        if want and short not in want and name not in want:
            continue
        save(name, render(name, cfg))


if __name__ == "__main__":
    main()
