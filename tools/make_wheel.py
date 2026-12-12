"""Lucky wheel art: 8 coloured wedges (prize order from Config.Spin), dividers, rim lights.
Segment i spans (i-1)*45..i*45 degrees clockwise from the top."""
import math
from PIL import Image, ImageDraw
COLS = [(90, 220, 255), (255, 210, 60), (190, 90, 255), (255, 140, 40), (80, 255, 140), (255, 90, 200), (60, 140, 255), (255, 60, 90)]
S = 1024; c = S / 2; R = S / 2 - 40
im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.ellipse((c - R - 34, c - R - 34, c + R + 34, c + R + 34), fill=(255, 200, 40))       # gold rim
d.ellipse((c - R - 14, c - R - 14, c + R + 14, c + R + 14), fill=(120, 60, 10))
n = len(COLS); seg = 360 / n
for i, col in enumerate(COLS):
    a0 = -90 + i * seg; a1 = a0 + seg                     # PIL: 0deg = 3 o'clock, clockwise
    d.pieslice((c - R, c - R, c + R, c + R), a0, a1, fill=col)
    dark = tuple(int(v * 0.72) for v in col)               # inner shading band
    d.pieslice((c - R * 0.42, c - R * 0.42, c + R * 0.42, c + R * 0.42), a0, a1, fill=dark)
for i in range(n):
    a = math.radians(-90 + i * seg)
    d.line((c, c, c + math.cos(a) * R, c + math.sin(a) * R), fill=(255, 255, 255), width=10)
for k in range(n * 2):                                     # rim light bulbs
    a = math.radians(-90 + k * seg / 2 + seg / 4)
    x, y = c + math.cos(a) * (R + 24), c + math.sin(a) * (R + 24)
    d.ellipse((x - 11, y - 11, x + 11, y + 11), fill=(255, 255, 220))
im = im.resize((512, 512), Image.LANCZOS)
im.save("art/px/spin_wheel.png")
