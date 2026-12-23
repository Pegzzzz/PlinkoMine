"""python3 sound.py <work dir> <out.wav> - the trailer's own music + effects (all synthesised here, free of rights), synced to the edit and to the filmed game's hit log"""
import sys, os, numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile
W, OUT = sys.argv[1:3]; SR = 44100; BEAT = 60 / 128; N = int(SR * 30.0); R = np.random.default_rng(5); TAU = 2 * np.pi
bus = {k: np.zeros((N + SR * 4, 2)) for k in ('drum', 'bass', 'chord', 'lead', 'fx', 'game')}
def T(d): return np.arange(int(d * SR)) / SR
def hz(m): return 440 * 2 ** ((m - 69) / 12)
def filt(x, lo=None, hi=None, o=2):
    if lo and hi: s = butter(o, [lo, hi], 'band', fs=SR, output='sos')
    else: s = butter(o, lo or hi, 'high' if lo else 'low', fs=SR, output='sos')
    return sosfilt(s, x)
def add(b, at, x, g=1, pan=0):
    i = int(at * SR); x = np.asarray(x)
    if x.ndim == 1: x = np.stack([x * np.sqrt((1 - pan) / 2), x * np.sqrt((1 + pan) / 2)], 1) * 1.414
    if i < 0 or i >= len(bus[b]): return
    n = min(len(x), len(bus[b]) - i); bus[b][i:i + n] += x[:n] * g
def B(b): return b * BEAT
def noise(d): return R.standard_normal(int(d * SR))
def saw(f, d, det=0.0, n=1):
    t = T(d); o = np.zeros((len(t), 2))
    for k in range(n):
        q = f * 2 ** ((k - (n - 1) / 2) * det / 12); ph = (t * q + R.random()) % 1; s = 2 * ph - 1; dt = q / SR
        s -= np.where(ph < dt, 2 * (ph / dt) - (ph / dt) ** 2 - 1, 0) + np.where(ph > 1 - dt, ((ph - 1) / dt) ** 2 + 2 * (ph - 1) / dt + 1, 0)
        p = (k / (n - 1) - .5) * 1.6 if n > 1 else 0; o += np.stack([s * (1 - p) / 2, s * (1 + p) / 2], 1)
    return o / np.sqrt(n)
def env(n, a, d, s=0, r=.01):
    t = np.arange(n) / SR; e = np.where(t < a, t / a, s + (1 - s) * np.exp(-(t - a) / d)); k = int(r * SR); e[-k:] *= np.linspace(1, 0, k); return e
# ---------- drums
def kick(p=1): t = T(.32); f = 46 * p + 150 * np.exp(-t * 34); return np.tanh(2.2 * np.sin(TAU * np.cumsum(f) / SR) * np.exp(-t * 9)) + .35 * filt(noise(.32), 2500) * np.exp(-t * 260)
def clap(): t = T(.28); e = sum(np.where(t >= q, np.exp(-(t - q) * 90), 0) for q in (0, .011, .022)) + np.where(t > .03, np.exp(-(t - .03) * 17), 0); return filt(noise(.28), 900, 6500) * e * .55
def snare(): t = T(.2); return .6 * filt(noise(.2), 1300) * np.exp(-t * 24) + .5 * np.sin(TAU * 195 * t) * np.exp(-t * 28)
def hat(d=.05): t = T(max(.06, d * 3)); return filt(noise(len(t) / SR), 7500) * np.exp(-t / d * 1.6) * .3
def crash(d=2.2): t = T(d); return np.stack([filt(noise(d), 3200) for _ in 'LR'], 1) * (np.exp(-t * 3.2) * .26)[:, None]
def tom(f): t = T(.4); return np.tanh(1.6 * np.sin(TAU * np.cumsum(f + f * .8 * np.exp(-t * 22)) / SR)) * np.exp(-t * 9)
def boom(d=1.8, f=36): t = T(d); return np.tanh(2.4 * np.sin(TAU * np.cumsum(f + 90 * np.exp(-t * 14)) / SR) * np.exp(-t * 2.6)) + .6 * filt(noise(d), None, 900) * np.exp(-t * 6)
# ---------- tones
def stab(ms, d, cut=5200, g=1):
    x = sum(saw(hz(m), d, .22, 7) for m in ms) / len(ms) ** .5; x = np.stack([filt(x[:, i], None, cut) for i in (0, 1)], 1); return x * env(len(x), .004, d * .55, .25, .03)[:, None] * g
