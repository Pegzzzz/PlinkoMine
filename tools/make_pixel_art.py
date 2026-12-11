"""Plinko Miner pixel art: 16x16 blocks, pickaxes, carts, icons.

Everything is drawn on a tiny pixel grid and scaled up x8 with nearest
neighbour, so it stays crisp in Roblox. All art is original and procedural.

    python3 tools/make_pixel_art.py   -> writes PNGs into art/px/
"""
import os
import random
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "px")
SCALE = 8
os.makedirs(OUT, exist_ok=True)

T = (0, 0, 0, 0)


def rgba(c, a=255):
    return (c[0], c[1], c[2], a)


def clamp(v):
    return max(0, min(255, int(v)))


def shade(c, f):
    return (clamp(c[0] * f), clamp(c[1] * f), clamp(c[2] * f))


def mix(a, b, t):
    return tuple(clamp(a[i] + (b[i] - a[i]) * t) for i in range(3))


class Grid:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = [[T for _ in range(w)] for _ in range(h)]

    def set(self, x, y, c, a=255):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = rgba(c, a) if len(c) == 3 else c

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y][x]
        return T

    def save(self, name, scale=SCALE):
        img = Image.new("RGBA", (self.w, self.h))
        for y in range(self.h):
            for x in range(self.w):
                img.putpixel((x, y), self.px[y][x])
        img = img.resize((self.w * scale, self.h * scale), Image.NEAREST)
        img.save(os.path.join(OUT, name + ".png"))


