"""Placeholder egg sprites (until the Gemini pet sheet arrives): shaded ovals with patterns.
    python3 tools/make_eggs.py -> art/px/egg_*.png"""
import os, math, random
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "px")
S = 512
EGGS = {
    "basic": ((205, 190, 165), (150, 130, 105), "speckle"),
    "spotted": ((140, 230, 120), (60, 150, 60), "spots"),
    "gem": ((255, 110, 225), (170, 40, 160), "gems"),
    "magma": ((255, 120, 40), (150, 30, 20), "cracks"),
    "cosmic": ((110, 90, 255), (40, 20, 120), "stars"),
    "star": ((255, 240, 150), (220, 160, 40), "bigstar"),
}

def egg_mask():
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)
    cx = S / 2
    pts = []
    for i in range(360):
        a = math.radians(i)
        y = math.sin(a)
        rx = 0.36 * S * (1 + 0.16 * y)  # narrower top
        ry = 0.44 * S
        pts.append((cx + rx * math.cos(a), S * 0.53 + ry * y))
    d.polygon(pts, fill=255)
    return m

def main():
    random.seed(7)
    mask = egg_mask()
    for name, (base, dark, pat) in EGGS.items():
        body = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        # vertical shade: light top-left -> dark bottom-right
        sh = Image.new("RGBA", (S, S))
        px = sh.load()
        for y in range(S):
            for x in range(0, S, 2):
                k = min(1, max(0, ((x - S * 0.35) * 0.6 + (y - S * 0.3)) / (S * 0.75)))
                c = tuple(int(base[i] * (1 - k) + dark[i] * k) for i in range(3)) + (255,)
                px[x, y] = c
                if x + 1 < S:
                    px[x + 1, y] = c
        body.paste(sh, (0, 0), mask)
        d = ImageDraw.Draw(body)
        lay = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        ld = ImageDraw.Draw(lay)
        if pat == "speckle":
            for _ in range(90):
                x, y, r = random.randint(100, 410), random.randint(60, 470), random.randint(4, 10)
                ld.ellipse((x - r, y - r, x + r, y + r), fill=dark + (200,))
        elif pat == "spots":
            for _ in range(12):
                x, y, r = random.randint(130, 380), random.randint(90, 440), random.randint(22, 40)
                ld.ellipse((x - r, y - r, x + r, y + r), fill=(250, 250, 210, 235))
        elif pat == "gems":
            for _ in range(10):
                x, y, r = random.randint(130, 380), random.randint(100, 440), random.randint(16, 28)
                ld.polygon([(x, y - r), (x + r, y), (x, y + r), (x - r, y)], fill=(120, 230, 255, 240), outline=(30, 40, 90, 255))
        elif pat == "cracks":
            for _ in range(7):
                x, y = random.randint(140, 370), random.randint(80, 430)
                pts = [(x, y)]
                for _ in range(5):
                    x += random.randint(-30, 30); y += random.randint(10, 35)
                    pts.append((x, y))
                ld.line(pts, fill=(255, 230, 90, 255), width=9)
        elif pat == "stars":
            for _ in range(40):
                x, y, r = random.randint(110, 400), random.randint(70, 460), random.randint(2, 7)
                ld.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255, 230))
            ld.ellipse((180, 220, 330, 300), fill=(255, 120, 230, 90))
        elif pat == "bigstar":
            cx, cy, R, r = S / 2, S * 0.56, 110, 45
            pts = [(cx + (R if i % 2 == 0 else r) * math.sin(i * math.pi / 5), cy - (R if i % 2 == 0 else r) * math.cos(i * math.pi / 5)) for i in range(10)]
            ld.polygon(pts, fill=(255, 255, 255, 220), outline=(200, 130, 20, 255))
        body.alpha_composite(Image.composite(lay, Image.new("RGBA", (S, S), (0, 0, 0, 0)), mask))
        # gloss highlight
        hl = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        ImageDraw.Draw(hl).ellipse((150, 70, 250, 200), fill=(255, 255, 255, 120))
        hl = hl.filter(ImageFilter.GaussianBlur(14))
        body.alpha_composite(Image.composite(hl, Image.new("RGBA", (S, S), (0, 0, 0, 0)), mask))
        # outline
        edge = mask.filter(ImageFilter.MaxFilter(13))
        out = Image.new("RGBA", (S, S), (25, 15, 40, 0))
        out.putalpha(edge)
        out.alpha_composite(body)
        out.resize((128, 128), Image.LANCZOS).save(os.path.join(OUT, "egg_%s.png" % name))
    print("eggs done")

if __name__ == "__main__":
    main()
