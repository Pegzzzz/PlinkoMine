import sys, numpy as np
from PIL import Image
src, outdir = sys.argv[1], sys.argv[2]
im = np.asarray(Image.open(src).convert('RGB')).astype(np.float32)
H, W, _ = im.shape
r, g, b = im[..., 0], im[..., 1], im[..., 2]
# magenta-ness: high R and B, low G
mag = np.minimum(r, b) - g
alpha = np.clip((200 - mag) / 80, 0, 1)        # mag>=200 -> transparent, <=120 -> opaque
# despill: pull magenta out of semi-transparent edge pixels
spill = np.clip(np.minimum(r, b) - g - 40, 0, None)
k = (1 - alpha) * 0 + spill * (alpha < 1)
r2 = r - k * 0.6; b2 = b - k * 0.6
rgba = np.dstack([np.clip(r2, 0, 255), g, np.clip(b2, 0, 255), alpha * 255]).astype(np.uint8)
keys = ["boss_2", "boss_blocklands", "boss_3", "boss_4", "boss_backrooms",
        "boss_5", "boss_6", "boss_pixel", "boss_7", "boss_8",
        "boss_brainrot", "boss_9", "boss_10", "boss_orbit", "boss_11",
        "boss_12", "boss_obby", "boss_13", "boss_14", "boss_15"]
cw, ch = W // 5, H // 4
SIZE = 128
for i, key in enumerate(keys):
    cx, cy = i % 5, i // 5
    cell = rgba[cy * ch:(cy + 1) * ch, cx * cw:(cx + 1) * cw].copy()
    a = cell[..., 3]
    # drop tiny specks (sparkles far from body are fine; noise is not)
    ys, xs = np.where(a > 128)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    crop = Image.fromarray(cell[y0:y1, x0:x1], 'RGBA')
    s = SIZE / max(crop.size)
    nw, nh = max(1, round(crop.size[0] * s)), max(1, round(crop.size[1] * s))
    # premultiplied box downsample, then hard alpha for crisp pixel edges
    arr = np.asarray(crop).astype(np.float32)
    pm = arr.copy(); pm[..., :3] *= arr[..., 3:4] / 255
    small = np.asarray(Image.fromarray(pm.astype(np.uint8), 'RGBA').resize((nw, nh), Image.BOX)).astype(np.float32)
    sa = small[..., 3:4]
    rgb = np.where(sa > 0, small[..., :3] * 255 / np.maximum(sa, 1), 0)
    out = np.dstack([np.clip(rgb, 0, 255), np.where(sa[..., 0] > 110, 255, 0)]).astype(np.uint8)
    canvas = Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0))
    canvas.paste(Image.fromarray(out, 'RGBA'), ((SIZE - nw) // 2, SIZE - nh))  # feet on the ground
    canvas.save(f"{outdir}/{key}.png")
    print(key, crop.size, '->', (nw, nh))