def outline(g, color=(16, 12, 18)):
    """1px dark outline around every opaque pixel (8-neighbour)."""
    add = []
    for y in range(g.h):
        for x in range(g.w):
            if g.get(x, y)[3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if g.get(x + dx, y + dy)[3] > 0 and g.get(x + dx, y + dy)[:3] != color:
                        add.append((x, y))
                        break
    for x, y in add:
        g.set(x, y, color)


# ------------------------------------------------------------------ blocks
def stone_base(g, rnd, base=(125, 125, 130), var=18, bevel=True):
    for y in range(16):
        for x in range(16):
            n = rnd.randint(-var, var)
            # soft blotches
            if rnd.random() < 0.18:
                n -= var
            g.set(x, y, tuple(clamp(base[i] + n) for i in range(3)))
    if bevel:
        for i in range(16):
            g.set(i, 0, shade(g.get(i, 0), 1.25))
            g.set(0, i, shade(g.get(0, i), 1.18))
            g.set(i, 15, shade(g.get(i, 15), 0.62))
            g.set(15, i, shade(g.get(15, i), 0.7))


def ore_clusters(g, rnd, col, hi, lo, n=5, sizes=(5, 6, 7), glow=False):
    """Little irregular ore blobs, each with a highlight and a shadow pixel."""
    taken = set()
    tries = 0
    placed = 0
    while placed < n and tries < 200:
        tries += 1
        cx, cy = rnd.randint(2, 12), rnd.randint(2, 12)
        if any(abs(cx - a) < 3 and abs(cy - b) < 3 for a, b in taken):
            continue
        taken.add((cx, cy))
        placed += 1
        size = rnd.choice(sizes)
        cells = [(cx, cy)]
        while len(cells) < size:
            x, y = rnd.choice(cells)
            dx, dy = rnd.choice(((1, 0), (-1, 0), (0, 1), (0, -1)))
            if 1 <= x + dx <= 14 and 1 <= y + dy <= 14 and (x + dx, y + dy) not in cells:
                cells.append((x + dx, y + dy))
        for x, y in cells:
            g.set(x, y, col)
        tl = min(cells, key=lambda p: p[0] + p[1])
        br = max(cells, key=lambda p: p[0] + p[1])
        g.set(tl[0], tl[1], hi)
        g.set(br[0], br[1], lo)
        if glow:
            for x, y in cells:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    p = g.get(x + dx, y + dy)
                    if (x + dx, y + dy) not in cells and p[3] > 0 and 1 <= x + dx <= 14 and 1 <= y + dy <= 14:
                        g.set(x + dx, y + dy, mix(p[:3], col, 0.35))


ORES = {
    # id: (cluster, highlight, shadow, base stone, clusters, glow)
    "coal": ((30, 30, 40), (110, 110, 140), (10, 10, 16), None, 6, False),
    "copper": ((255, 120, 40), (255, 190, 120), (170, 60, 20), None, 5, True),
    "iron": ((255, 196, 160), (255, 236, 220), (190, 120, 90), None, 5, True),
    "gold": ((252, 208, 44), (255, 248, 160), (196, 140, 16), None, 5, False),
    "sapphire": ((40, 96, 236), (130, 176, 255), (20, 50, 150), None, 5, False),
    "ruby": ((226, 28, 64), (255, 122, 140), (140, 8, 32), None, 5, False),
    "emerald": ((36, 206, 96), (150, 255, 180), (10, 120, 50), None, 5, False),
    "diamond": ((80, 232, 232), (210, 255, 255), (30, 150, 160), None, 5, True),
    "amethyst": ((164, 84, 236), (226, 170, 255), (100, 40, 160), None, 5, True),
    "obsidian": ((110, 60, 190), (180, 130, 255), (60, 20, 110), (34, 22, 46), 4, True),
    "mythril": ((196, 126, 255), (240, 210, 255), (120, 60, 190), (60, 52, 78), 5, True),
    "starstone": ((255, 244, 170), (255, 255, 255), (220, 180, 80), (30, 34, 78), 6, True),
    "voidcrystal": ((255, 50, 220), (255, 170, 245), (150, 0, 130), (14, 8, 22), 5, True),
    "prismite": ((90, 255, 220), (230, 255, 250), (20, 160, 150), (20, 40, 60), 6, True),
    "chronium": ((255, 170, 40), (255, 240, 170), (180, 90, 0), (60, 30, 10), 6, True),
    "omeganite": ((255, 255, 255), (255, 200, 255), (160, 120, 255), (40, 10, 60), 7, True),
    "bubblegum": ((255, 110, 200), (255, 210, 240), (200, 40, 140), (90, 30, 80), 7, True),
    "robotium": ((80, 255, 160), (210, 255, 230), (0, 150, 90), (30, 44, 52), 6, True),
    "infinitite": ((255, 230, 80), (255, 255, 255), (255, 80, 200), (20, 10, 40), 8, True),
}


def in_circle(x, y, r=7.6):
    return (x - 7.5) ** 2 + (y - 7.5) ** 2 <= r * r


def round_ore(g, rnd, base, var, col=None, hi=None, lo=None, n=0, glow=False):
    """A round pebble (so pickaxes roll off it smoothly) with neon ore bits."""
    for y in range(16):
        for x in range(16):
            if not in_circle(x, y):
                continue
            n_ = rnd.randint(-var, var)
            # sphere shading: light from the top-left
            d = ((x - 5) ** 2 + (y - 5) ** 2) ** 0.5
            f = 1.32 - d * 0.055
            c = tuple(clamp((base[i] + n_) * f) for i in range(3))
            g.set(x, y, c)
    if col:
        ore_clusters(g, rnd, col, hi, lo, n=n, sizes=(6, 7, 8), glow=glow)
        # clip to the circle
        for y in range(16):
            for x in range(16):
                if not in_circle(x, y):
                    g.set(x, y, T)
    # shiny highlight
    for (x, y) in ((4, 3), (5, 3), (3, 4), (3, 5)):
        g.set(x, y, mix(g.get(x, y)[:3], (255, 255, 255), 0.55))
    # rim
    for y in range(16):
        for x in range(16):
            if in_circle(x, y) and not in_circle(x, y, 6.6):
                g.set(x, y, shade(g.get(x, y)[:3], 0.75))
    outline(g)


def make_blocks():
    rnd = random.Random(7)
    g = Grid(18, 18)
    g2 = Grid(16, 16)
    round_ore(g2, rnd, (150, 140, 170), 14)
    g2.save("ore_stone")
    for oid, (col, hi, lo, base, n, glow) in ORES.items():
        rnd = random.Random(hash(oid) & 0xFFFF)
        g = Grid(16, 16)
        round_ore(g, rnd, base or mix((120, 112, 140), col, 0.38), 10 if base else 12, col, hi, lo, n=n + 3, glow=True)
        g.save("ore_" + oid)


def make_glow():
    """Soft round glow + a ring, used for neon halos and shockwaves (not pixelated)."""
    size = 128
    img = Image.new("RGBA", (size, size))
    ring = Image.new("RGBA", (size, size))
    c = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            d = ((x - c) ** 2 + (y - c) ** 2) ** 0.5 / c
            a = max(0.0, 1 - d) ** 1.8
            img.putpixel((x, y), (255, 255, 255, int(255 * a)))
            r = max(0.0, 1 - abs(d - 0.82) / 0.14)
            ring.putpixel((x, y), (255, 255, 255, int(255 * r ** 1.5)))
    img.save(os.path.join(OUT, "glow.png"))
    ring.save(os.path.join(OUT, "ring.png"))


def make_chest():
    g = Grid(16, 16)
    wood, dark, light = (150, 96, 44), (92, 56, 24), (188, 128, 66)
    for y in range(2, 15):
        for x in range(1, 15):
            c = wood
            if y in (2, 7, 14) or x in (1, 14):
                c = dark
            elif (x + y * 3) % 7 == 0:
                c = light
            g.set(x, y, c)
    for x in range(1, 15):
        g.set(x, 3, light)
    # gold latch
    for y in range(6, 10):
        for x in range(7, 9):
            g.set(x, y, (255, 214, 60))
    g.set(7, 9, (196, 140, 16))
    g.set(8, 9, (196, 140, 16))
    outline(g)
    g.save("chest")


def make_golem():
    rnd = random.Random(99)
    g = Grid(32, 32)
    for y in range(2, 31):
        for x in range(3, 29):
            n = rnd.randint(-14, 14)
            g.set(x, y, (clamp(96 + n), clamp(92 + n), clamp(104 + n)))
    # cracks / moss
    for _ in range(30):
        x, y = rnd.randint(4, 27), rnd.randint(3, 29)
        g.set(x, y, (60, 56, 66))
    # glowing eyes
    for ex in (9, 19):
        for y in range(11, 15):
            for x in range(ex, ex + 4):
                g.set(x, y, (255, 70, 160))
        g.set(ex, 11, (255, 200, 240))
    # brow
    for x in range(7, 25):
        g.set(x, 9, (58, 54, 64))
    # mouth
    for x in range(11, 21):
        g.set(x, 22, (30, 26, 34))
        g.set(x, 23, (30, 26, 34))
    for x in (12, 15, 18):
        g.set(x, 22, (220, 220, 200))
    # crystals on shoulders
    for (cx, cy) in ((5, 4), (25, 5)):
        for y in range(cy, cy + 4):
            g.set(cx, y, (255, 70, 160))
            g.set(cx + 1, y, (255, 150, 210))
    outline(g)
    g.save("golem")


def make_nugget():
    """White-grey nugget, tinted per ore in game (ImageColor3)."""
    g = Grid(8, 8)
    shape = [
        "..xxxx..",
        ".xHHxxx.",
        "xHHxxxxs",
        "xHxxxxxs",
        "xxxxxxss",
        "xxxxxsss",
        ".xxssss.",
        "..ssss..",
    ]
    for y, row in enumerate(shape):
        for x, ch in enumerate(row):
            if ch == "x":
                g.set(x, y, (220, 220, 220))
            elif ch == "H":
                g.set(x, y, (255, 255, 255))
            elif ch == "s":
                g.set(x, y, (150, 150, 150))
    g.save("nugget")


# ------------------------------------------------------------------ pickaxes
# Head pixels drawn for the top prong; the right prong is its mirror across
# the handle (anti-diagonal), so the pick is symmetric like a real one.
PICK_TOP = [
    # (x, y, kind)  kind: H body, L light, D dark
    *[(x, 2, "L") for x in range(4, 10)],
    *[(x, 3, "H") for x in range(3, 11)],
    *[(x, 4, "D") for x in range(4, 8)],
    (2, 3, "D"), (3, 4, "D"),
    (10, 2, "L"), (11, 3, "H"), (11, 4, "H"), (10, 4, "H"), (9, 4, "H"), (8, 4, "D"),
]


def make_pick(name, head, light, dark, stick=(136, 92, 46), sparkle=None):
    g = Grid(16, 16)
    pts = {}
    for x, y, k in PICK_TOP:
        pts[(x, y)] = k
        # mirror across the handle line x + y = 15  ->  (15 - y, 15 - x)
        pts[(15 - y, 15 - x)] = k
    # centre joint
    for (x, y) in ((11, 4), (10, 5), (11, 5), (12, 4)):
        pts[(x, y)] = "H"
    cols = {"H": head, "L": light, "D": dark}
    # handle from bottom-left to the joint
    for i in range(10):
        x, y = 1 + i, 14 - i
        if (x, y) not in pts:
            g.set(x, y, stick)
            g.set(x + 1, y, shade(stick, 0.7))
    for (x, y), k in pts.items():
        g.set(x, y, cols[k])
    if sparkle:
        for (x, y) in ((5, 2), (13, 9), (12, 4)):
            g.set(x, y, sparkle)
    outline(g)
    g.save("pick_" + name)


PICKS = [
    ("wooden", (170, 124, 64), (206, 160, 96), (112, 76, 34), None),
    ("stone", (136, 136, 142), (182, 182, 188), (88, 88, 94), None),
    ("iron", (222, 222, 226), (255, 255, 255), (160, 160, 168), None),
    ("golden", (252, 206, 44), (255, 246, 150), (190, 136, 14), None),
    ("diamond", (80, 228, 228), (210, 255, 255), (28, 150, 160), None),
    ("mythril", (186, 116, 255), (236, 200, 255), (112, 52, 180), None),
    ("starforged", (255, 150, 40), (255, 232, 140), (196, 80, 10), (255, 255, 255)),
    ("cosmic", (255, 70, 210), (140, 220, 255), (90, 40, 170), (255, 255, 255)),
    ("plasma", (60, 255, 200), (200, 255, 240), (0, 150, 140), (255, 255, 255)),
    ("rainbow", (255, 90, 160), (120, 220, 255), (150, 60, 220), (255, 240, 90)),
    ("dragon", (230, 40, 40), (255, 170, 60), (110, 10, 30), (255, 230, 120)),
    ("omega", (255, 255, 255), (255, 240, 150), (170, 120, 255), (120, 255, 255)),
    ("void", (90, 30, 160), (200, 120, 255), (30, 0, 60), (255, 80, 255)),
    ("chrono", (255, 190, 60), (255, 250, 200), (150, 90, 10), (120, 255, 255)),
    ("infinity", (255, 120, 220), (255, 255, 255), (80, 200, 255), (255, 255, 120)),
]


# ------------------------------------------------------------------ carts
CARTS = {
    "wood": ((150, 98, 46), (192, 138, 74), (96, 60, 26)),
    "stone": ((120, 120, 128), (166, 166, 172), (78, 78, 86)),
    "iron": ((200, 204, 212), (240, 242, 248), (130, 134, 146)),
    "gold": ((250, 200, 40), (255, 240, 140), (180, 128, 14)),
    "diamond": ((70, 220, 224), (200, 255, 255), (24, 140, 150)),
    "cosmic": ((150, 70, 255), (230, 180, 255), (70, 20, 150)),
    "rainbow": ((255, 80, 80), (255, 255, 255), (60, 30, 90)),
}


def make_cart(name, body, light, dark):
    g = Grid(24, 16)
    for y in range(3, 12):
        for x in range(1, 23):
            c = body
            if y == 3:
                c = light
            elif y == 11 or x in (1, 22):
                c = dark
            elif x in (8, 15):
                c = dark
            elif (x * 7 + y * 3) % 11 == 0:
                c = shade(body, 0.9)
            if name == "rainbow" and c == body:
                import colorsys
                r, gg, b = colorsys.hsv_to_rgb(((x - 1) / 22 + y * 0.02) % 1, 0.75, 1)
                c = (int(r * 255), int(gg * 255), int(b * 255))
            elif name == "cosmic" and (x * 5 + y * 11) % 17 == 0:
                c = (255, 255, 255)
            g.set(x, y, c)
    # rim
    for x in range(0, 24):
        g.set(x, 2, dark)
    # wheels
    for wx in (5, 16):
        for y in range(11, 15):
            for x in range(wx, wx + 4):
                g.set(x, y, (46, 42, 50))
        g.set(wx + 1, 12, (120, 116, 126))
        g.set(wx + 2, 13, (90, 86, 96))
    outline(g)
    g.save("cart_" + name)


# ------------------------------------------------------------------ backdrop
def make_backdrop():
    """Grey cave wall tile; tinted per zone in game."""
    rnd = random.Random(3)
    g = Grid(32, 32)
    for y in range(32):
        for x in range(32):
            n = rnd.randint(-10, 10)
            v = 92 + n
            g.set(x, y, (v, v, v))
    # stone bricks pattern (rough)
    for y in range(32):
        for x in range(32):
            row = y // 8
            off = 8 if row % 2 else 0
            if y % 8 == 0 or (x + off) % 16 == 0:
                p = g.get(x, y)
                g.set(x, y, shade(p[:3], 0.62))
            elif y % 8 == 1 or (x + off) % 16 == 1:
                p = g.get(x, y)
                g.set(x, y, shade(p[:3], 1.15))
    g.save("bg_wall")


# ------------------------------------------------------------------ icons
def icon_from(rows, palette, name):
    g = Grid(16, 16)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in palette:
                g.set(x, y, palette[ch])
    outline(g)
    g.save(name)


def make_icons():
    icon_from([
        "................",
        ".....yyyyyy.....",
        "....yYYYYYYy....",
        "...yYYyyyyYYy...",
        "..yYYy....yYYo..",
        "..yYy..YY..yYo..",
        "..yYy.YyyY.yYo..",
        "..yYy.YyyY.yYo..",
        "..yYy.YyyY.yYo..",
        "..yYy..YY..yYo..",
        "..yYYy....yYYo..",
        "...yYYyyyyYYo...",
        "....oYYYYYYo....",
        ".....oooooo.....",
        "................",
        "................",
    ], {"y": (230, 170, 20), "Y": (255, 222, 70), "o": (170, 110, 10)}, "icon_coin")
    icon_from([
        "................",
        "................",
        "....wwwwwwww....",
        "...wPPPPPPPPp...",
        "..wPPwPPPPwPPp..",
        ".wPPPPwPPwPPPPp.",
        ".ppppppppppppppp",
        "..pPPPPPPPPPPp..",
        "...pPPPPPPPPp...",
        "....pPPPPPPp....",
        ".....pPPPPp.....",
        "......pPPp......",
        ".......pp.......",
        "................",
        "................",
        "................",
    ], {"w": (255, 200, 245), "P": (255, 80, 200), "p": (170, 20, 130)}, "icon_gem")
    # menu icons
    icon_from([
        "................",
        "..cccccccccccc..",
        "..cHHHHHHHHHHc..",
        "..cHccccccccHc..",
        "..cHcGGGGGGcHc..",
        "..cHcGGGGGGcHc..",
        "..cHcGGGGGGcHc..",
        "..cHccccccccHc..",
        "..cHHHHHHHHHHc..",
        "..cccccccccccc..",
        ".....cc..cc.....",
        "....kkkk.kkkk...",
        "....kKkk.kKkk...",
        "....kkkk.kkkk...",
        "................",
        "................",
    ], {"c": (90, 60, 30), "H": (170, 120, 60), "G": (255, 210, 60), "k": (40, 40, 46), "K": (130, 130, 140)}, "icon_carts")
    icon_from([
        "................",
        "...........ss...",
        "..........sSs...",
        ".........sSs....",
        "........sSs.....",
        ".......sSs......",
        "......sSs.......",
        ".....sSs........",
        "...iiiii........",
        "..iIIIIIi.......",
        "..iIIIIIi.......",
        "..iIIIIIi.......",
        "...iIIIi........",
        "....iIi.........",
        ".....i..........",
        "................",
    ], {"s": (110, 72, 34), "S": (170, 120, 60), "i": (130, 130, 140), "I": (210, 210, 220)}, "icon_dig")
    icon_from([
        "................",
        ".......pp.......",
        "......pPPp......",
        "......pPPp......",
        ".ppppppPPpppppp.",
        ".pPPPPPPPPPPPPp.",
        "..pPPPPPPPPPPp..",
        "...pPPPPPPPPp...",
        "....pPPPPPPp....",
        "....pPPPPPPp....",
        "...pPPPppPPPp...",
        "...pPPp..pPPp...",
        "..pPp......pPp..",
        "..pp........pp..",
        "................",
        "................",
    ], {"p": (170, 20, 130), "P": (255, 90, 210)}, "icon_rebirth")
    icon_from([
        "................",
        ".........yyyy...",
        "........yYYy....",
        ".......yYYy.....",
        "......yYYy......",
        ".....yYYYyyyy...",
        "....yYYYYYYYy...",
        "...yyyyyYYYy....",
        "......yYYYy.....",
        ".....yYYy.......",
        "....yYYy........",
        "...yYy..........",
        "..yYy...........",
        "..yy............",
        "................",
        "................",
    ], {"y": (60, 150, 230), "Y": (140, 220, 255)}, "icon_skills")
    icon_from([
        "................",
        "..........ff....",
        ".........fFf....",
        "........fFFf....",
        ".......fFFf.....",
        "......fFFFf.....",
        ".....fFFFf......",
        "....fFFFf.......",
        "....fFFf........",
        "...fFFf.........",
        "...fFf..........",
        "..ff............",
        ".s..............",
        "s...............",
        "................",
        "................",
    ], {"f": (200, 80, 40), "F": (255, 170, 60), "s": (255, 230, 120)}, "icon_trails")
    icon_from([
        "................",
        "..gggggggggggg..",
        "..gYYYYYYYYYYg..",
        "..gYYYYYYYYYYg..",
        "...gYYYYYYYYg...",
        "...gYYYYYYYYg...",
        "....gYYYYYYg....",
        ".....gYYYYg.....",
        "......gYYg......",
        ".......gg.......",
        "......gYYg......",
        ".....gYYYYg.....",
        "....gggggggg....",
        "....gYYYYYYg....",
        "....gggggggg....",
        "................",
    ], {"g": (180, 120, 10), "Y": (255, 214, 60)}, "icon_goals")
    icon_from([
        "................",
        "......r..r......",
        ".....rRr.rRr....",
        "......rRrRr.....",
        "..ggggggggggggg.",
        "..gGGGGGrGGGGGg.",
        "..gggggggggggg..",
        "...gGGGGrGGGGg..",
        "...gGGGGrGGGGg..",
        "...gGGGGrGGGGg..",
        "...gGGGGrGGGGg..",
        "...gggggggggggg.",
        "................",
        "................",
        "................",
        "................",
    ], {"g": (30, 120, 50), "G": (70, 200, 90), "r": (180, 20, 40), "R": (240, 60, 70)}, "icon_store")
    icon_from([
        "................",
        "...k........k...",
        "..wwwwwwwwwwww..",
        "..wRRRRRRRRRRw..",
        "..wRRRRRRRRRRw..",
        "..wWWWWWWWWWWw..",
        "..wWkWWkWWkWWw..",
        "..wWWWWWWWWWWw..",
        "..wWkWWkWWkWWw..",
        "..wWWWWWWWWWWw..",
        "..wWkWWkWWgggw..",
        "..wWWWWWWWgGgw..",
        "..wwwwwwwwwwww..",
        "................",
        "................",
        "................",
    ], {"w": (90, 90, 100), "W": (235, 235, 240), "R": (220, 50, 60), "k": (60, 60, 70), "g": (200, 140, 10), "G": (255, 214, 60)}, "icon_daily")
    icon_from([
        "................",
        "....tttttttt....",
        "...tTTTTTTTTt...",
        "...tTttttttTt...",
        "...tTt....tTt...",
        "...tTt....tTt...",
        "....t.....tTt...",
        ".........tTt....",
        "........tTt.....",
        ".......tTt......",
        ".......tTt......",
        "................",
        ".......ttt......",
        ".......tTt......",
        ".......ttt......",
        "................",
    ], {"t": (60, 60, 70), "T": (230, 230, 240)}, "icon_help")
    # skills
    icon_from([
        "................",
        "...b.....b......",
        "..bBb...bBb.....",
        "...b.....b..b...",
        "...s.....s.bBb..",
        "...s.....s..b...",
        "...s..b..s..s...",
        "...s.bBb.s..s...",
        "......b.....s...",
        "......s.........",
        "......s.........",
        "......s.........",
        "................",
        ".gggggggggggggg.",
        ".gGGGGGGGGGGGGg.",
        "................",
    ], {"b": (150, 150, 160), "B": (230, 230, 240), "s": (150, 100, 50), "g": (60, 120, 40), "G": (110, 190, 70)}, "skill_multiball")
    icon_from([
        "................",
        ".........y......",
        "........yY......",
        ".......k........",
        "......k.........",
        "....rrrrrr......",
        "....rRRRRr......",
        "....rWWWWr......",
        "....rRRRRr......",
        "....rWWWWr......",
        "....rRRRRr......",
        "....rWWWWr......",
        "....rRRRRr......",
        "....rrrrrr......",
        "................",
        "................",
    ], {"y": (255, 220, 60), "Y": (255, 120, 30), "k": (60, 60, 60), "r": (140, 20, 20), "R": (230, 50, 50), "W": (245, 235, 220)}, "skill_tnt")
    icon_from([
        "................",
        "................",
        "....yyyyyyyy....",
        "...yYYYYYYYYo...",
        "...oooooooooo...",
        "....yyyyyyyy....",
        "...yYYYYYYYYo...",
        "...oooooooooo...",
        "....yyyyyyyy....",
        "...yYYYYYYYYo...",
        "...oooooooooo...",
        "....yyyyyyyy....",
        "...yYYYYYYYYo...",
        "...oooooooooo...",
        "................",
        "................",
    ], {"y": (230, 170, 20), "Y": (255, 230, 90), "o": (160, 100, 10)}, "skill_goldrush")
    icon_from([
        "................",
        ".....kkkkkk.....",
        ".....kKKKKk.....",
        ".....kkkkkk.....",
        "......cCCc......",
        "......cCCc......",
        ".......cc.......",
        "......dDDd......",
        "......dDDd......",
        ".......dd.......",
        "......dDDd......",
        ".......dd.......",
        ".......dd.......",
        "........d.......",
        "................",
        "................",
    ], {"k": (60, 60, 70), "K": (140, 140, 150), "c": (40, 130, 200), "C": (100, 200, 255), "d": (40, 170, 190), "D": (160, 250, 255)}, "skill_drill")


# ------------------------------------------------------------------ v0.6 shapes
def disc(g, cx, cy, r, col):
    for y in range(g.h):
        for x in range(g.w):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                g.set(x, y, col)


def poly(g, pts, col):
    def inside(x, y):
        n, c = len(pts), False
        j = n - 1
        for i in range(n):
            xi, yi = pts[i]
            xj, yj = pts[j]
            if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
                c = not c
            j = i
        return c
    for y in range(g.h):
        for x in range(g.w):
            if inside(x + 0.5, y + 0.5):
                g.set(x, y, col)


def rect(g, x0, y0, x1, y1, col):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g.set(x, y, col)


def star_pts(cx, cy, r1, r2, n=5, rot=-1.5708):
    import math
    pts = []
    for i in range(n * 2):
        r = r1 if i % 2 == 0 else r2
        a = rot + i * math.pi / n
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return pts


def make_v6_icons():
    # golem punch: boxing glove
    g = Grid(16, 16)
    disc(g, 8.5, 7, 5.6, (230, 40, 50))
    disc(g, 4.5, 9, 2.6, (230, 40, 50))
    rect(g, 6, 11, 12, 14, (250, 240, 230))
    disc(g, 7, 4.5, 1.6, (255, 140, 140))
    rect(g, 6, 11, 12, 11, (200, 190, 180))
    outline(g)
    g.save("skill_punch")
    # magnet
    g = Grid(16, 16)
    for y in range(16):
        for x in range(16):
            d = ((x - 7.5) ** 2 + (y - 8) ** 2) ** 0.5
            if 3 <= d <= 6.6 and y >= 7:
                g.set(x, y, (230, 40, 60))
    rect(g, 1, 2, 4, 8, (230, 40, 60))
    rect(g, 11, 2, 14, 8, (230, 40, 60))
    rect(g, 1, 2, 4, 4, (230, 230, 240))
    rect(g, 11, 2, 14, 4, (230, 230, 240))
    for x, y in ((3, 9), (5, 12), (10, 12)):
        g.set(x, y, (255, 140, 150))
    outline(g)
    g.save("skill_magnet")
    # slow-mo: clock
    g = Grid(16, 16)
    disc(g, 7.5, 8, 6.8, (140, 120, 255))
    disc(g, 7.5, 8, 5.4, (235, 235, 255))
    rect(g, 7, 3, 8, 8, (40, 30, 90))
    rect(g, 8, 8, 11, 9, (40, 30, 90))
    rect(g, 6, 0, 9, 1, (140, 120, 255))
    outline(g)
    g.save("skill_warp")
    # meteor
    g = Grid(16, 16)
    poly(g, [(1, 1), (6, 4), (12, 9), (9, 12), (4, 6)], (255, 140, 30))
    poly(g, [(3, 0), (8, 5), (11, 8), (8, 9)], (255, 220, 80))
    disc(g, 10.5, 10.5, 4, (130, 80, 60))
    disc(g, 9.5, 9.5, 1.5, (180, 130, 100))
    g.set(12, 12, (80, 50, 40))
    outline(g)
    g.save("skill_meteor")
    # ascension: big star
    g = Grid(16, 16)
    poly(g, star_pts(7.5, 8.3, 7.6, 3.4), (255, 230, 80))
    poly(g, star_pts(7.5, 8.3, 4.5, 2), (255, 255, 200))
    outline(g)
    g.save("icon_ascend")
    # ore-dex: book
    g = Grid(16, 16)
    rect(g, 2, 2, 13, 14, (60, 140, 255))
    rect(g, 2, 2, 3, 14, (30, 80, 180))
    rect(g, 4, 13, 13, 14, (240, 240, 250))
    disc(g, 8.5, 7.5, 2.6, (255, 220, 60))
    g.set(8, 6, (255, 255, 200))
    outline(g)
    g.save("icon_dex")
    # fever: flame
    g = Grid(16, 16)
    poly(g, [(8, 0), (13, 7), (13, 11), (10, 15), (5, 15), (2, 11), (3, 6), (6, 8)], (255, 60, 140))
    poly(g, [(8, 5), (11, 10), (10, 14), (6, 14), (5, 11)], (255, 200, 60))
    outline(g)
    g.save("icon_fever")


def make_v8_sprites():
    # gem goblin: green, big grin, sack of gems
    g = Grid(16, 16)
    disc(g, 7.5, 6, 4.6, (90, 200, 80))
    poly(g, [(2, 4), (0, 1), (4, 3)], (90, 200, 80))
    poly(g, [(13, 4), (15, 1), (11, 3)], (90, 200, 80))
    g.set(6, 5, (255, 255, 255))
    g.set(9, 5, (255, 255, 255))
    g.set(6, 6, (20, 20, 20))
    g.set(9, 6, (20, 20, 20))
    rect(g, 6, 8, 9, 8, (60, 20, 20))
    rect(g, 5, 10, 10, 14, (150, 70, 200))
    disc(g, 12.5, 11.5, 2.6, (150, 100, 50))
    g.set(12, 10, (255, 70, 220))
    g.set(13, 11, (120, 230, 255))
    outline(g)
    g.save("goblin")
    # pinata: rainbow donkey-ish star
    g = Grid(16, 16)
    cols = [(255, 70, 90), (255, 170, 40), (255, 230, 60), (90, 220, 90), (70, 170, 255), (190, 90, 255)]
    for y in range(4, 13):
        for x in range(2, 14):
            g.set(x, y, cols[(x + y) // 2 % len(cols)])
    rect(g, 11, 1, 14, 4, (255, 120, 200))
    rect(g, 3, 13, 4, 15, (255, 200, 80))
    rect(g, 10, 13, 11, 15, (255, 200, 80))
    g.set(13, 3, (20, 20, 20))
    rect(g, 7, 0, 7, 3, (230, 230, 230))
    outline(g)
    g.save("pinata")
    # lucky star (gold, with a face)
    g = Grid(16, 16)
    pts = star_pts(7.5, 8, 7.4, 3.2, 5)
    poly(g, pts, (255, 220, 60))
    poly(g, star_pts(7.5, 7.5, 5, 2.2, 5), (255, 245, 160))
    g.set(6, 8, (60, 30, 0))
    g.set(9, 8, (60, 30, 0))
    rect(g, 7, 10, 8, 10, (200, 60, 60))
    outline(g)
    g.save("lucky_star")
    # store icons
    g = Grid(16, 16)
    disc(g, 7.5, 7.5, 6.6, (255, 210, 40))
    disc(g, 7.5, 7.5, 5, (255, 240, 140))
    rect(g, 4, 5, 5, 10, (190, 130, 10))
    rect(g, 6, 5, 6, 10, (190, 130, 10))
    rect(g, 8, 5, 11, 5, (190, 130, 10))
    rect(g, 8, 6, 8, 10, (190, 130, 10))
    rect(g, 11, 6, 11, 10, (190, 130, 10))
    rect(g, 8, 10, 11, 10, (190, 130, 10))
    outline(g)
    g.save("icon_x2")
    g = Grid(16, 16)
    rect(g, 2, 5, 13, 13, (60, 200, 255))
    rect(g, 2, 3, 13, 5, (255, 90, 160))
    rect(g, 7, 3, 8, 13, (255, 230, 80))
    rect(g, 4, 0, 6, 2, (255, 230, 80))
    rect(g, 9, 0, 11, 2, (255, 230, 80))
    outline(g)
    g.save("icon_gift")
    g = Grid(16, 16)
    disc(g, 7.5, 8, 6.5, (120, 255, 120))
    rect(g, 3, 7, 12, 8, (20, 90, 20))
    rect(g, 7, 3, 8, 12, (20, 90, 20))
    disc(g, 7.5, 8, 2.4, (255, 255, 255))
    outline(g)
    g.save("icon_clover")
    g = Grid(16, 16)
    poly(g, [(2, 2), (9, 8), (2, 14)], (255, 255, 255))
    poly(g, [(7, 2), (14, 8), (7, 14)], (120, 240, 255))
    outline(g)
    g.save("icon_skip")


# ------------------------------------------------------------------ v0.9 relic pickaxes + crates
def handle(g, col, x0=2, y0=17, n=11, w=2):
    for i in range(n):
        x, y = x0 + i, y0 - i
        g.set(x, y, col)
        if w > 1:
            g.set(x + 1, y, shade(col, 0.72))


def crescent(g, col, light, dark, cx=12.5, cy=7.5, r1=7.5, r2=5.0, ox=-2.2, oy=2.2):
    """Pickaxe head: a big disc minus an offset disc -> crescent arching to the top-right."""
    for y in range(g.h):
        for x in range(g.w):
            px, py = x + 0.5, y + 0.5
            inA = (px - cx) ** 2 + (py - cy) ** 2 <= r1 * r1
            inB = (px - cx - ox) ** 2 + (py - cy - oy) ** 2 <= r2 * r2
            if inA and not inB:
                d = (px - cx) - (py - cy)  # toward top-right is light
                g.set(x, y, light if d > 3.5 else (dark if d < -1 else col))


def relic(name, draw, size=20):
    g = Grid(size, size)
    draw(g)
    outline(g)
    g.save("relic_" + name)


def make_v9_sprites():
    import math
    # BANANA BONKER
    def banana(g):
        handle(g, (120, 80, 40))
        crescent(g, (255, 220, 60), (255, 250, 170), (200, 150, 20))
        g.set(5, 4, (90, 60, 20)); g.set(17, 16, (90, 60, 20))
        rect(g, 4, 3, 5, 4, (110, 80, 30)); rect(g, 16, 15, 17, 16, (110, 80, 30))
    relic("banana", banana)

    # FISHY SLAPPER: a fish as the head
    def fish(g):
        handle(g, (130, 90, 50))
        poly(g, [(5, 9), (10, 3), (16, 2), (18, 7), (16, 12), (10, 13)], (70, 150, 255))
        poly(g, [(10, 3), (16, 2), (18, 7), (14, 6)], (150, 210, 255))
        poly(g, [(5, 9), (1, 5), (2, 12)], (40, 100, 220))
        disc(g, 15, 5, 1.3, (255, 255, 255)); g.set(15, 5, (10, 10, 20))
        for (x, y) in ((9, 8), (11, 9), (12, 7)):
            g.set(x, y, (40, 110, 230))
    relic("fish", fish)

    # BAGUETTE BASHER
    def baguette(g):
        poly(g, [(1, 16), (3, 18), (18, 3), (16, 1)], (220, 160, 80))
        poly(g, [(1, 16), (2, 17), (17, 2), (16, 1)], (250, 200, 120))
        for i in range(4):
            x = 5 + i * 3
            g.set(x, 19 - x - 2, (150, 90, 30)); g.set(x + 1, 19 - x - 3, (150, 90, 30))
        crescent(g, (240, 190, 110), (255, 230, 170), (180, 120, 50), cx=13.5, cy=6.5, r1=6, r2=4.2)
    relic("baguette", baguette)

    # CANDY CANE CRUSHER
    def candy(g):
        for i in range(11):
            x, y = 2 + i, 17 - i
            c = (255, 255, 255) if (i // 2) % 2 == 0 else (230, 30, 60)
            g.set(x, y, c); g.set(x + 1, y, shade(c, 0.8))
        for y in range(g.h):
            for x in range(g.w):
                px, py = x + 0.5, y + 0.5
                inA = (px - 12.5) ** 2 + (py - 7.5) ** 2 <= 56
                inB = (px - 10.3) ** 2 + (py - 9.7) ** 2 <= 25
                if inA and not inB:
                    g.set(x, y, (230, 30, 60) if int((px + py) / 2.2) % 2 == 0 else (255, 255, 255))
    relic("candy", candy)

    # BONE BREAKER
    def bone(g):
        handle(g, (230, 225, 210))
        crescent(g, (240, 236, 220), (255, 255, 250), (190, 180, 160))
        for (cx, cy) in ((5, 2.5), (3.5, 4.5), (17.5, 14), (15.5, 16)):
            disc(g, cx, cy, 1.7, (245, 240, 228))
        disc(g, 2.2, 17.2, 1.6, (245, 240, 228)); disc(g, 3.6, 18.2, 1.4, (245, 240, 228))
    relic("bone", bone)

    # CACTUS POKER
    def cactus(g):
        handle(g, (150, 100, 50))
        crescent(g, (60, 190, 70), (140, 240, 120), (20, 120, 40))
        for (x, y) in ((6, 1), (9, 0), (13, 0), (17, 3), (19, 7), (19, 11), (18, 15), (4, 3)):
            g.set(x, y, (255, 255, 210))
        disc(g, 12.5, 2.5, 1.3, (255, 110, 170))
    relic("cactus", cactus)

    # LIGHTNING LICKER
    def bolt(g):
        handle(g, (80, 80, 110))
        poly(g, [(6, 1), (13, 1), (10, 6), (16, 6), (8, 15), (10, 9), (4, 9)], (255, 240, 60))
        poly(g, [(6, 1), (13, 1), (11, 3), (7, 3)], (255, 255, 220))
        poly(g, [(14, 7), (19, 7), (15, 12)], (255, 200, 40))
    relic("bolt", bolt)

    # CRYSTAL CLEAVER
    def crystal(g):
        handle(g, (90, 70, 120))
        for (pts, c) in (
            ([(9, 8), (6, 0), (11, 3)], (120, 255, 255)),
            ([(10, 7), (12, 0), (15, 5)], (80, 200, 255)),
            ([(11, 9), (19, 7), (15, 12)], (160, 120, 255)),
            ([(10, 10), (17, 15), (12, 14)], (120, 255, 220)),
            ([(8, 9), (3, 4), (7, 3)], (200, 160, 255)),
        ):
            poly(g, pts, c)
        disc(g, 10.5, 8.5, 2.2, (255, 255, 255))
    relic("crystal", crystal)

    # PIZZA PICK
    def pizza(g):
        handle(g, (140, 90, 40))
        poly(g, [(3, 2), (18, 2), (18, 17)], (255, 200, 70))
        poly(g, [(3, 2), (18, 2), (18, 4), (5, 4)], (200, 120, 40))
        poly(g, [(16, 2), (18, 2), (18, 17), (16, 13)], (200, 120, 40))
        for (cx, cy) in ((10, 6), (14.5, 7.5), (15.5, 12)):
            disc(g, cx, cy, 1.5, (210, 40, 40))
        g.set(12, 9, (90, 200, 70)); g.set(8, 5, (90, 200, 70))
    relic("pizza", pizza)

    # DRAGON TOOTH
    def fang(g):
        handle(g, (170, 30, 40))
        poly(g, [(4, 4), (8, 1), (14, 1), (19, 5), (19, 12), (16, 18), (15, 9), (11, 5)], (250, 240, 210))
        poly(g, [(14, 1), (19, 5), (19, 12), (17, 9)], (255, 255, 240))
        poly(g, [(4, 4), (8, 1), (10, 4)], (200, 180, 150))
        for (x, y) in ((12, 3), (15, 5), (17, 8)):
            g.set(x, y, (220, 60, 50))
    relic("fang", fang)

    # FROSTBITE AXE
    def frost(g):
        handle(g, (70, 110, 170))
        crescent(g, (150, 220, 255), (240, 255, 255), (70, 150, 230))
        for (x, y, n) in ((6, 5, 3), (9, 7, 2), (16, 12, 3), (13, 10, 2)):
            for k in range(n):
                g.set(x - k + 1, y + k, (200, 240, 255))
        for (x, y) in ((10, 2), (15, 4), (17, 8)):
            g.set(x, y, (255, 255, 255))
    relic("frost", frost)

    # ROBO DRILL
    def drill(g):
        handle(g, (60, 60, 70), n=8)
        poly(g, [(6, 10), (10, 14), (19, 1)], (190, 195, 210))
        poly(g, [(6, 10), (8, 12), (19, 1)], (235, 240, 250))
        for t in (0.25, 0.45, 0.65):
            x0, y0 = 8 + 11 * t, 12 - 11 * t
            g.set(int(x0), int(y0), (100, 100, 120)); g.set(int(x0) - 1, int(y0) - 1, (100, 100, 120))
        rect(g, 5, 10, 9, 14, (255, 200, 40))
        rect(g, 5, 10, 9, 10, (255, 240, 140))
        g.set(6, 12, (255, 60, 60)); g.set(8, 12, (60, 255, 120))
    relic("drill", drill)

    # GALAXY BRAIN
    def galaxy(g):
        handle(g, (60, 40, 110))
        crescent(g, (70, 30, 150), (200, 120, 255), (30, 10, 70))
        rnd = random.Random(7)
        for _ in range(14):
            x, y = rnd.randint(4, 18), rnd.randint(0, 15)
            if g.get(x, y)[3] > 0:
                g.set(x, y, (255, 255, 255) if rnd.random() < 0.6 else (120, 255, 255))
        disc(g, 12.5, 4, 1.4, (255, 120, 230))
    relic("galaxy", galaxy)

    # PHOENIX FEATHER
    def phoenix(g):
        handle(g, (120, 40, 20))
        poly(g, [(6, 12), (4, 6), (8, 1), (15, 0), (19, 3), (19, 9), (16, 15), (11, 12)], (255, 90, 30))
        poly(g, [(8, 10), (7, 5), (11, 2), (16, 2), (17, 7), (14, 12)], (255, 180, 40))
        poly(g, [(10, 8), (10, 5), (13, 4), (15, 6), (13, 9)], (255, 250, 160))
        for (x, y) in ((3, 4), (19, 1), (2, 9), (18, 13)):
            g.set(x, y, (255, 220, 80))
    relic("phoenix", phoenix)

    # RUBBER DUCKY
    def duck(g):
        handle(g, (200, 60, 200))
        disc(g, 13, 11, 5, (255, 220, 40))
        disc(g, 14, 5, 3.6, (255, 230, 60))
        poly(g, [(17, 5), (20, 6), (17, 7)], (255, 130, 20))
        g.set(15, 4, (20, 20, 30))
        poly(g, [(9, 10), (13, 8), (14, 12)], (240, 190, 20))
        g.set(12, 9, (255, 250, 180)); g.set(11, 9, (255, 250, 180))
    relic("duck", duck)

    # THE GOLDEN PLUNGER
    def plunger(g):
        handle(g, (255, 220, 90))
        for y in range(g.h):
            for x in range(g.w):
                px, py = x + 0.5, y + 0.5
                u = ((px - 14) + (py - 6)) / 1.414   # across the cup
                v = ((px - 14) - (py - 6)) / 1.414   # along the handle (up-right)
                if abs(u) <= 6 - max(0, v) * 0.8 and -1 <= v <= 4.5:
                    g.set(x, y, (255, 200, 30) if v < 2 else (255, 240, 140))
        for (x, y) in ((16, 2), (18, 6), (10, 6), (19, 11)):
            g.set(x, y, (255, 255, 255))
    relic("plunger", plunger)

    # ---------------- crates
    def crate(name, wood, band, glow):
        g = Grid(16, 16)
        rect(g, 1, 3, 14, 14, wood)
        rect(g, 1, 3, 14, 5, shade(wood, 1.25))
        rect(g, 1, 3, 1, 14, band); rect(g, 14, 3, 14, 14, band)
        rect(g, 1, 8, 14, 8, band)
        rect(g, 6, 7, 9, 10, glow)
        g.set(7, 8, (255, 255, 255))
        for x in range(2, 14, 3):
            g.set(x, 12, shade(wood, 0.7))
        outline(g)
        g.save("crate_" + name)
    crate("miner", (160, 104, 50), (90, 90, 100), (255, 210, 60))
    crate("gem", (200, 60, 170), (255, 210, 255), (120, 255, 255))
    crate("cosmic", (50, 30, 110), (255, 220, 90), (255, 90, 230))

    # ---------------- icons: gear, trophy, scroll
    g = Grid(16, 16)
    for i in range(8):
        a = i * math.pi / 4
        cx, cy = 7.5 + math.cos(a) * 6.2, 7.5 + math.sin(a) * 6.2
        disc(g, cx, cy, 1.3, (200, 205, 220))
    disc(g, 7.5, 7.5, 4.6, (200, 205, 220))
    disc(g, 7.5, 7.5, 3.4, (160, 165, 185))
    disc(g, 7.5, 7.5, 2.2, T)
    outline(g)
    g.save("icon_gear")
    g = Grid(16, 16)
    poly(g, [(3, 2), (13, 2), (12, 8), (8.5, 10.5), (7, 10.5), (4, 8)], (255, 210, 50))
    poly(g, [(4, 2), (7, 2), (7, 8), (5, 7)], (255, 245, 170))
    rect(g, 7, 10, 8, 12, (220, 160, 20))
    rect(g, 4, 13, 11, 14, (160, 100, 40))
    disc(g, 2, 4.5, 1.8, (255, 210, 50)); disc(g, 13.5, 4.5, 1.8, (255, 210, 50))
    disc(g, 2, 4.5, 0.8, T); disc(g, 13.5, 4.5, 0.8, T)
    outline(g)
    g.save("icon_trophy")
    g = Grid(16, 16)
    rect(g, 3, 2, 12, 13, (250, 230, 180))
    rect(g, 2, 1, 13, 2, (210, 170, 110)); rect(g, 2, 13, 13, 14, (210, 170, 110))
    for y in (5, 7, 9, 11):
        rect(g, 5, y, 10 if y != 11 else 8, y, (140, 110, 80))
    g.set(11, 11, (60, 200, 80)); g.set(10, 10, (60, 200, 80)); g.set(12, 10, (60, 200, 80))
    outline(g)
    g.save("icon_quest")


# ------------------------------------------------------------------ v0.10: nugget skins, divine + world relics, crates, critters
def nug(name, draw, size=16):
    g = Grid(size, size)
    draw(g)
    outline(g)
    g.save("nug_" + name)


def make_v10_sprites():
    import math
    # ---- nugget skins (drawn small: they fly around a lot)
    def goldbar(g):
        poly(g, [(2, 10), (5, 5), (13, 5), (14, 10)], (255, 200, 40))
        poly(g, [(5, 5), (13, 5), (12, 7), (6, 7)], (255, 245, 160))
        rect(g, 2, 10, 14, 12, (200, 140, 20))
    nug("goldbar", goldbar)

    def candy(g):
        disc(g, 8, 8, 4.5, (255, 80, 160))
        poly(g, [(3, 8), (0, 5), (0, 11)], (255, 200, 230))
        poly(g, [(13, 8), (16, 5), (16, 11)], (255, 200, 230))
        for k in range(-4, 5, 2):
            g.set(8 + k, 8 - abs(k) // 2, (255, 255, 255))
    nug("candy", candy)

    def cash(g):
        for i, c in enumerate(((40, 160, 60), (60, 190, 80), (90, 220, 110))):
            rect(g, 2, 9 - i * 2, 13, 12 - i * 2, c)
        rect(g, 6, 6, 9, 7, (230, 255, 230))
        g.set(7, 5, (230, 255, 230)); g.set(7, 8, (230, 255, 230))
    nug("cash", cash)

    def gummy(g):
        disc(g, 8, 5, 3, (255, 120, 40))
        disc(g, 5.5, 3, 1.3, (255, 120, 40)); disc(g, 10.5, 3, 1.3, (255, 120, 40))
        disc(g, 8, 10.5, 3.8, (255, 120, 40))
        disc(g, 4.5, 13, 1.5, (255, 120, 40)); disc(g, 11.5, 13, 1.5, (255, 120, 40))
        g.set(7, 5, (90, 30, 0)); g.set(9, 5, (90, 30, 0))
        g.set(7, 9, (255, 200, 150)); g.set(8, 9, (255, 200, 150))
    nug("gummy", gummy)

    def diamond(g):
        poly(g, [(2, 6), (5, 2), (11, 2), (14, 6), (8, 14)], (120, 240, 255))
        poly(g, [(2, 6), (14, 6), (8, 14)], (60, 180, 230))
        poly(g, [(5, 2), (8, 6), (11, 2)], (230, 255, 255))
    nug("diamond", diamond)

    def tinyduck(g):
        disc(g, 7, 10, 4.5, (255, 220, 40))
        disc(g, 9, 5, 3.2, (255, 230, 60))
        poly(g, [(11, 5), (15, 6), (11, 7)], (255, 130, 20))
        g.set(10, 4, (20, 20, 30))
        g.set(5, 9, (255, 250, 180)); g.set(6, 9, (255, 250, 180))
    nug("tinyduck", tinyduck)

    def galaxy(g):
        disc(g, 8, 8, 6, (60, 20, 120))
        disc(g, 8, 8, 3.5, (140, 60, 220))
        disc(g, 8, 8, 1.6, (255, 200, 255))
        for (x, y) in ((4, 5), (12, 6), (5, 11), (11, 12), (8, 3)):
            g.set(x, y, (255, 255, 255))
    nug("galaxy", galaxy)

    def almond(g):  # bottle of mysterious water (backrooms)
        rect(g, 5, 5, 10, 14, (200, 230, 255))
        rect(g, 6, 2, 9, 4, (200, 230, 255))
        rect(g, 6, 1, 9, 1, (60, 120, 220))
        rect(g, 5, 8, 10, 11, (240, 230, 190))
        rect(g, 6, 9, 9, 10, (180, 150, 90))
        rect(g, 6, 12, 9, 13, (150, 200, 255))
    nug("almond", almond)

    def bananino(g):  # banana in sneakers (brainrot bay)
        for y in range(g.h):
            for x in range(g.w):
                px, py = x + 0.5, y + 0.5
                if (px - 8) ** 2 / 30 + (py - 8) ** 2 / 9 <= 1 and (px - 8) ** 2 / 30 + (py - 5.5) ** 2 / 9 > 1:
                    g.set(x, y, (255, 225, 60))
        g.set(6, 8, (20, 20, 30)); g.set(9, 8, (20, 20, 30))
        rect(g, 4, 12, 6, 13, (255, 60, 60)); rect(g, 10, 12, 12, 13, (60, 140, 255))
        g.set(4, 13, (255, 255, 255)); g.set(10, 13, (255, 255, 255))
        rect(g, 5, 10, 5, 11, (120, 80, 30)); rect(g, 11, 10, 11, 11, (120, 80, 30))
    nug("bananino", bananino)

    def pizzaslice(g):
        poly(g, [(2, 3), (14, 3), (8, 14)], (255, 200, 70))
        rect(g, 2, 2, 14, 4, (200, 120, 40))
        disc(g, 7, 7, 1.3, (210, 40, 40)); disc(g, 10, 6.5, 1.2, (210, 40, 40)); disc(g, 8.5, 10, 1.1, (210, 40, 40))
    nug("pizza", pizzaslice)

    # ---- divine relics
    def toaster(g):
        handle(g, (255, 240, 200))
        rect(g, 7, 2, 18, 11, (220, 225, 235))
        rect(g, 7, 2, 18, 3, (255, 255, 255))
        rect(g, 9, 0, 11, 2, (200, 140, 60)); rect(g, 14, 0, 16, 2, (200, 140, 60))
        rect(g, 9, 5, 16, 6, (60, 60, 70))
        for (x, y) in ((5, 1), (19, 4), (6, 13), (19, 12)):
            g.set(x, y, (255, 255, 160))
        disc(g, 12.5, 9, 1.1, (255, 80, 80))
    relic("toaster", toaster)

    def spoon(g):
        handle(g, (200, 220, 255), n=10)
        for y in range(g.h):
            for x in range(g.w):
                px, py = x + 0.5, y + 0.5
                if ((px - 14) ** 2 + (py - 6) ** 2) <= 22:
                    g.set(x, y, (180, 120, 255) if (px - 14) - (py - 6) < 1 else (240, 200, 255))
        for (x, y) in ((13, 4), (15, 7), (12, 7), (16, 4)):
            g.set(x, y, (255, 255, 255))
        for (x, y) in ((8, 2), (19, 11), (3, 6), (18, 15)):
            g.set(x, y, (120, 255, 255))
    relic("spoon", spoon)

    # ---- backrooms exclusives
    def exitsign(g):
        handle(g, (90, 90, 100))
        rect(g, 6, 2, 19, 10, (30, 140, 60))
        rect(g, 7, 3, 18, 9, (60, 220, 100))
        for (x0, w) in ((8, 2), (11, 2), (14, 1), (16, 2)):
            rect(g, x0, 4, x0 + w - 1, 8, (240, 255, 240))
    relic("exitsign", exitsign)

    def lamp(g):  # buzzing fluorescent tube
        handle(g, (200, 190, 120))
        poly(g, [(5, 3), (8, 0), (19, 11), (16, 14)], (250, 250, 200))
        poly(g, [(6, 3), (8, 1), (18, 11), (16, 13)], (255, 255, 240))
        for (x, y) in ((4, 0), (20, 9), (13, 2), (19, 15)):
            g.set(x, y, (255, 255, 120))
    relic("lamp", lamp)

    # ---- brainrot exclusives
    def croc(g):  # crocodile-headed pickaxe
        handle(g, (130, 90, 50))
        poly(g, [(4, 5), (10, 1), (19, 2), (19, 6), (12, 7), (8, 10)], (70, 170, 70))
        poly(g, [(10, 1), (19, 2), (19, 3), (11, 3)], (120, 220, 110))
        for x in range(12, 19, 2):
            g.set(x, 4, (255, 255, 255))
        disc(g, 9, 3, 1.3, (255, 255, 255)); g.set(9, 3, (20, 20, 30))
        rect(g, 14, 9, 17, 11, (255, 60, 60)); rect(g, 14, 11, 17, 11, (255, 255, 255))
    relic("croc", croc)

    def sneaker(g):
        handle(g, (130, 90, 50))
        poly(g, [(5, 7), (8, 2), (13, 2), (14, 6), (19, 8), (19, 11), (5, 11)], (255, 70, 70))
        rect(g, 5, 10, 19, 12, (255, 255, 255))
        poly(g, [(8, 2), (13, 2), (12, 4), (9, 4)], (255, 160, 160))
        for x in (9, 11, 13):
            g.set(x, 6, (255, 255, 255))
    relic("sneaker", sneaker)

    # ---- crates
    def crate(name, wood, band, glow):
        g = Grid(16, 16)
        rect(g, 1, 3, 14, 14, wood)
        rect(g, 1, 3, 14, 5, shade(wood, 1.25))
        rect(g, 1, 3, 1, 14, band); rect(g, 14, 3, 14, 14, band)
        rect(g, 1, 8, 14, 8, band)
        rect(g, 6, 7, 9, 10, glow)
        g.set(7, 8, (255, 255, 255))
        for x in range(2, 14, 3):
            g.set(x, 12, shade(wood, 0.7))
        outline(g)
        g.save("crate_" + name)
    crate("golden", (230, 170, 30), (255, 245, 170), (255, 90, 60))
    crate("void", (30, 10, 50), (200, 60, 255), (255, 255, 255))
    crate("stardust", (40, 50, 110), (255, 240, 160), (255, 255, 200))
    crate("vault", (20, 20, 24), (255, 200, 40), (60, 255, 200))
    crate("backrooms", (210, 190, 90), (120, 100, 40), (250, 250, 200))
    crate("brainrot", (80, 200, 255), (255, 120, 200), (255, 230, 60))

    # ---- brainrot critters (falling clickables)
    def critter(name, draw):
        g = Grid(20, 20)
        draw(g)
        outline(g)
        g.save("critter_" + name)

    def c_banana(g):
        for y in range(g.h):
            for x in range(g.w):
                px, py = x + 0.5, y + 0.5
                if (px - 10) ** 2 / 64 + (py - 9) ** 2 / 20 <= 1 and (px - 10) ** 2 / 64 + (py - 5.5) ** 2 / 20 > 1:
                    g.set(x, y, (255, 225, 60))
        disc(g, 7.5, 9, 1.6, (255, 255, 255)); g.set(7, 9, (20, 20, 30))
        disc(g, 12.5, 9, 1.6, (255, 255, 255)); g.set(12, 9, (20, 20, 30))
        rect(g, 8, 11, 12, 11, (150, 60, 40))
        rect(g, 6, 13, 6, 16, (120, 80, 30)); rect(g, 13, 13, 13, 16, (120, 80, 30))
        rect(g, 3, 16, 7, 18, (255, 60, 60)); rect(g, 12, 16, 16, 18, (60, 140, 255))
        rect(g, 3, 18, 7, 18, (255, 255, 255)); rect(g, 12, 18, 16, 18, (255, 255, 255))
    critter("banana", c_banana)

    def c_rock(g):  # a cool rock with sunglasses and sneakers
        disc(g, 10, 9, 7, (150, 145, 160))
        disc(g, 8, 6, 3, (190, 185, 200))
        rect(g, 4, 7, 16, 9, (20, 20, 30))
        rect(g, 5, 7, 8, 8, (80, 200, 255)); rect(g, 12, 7, 15, 8, (80, 200, 255))
        rect(g, 8, 12, 12, 12, (60, 40, 40))
        rect(g, 4, 16, 8, 18, (60, 220, 100)); rect(g, 12, 16, 16, 18, (60, 220, 100))
        rect(g, 4, 18, 8, 18, (255, 255, 255)); rect(g, 12, 18, 16, 18, (255, 255, 255))
    critter("rock", c_rock)

    def c_cup(g):  # coffee cup with a tutu
        rect(g, 5, 4, 14, 13, (255, 255, 255))
        rect(g, 5, 4, 14, 5, (120, 70, 40))
        disc(g, 16, 8.5, 2.2, (255, 255, 255)); disc(g, 16, 8.5, 1, T)
        disc(g, 8, 8, 1.2, (20, 20, 30)); disc(g, 11.5, 8, 1.2, (20, 20, 30))
        rect(g, 9, 10, 10, 10, (255, 120, 150))
        poly(g, [(2, 15), (17, 15), (14, 12), (5, 12)], (255, 150, 220))
        rect(g, 8, 15, 8, 19, (255, 220, 200)); rect(g, 11, 15, 11, 19, (255, 220, 200))
    critter("cup", c_cup)

    # ---- backrooms entity
    g = Grid(16, 24)
    disc(g, 8, 5, 4, (20, 18, 24))
    rect(g, 4, 8, 11, 22, (20, 18, 24))
    rect(g, 2, 9, 3, 19, (20, 18, 24)); rect(g, 12, 9, 13, 19, (20, 18, 24))
    rect(g, 4, 22, 6, 23, (20, 18, 24)); rect(g, 9, 22, 11, 23, (20, 18, 24))
    g.set(6, 5, (255, 255, 255)); g.set(10, 5, (255, 255, 255))
    rect(g, 6, 8, 10, 8, (255, 255, 255))
    outline(g, (240, 230, 160))
    g.save("entity")


if __name__ == "__main__":
    make_v6_icons()
    make_v8_sprites()
    make_v9_sprites()
    make_v10_sprites()
    make_blocks()
    make_glow()
    make_chest()
    make_golem()
    make_nugget()
    for p in PICKS:
        make_pick(p[0], p[1], p[2], p[3], sparkle=p[4])
    for name, cols in CARTS.items():
        make_cart(name, *cols)
    make_backdrop()
    make_icons()
    print("wrote", len(os.listdir(OUT)), "files to", os.path.abspath(OUT))