def bass(m, d, dirt=1.8): t = T(d); f = hz(m); s = saw(f, d)[:, 0]; x = np.tanh(dirt * (filt(s, None, 520) + .9 * np.sin(TAU * f * t))); return x * env(len(x), .003, d * 1.2, .5, .012)
def pluck(m, d=.3, br=1.): t = T(d); f = hz(m); sq = np.sign(np.sin(TAU * f * t)) * .35 + np.sin(TAU * f * t) * .6 + .35 * np.sin(TAU * 2 * f * t) * np.exp(-t * 14); return filt(sq, None, 6500 * br) * np.exp(-t * 7.5) * np.minimum(1, t * 400)
def bell(m, d=1.): t = T(d); f = hz(m); return (np.sin(TAU * f * t + 1.6 * np.sin(TAU * f * 3.01 * t) * np.exp(-t * 9)) + .3 * np.sin(TAU * 2 * f * t)) * np.exp(-t * 5) * np.minimum(1, t * 600) * .6
def pizz(m): t = T(.35); f = hz(m); return sum(np.sin(TAU * f * k * t) / k ** 1.3 * np.exp(-t * (8 + 6 * k)) for k in range(1, 7)) * .8
# ---------- effects
def sweep(d, a, b, up=True):
    n = noise(d); L = len(n); o = np.zeros(L); M = 40; w = np.hanning(2 * (L // M) + 2)
    for k in range(M + 1):
        c = a * (b / a) ** (k / M); i = k * (L // M) - L // M; s0, s1 = max(0, i), min(L, i + len(w)); seg = np.zeros(s1 - s0 + 600); q = n[max(0, s0 - 600):s1]; y = filt(q, c * .7, min(c * 1.5, 20000)); o[s0:s1] += y[-(s1 - s0):] * w[s0 - i:s1 - i]
    e = np.linspace(0, 1, L); return o * (e ** 2.2 if up else (1 - e) ** 2.2)
def whoosh(d=.34): x = sweep(d, 500, 5000); y = sweep(d * .8, 5000, 700, False); return np.concatenate([x, y * .8])
def impact(g=1): t = T(.5); return (np.tanh(2.5 * np.sin(TAU * np.cumsum(52 + 170 * np.exp(-t * 28)) / SR) * np.exp(-t * 8)) + .5 * filt(noise(.5), 700, 7000) * np.exp(-t * 26)) * g
def rock(p=1): t = T(.13); return filt(noise(.13), 1400, 6500) * np.exp(-t * 75) * .55 + np.sin(TAU * 523.25 * p * t) * np.exp(-t * 34) * .7 + .3 * np.sin(TAU * 1046.5 * p * t * 1.003) * np.exp(-t * 46)
def coin(p=1): t = T(.22); return np.where(t < .045, np.sin(TAU * 1975.5 * p * t), np.sin(TAU * 2637 * p * t)) * np.exp(-t * 17) * .4 + .15 * np.sin(TAU * 5274 * p * t) * np.exp(-t * 28)
def roar(d=1.4): t = T(d); f = 74 * (1 - .35 * t / d) * (1 + .05 * np.sin(TAU * 27 * t)); s = 2 * ((np.cumsum(f) / SR) % 1) - 1; x = np.tanh(5 * (s + .8 * filt(noise(d), 80, 1500) * (.6 + .4 * np.sin(TAU * 31 * t)))); x = filt(x, 70, 900) + .5 * filt(x, 900, 2600); return x * np.minimum(1, t * 14) * np.minimum(1, (d - t) * 3.2)
def rise(d, a, b): t = T(d); f = a * (b / a) ** ((t / d) ** 1.5); return filt(2 * ((np.cumsum(f) / SR) % 1) - 1, None, 5000) * (t / d) ** 2
def pop(p=1): t = T(.16); return np.sin(TAU * np.cumsum(280 * p + 900 * p * (1 - np.exp(-t * 32))) / SR) * np.exp(-t * 19)
def crackle(): x = np.zeros(int(.25 * SR)); [x.__setitem__(slice(i, i + 220), x[i:i + 220] + R.standard_normal(220) * np.exp(-np.arange(220) / 38) * R.uniform(.4, 1)) for i in R.integers(0, len(x) - 230, 16)]; return filt(x, 1200, 8000)
def shimmer(root=84, n=9): return [(k * .035, bell(root + [0, 2, 4, 7, 9][k % 5] + 12 * (k // 5), .7)) for k in range(n)]
def sparkle(at, g=.16, root=84):
    for o, x in shimmer(root): add('fx', at + o, x, g, R.uniform(-.6, .6))

def log(s): return [(float(a), n, float(p)) for a, n, p in (l[1:].rstrip('\n').split('\t') for l in open(f'{W}/{s}/dump.txt', errors='replace') if l[0] == '#' and l.count('\t') == 2)]

# ================= MUSIC =================
F_, G_, A_, C_ = [53, 57, 60, 64], [55, 59, 62, 67], [57, 60, 64, 67], [55, 60, 64, 72]
HOOK = [(0, 76, .5), (.5, 79, .5), (1, 81, .5), (1.75, 79, .25), (2, 76, .5), (2.5, 74, .5), (3, 72, .5), (3.5, 74, .5)]
HOOK2 = [(0, 76, .5), (.5, 79, .5), (1, 84, .75), (1.75, 81, .25), (2, 79, .5), (2.5, 81, .5), (3, 79, .5), (3.5, 76, .5)]
kicks = []
def K(b, g=1): add('drum', B(b), kick(), .95 * g); kicks.append(B(b))
def groove(b0, b1, prog, hooks=True, hats=2, br=1):
    for b in np.arange(b0, b1, 1):
        K(b); (b % 2 == 1) and add('drum', B(b), clap(), .75)
        for h in range(hats): add('drum', B(b + (h + (.5 if hats == 1 else 0)) / hats), hat(.09 if hats == 2 and h == 1 else .03), .9 if (h * 2 == hats) else .5, .2)
    for i, b in enumerate(np.arange(b0, b1, 4)):
        L = min(4, b1 - b); ch = prog[i % len(prog)]; r = {53: 41, 55: 43, 57: 45}[ch[0]] if ch is not C_ else 36
        for o in (0, .75, 1.5, 2.5, 3.25):
            if o < L: add('chord', B(b + o), stab(ch + [ch[0] + 12], B(.55), 6200 * br), .30)
        for o in np.arange(.5, L, .5): add('bass', B(b + o) , bass(r + (12 if o % 1 == 0 and o % 2 else 0), B(.42)), .42)
        if hooks:
            for o, m, d in (HOOK if i % 2 == 0 else HOOK2):
                if o < L: add('lead', B(b + o), pluck(m, .42), .34, -.15); add('lead', B(b + o + .75), pluck(m, .3, .5), .1, .5); add('lead', B(b + o), pluck(m + 12, .3), .1, .3)
# 0-8 the joke: tiptoe pizzicato
for b, m in ((0, 48), (1, 55), (2, 52), (3, 55), (4, 48), (5, 43)): add('lead', B(b), pizz(m), .5); b < 4 and add('lead', B(b + .5), pizz(m + 16), .22, .3)
for b in np.arange(0, 4, .5): add('drum', B(b), hat(.018), .4, -.3)
add('fx', next(t for t, n, p in log('one') if n == 'nugget'), coin(), 1.1); add('lead', B(4.75), pizz(43), .5); add('lead', B(5.25), pizz(36), .5)
add('fx', B(5.6), sweep(B(2.1), 200, 9000), .5); add('fx', B(5.6), rise(B(2.1), 65, 780), .13)
for b in [*np.arange(6, 7, .5), *np.arange(7, 7.6, .125)]: add('drum', B(b), snare(), .25 + .3 * (b - 6) / 1.6)
# 8-20 drop + menus
add('drum', B(8), crash(), .9); groove(8, 20, [F_, G_, A_]); add('drum', B(16), crash(1.4), .5)
for b in (19, 19.25, 19.5, 19.75): add('drum', B(b), snare(), .5)
# 20-28 pickaxes: every beat one step higher
for i, ch in enumerate(([48, 52, 55], [50, 53, 57], [52, 55, 59], [53, 57, 60], [55, 59, 62], [57, 60, 64])):
    b = 20 + i; K(b); add('drum', B(b), clap(), .5); add('chord', B(b), stab([m + 12 for m in ch] + [ch[0]], B(.5), 3000 + i * 900), .5); add('bass', B(b), bass(ch[0] - 12, B(.45)), .5); add('bass', B(b + .5), bass(ch[0], B(.2)), .35)
    for q in range(4): add('drum', B(b + q / 4), hat(.03), .7); add('lead', B(b + q / 4), pluck(ch[q % 3] + 24 + 12 * (q == 3), .25), .22, .3 * (-1) ** q)
    add('drum', B(b + .75), tom(90 + i * 16), .45)
K(26); add('drum', B(26), crash(), 1); add('chord', B(26), stab([48, 55, 60, 64, 67, 72], B(1.7), 9000), .75); add('bass', B(26), bass(36, B(1.6)), .6); add('drum', B(26), boom(1.4), .5)
for q in range(14): add('lead', B(26 + q / 8), pluck([72, 76, 79, 84][q % 4] + 12 * (q // 8), .25), .2, .5 * (-1) ** q)
for b in np.arange(27, 28, .125): add('drum', B(b), snare(), .2 + .35 * (b - 27))
# 28-36 worlds
add('drum', B(28), crash(), .9); groove(28, 36, [F_, G_], hats=4)
for b in np.arange(32, 36, .5): add('drum', B(b), clap(), .38); add('drum', B(b + .25), tom(170), .16)
for b in np.arange(35, 36, .125): add('drum', B(b), snare(), .2 + .35 * (b - 35))
# 36-46 boss: everything stops, then half-time and heavy
add('bass', B(36), np.tanh(2 * sum(saw(hz(m), B(2.5), .15, 5) for m in (33, 34))) * env(int(B(2.5) * SR), .3, 9, 1, .05)[:, None], .3)
for b in (36, 36.5, 37, 37.5, 38): add('drum', B(b), boom(.8, 40), .55 if b % 1 == 0 else .3)
for i, b in enumerate(np.arange(38.5, 43.5, 1)):
    K(b, 1.1); K(b + .75, .6); i % 2 == 1 and (add('drum', B(b), snare(), 1.), add('drum', B(b), clap(), .9))
    r = [33, 33, 36, 34, 33, 33, 38][i]
    for o, d in ((0, .4), (.5, .2), (.75, .2)):
        t = T(B(d) + .06); x = saw(hz(r + 12), len(t) / SR, .1, 3)[:, 0] * 1.4 + np.sin(TAU * hz(r) * t); wob = .5 + .5 * np.sin(TAU * t * (8 if i % 2 else 5.3) - 1.5); y = filt(np.tanh(3 * x), None, 420) + wob * filt(np.tanh(4 * x), 420, 2600) * .7; add('bass', B(b + o), y * env(len(y), .003, 1, .8, .02), .5)
    for q in range(4): add('drum', B(b + q / 4), hat(.03), .6)
    add('chord', B(b), stab([57, 60, 64] if i % 3 else [58, 62, 65], B(.3), 3500), .34)
    for q, m in enumerate((69, 72, 76, 75)): add('lead', B(b + q / 4), pluck(m, .2), .17, .4 * (-1) ** q)
DIE = 38.5 + 141 / 60 / BEAT
add('drum', B(43.5), crash(2), 1); add('chord', B(43.5), stab([48, 55, 60, 64, 67, 72], B(.9), 9000), .7); add('bass', B(43.5), bass(36, B(.9)), .5)
for b, ch, r in ((44.5, F_, 41), (45, G_, 43), (45.5, G_, 43)): K(b); add('chord', B(b), stab(ch + [ch[0] + 12], B(.4), 7500), .55); add('bass', B(b), bass(r, B(.4)), .5)
for i, m in enumerate((72, 76, 79, 84, 88, 84, 88, 91)): add('lead', B(43.75 + i * .25), pluck(m, .3), .3, .3 * (-1) ** i)
# 46-54 pets: toy box
P1 = [(0, 84), (.5, 79), (1, 81), (1.5, 76)]
for b, m in P1: add('lead', B(46 + b), bell(m, .8), .3, .2); add('lead', B(46 + b), pizz(m - 24), .35)
for b in np.arange(47.5, 49, .125): add('drum', B(b), snare(), .12 + .3 * (b - 47.5) / 1.5)
add('drum', B(49), crash(1.8), .8); add('chord', B(49), stab([60, 64, 67, 72, 76], B(1.6), 8000), .55)
for i, b in enumerate(np.arange(49, 54, 1)):
    K(b); i % 2 and add('drum', B(b), clap(), .7); add('drum', B(b + .5), hat(.09), .9); ch = [C_, C_, F_, G_, G_][i]
    add('bass', B(b), bass({53: 41, 55: 43}[ch[0]] if ch is not C_ else 36, B(.4)), .45); add('chord', B(b + .5), stab(ch, B(.3), 5000), .34)
    for q, m in enumerate([(84, 79, 81, 79), (76, 79, 84, 88), (89, 88, 84, 81), (83, 86, 91, 86), (91, 91, 95, 95)][i]): add('lead', B(b + q / 4), bell(m, .5), .24, .3 * (-1) ** q); add('lead', B(b + q / 4), pluck(m - 12, .2), .14)
# 54-58 more, more, more
for b in np.arange(54, 57.75, .5): K(b, .9)
for b in np.arange(54, 57.75, .25 if True else 1): add('drum', B(b), snare(), .25 + .4 * (b - 54) / 4)
for b in np.arange(56, 57.75, .125): add('drum', B(b), snare(), .2 + .3 * (b - 56) / 2)
for i, b in enumerate(np.arange(54, 57.75, .5)): add('chord', B(b), stab([m + i for m in (55, 59, 62, 67)], B(.36), 3000 + 900 * i), .45); add('bass', B(b), bass(31 + i, B(.36)), .45)
add('fx', B(54), sweep(B(3.75), 200, 12000), .6); add('fx', B(54), rise(B(3.75), 98, 1568), .15)
# 58-64 the end card
add('drum', B(58), crash(3), 1); add('drum', B(58), boom(2), .7)
for b in (58, 59, 60, 61): K(b); (b % 2) and add('drum', B(b), clap(), .75); add('drum', B(b + .5), hat(.09), .9)
for b, ch, r in ((58, F_, 41), (59, G_, 43), (60, A_, 45), (61, G_, 43)):
    add('chord', B(b), stab(ch + [ch[0] + 12], B(.5), 7000), .42); add('chord', B(b + .75), stab(ch + [ch[0] + 12], B(.25), 7000), .3); add('bass', B(b), bass(r, B(.45)), .5); add('bass', B(b + .5), bass(r + 12, B(.4)), .4)
for o, m, d in HOOK: add('lead', B(58 + o), pluck(m + (0 if o < 3 else 2), .42), .42); add('lead', B(58 + o), pluck(m + 12, .3), .14, .3)
K(62, 1.1); add('drum', B(62), crash(2), .9); add('chord', B(62), stab([48, 55, 60, 64, 67, 72, 76], .9, 9000), .8); add('bass', B(62), bass(36, .8), .6); add('lead', B(62), bell(84, 1.2), .35)

# ================= EDIT SFX =================
def hit(b, g=.6, w=.45): add('fx', B(b) - .33, whoosh(.32), w); add('fx', B(b) + .1, impact(), g)
for b in (.35, 1): hit(b, .4, .3)
hit(5.9, .5, .3)
add('fx', B(8), boom(2.4, 33), 1.); add('fx', B(8) + .1, impact(), .9); sparkle(B(8) + .15)
for b in (12, 14, 16, 17, 34.0): hit(b, .5)
add('fx', B(17.4), whoosh(.3), .5)
for i in range(6): add('fx', B(20 + i) - .16, whoosh(.17), .55, (-1) ** i * .4); add('fx', B(20 + i) + .1, rock(1 + i * .12), .8); sparkle(B(20 + i) + .1, .07, 72 + i * 2)
add('fx', B(26) - .3, whoosh(.3), .7); sparkle(B(26) + .1, .22); sparkle(B(26.5), .15, 91)
for i in range(12): b = 28 + (i if i < 4 else 4 + (i - 4) / 2); add('fx', B(b) - .13, whoosh(.14), .5, (-1) ** i * .5); add('fx', B(b), impact(), .35)
for b in (36, 37, 38): t = T(B(.55)); add('fx', B(b), np.sign(np.sin(TAU * np.cumsum(440 + 220 * (t / t[-1])) / SR)) * env(len(t), .01, 9, 1, .05), .07)
add('fx', B(36.35), roar(1.35), .85); add('fx', B(36.5), impact(), .8); add('fx', B(38.5), impact(), .8); add('fx', B(40.6), roar(.7), .4)
for b in (39, 41.5, 44.5): hit(b, .4)
add('fx', B(DIE) - .5, sweep(.5, 300, 6000), .5); add('fx', B(DIE), boom(2.6, 30), 1.3); add('fx', B(DIE), impact(), 1); add('fx', B(DIE) + .05, roar(.9)[::1], .35); sparkle(B(DIE) + .3, .2)
for k in range(26): add('fx', B(DIE) + .25 + k * .035, coin(1 + R.uniform(-.1, .25)), .22, R.uniform(-.7, .7))
for i in range(3): add('fx', B(46 + i * .5) + .13, pop(.8 + i * .15), .5, i * .5 - .5); add('fx', B(46 + i * .5) + .13, tom(120 + 30 * i), .4)
for k in range(9): add('fx', B(47.5) + k * .076, tom(210 + k * 12), .16, .5 * (-1) ** k)
add('fx', B(49) - .04, crackle(), .9); [add('fx', B(49) + i * .05 + .03, pop(1 + i * .3), .7, i * .5 - .5) for i in range(3)]; sparkle(B(49) + .1, .22)
for b in (51, 52): hit(b, .45)
u0 = B(51)
for k in range(13): add('fx', u0 + k * np.pi / 9, pop(1.2 + .15 * (k % 3)), .28, R.uniform(-.5, .5))
for b in (54, 55, 56): add('fx', B(b) - .14, whoosh(.15), .6); add('fx', B(b) + .08, impact(), .8)
add('fx', B(58), boom(2.6, 31), 1.1); add('fx', B(58) + .12, impact(), .8); sparkle(B(58) + .2, .2); sparkle(B(58) + .7, .12, 91)
add('fx', B(59.5), pop(.9), .7); add('fx', B(59.5) + .05, coin(), .8); add('fx', B(62), coin(.75), .5)

# ================= GAME LOG =================
def lay(s, at, g, gap):
    last = {}
    for t, n, p in log(s):
        m = at(t)
        if m is None: continue
        q = gap.get(n, gap.get('*', .05))
        if m - last.get(n, -9) < q: continue
        last[n] = m; pan = R.uniform(-.45, .45); v = R.uniform(.75, 1)
        if n == 'hit': add('game', m, rock(p), .5 * g * v, pan)
        elif n == 'nugget': add('game', m, coin(R.choice([1, 1.122, 1.26, 1.5])), .3 * g * v, pan)
        elif n == 'boom': add('game', m, impact(), .5 * g * v, pan)
        elif n == 'jackpot': [add('game', m + k * .05, coin(1 + k * .125), .3 * g, pan) for k in range(4)]
        elif n == 'shatter': add('game', m, crackle(), .25 * g * v, pan)
        elif n == 'golem': add('game', m, rock(.5), .8 * g * v, pan); add('game', m, tom(85), .3 * g * v, pan)
        elif n == 'buy': add('game', m, coin(p), .75 * g); add('game', m, pop(p), .4 * g)
lay('one', lambda t: t, 1.5, {'hit': .02})
lay('rain', lambda t: B(8) + t, .62, {'hit': .055, 'nugget': .07, 'boom': .3, 'shatter': .2, 'jackpot': .5})
lay('shop', lambda t: B(16) + t, .7, {'hit': .11, 'nugget': .13, 'boom': 1, 'shatter': .5, 'jackpot': 1, 'buy': .03})
lay('worlds', lambda t: B(28) + t if t < 236 / 60 else None, .42, {'hit': .07, 'nugget': .09, 'boom': .5, 'shatter': .4, 'jackpot': .6})
lay('boss', lambda t: B(38.5) + t if t < 2.34 else None, .62, {'hit': .09, 'nugget': .16, 'boom': .22, 'golem': .1, 'jackpot': 1})
lay('crazy', lambda t: B(54) + t if t < 1.8 else None, .5, {'hit': .05, 'nugget': .06, 'boom': .2, 'jackpot': .4})

# ================= MIX =================
L = len(bus['drum']); duck = np.ones(L)
for k in kicks: i = int(k * SR); n = int(.24 * SR); duck[i:i + n] = np.minimum(duck[i:i + n], .22 + .78 * np.linspace(0, 1, n)[:max(0, L - i)] ** 1.4)
t = np.arange(int(1.5 * SR)) / SR; ir = np.stack([filt(R.standard_normal(len(t)), 400, 7000) for _ in 'LR'], 1) * np.exp(-t * 4.2)[:, None]; ir /= np.sqrt((ir ** 2).sum(0))
def wet(x, g): return x + g * np.stack([fftconvolve(x[:, i], ir[:, i])[:len(x)] for i in (0, 1)], 1)
music = bus['drum'] * .5 + bus['bass'] * duck[:, None] * .62 + wet(bus['chord'] * duck[:, None], .3) * 1.7 + wet(bus['lead'], .3) * (.45 + .55 * duck[:, None]) * 1.15
fx = wet(bus['fx'], .22) * .4 + wet(bus['game'], .15) * .5
env_ = np.abs(fx).max(1); a = np.exp(-1 / (SR * .09)); from scipy.signal import lfilter; e = lfilter([1 - a], [1, -a], env_); mix = music * (1 / (1 + 1.1 * e))[:, None] + fx
mix = mix[:N]; mix -= mix.mean(0); s = int(.012 * SR)
if os.environ.get('STEMS'):
    for k, v in bus.items(): print(k, 'peak %.2f rms %.3f' % (np.abs(v).max(), np.sqrt((v[:N] ** 2).mean())))
gap = np.ones(N); i0, i1 = int(B(7.72) * SR), int(B(8) * SR); gap[i0:i1] = np.linspace(1, .04, i1 - i0) ** 1; mix *= gap[:, None]
end = np.ones(N); f0 = int(29.2 * SR); end[f0:] = np.linspace(1, 0, N - f0) ** 1.5; mix *= end[:, None]
g = 1.0 * mix; pk = np.abs(g).max(1); w = int(.004 * SR); from scipy.ndimage import maximum_filter1d, uniform_filter1d
lim = np.minimum(1, .92 / np.maximum(maximum_filter1d(pk, 2 * w + 1), 1e-6)); lim = np.minimum(uniform_filter1d(lim, w), 1); out = np.tanh(g * lim[:, None] * .6) / np.tanh(.6) * .87
wavfile.write(OUT, SR, (np.clip(out, -1, 1) * 32767).astype(np.int16)); print('ok', len(out) / SR, 'peak', np.abs(out).max(), 'rms', np.sqrt((out ** 2).mean()))
if os.environ.get('STEMS'):
    band = lambda x, a, b: np.sqrt((filt(x, a, b) ** 2).mean()); m = out.mean(1)
    for n, a, b in (('joke', 0, 7.6), ('drop', 8, 16), ('menus', 16, 20), ('picks', 20, 28), ('worlds', 28, 36), ('warning', 36, 38.5), ('boss', 38.5, 45.5), ('eggs', 46, 49), ('pets', 49, 54), ('more', 54, 58), ('end', 58, 62)):
        x = m[int(B(a) * SR):int(B(b) * SR)]; print('%-8s %6.1f dB   low %.3f mid %.3f high %.3f' % (n, 20 * np.log10(np.sqrt((x ** 2).mean())), band(x, 30, 160), band(x, 250, 2500), band(x, 4000, 14000)))
