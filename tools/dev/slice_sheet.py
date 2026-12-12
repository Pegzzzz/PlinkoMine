"""Slice a 5-column Gemini sprite sheet on magenta into 128px transparent sprites.
usage: python3 slice_sheet.py sheet.(png|webp) sheetN outdir [--single KEY]
Keys come from art/prompts/sheets.json (sheetN -> 20 keys, row-major).
--single KEY: the image holds just one item (a re-roll)."""
import sys, os, json
import numpy as np
from PIL import Image

SIZE = 128
HERE = os.path.dirname(os.path.abspath(__file__))


def key_out(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mag = np.minimum(r, b) - g
    alpha = np.clip((200 - mag) / 80, 0, 1)
    spill = np.clip(mag - 40, 0, None) * (alpha < 1)
    out = np.dstack([np.clip(r - spill * 0.6, 0, 255), g, np.clip(b - spill * 0.6, 0, 255), alpha * 255])
    return out.astype(np.uint8)


def to_sprite(cell, bottom=False):
    a = cell[..., 3]
    ys, xs = np.where(a > 128)
    if len(ys) == 0:
        return None
    crop = cell[ys.min():ys.max() + 1, xs.min():xs.max() + 1].astype(np.float32)
    h, w = crop.shape[:2]
    s = SIZE / max(w, h)
    nw, nh = max(1, round(w * s)), max(1, round(h * s))
    pm = crop.copy(); pm[..., :3] *= crop[..., 3:4] / 255
    small = np.asarray(Image.fromarray(pm.astype(np.uint8), "RGBA").resize((nw, nh), Image.BOX)).astype(np.float32)
    sa = small[..., 3:4]
    rgb = np.where(sa > 0, small[..., :3] * 255 / np.maximum(sa, 1), 0)
    spr = np.dstack([np.clip(rgb, 0, 255), np.where(sa[..., 0] > 110, 255, 0)]).astype(np.int32)
    # edge pixels still tinted magenta -> dark outline colour
    op = spr[..., 3] > 0
    edge = op & ~(np.roll(op, 1, 0) & np.roll(op, -1, 0) & np.roll(op, 1, 1) & np.roll(op, -1, 1))
    r, g, b = spr[..., 0], spr[..., 1], spr[..., 2]
    fr = edge & (r > 170) & (b > 170) & (g < 130) & (abs(r - b) < 60)
    spr[fr, 0], spr[fr, 1], spr[fr, 2] = 40, 20, 50
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    canvas.paste(Image.fromarray(spr.astype(np.uint8), "RGBA"), ((SIZE - nw) // 2, (SIZE - nh) if bottom else (SIZE - nh) // 2))
    return canvas


def main():
    src, sheet, outdir = sys.argv[1:4]
    os.makedirs(outdir, exist_ok=True)
    rgba = key_out(np.asarray(Image.open(src).convert("RGB")).astype(np.float32))
    if "--single" in sys.argv:
        key = sys.argv[sys.argv.index("--single") + 1]
        to_sprite(rgba, key.startswith("boss_")).save(f"{outdir}/{key}.png")
        print(key)
        return
    allsheets = json.load(open(os.path.join(HERE, "..", "..", "art", "prompts", "sheets.json")))
    keys = allsheets[sheet]
    cols = allsheets.get(sheet + "_cols", 5)
    H, W = rgba.shape[:2]
    rows = max(1, (len(keys) + cols - 1) // cols)  # sheets with fewer items use fewer rows
    cw, ch = W // cols, H // rows
    for i, key in enumerate(keys):
        cx, cy = i % cols, i // cols
        spr = to_sprite(rgba[cy * ch:(cy + 1) * ch, cx * cw:(cx + 1) * cw], key.startswith("boss_"))
        if spr is None:
            print("EMPTY", key)
            continue
        spr.save(f"{outdir}/{key}.png")
        print(key)


main()
