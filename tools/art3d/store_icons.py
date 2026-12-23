"""Store icons (the picture in the Robux prompt), one per item on sale. v0.21.
python3 tools/art3d/store_icons.py <hero dir> [boss dir]   -> art/store_icons/shop/<key>.png + sheet.png
Heroes come from tools/video/hero.py. Roblox shows them small and cuts passes to a circle: keep it inside r=0.47."""
import sys, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance
H = sys.argv[1]; HB = sys.argv[2] if len(sys.argv) > 2 else H
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'); OUT = os.path.join(ROOT, 'art/store_icons/shop'); os.makedirs(OUT, exist_ok=True)
N = 1024; FONT = os.path.join(ROOT, 'art/fonts/Bungee-Regular.ttf')
BR = {'icon_coin': 1.6, 'icon_gem': 1.35, 'icon_pass': 1.4, 'icon_vip': 1.35, 'chest': 1.12, 'crate_gem': 1.2}  # these renders come out dark
def hero(n):
    for d in (H, HB):
        for f in sorted(os.listdir(d)):
            if f == n + '.png' or (f.startswith(n + '_') and f[len(n) + 1:-4].isdigit()):
                im = Image.open(os.path.join(d, f)).convert('RGBA'); im = im.crop(im.getchannel('A').point(lambda v: 255 if v > 12 else 0).getbbox()); return ImageEnhance.Brightness(im).enhance(BR.get(n, 1.08))
    raise SystemExit('missing hero ' + n)
def bg(c, rays=14, seed=0):
    y, x = np.mgrid[0:N, 0:N].astype(np.float32); dx, dy = x - N / 2, y - N * .5; r = np.hypot(dx, dy) / (N * .62); a = np.arctan2(dy, dx) + seed
    hi, lo = np.array(c[0], np.float32), np.array(c[1], np.float32)
    k = np.clip(1 - r, 0, 1)[..., None] ** 1.1; im = lo + (hi - lo) * k
    ray = np.clip((np.sin(a * rays) - .15) * 6, 0, 1) * np.clip(r * 1.6, 0, 1) * np.clip(1.25 - r * .8, 0, 1); im += ray[..., None] * (hi - lo) * .32
    im *= (1 - .42 * np.clip(r - .55, 0, 1) ** 1.2)[..., None]
    return Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).convert('RGBA')
def glow(im, x, y, r, c, a=190):
    g = Image.new('RGBA', (N, N), c + (0,)); m = Image.new('L', (N, N), 0); ImageDraw.Draw(m).ellipse([x - r, y - r, x + r, y + r], fill=a); g.putalpha(m.filter(ImageFilter.GaussianBlur(r * .42))); im.alpha_composite(g)
def put(im, h, x, y, w, rot=0, flip=False, rim=(255, 255, 255), dark=1):
    if flip: h = h.transpose(Image.FLIP_LEFT_RIGHT)
    k = w / max(h.size); h = h.resize((max(1, round(h.width * k)), max(1, round(h.height * k))), Image.LANCZOS)
    if rot: h = h.rotate(rot, expand=True, resample=Image.BICUBIC)
    h = ImageEnhance.Contrast(ImageEnhance.Color(h).enhance(1.12)).enhance(1.08)
    if dark != 1: h = ImageEnhance.Brightness(h).enhance(dark)
    p = 60; L = Image.new('RGBA', (h.width + 2 * p, h.height + 2 * p)); L.alpha_composite(h, (p, p)); A = L.getchannel('A')
    X, Y = round(x - L.width / 2), round(y - L.height / 2)
    def stamp(mask, col, dx=0, dy=0): s = Image.new('RGBA', L.size, col + (0,)); s.putalpha(mask); full = Image.new('RGBA', (N, N)); full.paste(s, (X + dx, Y + dy)); im.alpha_composite(full)
    stamp(A.filter(ImageFilter.GaussianBlur(22)).point(lambda v: int(v * .62)), (0, 0, 0), 8, 30)
    stamp(A.filter(ImageFilter.MaxFilter(17)).filter(ImageFilter.GaussianBlur(2)), (16, 10, 26)); stamp(A.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1)), rim)
    full = Image.new('RGBA', (N, N)); full.paste(L, (X, Y)); im.alpha_composite(full)
