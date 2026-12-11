"""Plinko Miner zone music: one original procedural chiptune loop per zone.

    python3 tools/make_music.py        -> art/music/zone_1.ogg .. zone_15.ogg
    python3 tools/make_music.py 4      -> only zone 4

Each track is 16 bars that loop seamlessly. Needs numpy, scipy and ffmpeg.
"""
import os
import random
import subprocess
import sys
import wave

import numpy as np
from scipy.signal import lfilter

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "music")
SR = 32000
os.makedirs(OUT, exist_ok=True)

MODES = {
    "major": [0, 2, 4, 5, 7, 9, 11],
    "minor": [0, 2, 3, 5, 7, 8, 10],
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "lydian": [0, 2, 4, 6, 7, 9, 11],
    "phrygian": [0, 1, 3, 5, 7, 8, 10],
    "harmonic": [0, 2, 3, 5, 7, 8, 11],
    "mixo": [0, 2, 4, 5, 7, 9, 10],
}

# zone moods
ZONES = {
    1: dict(name="pebble pit", root=60, mode="major", bpm=112, prog=[0, 5, 3, 4, 0, 5, 3, 4], lead="square25", bass="bounce", arp="up", drums="soft", pad=False, bell=False),
    2: dict(name="gloomy glooms", root=57, mode="minor", bpm=96, prog=[0, 5, 6, 4, 0, 3, 6, 4], lead="tri", bass="whole8", arp="updown", drums="half", pad=True, bell=True),
    3: dict(name="brrr-zone", root=64, mode="lydian", bpm=104, prog=[0, 1, 0, 4, 0, 1, 5, 4], lead="bell", bass="whole8", arp="updown", drums="soft", pad=True, bell=True),
    4: dict(name="sparkle grotto", root=62, mode="major", bpm=120, prog=[0, 4, 5, 3, 0, 4, 3, 4], lead="square12", bass="bounce", arp="fast", drums="four", pad=False, bell=True),
    5: dict(name="spicy magma", root=52, mode="phrygian", bpm=132, prog=[0, 1, 0, 6, 0, 1, 5, 4], lead="saw", bass="drive", arp=None, drums="rock", pad=False, bell=False),
    6: dict(name="mushroom madness", root=53, mode="dorian", bpm=108, prog=[0, 3, 0, 3, 4, 3, 1, 4], lead="square25", bass="bounce", arp="up", drums="swing", pad=False, bell=True, swing=0.18),
    7: dict(name="grandpa ruins", root=62, mode="harmonic", bpm=100, prog=[0, 5, 0, 4, 0, 5, 3, 4], lead="tri", bass="drive", arp="updown", drums="half", pad=True, bell=False),
    8: dict(name="hot core", root=55, mode="minor", bpm=140, prog=[0, 5, 6, 4, 0, 5, 6, 4], lead="square50", bass="drive", arp="fast", drums="rock", pad=False, bell=False),
    9: dict(name="the void-o", root=59, mode="minor", bpm=84, prog=[0, 5, 2, 6, 0, 5, 3, 4], lead="sine", bass="whole8", arp="updown", drums="none", pad=True, bell=True),
    10: dict(name="cosmic disco", root=57, mode="dorian", bpm=124, prog=[0, 3, 0, 3, 5, 4, 3, 4], lead="square25", bass="octave", arp="fast", drums="disco", pad=True, bell=False),
    11: dict(name="candy caverns", root=67, mode="major", bpm=128, prog=[0, 3, 4, 0, 5, 3, 1, 4], lead="square12", bass="bounce", arp="up", drums="four", pad=False, bell=True),
    12: dict(name="robot factory", root=60, mode="minor", bpm=118, prog=[0, 0, 5, 5, 3, 3, 4, 4], lead="square50", bass="robot", arp="fast", drums="robot", pad=False, bell=False),
    13: dict(name="dreamland", root=63, mode="major", bpm=76, prog=[0, 5, 3, 4, 0, 5, 1, 4], lead="bell", bass="whole8", arp="updown", drums="none", pad=True, bell=True),
    14: dict(name="glitch zone", root=54, mode="minor", bpm=136, prog=[0, 6, 5, 4, 0, 6, 5, 4], lead="square12", bass="drive", arp="fast", drums="break", pad=False, bell=False, glitch=True),
    15: dict(name="the end?", root=60, mode="minor", bpm=92, prog=[0, 5, 2, 6, 3, 5, 4, 4], lead="saw", bass="whole8", arp="updown", drums="epic", pad=True, bell=True),
}


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def env(n, a=0.005, d=0.1, s=0.6, r=0.05):
    e = np.ones(n) * s
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = min(na, n)
    e[:na] = np.linspace(0, 1, na) if na else e[:na]
    nd = min(nd, n - na)
    if nd > 0:
        e[na:na + nd] = np.linspace(1, s, nd)
    nr = min(nr, n)
    if nr > 0:
        e[n - nr:] *= np.linspace(1, 0, nr)
    return e


