"""Plinko Miner zone backdrops: one themed pixel-art scene per zone.

    python3 tools/make_backdrops.py   -> art/bg/zone_1.png .. zone_15.png (168x185, shown at 4x)
"""
import colorsys
import math
import os
import random

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "bg")
W, H = 168, 185
os.makedirs(OUT, exist_ok=True)

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def hue(c, dh=0.0, ds=0.0, dv=0.0):
    h, s, v = colorsys.rgb_to_hsv(*(x / 255 for x in c))
    r, g, b = colorsys.hsv_to_rgb((h + dh) % 1, min(1, max(0, s + ds)), min(1, max(0, v + dv)))
    return (int(r * 255), int(g * 255), int(b * 255))


class Scene:
    def __init__(self, seed):
        self.img = np.zeros((H, W, 3), dtype=float)
        self.rng = random.Random(seed)

    # dithered vertical gradient through several colours
    def sky(self, stops):
        ys = np.arange(H)[:, None] / (H - 1)
        n = len(stops) - 1
        bands = 7 * n
        for y in range(H):
            for x in range(W):
                t = y / (H - 1) * bands + BAYER[y % 4][x % 4] - 0.5
                t = min(max(round(t) / bands, 0), 1)
                seg = min(int(t * n), n - 1)
                lt = t * n - seg
                self.img[y, x] = mix(stops[seg], stops[seg + 1], lt)

    def px(self, x, y, c, a=1.0):
        x, y = int(x), int(y)
        if 0 <= x < W and 0 <= y < H:
            self.img[y, x] = self.img[y, x] * (1 - a) + np.array(c) * a

    def rect(self, x0, y0, x1, y1, c):
        x0, x1 = max(0, int(x0)), min(W, int(x1))
        y0, y1 = max(0, int(y0)), min(H, int(y1))
        if x1 > x0 and y1 > y0:
            self.img[y0:y1, x0:x1] = c

    def disc(self, cx, cy, r, c):
        for y in range(int(cy - r - 1), int(cy + r + 2)):
            for x in range(int(cx - r - 1), int(cx + r + 2)):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                    self.px(x, y, c)

    def ring(self, cx, cy, r, c, w=1.0):
        for y in range(int(cy - r - 2), int(cy + r + 3)):
            for x in range(int(cx - r - 2), int(cx + r + 3)):
                d = math.hypot(x - cx, y - cy)
                if abs(d - r) <= w / 2:
                    self.px(x, y, c)

    def ellipse_ring(self, cx, cy, rx, ry, c):
        for k in range(360):
            a = math.radians(k)
            self.px(cx + math.cos(a) * rx, cy + math.sin(a) * ry, c)

    def poly(self, pts, c):
        ys = [p[1] for p in pts]
        for y in range(max(0, int(min(ys))), min(H, int(max(ys)) + 1)):
            xs = []
            for i in range(len(pts)):
                (x1, y1), (x2, y2) = pts[i], pts[(i + 1) % len(pts)]
                if (y1 <= y + 0.5 < y2) or (y2 <= y + 0.5 < y1):
                    xs.append(x1 + (y + 0.5 - y1) / (y2 - y1) * (x2 - x1))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                for x in range(int(math.ceil(xs[i] - 0.5)), int(math.floor(xs[i + 1] - 0.5)) + 1):
                    self.px(x, y, c)

    def glow(self, cx, cy, r, c, strength=0.6):
        ys, xs = np.mgrid[0:H, 0:W]
        d = np.sqrt((xs - cx) ** 2 + (ys - cy) ** 2) / r
        a = np.clip(1 - d, 0, 1) ** 2 * strength
        a = np.floor(a * 6 + BAYER[ys % 4, xs % 4]) / 6
        a = np.clip(a, 0, 1)[..., None]
        self.img = self.img * (1 - a) + np.array(c) * a

    # bumpy silhouette from the bottom (or top) of the screen
    def ridge(self, base, amp, c, top=False, freq=1.0, spikes=False):
        ph = [self.rng.random() * 6.28 for _ in range(4)]
        heights = []
        for x in range(W):
            h = base + amp * (0.5 * math.sin(x * 0.05 * freq + ph[0]) + 0.3 * math.sin(x * 0.13 * freq + ph[1]) + 0.2 * math.sin(x * 0.31 * freq + ph[2]))
            if spikes:
                h += amp * 0.9 * max(0, math.sin(x * 0.4 * freq + ph[3])) ** 6
            heights.append(h)
            if top:
                self.rect(x, 0, x + 1, h, c)
            else:
                self.rect(x, H - h, x + 1, H, c)
        return heights

    def stalactites(self, n, c, maxlen, tip=None):
        for _ in range(n):
            x = self.rng.uniform(0, W)
            w = self.rng.uniform(3, 8)
            ln = self.rng.uniform(maxlen * 0.3, maxlen)
            self.poly([(x - w, -1), (x + w, -1), (x, ln)], c)
            if tip:
                self.poly([(x - w * 0.35, ln * 0.65), (x + w * 0.35, ln * 0.65), (x, ln)], tip)

    def sparkles(self, n, c, ymax=H):
        for _ in range(n):
            x, y = self.rng.uniform(0, W), self.rng.uniform(0, ymax)
            self.px(x, y, c)
            if self.rng.random() < 0.3:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    self.px(x + dx, y + dy, c, 0.5)

    def crystal(self, x, y, h, c):
        w = h * 0.28
        self.poly([(x - w, y), (x - w, y - h * 0.7), (x, y - h), (x + w, y - h * 0.7), (x + w, y)], c)
        self.poly([(x - w * 0.2, y), (x - w * 0.2, y - h * 0.75), (x, y - h * 0.95), (x + w * 0.3, y - h * 0.7), (x + w * 0.3, y)], hue(c, 0, -0.3, 0.25))

    def mushroom(self, x, y, h, cap, stem=(240, 230, 210)):
        self.rect(x - h * 0.12, y - h * 0.7, x + h * 0.12, y, stem)
        r = h * 0.45
        for yy in range(int(y - h * 0.7 - r), int(y - h * 0.7) + 1):
            for xx in range(int(x - r), int(x + r) + 1):
                if ((xx - x) / r) ** 2 + ((yy - (y - h * 0.7)) / (r * 0.8)) ** 2 <= 1:
                    self.px(xx, yy, cap)
        for _ in range(4):
            self.disc(x + self.rng.uniform(-r * 0.6, r * 0.6), y - h * 0.7 - self.rng.uniform(r * 0.2, r * 0.6), max(1, r * 0.13), (255, 255, 255))

    def finish(self, centre_dim=0.25):
        # dim the middle a little so the ores pop
        ys, xs = np.mgrid[0:H, 0:W]
        d = np.sqrt(((xs - W / 2) / (W * 0.42)) ** 2 + ((ys - H * 0.5) / (H * 0.5)) ** 2)
        k = 1 - centre_dim * np.clip(1 - d, 0, 1)
        self.img *= k[..., None]
        return Image.fromarray(np.clip(self.img, 0, 255).astype(np.uint8))