def badge(im, t, c=((255, 246, 150), (255, 150, 20)), size=300, x=N / 2, y=800, rot=5):
    f = ImageFont.truetype(FONT, size); b = f.getbbox(t); w, h = b[2] - b[0], b[3] - b[1]; p = 70; L = Image.new('RGBA', (w + 2 * p, h + 2 * p)); d = ImageDraw.Draw(L); o = (p - b[0], p - b[1])
    for k in range(26, -1, -2): d.text((o[0], o[1] + k), t, font=f, fill=(18, 8, 30), stroke_width=24, stroke_fill=(18, 8, 30))
    for k in range(16, 0, -1): d.text((o[0], o[1] + k), t, font=f, fill=tuple(int(v * .5) for v in c[1]), stroke_width=5, stroke_fill=tuple(int(v * .5) for v in c[1]))
    m = Image.new('L', L.size); ImageDraw.Draw(m).text(o, t, font=f, fill=255, stroke_width=5, stroke_fill=255)
    g = np.linspace(0, 1, h)[:, None, None]; col = np.array(c[0]) * (1 - g) + np.array(c[1]) * g; G = np.zeros(L.size[::-1] + (3,), np.uint8); G[p:p + h] = np.broadcast_to(col, (h, L.width, 3)); G[:p] = c[0]; G[p + h:] = c[1]
    L.paste(Image.fromarray(G), (0, 0), m)
    s = Image.new('L', L.size); ImageDraw.Draw(s).text(o, t, font=f, fill=150); s.paste(0, (0, p + int(h * .42), L.width, L.height)); L.alpha_composite(Image.merge('RGBA', [Image.new('L', L.size, 255)] * 3 + [s.point(lambda v: v // 3)]))
    L = L.rotate(rot, expand=True, resample=Image.BICUBIC); im.alpha_composite(L, (max(0, round(x - L.width / 2)), max(0, round(y - L.height / 2))))
def sparks(im, seed, n=9, c=(255, 255, 230)):
    R = np.random.default_rng(seed); L = Image.new('RGBA', (N, N)); d = ImageDraw.Draw(L)
    for i in range(n):
        a = R.random() * 6.28; r = N * R.uniform(.34, .45); x, y = N / 2 + r * math.cos(a), N / 2 + r * math.sin(a); s = R.uniform(14, 40)
        d.polygon([(x, y - s), (x + s * .18, y - s * .18), (x + s, y), (x + s * .18, y + s * .18), (x, y + s), (x - s * .18, y + s * .18), (x - s, y), (x - s * .18, y - s * .18)], fill=c + (235,))
    im.alpha_composite(L.filter(ImageFilter.GaussianBlur(9))); im.alpha_composite(L)
GOLD = ((255, 205, 80), (150, 60, 10)); GREEN = ((120, 240, 130), (10, 80, 60)); PURP = ((205, 120, 255), (55, 15, 110)); BLUE = ((95, 200, 255), (15, 45, 130)); CYAN = ((110, 255, 235), (5, 80, 110)); RED = ((255, 120, 90), (110, 10, 40)); PINK = ((255, 130, 215), (110, 15, 120)); NAVY = ((120, 130, 255), (25, 20, 85))
WHITE = ((255, 255, 255), (170, 215, 255)); LIME = ((235, 255, 150), (70, 205, 60)); AQUA = ((220, 255, 255), (40, 190, 255)); HOT = ((255, 235, 250), (255, 90, 190))
C = N / 2
def coins(im, pts):
    for x, y, w, r in pts: put(im, hero('icon_coin'), x, y, w, r, rim=(255, 235, 150))
def gems(im, pts):
    for x, y, w, r in pts: put(im, hero('icon_gem'), x, y, w, r)
I = {}
def icon(key, col, seed=0):
    def deco(fn): I[key] = (col, seed, fn); return fn
    return deco
@icon('vip', PURP)
def _(im): glow(im, C, 480, 330, (255, 220, 120)); put(im, hero('icon_vip'), C, 440, 700, rim=(255, 235, 150)); badge(im, 'VIP', size=270)
@icon('x2coins', GOLD)
def _(im): glow(im, C, 440, 330, (255, 240, 170)); coins(im, [(300, 470, 400, 14), (730, 470, 400, -14), (C, 390, 580, 0)]); badge(im, 'X2', WHITE, 330)
@icon('lucky', GREEN)
def _(im): glow(im, C, 440, 330, (235, 255, 150)); put(im, hero('icon_clover'), C, 430, 690, -8); badge(im, 'X2', size=300)
@icon('extraballs', BLUE)
def _(im): glow(im, C, 440, 330, (255, 255, 255), 150); put(im, hero('pick_diamond'), 350, 420, 640, 14, True); put(im, hero('pick_dragon'), 670, 420, 640, -14); badge(im, '+2', size=330)
@icon('x2gems', CYAN)
def _(im): glow(im, C, 430, 330, (255, 255, 255), 170); gems(im, [(290, 480, 360, 16), (740, 480, 360, -16), (C, 400, 560, 0)]); badge(im, 'X2', HOT, 330)
@icon('autoopen', NAVY)
def _(im): glow(im, C, 470, 330, (255, 190, 255)); put(im, hero('icon_gear'), 720, 290, 440, 12, dark=.95); put(im, hero('icon_gear'), 235, 300, 280, -8, dark=.85); put(im, hero('crate_gem'), 490, 500, 620); badge(im, 'AUTO', LIME, 215)
@icon('relicslots', RED)
def _(im): glow(im, C, 440, 330, (255, 190, 120)); put(im, hero('relic_dragonkatana'), 400, 420, 660, 6); put(im, hero('relic_gravhammer'), 650, 440, 600, -10); badge(im, '+2', AQUA, 320)
@icon('starter', PINK)
def _(im): glow(im, C, 470, 340, (255, 245, 190)); put(im, hero('crate_cosmic'), 650, 380, 500, -4); put(im, hero('gift_box'), 400, 470, 560, 4); coins(im, [(230, 760, 220, 10), (420, 830, 240, -12)]); gems(im, [(640, 790, 260, 10), (810, 700, 190, -15)])
@icon('megarush', PINK, .1)
def _(im):
    glow(im, C, 440, 340, (255, 245, 150)); R = np.random.default_rng(8); d = ImageDraw.Draw(im)
    for i in range(64):
        a = R.random() * 6.28; r = N * R.uniform(.24, .5); x, y = C + r * math.cos(a), C + r * math.sin(a) * .95; s = R.uniform(14, 28); q = R.random() * 3; w = [(math.cos(q) * s, math.sin(q) * s), (-math.sin(q) * s * .5, math.cos(q) * s * .5)]
        d.polygon([(x + w[0][0] + w[1][0], y + w[0][1] + w[1][1]), (x - w[0][0] + w[1][0], y - w[0][1] + w[1][1]), (x - w[0][0] - w[1][0], y - w[0][1] - w[1][1]), (x + w[0][0] - w[1][0], y + w[0][1] - w[1][1])], fill=[(255, 230, 80), (90, 240, 255), (140, 255, 120), (255, 255, 255), (255, 110, 90), (160, 110, 255)][i % 6])
    coins(im, [(250, 400, 330, 18), (780, 400, 330, -18), (C, 330, 480, 0)]); badge(im, 'X2', size=290, y=620); badge(im, 'FOR ALL', HOT, 135, y=835)
@icon('coins', GOLD)
def _(im): glow(im, C, 540, 320, (255, 245, 190)); coins(im, [(C, 330, 380, 0), (330, 560, 400, 12), (700, 560, 400, -12), (C, 690, 430, 4)])
@icon('coinsbig', GOLD, .12)
def _(im): glow(im, C, 480, 360, (255, 245, 190)); coins(im, [(250, 330, 250, 16), (760, 300, 270, -14), (C, 210, 300, 0)]); put(im, hero('chest'), C, 500, 760, rim=(255, 235, 150)); coins(im, [(230, 760, 290, 12), (420, 830, 320, -6), (640, 830, 310, 8), (810, 740, 280, -14)])
@icon('gems', CYAN)
def _(im): glow(im, C, 520, 320, (255, 255, 255), 170); gems(im, [(C, 330, 390, 0), (320, 600, 390, 14), (710, 600, 390, -12)])
@icon('gemsbig', PURP, .1)
def _(im): glow(im, C, 480, 360, (170, 255, 255)); gems(im, [(270, 330, 270, 16), (760, 310, 280, -14), (C, 220, 330, 0)]); put(im, hero('chest'), C, 500, 740); gems(im, [(240, 750, 300, 14), (430, 830, 320, -8), (640, 830, 320, 10), (810, 730, 290, -16)])
@icon('cosmiccrate', NAVY)
def _(im): glow(im, C, C, 350, (255, 150, 255)); put(im, hero('crate_cosmic'), C, C, 760, -4)
@icon('cosmiccrate5', NAVY, .1)
def _(im): glow(im, C, 440, 350, (255, 150, 255)); [put(im, hero('crate_cosmic'), x, y, w, r) for x, y, w, r in ((290, 310, 380, 6), (735, 310, 380, -6), (240, 540, 400, 4), (785, 540, 400, -4), (C, 460, 540, 0))]; badge(im, 'X5', size=310)
@icon('vault', RED, .1)
def _(im): glow(im, C, C, 360, (255, 220, 120)); put(im, hero('crate_vault'), C, C - 10, 780, rim=(255, 235, 150))
@icon('keys5', CYAN, .1)
def _(im): glow(im, C, 440, 350, (255, 255, 255), 160); [put(im, hero('crate_gem'), x, y, w, r) for x, y, w, r in ((290, 310, 380, 6), (735, 310, 380, -6), (240, 540, 400, 4), (785, 540, 400, -4), (C, 460, 540, 0))]; badge(im, 'X5', size=310)
@icon('skipgolem', RED, .2)
def _(im): glow(im, C, 440, 340, (255, 160, 90)); put(im, hero('boss_5'), C, 420, 740); badge(im, 'SKIP', WHITE, 235)
@icon('minerpass', BLUE, .1)
def _(im): glow(im, C, 470, 350, (255, 235, 150)); put(im, hero('icon_pass'), C, 440, 760, 6, rim=(255, 235, 150)); badge(im, 'PASS', size=225)
@icon('bpskip', BLUE, .2)
def _(im): glow(im, C, 450, 330, (190, 255, 160)); put(im, hero('icon_pass'), C, 400, 640, -6); badge(im, '+1', LIME, 340)
only = sys.argv[3].split(',') if len(sys.argv) > 3 else list(I)
for n, k in enumerate(I):
    if k not in only: continue
    col, seed, fn = I[k]; im = bg(col, seed=seed); sparks(im, n + 1, 12); fn(im); im.convert('RGB').resize((512, 512), Image.LANCZOS).save(f'{OUT}/{k}.png', optimize=True)
W = 5; s = 256; sh = Image.new('RGB', (W * s, math.ceil(len(I) / W) * s), (30, 32, 36))
for n, k in enumerate(I):
    im = Image.open(f'{OUT}/{k}.png').resize((s - 12, s - 12), Image.LANCZOS); m = Image.new('L', im.size); d = ImageDraw.Draw(m); d.ellipse([0, 0, s - 13, s - 13], fill=255) if n < 7 else d.rounded_rectangle([0, 0, s - 13, s - 13], 34, fill=255); sh.paste(im, (n % W * s + 6, n // W * s + 6), m)
sh.save(os.path.join(ROOT, 'art/store_icons/sheet.png')); print(len(I), 'icons')
