"""Generates Plinko Miner sprites (ores, pickaxes, minecarts, background, icons).

Run: python3 tools/make_art.py  -> writes PNGs into art/
Everything is drawn at 4x and downsampled for smooth edges.
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "art")
SS = 4  # supersampling


def rgb(c, a=255):
    return (int(c[0]), int(c[1]), int(c[2]), a)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def light(c, t):
    return mix(c, (255, 255, 255), t)


def dark(c, t):
    return mix(c, (0, 0, 0), t)


def canvas(w, h):
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def finish(im, w, h):
    return im.resize((w, h), Image.LANCZOS)


def gradient_fill(im, poly, top, bottom):
    """Fill polygon with a diagonal gradient (top-left light -> bottom-right dark)."""
    w, h = im.size
    xs = [p[0] for p in poly]
    ys = [p[1] for p in poly]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    grad = Image.new("RGBA", (w, h))
    gd = ImageDraw.Draw(grad)
    gx, gy = 0.6, 0.8  # direction: top-left -> bottom-right
    length = gx * (x1 - x0) + gy * (y1 - y0) + 1
    big = 4 * (w + h)
    n = 80
    for i in range(n):
        col = mix(top, bottom, i / (n - 1))
        d0 = i / n * length
        d1 = (i + 1) / n * length + 2
        p = [
            (x0 + gx * d0 - gy * big, y0 + gy * d0 + gx * big),
            (x0 + gx * d0 + gy * big, y0 + gy * d0 - gx * big),
            (x0 + gx * d1 + gy * big, y0 + gy * d1 - gx * big),
            (x0 + gx * d1 - gy * big, y0 + gy * d1 + gx * big),
        ]
        gd.polygon(p, fill=rgb(col))
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    im.paste(grad, (0, 0), mask)
    return mask


def outline(im, poly, color, width):
    d = ImageDraw.Draw(im)
    d.line(poly + [poly[0]], fill=rgb(color), width=width, joint="curve")


def blob(cx, cy, r, rng, n=16, jag=0.13):
    pts = []
    offs = [1 + rng.uniform(-jag, jag) for _ in range(n)]
    # smooth the noise
    sm = [(offs[i - 1] + offs[i] * 2 + offs[(i + 1) % n]) / 4 for i in range(n)]
    for i in range(n):
        a = i / n * math.tau
        pts.append((cx + math.cos(a) * r * sm[i], cy + math.sin(a) * r * sm[i] * 0.92))
    return pts


def soft_shadow(im, poly, offset=(0, 10), blur=10, alpha=110):
    w, h = im.size
    sh = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(sh).polygon([(x + offset[0], y + offset[1]) for x, y in poly], fill=(0, 0, 0, alpha))
    sh = sh.filter(ImageFilter.GaussianBlur(blur))
    return Image.alpha_composite(sh, im)


def glow(im, cx, cy, r, color, alpha=150):
    w, h = im.size
    g = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(g).ellipse((cx - r, cy - r, cx + r, cy + r), fill=rgb(color, alpha))
    g = g.filter(ImageFilter.GaussianBlur(r * 0.45))
    return Image.alpha_composite(g, im)


def sparkle(d, cx, cy, r, color=(255, 255, 255)):
    d.polygon(
        [(cx, cy - r), (cx + r * 0.22, cy - r * 0.22), (cx + r, cy), (cx + r * 0.22, cy + r * 0.22), (cx, cy + r), (cx - r * 0.22, cy + r * 0.22), (cx - r, cy), (cx - r * 0.22, cy - r * 0.22)],
        fill=rgb(color),
    )


def rot(p, a, c):
    x, y = p[0] - c[0], p[1] - c[1]
    return (c[0] + x * math.cos(a) - y * math.sin(a), c[1] + x * math.sin(a) + y * math.cos(a))


def crystal(im, cx, cy, w, h, angle, color, ol):
    """A faceted crystal prism standing on (cx,cy), pointing up, rotated by angle."""
    d = ImageDraw.Draw(im)
    c = (cx, cy)
    pts = {
        "bl": (cx - w / 2, cy),
        "ml": (cx - w / 2, cy - h * 0.68),
        "tip": (cx, cy - h),
        "mr": (cx + w / 2, cy - h * 0.68),
        "br": (cx + w / 2, cy),
        "bc": (cx, cy + w * 0.12),
        "mc": (cx + w * 0.05, cy - h * 0.62),
    }
    P = {k: rot(v, angle, c) for k, v in pts.items()}
    left = [P["bl"], P["ml"], P["tip"], P["mc"], P["bc"]]
    right = [P["bc"], P["mc"], P["tip"], P["mr"], P["br"]]
    d.polygon(left, fill=rgb(light(color, 0.18)))
    d.polygon(right, fill=rgb(dark(color, 0.22)))
    # top facet
    d.polygon([P["ml"], P["tip"], P["mc"]], fill=rgb(light(color, 0.55)))
    # specular streak
    s0 = rot((cx - w * 0.3, cy - h * 0.12), angle, c)
    s1 = rot((cx - w * 0.3, cy - h * 0.58), angle, c)
    d.line([s0, s1], fill=(255, 255, 255, 210), width=max(2, int(w * 0.12)))
    outline(im, [P["bl"], P["ml"], P["tip"], P["mr"], P["br"], P["bc"]], ol, max(3, int(w * 0.1)))


def nugget(im, cx, cy, r, color, ol, rng):
    poly = blob(cx, cy, r, rng, n=10, jag=0.18)
    gradient_fill(im, poly, light(color, 0.35), dark(color, 0.25))
    d = ImageDraw.Draw(im)
    d.ellipse((cx - r * 0.55, cy - r * 0.6, cx - r * 0.05, cy - r * 0.25), fill=(255, 255, 255, 190))
    outline(im, poly, ol, max(3, int(r * 0.18)))


ROCK = (118, 112, 128)


def rock_base(im, size, rng, color=ROCK, cracks=0):
    cx = cy = size * SS / 2
    r = size * SS * 0.40
    poly = blob(cx, cy + size * SS * 0.03, r, rng)
    out = soft_shadow(im, poly, offset=(0, size * SS * 0.04), blur=size * SS * 0.03, alpha=120)
    im.paste(out)
    gradient_fill(im, poly, light(color, 0.28), dark(color, 0.32))
    d = ImageDraw.Draw(im)
    # texture blotches
    for _ in range(26):
        a = rng.uniform(0, math.tau)
        rr = rng.uniform(0, r * 0.8)
        x, y = cx + math.cos(a) * rr, cy + math.sin(a) * rr
        s = rng.uniform(r * 0.04, r * 0.11)
        col = dark(color, 0.25) if rng.random() < 0.6 else light(color, 0.2)
        d.ellipse((x - s, y - s, x + s, y + s), fill=rgb(col, 150))
    for _ in range(cracks):
        x, y = cx + rng.uniform(-r * 0.4, r * 0.4), cy + rng.uniform(-r * 0.4, r * 0.4)
        pts = [(x, y)]
        for _ in range(4):
            x += rng.uniform(-r * 0.25, r * 0.25)
            y += rng.uniform(-r * 0.25, r * 0.25)
            pts.append((x, y))
        d.line(pts, fill=rgb(dark(color, 0.55)), width=int(size * SS * 0.02))
    # rim light
    d.arc((cx - r * 0.92, cy - r * 0.86, cx + r * 0.92, cy + r * 0.95), 190, 280, fill=(255, 255, 255, 120), width=int(size * SS * 0.025))
    outline(im, poly, dark(color, 0.75), int(size * SS * 0.035))
    return cx, cy, r


def ore_crystals(name, color, size=128, seed=1, glow_color=None, count=4, rock=ROCK):
    rng = random.Random(seed)
    im = canvas(size, size)
    cx, cy, r = rock_base(im, size, rng, rock)
    if glow_color:
        im = glow(im, cx, cy - r * 0.3, r * 0.9, glow_color, 120)
    ol = dark(color, 0.7)
    spots = [(-0.35, 0.15, -0.45), (0.05, -0.05, 0.05), (0.38, 0.2, 0.5), (-0.05, 0.4, -0.15), (0.25, -0.25, 0.3)]
    spots = spots[:count]
    rng.shuffle(spots)
    for sx, sy, ang in sorted(spots, key=lambda s: s[1]):
        w = r * rng.uniform(0.3, 0.42)
        h = r * rng.uniform(0.75, 1.05)
        crystal(im, cx + sx * r, cy + sy * r + h * 0.35, w, h, ang + rng.uniform(-0.15, 0.15), color, ol)
    d = ImageDraw.Draw(im)
    sparkle(d, cx + r * 0.45, cy - r * 0.55, r * 0.18)
    if glow_color:
        sparkle(d, cx - r * 0.5, cy - r * 0.2, r * 0.11)
    return finish(im, size, size)


def ore_nuggets(name, color, size=128, seed=1, count=5, rock=ROCK, shiny=True):
    rng = random.Random(seed)
    im = canvas(size, size)
    cx, cy, r = rock_base(im, size, rng, rock, cracks=1)
    ol = dark(color, 0.72)
    spots = [(-0.4, -0.2), (0.1, -0.35), (0.42, 0.05), (-0.15, 0.3), (0.3, 0.42), (-0.5, 0.25)]
    for sx, sy in spots[:count]:
        nugget(im, cx + sx * r, cy + sy * r, r * rng.uniform(0.17, 0.25), color, ol, rng)
    if shiny:
        sparkle(ImageDraw.Draw(im), cx + r * 0.5, cy - r * 0.5, r * 0.16)
    return finish(im, size, size)


def ore_dirt(size=128, seed=3):
    rng = random.Random(seed)
    im = canvas(size, size)
    base = (150, 96, 52)
    cx, cy, r = rock_base(im, size, rng, base)
    d = ImageDraw.Draw(im)
    for _ in range(7):
        x, y = cx + rng.uniform(-r * 0.6, r * 0.6), cy + rng.uniform(-r * 0.4, r * 0.6)
        s = r * rng.uniform(0.07, 0.13)
        d.ellipse((x - s, y - s, x + s, y + s), fill=rgb((170, 160, 150)), outline=rgb((60, 40, 30)), width=int(s * 0.35))
    # grass tuft on top
    for i in range(9):
        x = cx - r * 0.55 + i * r * 0.14
        top = cy - r * 0.95 - rng.uniform(0, r * 0.25)
        d.polygon([(x - r * 0.07, cy - r * 0.62), (x + rng.uniform(-r * 0.05, r * 0.05), top), (x + r * 0.07, cy - r * 0.62)], fill=rgb((86, 210, 70)), outline=rgb((30, 90, 20)))
    return finish(im, size, size)


def ore_stone(size=128, seed=5):
    rng = random.Random(seed)
    im = canvas(size, size)
    rock_base(im, size, rng, (140, 140, 156), cracks=3)
    return finish(im, size, size)


def ore_coal(size=128, seed=7):
    rng = random.Random(seed)
    im = canvas(size, size)
    cx, cy, r = rock_base(im, size, rng, (130, 126, 140), cracks=1)
    for sx, sy in [(-0.35, -0.15), (0.15, -0.3), (0.35, 0.2), (-0.1, 0.32)]:
        rr = r * rng.uniform(0.2, 0.27)
        poly = blob(cx + sx * r, cy + sy * r, rr, rng, n=8, jag=0.25)
        gradient_fill(im, poly, (70, 70, 90), (14, 14, 20))
        d = ImageDraw.Draw(im)
        d.line([(cx + sx * r - rr * 0.4, cy + sy * r - rr * 0.3), (cx + sx * r, cy + sy * r - rr * 0.55)], fill=(150, 190, 255, 220), width=int(rr * 0.2))
        outline(im, poly, (5, 5, 10), int(rr * 0.2))
    return finish(im, size, size)


def ore_chest(size=128):
    im = canvas(size, size)
    S = size * SS
    d = ImageDraw.Draw(im)
    x0, x1 = S * 0.14, S * 0.86
    body = [(x0, S * 0.45), (x1, S * 0.45), (x1, S * 0.85), (x0, S * 0.85)]
    im = soft_shadow(im, body, offset=(0, S * 0.04), blur=S * 0.03)
    gradient_fill(im, body, (200, 120, 60), (110, 56, 26))
    d = ImageDraw.Draw(im)
    lid = [(x0, S * 0.45), (x0, S * 0.32), (S * 0.22, S * 0.2), (S * 0.78, S * 0.2), (x1, S * 0.32), (x1, S * 0.45)]
    gradient_fill(im, lid, (220, 140, 70), (130, 70, 30))
    d = ImageDraw.Draw(im)
    gold = (255, 205, 50)
    for bx in (S * 0.22, S * 0.7):
        d.rectangle((bx, S * 0.2, bx + S * 0.08, S * 0.85), fill=rgb(gold), outline=rgb((120, 80, 10)), width=S // 90)
    d.rectangle((x0, S * 0.43, x1, S * 0.49), fill=rgb(gold), outline=rgb((120, 80, 10)), width=S // 90)
    d.rectangle((S * 0.44, S * 0.43, S * 0.56, S * 0.6), fill=rgb((255, 235, 120)), outline=rgb((120, 80, 10)), width=S // 80)
    d.ellipse((S * 0.475, S * 0.5, S * 0.525, S * 0.55), fill=(40, 20, 0, 255))
    outline(im, body, (50, 24, 8), S // 40)
    outline(im, lid, (50, 24, 8), S // 40)
    sparkle(d, S * 0.8, S * 0.18, S * 0.08)
    sparkle(d, S * 0.18, S * 0.3, S * 0.05)
    return finish(im, size, size)


def ore_boss(size=256, seed=11):
    rng = random.Random(seed)
    im = canvas(size, size)
    S = size * SS
    im = glow(im, S / 2, S / 2, S * 0.45, (255, 60, 120), 140)
    cx, cy, r = rock_base(im, size, rng, (96, 78, 110), cracks=2)
    for sx, ang in [(-0.45, -0.5), (-0.15, -0.15), (0.15, 0.15), (0.45, 0.5)]:
        crystal(im, cx + sx * r, cy - r * 0.55, r * 0.24, r * 0.6, ang, (255, 70, 160), (90, 10, 50))
    d = ImageDraw.Draw(im)
    for ex in (-0.3, 0.3):
        x, y = cx + ex * r, cy + r * 0.05
        d.ellipse((x - r * 0.16, y - r * 0.12, x + r * 0.16, y + r * 0.12), fill=rgb((255, 240, 120)), outline=rgb((60, 0, 20)), width=S // 60)
        d.ellipse((x - r * 0.06, y - r * 0.08, x + r * 0.06, y + r * 0.08), fill=(30, 0, 10, 255))
        d.line([(x - r * 0.2 * (1 if ex < 0 else -1), y - r * 0.26), (x + r * 0.18 * (1 if ex < 0 else -1), y - r * 0.12)], fill=(30, 0, 10, 255), width=S // 40)
    d.arc((cx - r * 0.3, cy + r * 0.22, cx + r * 0.3, cy + r * 0.55), 200, 340, fill=(30, 0, 10, 255), width=S // 50)
    return finish(im, size, size)


# ---------------------------------------------------------------- pickaxes
def pickaxe(head, size=128, handle=(150, 96, 52), cosmic=False, glow_color=None):
    im = canvas(size, size)
    S = size * SS
    a = (S * 0.2, S * 0.9)  # handle bottom
    c = (S * 0.6, S * 0.36)  # head center
    ux, uy = c[0] - a[0], c[1] - a[1]
    L = math.hypot(ux, uy)
    ux, uy = ux / L, uy / L
    vx, vy = -uy, ux
    if glow_color:
        im = glow(im, c[0], c[1], S * 0.32, glow_color, 150)
    # handle
    hw = S * 0.045
    hp = [(a[0] + vx * hw, a[1] + vy * hw), (c[0] + vx * hw, c[1] + vy * hw), (c[0] - vx * hw, c[1] - vy * hw), (a[0] - vx * hw, a[1] - vy * hw)]
    im = soft_shadow(im, hp, offset=(S * 0.02, S * 0.03), blur=S * 0.02, alpha=90)
    gradient_fill(im, hp, light(handle, 0.25), dark(handle, 0.3))
    d = ImageDraw.Draw(im)
    for t in (0.08, 0.16, 0.24):
        p = (a[0] + ux * L * t, a[1] + uy * L * t)
        d.line([(p[0] + vx * hw, p[1] + vy * hw), (p[0] - vx * hw, p[1] - vy * hw)], fill=rgb(dark(handle, 0.55)), width=int(S * 0.025))
    outline(im, hp, dark(handle, 0.75), int(S * 0.02))
    # head: curved tapered band perpendicular to the handle
    span = S * 0.4
    k = S * 0.13  # curve passes through the handle top, tips sweep down
    P0 = (c[0] + vx * span - ux * k, c[1] + vy * span - uy * k)
    P2 = (c[0] - vx * span - ux * k, c[1] - vy * span - uy * k)
    P1 = (c[0] + ux * k, c[1] + uy * k)
    top, bot = [], []
    n = 40
    for i in range(n + 1):
        t = i / n
        x = (1 - t) ** 2 * P0[0] + 2 * (1 - t) * t * P1[0] + t * t * P2[0]
        y = (1 - t) ** 2 * P0[1] + 2 * (1 - t) * t * P1[1] + t * t * P2[1]
        dx = 2 * (1 - t) * (P1[0] - P0[0]) + 2 * t * (P2[0] - P1[0])
        dy = 2 * (1 - t) * (P1[1] - P0[1]) + 2 * t * (P2[1] - P1[1])
        ln = math.hypot(dx, dy)
        nx, ny = -dy / ln, dx / ln
        th = S * 0.085 * (math.sin(math.pi * t) ** 0.55) + S * 0.004
        top.append((x + nx * th, y + ny * th))
        bot.append((x - nx * th * 0.8, y - ny * th * 0.8))
    poly = top + bot[::-1]
    im = soft_shadow(im, poly, offset=(S * 0.02, S * 0.03), blur=S * 0.02, alpha=90)
    if cosmic:
        gradient_fill(im, poly, (255, 90, 220), (60, 200, 255))
    else:
        gradient_fill(im, poly, light(head, 0.35), dark(head, 0.3))
    d = ImageDraw.Draw(im)
    # highlight along the outer edge
    hl = [((top[i][0] * 0.7 + bot[i][0] * 0.3), (top[i][1] * 0.7 + bot[i][1] * 0.3)) for i in range(6, n - 5)]
    d.line(hl, fill=(255, 255, 255, 170), width=int(S * 0.022), joint="curve")
    if cosmic:
        rng = random.Random(4)
        for _ in range(6):
            i = rng.randint(8, n - 8)
            sparkle(d, (top[i][0] + bot[i][0]) / 2, (top[i][1] + bot[i][1]) / 2, S * 0.025)
    outline(im, poly, (20, 16, 30) if not cosmic else (40, 10, 60), int(S * 0.022))
    # binding
    bw = S * 0.065
    bind = [(c[0] + vx * bw + ux * bw, c[1] + vy * bw + uy * bw), (c[0] - vx * bw + ux * bw, c[1] - vy * bw + uy * bw), (c[0] - vx * bw - ux * bw, c[1] - vy * bw - uy * bw), (c[0] + vx * bw - ux * bw, c[1] + vy * bw - uy * bw)]
    gradient_fill(im, bind, (120, 90, 70), (60, 40, 30))
    outline(im, bind, (25, 15, 10), int(S * 0.018))
    sparkle(ImageDraw.Draw(im), P0[0] * 0.85 + c[0] * 0.15, P0[1] * 0.85 + c[1] * 0.15, S * 0.05)
    return finish(im, size, size)


# ---------------------------------------------------------------- minecart
def minecart(body, rim, size=(160, 120)):
    w, h = size
    im = canvas(w, h)
    W, H = w * SS, h * SS
    poly = [(W * 0.06, H * 0.18), (W * 0.94, H * 0.18), (W * 0.84, H * 0.78), (W * 0.16, H * 0.78)]
    im = soft_shadow(im, poly, offset=(0, H * 0.05), blur=H * 0.04)
    gradient_fill(im, poly, light(body, 0.25), dark(body, 0.35))
    d = ImageDraw.Draw(im)
    for t in (0.38, 0.58):
        y = H * (0.18 + 0.6 * t)
        inset = W * 0.1 * t
        d.line([(W * 0.06 + inset + W * 0.02, y), (W * 0.94 - inset - W * 0.02, y)], fill=rgb(dark(body, 0.45)), width=int(H * 0.025))
    d.rectangle((W * 0.03, H * 0.12, W * 0.97, H * 0.24), fill=rgb(rim), outline=rgb(dark(rim, 0.7)), width=int(H * 0.025))
    d.line([(W * 0.06, H * 0.15), (W * 0.94, H * 0.15)], fill=rgb(light(rim, 0.5)), width=int(H * 0.02))
    for bx in (0.2, 0.5, 0.8):
        d.ellipse((W * bx - H * 0.025, H * 0.16, W * bx + H * 0.025, H * 0.21), fill=rgb(dark(rim, 0.5)))
    outline(im, poly, dark(body, 0.8), int(H * 0.03))
    for wx in (0.28, 0.72):
        cx, cy, r = W * wx, H * 0.82, H * 0.13
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=rgb((60, 60, 70)), outline=rgb((15, 15, 20)), width=int(H * 0.03))
        d.ellipse((cx - r * 0.4, cy - r * 0.4, cx + r * 0.4, cy + r * 0.4), fill=rgb(rim))
    return finish(im, w, h)


# ---------------------------------------------------------------- background
def background(w=540, h=960, seed=21):
    rng = random.Random(seed)
    im = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(im)
    top, bot = (64, 34, 120), (16, 40, 70)
    for y in range(h):
        t = y / h
        d.line([(0, y), (w, y)], fill=rgb(mix(top, bot, t)))
    # far rock layers
    for layer, col in ((0, (44, 26, 86)), (1, (30, 18, 62))):
        for side in (0, 1):
            pts = []
            for i in range(0, h + 40, 40):
                depth = rng.uniform(40, 110) + layer * 30
                x = depth if side == 0 else w - depth
                pts.append((x, i))
            poly = ([(0, 0)] + pts + [(0, h)]) if side == 0 else ([(w, 0)] + pts + [(w, h)])
            d.polygon(poly, fill=rgb(col))
    # glowing wall crystals
    glow_layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow_layer)
    cols = [(255, 80, 200), (80, 220, 255), (120, 255, 160), (255, 200, 60)]
    spots = []
    for _ in range(18):
        side = rng.random() < 0.5
        x = rng.uniform(10, 90) if side else w - rng.uniform(10, 90)
        y = rng.uniform(20, h - 20)
        c = rng.choice(cols)
        spots.append((x, y, c))
        gd.ellipse((x - 30, y - 30, x + 30, y + 30), fill=rgb(c, 90))
    glow_layer = glow_layer.filter(ImageFilter.GaussianBlur(18))
    im = Image.alpha_composite(im, glow_layer)
    d = ImageDraw.Draw(im)
    for x, y, c in spots:
        for k in range(3):
            a = rng.uniform(-0.8, 0.8)
            hh, ww = rng.uniform(14, 26), rng.uniform(6, 10)
            p = [(x - ww / 2, y), (x, y - hh), (x + ww / 2, y)]
            p = [rot(q, a, (x, y)) for q in p]
            d.polygon(p, fill=rgb(light(c, 0.2)), outline=rgb(dark(c, 0.5)))
    # dust motes
    for _ in range(80):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        s = rng.uniform(0.8, 2)
        d.ellipse((x - s, y - s, x + s, y + s), fill=(255, 255, 255, rng.randint(40, 110)))
    return im


def icon_coin(size=128):
    im = canvas(size, size)
    S = size * SS
    poly = blob(S / 2, S / 2, S * 0.42, random.Random(1), n=40, jag=0)
    im = soft_shadow(im, poly, offset=(0, S * 0.03), blur=S * 0.02)
    gradient_fill(im, poly, (255, 236, 120), (230, 140, 20))
    d = ImageDraw.Draw(im)
    d.ellipse((S * 0.2, S * 0.2, S * 0.8, S * 0.8), outline=rgb((200, 120, 10)), width=S // 30)
    d.rectangle((S * 0.44, S * 0.3, S * 0.56, S * 0.7), fill=rgb((255, 220, 90)), outline=rgb((190, 110, 10)), width=S // 60)
    d.ellipse((S * 0.25, S * 0.22, S * 0.42, S * 0.34), fill=(255, 255, 255, 200))
    outline(im, poly, (120, 60, 0), S // 28)
    return finish(im, size, size)


def icon_gem(size=128):
    im = canvas(size, size)
    S = size * SS
    poly = [(S * 0.3, S * 0.18), (S * 0.7, S * 0.18), (S * 0.9, S * 0.4), (S * 0.5, S * 0.88), (S * 0.1, S * 0.4)]
    im = soft_shadow(im, poly, offset=(0, S * 0.03), blur=S * 0.02)
    gradient_fill(im, poly, (255, 150, 230), (200, 20, 140))
    d = ImageDraw.Draw(im)
    d.polygon([(S * 0.3, S * 0.18), (S * 0.5, S * 0.4), (S * 0.1, S * 0.4)], fill=(255, 190, 240, 255))
    d.polygon([(S * 0.7, S * 0.18), (S * 0.9, S * 0.4), (S * 0.5, S * 0.4)], fill=(230, 80, 190, 255))
    d.polygon([(S * 0.1, S * 0.4), (S * 0.5, S * 0.4), (S * 0.5, S * 0.88)], fill=(255, 110, 210, 255))
    d.line([(S * 0.25, S * 0.42), (S * 0.45, S * 0.75)], fill=(255, 255, 255, 200), width=S // 30)
    outline(im, poly, (90, 0, 60), S // 28)
    sparkle(d, S * 0.75, S * 0.2, S * 0.08)
    return finish(im, size, size)


ORES = {
    "dirt": lambda: ore_dirt(),
    "stone": lambda: ore_stone(),
    "coal": lambda: ore_coal(),
    "copper": lambda: ore_nuggets("copper", (240, 120, 50), seed=2),
    "iron": lambda: ore_nuggets("iron", (230, 215, 200), seed=4),
    "topaz": lambda: ore_crystals("topaz", (255, 160, 20), seed=6),
    "gold": lambda: ore_nuggets("gold", (255, 205, 40), seed=8, count=6),
    "sapphire": lambda: ore_crystals("sapphire", (40, 110, 255), seed=10),
    "ruby": lambda: ore_crystals("ruby", (240, 30, 70), seed=12),
    "amethyst": lambda: ore_crystals("amethyst", (170, 70, 255), seed=14, count=5),
    "emerald": lambda: ore_crystals("emerald", (30, 220, 100), seed=16),
    "diamond": lambda: ore_crystals("diamond", (120, 240, 255), seed=18, glow_color=(160, 250, 255)),
    "obsidian": lambda: ore_crystals("obsidian", (90, 40, 140), seed=20, rock=(70, 60, 80)),
    "mythril": lambda: ore_crystals("mythril", (90, 255, 220), seed=22, glow_color=(90, 255, 220), count=5),
    "starstone": lambda: ore_crystals("starstone", (255, 240, 150), seed=24, glow_color=(255, 230, 120), count=5),
    "voidcrystal": lambda: ore_crystals("voidcrystal", (255, 40, 210), seed=26, glow_color=(255, 40, 210), rock=(50, 40, 70), count=5),
    "chest": lambda: ore_chest(),
    "boss": lambda: ore_boss(),
}

PICKAXES = {
    "wooden": dict(head=(190, 130, 80)),
    "stone": dict(head=(150, 150, 165)),
    "iron": dict(head=(215, 220, 235)),
    "golden": dict(head=(255, 200, 40)),
    "diamond": dict(head=(80, 230, 255), glow_color=(120, 240, 255)),
    "mythril": dict(head=(200, 110, 255), glow_color=(200, 110, 255)),
    "starforged": dict(head=(255, 110, 50), glow_color=(255, 160, 60), handle=(60, 50, 70)),
    "cosmic": dict(head=(255, 255, 255), cosmic=True, glow_color=(220, 120, 255), handle=(40, 30, 80)),
}

CARTS = {
    "wood": ((170, 105, 55), (120, 120, 135)),
    "iron": ((130, 135, 150), (90, 95, 110)),
    "gold": ((240, 180, 40), (255, 230, 130)),
    "diamond": ((60, 200, 240), (200, 250, 255)),
    "ruby": ((220, 40, 80), (255, 200, 90)),
}


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, fn in ORES.items():
        fn().save(os.path.join(OUT, f"ore_{name}.png"))
    for name, kw in PICKAXES.items():
        pickaxe(**kw).save(os.path.join(OUT, f"pick_{name}.png"))
    for name, (body, rim) in CARTS.items():
        minecart(body, rim).save(os.path.join(OUT, f"cart_{name}.png"))
    background().save(os.path.join(OUT, "bg_cave.png"))
    icon_coin().save(os.path.join(OUT, "icon_coin.png"))
    icon_gem().save(os.path.join(OUT, "icon_gem.png"))
    print("wrote", len(os.listdir(OUT)), "files to", OUT)


if __name__ == "__main__":
    main()