def osc(kind, f, n, detune=0.0):
    t = np.arange(n) / SR
    ph = (t * f * (1 + detune)) % 1
    if kind.startswith("square"):
        duty = {"square12": 0.125, "square25": 0.25, "square50": 0.5}.get(kind, 0.5)
        return np.where(ph < duty, 1.0, -1.0)
    if kind == "tri":
        return 2 * np.abs(2 * ph - 1) - 1
    if kind == "saw":
        return 2 * ph - 1
    return np.sin(2 * np.pi * ph)


def lowpass(x, cutoff):
    a = 1 - np.exp(-2 * np.pi * cutoff / SR)
    return lfilter([a], [1, a - 1], x)


def note(kind, m, dur, vel=1.0):
    n = max(1, int(dur * SR))
    f = hz(m)
    if kind == "bell":
        t = np.arange(n) / SR
        w = np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 9) + 0.2 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 16)
        return w * np.exp(-t * 3.2) * vel
    if kind == "pluck":
        t = np.arange(n) / SR
        return osc("square25", f, n) * np.exp(-t * 14) * vel
    if kind == "pad":
        w = (osc("saw", f, n) + osc("saw", f, n, 0.006) + osc("saw", f, n, -0.005)) / 3
        w = lowpass(w, 1200)
        return w * env(n, a=0.25, d=0.2, s=0.8, r=0.3) * vel
    w = osc(kind, f, n)
    if kind in ("saw",):
        w = lowpass(w, 2600)
    return w * env(n, a=0.004, d=0.08, s=0.55, r=min(0.06, dur * 0.3)) * vel


def kick(vel=1.0):
    n = int(0.22 * SR)
    t = np.arange(n) / SR
    f = 45 + 110 * np.exp(-t * 30)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 14) * vel


def noise_hit(dur, decay, hp=False, vel=1.0, seed=0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    w = np.random.default_rng(seed).uniform(-1, 1, n)
    if hp:
        w = np.diff(w, prepend=0)
    return w * np.exp(-t * decay) * vel


def snare(vel=1.0):
    n = int(0.16 * SR)
    t = np.arange(n) / SR
    return (noise_hit(0.16, 22, vel=0.8, seed=1) + 0.5 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 30)) * vel


def hat(vel=1.0):
    return noise_hit(0.045, 70, hp=True, vel=vel, seed=2)