def zone(i, sky, tint, amb):
    s = Scene(1000 + i)
    top = hue(sky, 0.02, 0.1, 0.25)
    mid = mix(sky, tint, 0.45)
    s.sky([hue(sky, 0, 0, -0.05), top, mid, hue(sky, -0.03, 0, -0.1)])
    far = mix(sky, tint, 0.3)
    near = hue(sky, 0, 0.1, -0.12)
    dark = hue(sky, 0, 0.1, -0.22)
    r = s.rng
    if i == 1:  # PEBBLE PIT: torches and pebbles
        s.ridge(36, 16, far)
        s.stalactites(14, near, 30)
        s.ridge(18, 8, dark)
        for x in (18, 150):
            s.glow(x, 70, 30, (255, 170, 60), 0.6)
            s.rect(x - 1, 70, x + 2, 82, (120, 70, 30))
            s.disc(x + 0.5, 68, 2.5, (255, 200, 80))
            s.px(x, 66, (255, 255, 200))
        for _ in range(40):
            s.disc(r.uniform(0, W), H - r.uniform(2, 16), r.uniform(1, 2.5), mix(dark, (170, 150, 200), r.random() * 0.5))
        s.sparkles(30, amb, H - 40)
    elif i == 2:  # GLOOMY GLOOMS: vines, glow shrooms, fog
        s.ridge(40, 14, far)
        for _ in range(16):
            x = r.uniform(0, W)
            ln = r.uniform(20, 80)
            for y in range(int(ln)):
                s.px(x + math.sin(y * 0.2) * 1.5, y, (60, 140, 120))
            s.disc(x, ln, 1.5, (120, 220, 255))
        s.ridge(20, 9, dark)
        for _ in range(9):
            x = r.uniform(4, W - 4)
            s.glow(x, H - 18, 10, (90, 200, 255), 0.5)
            s.mushroom(x, H - 14, r.uniform(7, 11), (90, 200, 255), (200, 230, 255))
        s.sparkles(40, amb)
    elif i == 3:  # BRRR-ZONE: icicles, snowy hills, snowflakes
        s.ridge(44, 16, far)
        s.stalactites(22, (170, 230, 255), 34, (255, 255, 255))
        hs = s.ridge(24, 10, (210, 240, 255))
        s.ridge(14, 6, (160, 210, 240))
        for _ in range(8):
            s.crystal(r.uniform(5, W - 5), H - r.uniform(4, 12), r.uniform(10, 22), (150, 230, 255))
        s.sparkles(80, (255, 255, 255))
    elif i == 4:  # SPARKLE GROTTO: crystal clusters
        s.ridge(40, 14, far)
        s.stalactites(12, near, 28)
        s.ridge(18, 8, dark)
        cols = [(255, 120, 230), (120, 230, 255), (200, 140, 255), (255, 230, 120)]
        for _ in range(14):
            x = r.uniform(2, W - 2)
            c = r.choice(cols)
            s.glow(x, H - 16, 16, c, 0.35)
            for k in range(3):
                s.crystal(x + (k - 1) * 4, H - r.uniform(4, 12), r.uniform(10, 26), c)
        for _ in range(6):
            x = r.uniform(0, W)
            s.crystal(x, r.uniform(8, 20), -r.uniform(10, 18), r.choice(cols))
        s.sparkles(90, (255, 255, 255))
    elif i == 5:  # SPICY MAGMA: lava river and falls
        s.ridge(46, 18, far, spikes=True)
        s.stalactites(16, near, 30, (255, 120, 40))
        for x in (14, 154):
            s.glow(x, 90, 26, (255, 120, 30), 0.5)
            s.rect(x - 3, 0, x + 3, H, (255, 110, 30))
            s.rect(x - 1, 0, x + 1, H, (255, 220, 90))
        s.ridge(22, 8, dark)
        s.glow(W / 2, H, 60, (255, 90, 20), 0.6)
        s.rect(0, H - 8, W, H, (255, 100, 30))
        for x in range(0, W, 3):
            s.px(x + r.randint(0, 2), H - 7 + r.randint(0, 3), (255, 230, 120))
        s.sparkles(40, (255, 180, 60))
    elif i == 6:  # MUSHROOM MADNESS: giant mushrooms, spores
        s.ridge(40, 14, far)
        for x, h, c in ((16, 60, (255, 70, 90)), (150, 70, (255, 160, 40)), (40, 34, (190, 90, 255)), (128, 38, (255, 80, 200))):
            s.mushroom(x, H - 6, h, c)
        s.ridge(14, 6, dark)
        for _ in range(12):
            s.mushroom(r.uniform(0, W), H - r.uniform(2, 8), r.uniform(5, 10), r.choice([(255, 80, 110), (120, 255, 170), (255, 200, 60)]))
        s.sparkles(70, amb)
    elif i == 7:  # GRANDPA RUINS: pyramid, pillars
        s.glow(W / 2, 40, 50, (255, 230, 150), 0.5)
        s.poly([(W / 2 - 70, H - 24), (W / 2, H - 100), (W / 2 + 70, H - 24)], mix(far, (255, 210, 120), 0.3))
        for y in range(int(H - 100), int(H - 24), 6):
            s.rect(0, y, W, y + 1, mix(far, (0, 0, 0), 0.1)) if False else None
        for x in (10, 30, 138, 158):
            s.rect(x - 4, H - 90, x + 4, H, (200, 160, 90))
            s.rect(x - 6, H - 94, x + 6, H - 88, (230, 190, 110))
            for y in range(H - 86, H, 8):
                s.rect(x - 4, y, x + 4, y + 1, (160, 120, 60))
        s.ridge(14, 5, (180, 140, 70))
        s.sparkles(30, amb)
    elif i == 8:  # HOT CORE: glowing cracks
        s.ridge(40, 16, far, spikes=True)
        s.ridge(20, 8, dark)
        for _ in range(14):
            x, y = r.uniform(0, W), r.uniform(0, H)
            for _ in range(30):
                s.px(x, y, (255, 200, 80))
                s.px(x + 1, y, (255, 120, 30), 0.6)
                x += r.uniform(-1.5, 1.5)
                y += r.uniform(0.3, 1.5)
        s.glow(W / 2, H / 2, 80, (255, 140, 40), 0.25)
        s.sparkles(60, (255, 220, 120))
    elif i == 9:  # THE VOID-O: floating rocks, vortex
        s.sparkles(140, (255, 255, 255))
        for k in range(6):
            s.ellipse_ring(W / 2, 60, 20 + k * 12, 6 + k * 4, hue(tint, k * 0.03, 0, -0.1 * k))
        s.glow(W / 2, 60, 28, (220, 160, 255), 0.7)
        for _ in range(6):
            x, y = r.uniform(10, W - 10), r.uniform(80, H - 30)
            w = r.uniform(6, 14)
            s.poly([(x - w, y), (x + w, y), (x + w * 0.4, y + w), (x - w * 0.3, y + w * 0.8)], near)
            s.rect(x - w, y - 1, x + w, y + 1, (160, 120, 220))
        s.ridge(12, 6, dark)
    elif i == 10:  # COSMIC DISCO: planets and nebula
        s.glow(40, 50, 50, (255, 80, 200), 0.35)
        s.glow(130, 120, 60, (80, 160, 255), 0.35)
        s.sparkles(160, (255, 255, 255))
        s.disc(132, 34, 14, (255, 170, 80))
        s.ellipse_ring(132, 34, 24, 5, (255, 230, 160))
        s.disc(26, 140, 9, (120, 230, 255))
        s.disc(150, 150, 5, (255, 120, 220))
        s.disc(W / 2, 10, 6, (230, 230, 255))
        for k in range(10):
            a = k / 10 * 6.28
            s.rect(W / 2 + math.cos(a) * 30, 10 + math.sin(a) * 4, W / 2 + math.cos(a) * 30 + 1, 70, hue((255, 80, 80), k / 10, 0, 0))
    elif i == 11:  # CANDY CAVERNS: candy canes, lollipops, chocolate drips
        s.ridge(40, 14, far)
        s.ridge(10, 6, (110, 60, 40), top=True)
        for _ in range(18):
            x = r.uniform(0, W)
            ln = r.uniform(10, 30)
            s.rect(x - 1.5, 0, x + 1.5, ln, (110, 60, 40))
            s.disc(x, ln, 2, (110, 60, 40))
        for x in (14, 154, 50, 118):
            hgt = r.uniform(30, 60)
            for y in range(int(H - hgt), H):
                s.rect(x - 2, y, x + 2, y + 1, (255, 255, 255) if ((y // 3) % 2) else (255, 60, 80))
            s.ring(x + 5, H - hgt, 5, (255, 60, 80), 3)
        for _ in range(6):
            x = r.uniform(5, W - 5)
            y = H - r.uniform(18, 40)
            s.rect(x, y, x + 1, H, (255, 255, 255))
            s.disc(x, y, 6, r.choice([(255, 120, 200), (120, 230, 255), (255, 230, 90)]))
            s.ring(x, y, 3, (255, 255, 255), 1)
        s.ridge(10, 4, (255, 170, 220))
        s.sparkles(60, (255, 255, 255))
    elif i == 12:  # ROBOT FACTORY: gears, pipes, lights
        s.ridge(30, 4, far)
        for y in (24, 52):
            s.rect(0, y, W, y + 4, (90, 110, 120))
            s.rect(0, y + 1, W, y + 2, (150, 180, 190))
        for x, y, rr in ((20, 110, 16), (148, 90, 20), (40, 160, 12), (130, 165, 10)):
            s.disc(x, y, rr, (90, 120, 130))
            for k in range(10):
                a = k / 10 * 6.28
                s.disc(x + math.cos(a) * rr, y + math.sin(a) * rr, 3, (90, 120, 130))
            s.disc(x, y, rr * 0.4, dark)
        for _ in range(26):
            s.disc(r.uniform(0, W), r.uniform(0, H), 1, r.choice([(120, 255, 200), (255, 80, 80), (255, 230, 80)]))
        s.ridge(10, 2, dark)
    elif i == 13:  # DREAMLAND: moon, clouds, stars
        s.sparkles(120, (255, 255, 255))
        s.glow(130, 36, 40, (255, 250, 210), 0.5)
        s.disc(130, 36, 14, (255, 250, 220))
        s.disc(136, 32, 12, mix(sky, (255, 255, 255), 0.25))
        for _ in range(9):
            x, y = r.uniform(0, W), r.uniform(60, H)
            for k in range(4):
                s.disc(x + k * 6, y - (k % 2) * 3, 6, (240, 230, 255))
            s.rect(x - 4, y, x + 24, y + 4, (240, 230, 255))
        s.ridge(12, 5, (200, 190, 250))
    elif i == 14:  # GLITCH ZONE: matrix rain and glitch blocks
        s.img[:] = s.img * 0.4
        for x in range(0, W, 4):
            ln = r.randint(10, 120)
            y0 = r.randint(-40, H)
            for y in range(y0, y0 + ln, 3):
                s.px(x + 1, y, (60, 255, 120), max(0.15, 1 - (y0 + ln - y) / ln))
        for _ in range(26):
            x, y = r.uniform(0, W), r.uniform(0, H)
            s.rect(x, y, x + r.uniform(4, 30), y + r.uniform(1, 4), r.choice([(255, 40, 200), (40, 255, 255), (60, 255, 120), (255, 255, 255)]))
        s.ridge(14, 6, (20, 60, 30))
    else:  # THE END?: a giant ring sun and floating islands
        s.glow(W / 2, 50, 70, (255, 255, 255), 0.4)
        s.ring(W / 2, 50, 26, (255, 255, 255), 3)
        s.ring(W / 2, 50, 34, (255, 230, 160), 1)
        s.sparkles(100, (255, 255, 255))
        for x, y, w in ((24, 120, 16), (146, 100, 14), (100, 160, 12), (60, 70, 9)):
            s.poly([(x - w, y), (x + w, y), (x, y + w * 1.3)], (90, 90, 110))
            s.rect(x - w, y - 2, x + w, y + 1, (150, 230, 150))
        s.ridge(10, 4, (60, 60, 80))
    return s.finish()


def world_backrooms():
    """Endless yellow office rooms: wallpaper stripes, ceiling lights, damp carpet."""
    s = Scene(7001)
    s.sky([(196, 178, 96), (214, 196, 110), (190, 170, 90), (150, 130, 70)])
    wall = (206, 188, 104)
    # wallpaper: thin vertical stripes + a faint diamond pattern
    for x in range(0, W, 6):
        s.rect(x, 22, x + 1, H - 30, (186, 168, 88))
    for y in range(30, H - 34, 12):
        for x in range(3, W, 12):
            s.px(x, y, (226, 210, 130))
    # ceiling with fluorescent panels
    s.rect(0, 0, W, 22, (222, 214, 170))
    for x in range(8, W, 40):
        s.rect(x, 6, x + 22, 12, (255, 255, 235))
        s.glow(x + 11, 16, 26, (255, 255, 200), 0.35)
    # doorways into more rooms (darker, receding)
    for x, w in ((14, 26), (70, 30), (128, 26)):
        s.rect(x, 62, x + w, H - 30, (150, 132, 66))
        s.rect(x + 4, 70, x + w - 4, H - 30, (122, 106, 52))
        s.rect(x + 8, 78, x + w - 8, H - 30, (96, 84, 42))
    # an EXIT sign that is probably lying
    s.rect(100, 40, 118, 47, (30, 140, 60))
    s.rect(102, 42, 116, 45, (120, 255, 150))
    # carpet
    s.rect(0, H - 30, W, H, (150, 140, 80))
    for _ in range(140):
        s.px(s.rng.uniform(0, W), s.rng.uniform(H - 30, H), (130, 120, 66))
    # a damp stain
    s.disc(40, H - 14, 9, (128, 118, 62))
    return s.finish()


def world_brainrot():
    """Brainrot Bay: pastel beach, wobbly palm trees, a silly sun, meme islands."""
    s = Scene(7002)
    s.sky([(120, 200, 255), (170, 220, 255), (255, 200, 230), (255, 170, 210)])
    # sun with sunglasses
    s.glow(130, 38, 34, (255, 240, 150), 0.6)
    s.disc(130, 38, 14, (255, 225, 80))
    s.rect(119, 34, 141, 38, (30, 30, 40))
    s.rect(121, 35, 128, 37, (80, 200, 255)); s.rect(132, 35, 139, 37, (80, 200, 255))
    s.rect(125, 44, 135, 45, (200, 90, 60))
    # clouds
    for cx, cy in ((30, 30), (70, 20), (95, 55)):
        for k in range(3):
            s.disc(cx + k * 7, cy, 6 + (k == 1) * 2, (255, 255, 255))
    # sea
    s.rect(0, 110, W, 150, (60, 170, 240))
    for y in range(114, 150, 6):
        for x in range(int(s.rng.uniform(0, 10)), W, 16):
            s.rect(x, y, x + 6, y, (170, 230, 255))
    # floating islands with goofy shapes
    for cx, cy, r in ((40, 112, 22), (128, 112, 17)):
        for y in range(int(cy - r * 0.45), int(cy) + 1):
            half = r * max(0.0, 1 - ((cy - y) / (r * 0.45)) ** 2) ** 0.5
            s.rect(int(cx - half), y, int(cx + half), y + 1, (240, 215, 140) if y > cy - 3 else (110, 200, 90))
    # palm trees
    for x0, lean in ((36, 1), (126, -1)):
        for i in range(30):
            s.rect(x0 + lean * i // 6, 102 - i, x0 + 3 + lean * i // 6, 103 - i, (150, 100, 50))
        top = (x0 + lean * 5, 70)
        for a in range(6):
            ang = a * math.pi / 3
            for t in range(12):
                s.disc(top[0] + math.cos(ang) * t, top[1] + math.sin(ang) * t * 0.5 + t * 0.2, 1.6, (60, 190, 80))
    # sand
    s.rect(0, 150, W, H, (250, 220, 150))
    for _ in range(120):
        s.px(s.rng.uniform(0, W), s.rng.uniform(150, H), (230, 196, 120))
    # a pair of tiny sneakers abandoned on the beach
    s.rect(60, 165, 66, 168, (255, 60, 60)); s.rect(70, 166, 76, 169, (60, 140, 255))
    s.sparkles(40, (255, 255, 255), 100)
    return s.finish(centre_dim=0.2)


def world_blocklands():
    """Blocklands: blocky hills, square sun, cube trees, layered dirt."""
    s = Scene(7101)
    s.sky([(110, 170, 255), (150, 200, 255), (190, 225, 255)])
    s.rect(124, 20, 142, 38, (255, 240, 150)); s.rect(127, 23, 139, 35, (255, 255, 210))
    for cx, cy in ((24, 34), (70, 22), (100, 48)):
        s.rect(cx, cy, cx + 22, cy + 6, (255, 255, 255)); s.rect(cx + 5, cy - 4, cx + 15, cy, (255, 255, 255))
    # stepped hills
    for x in range(0, W, 8):
        top = 100 + int(10 * math.sin(x * 0.07)) // 4 * 4
        s.rect(x, top, x + 7, top + 5, (90, 200, 70))
        s.rect(x, top + 6, x + 7, H, (130, 90, 55))
        if (x // 8) % 3 == 0:
            s.rect(x + 2, top + 16, x + 4, top + 18, (90, 60, 35))
    # cube trees
    for tx in (20, 84, 140):
        top = 100 + int(10 * math.sin(tx * 0.07)) // 4 * 4
        s.rect(tx, top - 18, tx + 3, top, (110, 75, 40))
        s.rect(tx - 7, top - 32, tx + 10, top - 16, (60, 160, 50))
        s.rect(tx - 4, top - 36, tx + 7, top - 32, (80, 185, 65))
    # stone layer with ores
    s.rect(0, 150, W, H, (120, 120, 125))
    for _ in range(40):
        x, y = s.rng.uniform(0, W - 4), s.rng.uniform(152, H - 4)
        c = s.rng.choice([(40, 40, 40), (230, 200, 120), (90, 230, 230), (230, 60, 60)])
        s.rect(int(x), int(y), int(x) + 2, int(y) + 2, c)
    return s.finish(centre_dim=0.2)


def world_pixel():
    """Pixel Kingdom: retro platformer sky, floating brick platforms, round hills, castle."""
    s = Scene(7102)
    s.sky([(90, 140, 255), (110, 160, 255)])
    for cx, cy in ((20, 26), (78, 16), (126, 40)):
        for k in range(3):
            s.disc(cx + k * 8, cy, 6 + (k == 1) * 3, (255, 255, 255))
    # round green hills
    for cx, r in ((30, 40), (110, 55), (165, 35)):
        s.disc(cx, 150, r, (60, 190, 70)); s.disc(cx - r * 0.3, 150 - r * 0.5, 2, (30, 120, 40))
    # floating bricks and ? blocks
    for (x, y, n) in ((14, 78, 4), (96, 62, 5), (60, 100, 3)):
        for i in range(n):
            bx = x + i * 9
            if i == n // 2:
                s.rect(bx, y, bx + 8, y + 8, (255, 190, 40)); s.rect(bx + 3, y + 2, bx + 5, y + 5, (255, 255, 255))
            else:
                s.rect(bx, y, bx + 8, y + 8, (200, 90, 40)); s.rect(bx, y + 4, bx + 8, y + 4, (120, 50, 20)); s.rect(bx + 4, y, bx + 4, y + 4, (120, 50, 20))
    # castle
    s.rect(128, 108, 160, 150, (180, 120, 80))
    for k in range(4):
        s.rect(128 + k * 9, 102, 133 + k * 9, 108, (180, 120, 80))
    s.rect(140, 128, 148, 150, (40, 20, 20))
    s.rect(150, 80, 151, 102, (230, 230, 230)); s.poly([(152, 80), (162, 84), (152, 88)], (80, 230, 100))
    # ground
    s.rect(0, 150, W, H, (200, 110, 50))
    for y in range(150, H, 8):
        s.rect(0, y, W, y, (130, 60, 20))
        for x in range((y // 8) % 2 * 8, W, 16):
            s.rect(x, y, x, y + 8, (130, 60, 20))
    # coins
    for x in range(20, 120, 14):
        s.rect(x, 128, x + 3, 134, (255, 210, 60))
    return s.finish(centre_dim=0.2)


def world_orbit():
    """Orbit Station: deep space, a big planet, a space station ring, stars."""
    s = Scene(7103)
    s.sky([(4, 4, 20), (10, 10, 40), (20, 14, 60)])
    for _ in range(160):
        s.px(s.rng.uniform(0, W), s.rng.uniform(0, H), (255, 255, 255), s.rng.uniform(0.3, 1))
    s.glow(40, 150, 70, (80, 140, 255), 0.4)
    s.disc(40, 160, 55, (40, 90, 200))
    for y in range(110, H, 7):
        s.rect(0, y, 95, y + 2, (70, 130, 230))
    s.disc(30, 140, 9, (60, 170, 90)); s.disc(55, 170, 12, (60, 170, 90))
    # moon
    s.disc(140, 30, 10, (220, 220, 230)); s.disc(137, 27, 2, (180, 180, 195)); s.disc(144, 34, 3, (180, 180, 195))
    # station
    s.ellipse_ring(118, 90, 30, 9, (200, 205, 220))
    s.rect(114, 80, 122, 100, (220, 225, 240))
    s.rect(86, 88, 150, 91, (160, 165, 180))
    for x0 in (80, 146):
        s.rect(x0, 82, x0 + 8, 97, (60, 90, 200)); s.rect(x0 + 4, 82, x0 + 4, 97, (140, 180, 255))
    s.px(118, 84, (255, 80, 80))
    s.sparkles(30, (180, 220, 255), 120)
    return s.finish(centre_dim=0.25)


def world_obby():
    """Sky Obby: floating colourful platforms, kill bricks, a finish tower in the clouds."""
    s = Scene(7104)
    s.sky([(110, 190, 255), (160, 215, 255), (220, 240, 255)])
    for cx, cy in ((20, 150), (70, 165), (120, 155), (160, 170), (40, 60), (130, 40)):
        for k in range(4):
            s.disc(cx + k * 8, cy, 7 + (k % 2) * 3, (255, 255, 255))
    cols = [(255, 80, 80), (255, 200, 60), (80, 220, 100), (60, 150, 255), (200, 100, 255)]
    plats = [(10, 130), (38, 116), (66, 102), (40, 84), (78, 70), (108, 86), (126, 64), (100, 44)]
    for i, (x, y) in enumerate(plats):
        c = cols[i % len(cols)]
        s.rect(x, y, x + 18, y + 4, c); s.rect(x, y, x + 18, y, tuple(min(255, v + 60) for v in c))
    for x, y in ((56, 108), (92, 76)):
        s.rect(x, y, x + 8, y + 3, (255, 40, 30)); s.glow(x + 4, y + 1, 6, (255, 60, 30), 0.5)
    # finish tower
    s.rect(140, 30, 156, 120, (240, 240, 250)); s.rect(140, 30, 156, 34, (255, 210, 60))
    s.rect(147, 8, 148, 30, (200, 200, 210)); s.poly([(149, 8), (160, 12), (149, 16)], (80, 230, 100))
    for y in range(40, 118, 10):
        s.rect(144, y, 152, y + 4, (130, 200, 255))
    s.sparkles(25, (255, 255, 255), 90)
    return s.finish(centre_dim=0.2)


def main():
    import re
    cfg = open(os.path.join(os.path.dirname(__file__), "..", "src", "shared", "Config.luau")).read()
    zones = re.findall(r"\{ name = \"[^\"]+\".*?tint = C\((\d+), (\d+), (\d+)\), sky = C\((\d+), (\d+), (\d+)\).*?amb = C\((\d+), (\d+), (\d+)\)", cfg)
    for i, z in enumerate(zones, 1):
        v = list(map(int, z))
        img = zone(i, tuple(v[3:6]), tuple(v[0:3]), tuple(v[6:9]))
        img.save(os.path.join(OUT, f"zone_{i}.png"))
    world_backrooms().save(os.path.join(OUT, "world_backrooms.png"))
    world_brainrot().save(os.path.join(OUT, "world_brainrot.png"))
    for name, fn in (("blocklands", world_blocklands), ("pixel", world_pixel), ("orbit", world_orbit), ("obby", world_obby)):
        fn().save(os.path.join(OUT, "world_" + name + ".png"))
    print("wrote", len(zones), "backdrops + 6 worlds")


if __name__ == "__main__":
    if os.environ.get("ONLY_WORLDS"):
        for name, fn in (("blocklands", world_blocklands), ("pixel", world_pixel), ("orbit", world_orbit), ("obby", world_obby)):
            fn().save(os.path.join(OUT, "world_" + name + ".png"))
    else:
        main()
