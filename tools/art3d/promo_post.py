"""python promo_post.py <scene> <layers dir> <out> [w h]   stacks the layers: soft distance, light shaft, bloom, sparks, vignette"""
import sys, numpy as np
from PIL import Image, ImageFilter
n, src, out = sys.argv[1:4]
CF = dict(icon=((.46, .5), '#8a5aff', (.5, -.1), '#b8a0ff'), rain=((.5, .8), '#6ad8ff', (.5, -.2), '#a8d0ff'), boss=((.5, .42), '#ff8a3a', (.66, -.2), '#ff9a5a'), tiers=((.8, .42), '#e0a0ff', (.82, -.2), '#ffe0b0'))[n]
L = {k: Image.open(f'{src}/{k}.png').convert('RGBA') for k in ('back', 'mid', 'text') if __import__('os').path.exists(f'{src}/{k}.png')}
w, h = L['back'].size; rs = np.random.default_rng(5)
hx = lambda c: np.array([int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)])
f = lambda im: np.asarray(im, float) / 255
blur = lambda a, r: np.dstack([np.asarray(Image.fromarray((np.clip(a[..., i], 0, 1) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(r)), float) / 255 for i in range(a.shape[2])])
y, x = np.mgrid[0:h, 0:w]; X, Y = x / w, y / h; A = w / h
b = f(L['back']); img = blur(b[..., :3] * b[..., 3:], h / 260)
(cx, cy), cc, (sx, sy), sc = CF
glow = np.exp(-(((X - cx) * A) ** 2 + (Y - cy) ** 2) / .16)[..., None] * hx(cc) * (.75 if n == 'icon' else .5)
ang = np.arctan2((X - sx) * A, Y - sy); N = 720; prof = np.convolve(rs.random(N), np.hanning(15) / 7, 'same'); pr = np.interp(ang, np.linspace(-np.pi, np.pi, N), prof)
shaft = (np.clip(pr - .42, 0, 1) * 2.0 * np.exp(-(ang / .55) ** 2) * np.clip(1.15 - Y, 0, 1))[..., None] * hx(sc) * .55
scr = lambda a, c: 1 - (1 - np.clip(a, 0, 1)) * (1 - np.clip(c, 0, 1))
img = scr(scr(img, glow), shaft)
def over(img, lay, sh=.55):
    a = f(lay); al = a[..., 3:]; d = blur(al, h / 60); img = img * (1 - sh * np.concatenate([d[:1].repeat(int(h * .012), 0) * 0 + d[:1], d[:-int(h * .012)]]) * (1 - al)); return a[..., :3] * al + img * (1 - al)
img = over(img, L['mid'])
lum = img.max(-1, keepdims=True); hi = img * np.clip((lum - .72) / .28, 0, 1); img = scr(img, blur(hi, h / 90) * .5 + blur(hi, h / 26) * .5)
# floating dust and embers
sp = np.zeros((h, w, 3))
for _ in range(90 if n != 'icon' else 24):
    px, py, r = rs.random() * w, rs.random() * h, h * rs.choice((.0012, .002, .003, .0045)); q = int(r * 5) + 1; x0, x1, y0, y1 = max(0, int(px - q)), min(w, int(px + q)), max(0, int(py - q)), min(h, int(py + q))
    if x1 > x0 and y1 > y0: sp[y0:y1, x0:x1] += (np.exp(-((x[y0:y1, x0:x1] - px) ** 2 + (y[y0:y1, x0:x1] - py) ** 2) / (r * r)) * rs.uniform(.4, 1))[..., None] * (hx(cc) * .5 + .5)
img = scr(img, sp)
if 'text' in L: img = over(img, L['text'], .8)
g = img.mean(-1, keepdims=True); img = np.clip(g + (img - g) * 1.16, 0, 1); img = img * (.86 + .28 * img * (1.7 - .7 * img)) * 1.06
v = np.clip(1.12 - .62 * (((X - .5) * 1.5) ** 2 + ((Y - .5) * 1.5) ** 2), 0, 1)[..., None]; img = np.clip(img * v, 0, 1)
im = Image.fromarray((img * 255).round().astype('uint8'))
if len(sys.argv) > 5: im = im.resize((int(sys.argv[4]), int(sys.argv[5])), Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.2, 60, 2))
im.save(out)
