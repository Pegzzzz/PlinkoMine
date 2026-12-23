"""python3 tools/make_sfx_hands.py <out dir> - own effects for v0.21 (tap, crack2, crit, goldcart, boing, party). Upload with tools/dev/upload/upaudio.sh"""
import sys, os, subprocess, numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile
SR = 44100; R = np.random.default_rng(3); TAU = 2 * np.pi; out = sys.argv[1]; os.makedirs(out, exist_ok=True)
T = lambda d: np.arange(int(d * SR)) / SR
def filt(x, a=None, b=None): return sosfilt(butter(2, [a, b], 'band', fs=SR, output='sos') if a and b else butter(2, a or b, 'high' if a else 'low', fs=SR, output='sos'), x)
nz = lambda d: R.standard_normal(int(d * SR))
def at(L, *parts):
    x = np.zeros(int(L * SR))
    for t, y, g in parts: i = int(t * SR); n = min(len(y), len(x) - i); x[i:i + n] += y[:n] * g
    return x
def room(x, g=.18, d=.5): t = T(d); ir = filt(nz(d), 500, 6000) * np.exp(-t * 9); ir /= np.sqrt((ir ** 2).sum()); return np.concatenate([x, np.zeros(int(d * SR) // 2)]) + g * fftconvolve(x, ir)[:len(x) + int(d * SR) // 2]
def bell(f, d=.9, k=5): t = T(d); return (np.sin(TAU * f * t + 1.2 * np.sin(TAU * f * 3 * t) * np.exp(-t * 10)) + .25 * np.sin(TAU * f * 2 * t)) * np.exp(-t * k) * np.minimum(1, t * 700)
def thud(f, d=.25, k=18): t = T(d); return np.sin(TAU * np.cumsum(f * (1 + 1.6 * np.exp(-t * 45))) / SR) * np.exp(-t * k)
def chips(n, d, a, b):
    x = np.zeros(int(d * SR))
    for i in np.sort((R.random(n) ** 1.7 * (len(x) - 900)).astype(int)): m = R.integers(120, 700); x[i:i + m] += R.standard_normal(m) * np.exp(-np.arange(m) / (m / 5)) * R.uniform(.3, 1) * (1 - i / len(x))
    return filt(x, a, b)
t = T(.09); tap = filt(nz(.09), 1100, 5200) * np.exp(-t * 95) * .8 + np.sin(TAU * 620 * t) * np.exp(-t * 70) * .7 + thud(170, .09, 45) * .7
crack2 = at(.55, (0, thud(120, .22, 20), 1), (0, filt(nz(.12), 900, 7500) * np.exp(-T(.12) * 42), 1.1), (.012, chips(26, .42, 1200, 8000), .75), (.03, bell(1318.5, .4, 11), .32), (.075, bell(1975.5, .4, 11), .26))
crit = at(.8, (0, thud(74, .4, 9), 1.2), (0, filt(nz(.2), 500, 6500) * np.exp(-T(.2) * 26), .9), (.02, chips(18, .3, 1500, 9000), .4), (.03, bell(880, .6, 7), .38), (.03, bell(1108.7, .6, 7), .3), (.1, bell(1760, .6, 7), .36))
goldcart = at(1.3, *[(i * .06, bell(f, .8, 6), .34) for i, f in enumerate((784, 988, 1175, 1568, 1976))], (.3, bell(2349, .9, 5), .3))
t = T(.5); boing = np.sin(TAU * np.cumsum(170 + 190 * t * 2 + 75 * np.exp(-t * 5) * np.sin(TAU * 17 * t)) / SR); boing = (boing + .4 * np.sin(2 * np.arcsin(np.clip(boing, -1, 1)))) * np.exp(-t * 6) * np.minimum(1, t * 200)
sq = lambda f, d: filt(np.sign(np.sin(TAU * f * T(d))) * .5 + np.sin(TAU * f * T(d)), None, 4200) * np.exp(-T(d) * 3.2) * np.minimum(1, T(d) * 300)
party = at(2.3, *[(tt, sum(sq(f * m, d) for m in (1, 1.26, 1.498)), .24) for tt, f, d in ((0, 523.3, .16), (.15, 523.3, .16), (.3, 659.3, .2), (.5, 784, .9))], *[(tt, thud(62, .3, 12), .9) for tt in (0, .3, .5)], *[(tt, filt(nz(.18), 1500, 7500) * np.exp(-T(.18) * 24), .5) for tt in (.15, .5)], *[(.55 + i * .06, bell(1568 * 2 ** (k / 12), .6, 6), .16) for i, k in enumerate((0, 4, 7, 12, 16, 19))], (.5, chips(40, 1.2, 3000, 11000), .3))
for n, x, g in (('tap', tap, .02), ('crack2', crack2, .16), ('crit', crit, .25), ('goldcart', goldcart, .3), ('boing', boing, .1), ('party', party, .28)):
    x = room(x, g); x = x / np.abs(x).max() * .82; k = int(.02 * SR); x[-k:] *= np.linspace(1, 0, k); w = f'{out}/{n}.wav'; wavfile.write(w, SR, (x * 32767).astype(np.int16)); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', w, '-q:a', '6', f'{out}/{n}.ogg']); os.remove(w); print(n, round(len(x) / SR, 2), 's rms', round(float(np.sqrt((x ** 2).mean())), 3), 'centroid', int((np.abs(np.fft.rfft(x)) * np.fft.rfftfreq(len(x), 1 / SR)).sum() / np.abs(np.fft.rfft(x)).sum()))