class Track:
    def __init__(self, z, cfg):
        self.cfg = cfg
        self.rng = random.Random(z * 7919)
        self.bpm = cfg["bpm"]
        self.beat = 60.0 / self.bpm
        self.bars = 16
        self.loop_len = self.bars * 4 * self.beat
        self.n = int(self.loop_len * SR)
        self.buf = {k: np.zeros(self.n * 2 + SR * 3) for k in ("lead", "bass", "arp", "pad", "drum", "bell")}
        scale = MODES[cfg["mode"]]
        self.scale = scale
        self.root = cfg["root"]

    def deg(self, d, octave=0):
        s = self.scale
        return self.root + s[d % 7] + 12 * (d // 7 + octave)

    def add(self, layer, wave, t, swing=True):
        sw = self.cfg.get("swing", 0)
        if swing and sw:
            # push off-beat 8ths late
            pos = (t / (self.beat / 2)) % 2
            if abs(pos - 1) < 0.01:
                t += sw * self.beat / 2
        for copy in (0, 1):
            i = int((t + copy * self.loop_len) * SR)
            b = self.buf[layer]
            j = min(len(b), i + len(wave))
            b[i:j] += wave[: j - i]

    def chord(self, bar):
        d = self.cfg["prog"][bar % 8]
        return [d, d + 2, d + 4]

    def compose(self):
        c = self.cfg
        b16 = self.beat / 4
        lead = c["lead"]
        # ---- melody: a 2-bar motif reused over the chords, new answer phrase at the end
        def motif():
            rhythm = []
            t = 0
            while t < 32:
                ln = self.rng.choice([2, 2, 2, 4, 4, 1, 3, 6] if c["bpm"] < 110 else [2, 2, 1, 1, 4, 2, 3])
                if t + ln > 32:
                    ln = 32 - t
                rest = self.rng.random() < 0.18 and t not in (0, 16)
                rhythm.append((t, ln, rest))
                t += ln
            steps = [self.rng.choice([-2, -1, -1, 0, 1, 1, 2, 3, -3]) for _ in rhythm]
            return rhythm, steps

        a = motif()
        bm = motif()
        for bar2 in range(8):
            rhythm, steps = a if bar2 not in (3, 7) else bm
            bar = bar2 * 2
            ch = self.chord(bar)
            cur = ch[self.rng.randint(0, 2)] + 7
            for (t, ln, rest), st in zip(rhythm, steps):
                barnow = bar + t // 16
                chn = self.chord(barnow)
                cur += st
                cur = max(4, min(14, cur))
                # strong beats land on chord tones
                if t % 8 == 0:
                    tones = [x + 7 for x in chn] + [x + 14 for x in chn]
                    cur = min(tones, key=lambda x: abs(x - cur))
                if bar2 == 7 and t >= 24:
                    cur = 7  # resolve home
                if rest:
                    continue
                dur = ln * b16 * 0.92
                vel = 0.9 if t % 4 == 0 else 0.7
                if lead == "bell":
                    w = note("bell", self.deg(cur), max(dur, 0.6), vel)
                else:
                    w = note(lead, self.deg(cur), dur, vel)
                self.add("lead", w, (bar * 16 + t) * b16)
        # ---- bass
        for bar in range(self.bars):
            d = c["prog"][bar % 8]
            r = self.deg(d, -2)
            t0 = bar * 4 * self.beat
            style = c["bass"]
            if style == "whole8":
                for k in range(2):
                    self.add("bass", note("tri", r, 2 * self.beat * 0.95, 0.9), t0 + k * 2 * self.beat)
            elif style == "bounce":
                for k, off in enumerate([0, 7, 12, 7]):
                    self.add("bass", note("tri", r + (off if off != 12 else 12), self.beat * 0.85, 0.9), t0 + k * self.beat)
            elif style == "octave":
                for k in range(8):
                    self.add("bass", note("square50", r + (12 if k % 2 else 0), self.beat / 2 * 0.7, 0.55), t0 + k * self.beat / 2)
            elif style == "robot":
                for k in range(8):
                    self.add("bass", note("square25", r + (0 if k % 4 != 3 else 3), self.beat / 2 * 0.5, 0.55), t0 + k * self.beat / 2)
            else:  # drive
                for k in range(8):
                    self.add("bass", note("saw", r, self.beat / 2 * 0.8, 0.7), t0 + k * self.beat / 2)
        # ---- arpeggio
        if c["arp"]:
            for bar in range(self.bars):
                ch = self.chord(bar)
                notes = [self.deg(x, 1) for x in ch] + [self.deg(ch[0], 2)]
                if c["arp"] == "updown":
                    seq = notes + notes[-2:0:-1]
                    step = self.beat / 2
                elif c["arp"] == "fast":
                    seq = notes
                    step = self.beat / 4
                else:
                    seq = notes
                    step = self.beat / 2
                t = 0
                k = 0
                while t < 4 * self.beat - 1e-6:
                    self.add("arp", note("pluck", seq[k % len(seq)], step * 0.9, 0.5), bar * 4 * self.beat + t)
                    t += step
                    k += 1
        # ---- pad
        if c["pad"]:
            for bar in range(self.bars):
                for x in self.chord(bar):
                    self.add("pad", note("pad", self.deg(x, 0), 4 * self.beat, 0.35), bar * 4 * self.beat, swing=False)
        # ---- bells: sparkle on top every other bar
        if c["bell"]:
            for bar in range(1, self.bars, 2):
                ch = self.chord(bar)
                self.add("bell", note("bell", self.deg(ch[self.rng.randint(0, 2)], 2), 1.2, 0.35), bar * 4 * self.beat + 2 * self.beat)
        # ---- drums
        style = c["drums"]
        for bar in range(self.bars):
            t0 = bar * 4 * self.beat
            fill = bar % 8 == 7
            for s16 in range(16):
                t = t0 + s16 * self.beat / 4
                beat, off = s16 // 4, s16 % 4
                if style == "none":
                    if off == 0 and beat == 0 and bar % 2 == 0:
                        self.add("drum", kick(0.35), t)
                    continue
                if style in ("four", "disco", "robot"):
                    if off == 0:
                        self.add("drum", kick(0.9), t)
                    if off == 0 and beat in (1, 3):
                        self.add("drum", snare(0.6), t)
                    if style == "disco" and off == 2:
                        self.add("drum", hat(0.6), t)
                    elif off in (0, 2):
                        self.add("drum", hat(0.35), t)
                elif style in ("rock", "epic"):
                    if (s16 in (0, 8, 10)) or (style == "epic" and s16 in (0, 6, 8)):
                        self.add("drum", kick(0.9), t)
                    if s16 in (4, 12):
                        self.add("drum", snare(0.8), t)
                    if off in (0, 2):
                        self.add("drum", hat(0.35), t)
                elif style == "break":
                    if s16 in (0, 7, 10):
                        self.add("drum", kick(0.9), t)
                    if s16 in (4, 12, 15):
                        self.add("drum", snare(0.7), t)
                    self.add("drum", hat(0.3 if off else 0.45), t)
                elif style == "half":
                    if s16 == 0:
                        self.add("drum", kick(0.7), t)
                    if s16 == 8:
                        self.add("drum", snare(0.55), t)
                    if off == 0:
                        self.add("drum", hat(0.3), t)
                else:  # soft / swing
                    if s16 in (0, 8):
                        self.add("drum", kick(0.7), t)
                    if s16 in (4, 12):
                        self.add("drum", snare(0.45), t)
                    if off == 2 or (style == "swing" and off == 0):
                        self.add("drum", hat(0.3), t)
                if fill and beat == 3 and off in (1, 2, 3):
                    self.add("drum", snare(0.35 + off * 0.1), t)

    def render(self):
        mixv = {"lead": 0.26, "bass": 0.3, "arp": 0.1, "pad": 0.16, "drum": 0.32, "bell": 0.16}
        out = np.zeros_like(self.buf["lead"])
        for k, b in self.buf.items():
            out += b * mixv[k]
        # dotted-eighth echo on the lead and bells for space
        echo = np.zeros_like(out)
        src = self.buf["lead"] * mixv["lead"] + self.buf["bell"] * mixv["bell"] + self.buf["arp"] * mixv["arp"]
        dly = int(self.beat * 0.75 * SR)
        g = 0.3
        for k in range(1, 4):
            echo[dly * k:] += src[: len(src) - dly * k] * (g ** k)
        out += lowpass(echo, 3000)
        if self.cfg.get("glitch"):
            # stutter a few 16ths
            b16 = int(self.beat / 4 * SR)
            for _ in range(10):
                i = self.rng.randint(0, self.n // b16 - 2) * b16 + self.n
                h = b16 // 2
                piece = out[i:i + h].copy()
                out[i + h:i + 2 * h] = piece
                out[i - self.n + h:i - self.n + 2 * h] = piece
        seg = out[self.n:self.n * 2]
        seg = lowpass(seg, 9000)
        seg = seg / max(1e-9, np.percentile(np.abs(seg), 99.7))
        seg = np.tanh(seg * 0.9) * 0.6
        return seg


def save(z, x):
    wav = os.path.join(OUT, f"zone_{z}.wav")
    with wave.open(wav, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "3", os.path.join(OUT, f"zone_{z}.ogg")], check=True)
    os.remove(wav)


def main():
    which = [int(a) for a in sys.argv[1:]] or list(ZONES)
    for z in which:
        tr = Track(z, ZONES[z])
        tr.compose()
        save(z, tr.render())
        print(f"zone {z}: {ZONES[z]['name']} {tr.loop_len:.1f}s")


if __name__ == "__main__":
    main()
