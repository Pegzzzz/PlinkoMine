"""outline + downscale + contact sheets for the rendered frames"""
import sys, os, glob
import numpy as np
from PIL import Image, ImageFilter
OL = (10, 9, 14)


def finish(path, size, ol=.009):
    im = (path if isinstance(path, Image.Image) else Image.open(path)).convert('RGBA'); w = im.width
    a = np.asarray(im.getchannel('A'), float) / 255
    k = max(1, round(w * ol))
    big = Image.fromarray((a * 255).astype('uint8')).filter(ImageFilter.MaxFilter(2 * k + 1)).filter(ImageFilter.GaussianBlur(k * .45))
    m = np.clip(np.asarray(big, float) / 255 * 1.35, 0, 1)
    rgb = np.asarray(im, float)[..., :3]
    out_a = a + m * (1 - a)
    out = (rgb * a[..., None] + np.array(OL) * (m * (1 - a))[..., None]) / np.maximum(out_a, 1e-4)[..., None]
    # a touch more punch
    g = out.mean(-1, keepdims=True); out = np.clip(g + (out - g) * 1.04, 0, 255)
    pm = np.dstack([out * out_a[..., None], out_a * 255])
    chans = [Image.fromarray(pm[..., i].astype('float32')).resize((size, size), Image.LANCZOS) for i in range(4)]
    pm = np.dstack([np.asarray(c) for c in chans]); A = np.clip(pm[..., 3:], 0, 255)
    rgb = np.where(A > .5, pm[..., :3] / np.maximum(A / 255, 1e-3), np.array(OL))
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), A]).round().astype('uint8'), 'RGBA')


def grade(im, layer):
    """film look for the world layers: deeper shadows, calmer colour, soft distance, dark corners"""
    im = im.convert('RGBA'); w, h = im.size; a = np.asarray(im, float); rgb, al = a[..., :3] / 255, a[..., 3:]
    if layer == 'far': rgb = np.asarray(Image.fromarray((rgb * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(w / 420)), float) / 255
    g = (rgb * (.3, .55, .15)).sum(-1, keepdims=True); rgb = g + (rgb - g) * (.6 if layer == 'far' else .72)
    k = dict(far=.62, mid=.86, near=.5)[layer]; rgb = np.clip(rgb * k, 0, 1); rgb = rgb * (.55 + .75 * rgb * (1.6 - .6 * rgb))
    y, x = np.mgrid[0:h, 0:w]; x = x / w * 2 - 1; y = y / h * 2 - 1
    lum = np.exp(-((x * 1.1) ** 2 + (y * 1.3 + .1) ** 2) * 1.1)[..., None]
    rgb = rgb * (.42 + .78 * lum) * (1 - .12 * np.array((0, .35, 1)) * lum) * (1 - .12 * np.array((1, .5, 0)) * (1 - lum))
    if layer == 'far':  # drifting haze so the sky is never a flat colour
        rs = np.random.default_rng(7); fog = sum(np.asarray(Image.fromarray(rs.random((2 ** o + 1, 2 ** (o + 1) + 1)).astype('float32')).resize((w, h), Image.BICUBIC)) / 2 ** (o - 2) for o in (2, 3, 4, 5)); fog = (fog - fog.mean()) / fog.std(); rgb = np.clip(rgb * (1 + .13 * fog[..., None]), 0, 1)
        rgb = rgb + (np.random.default_rng(1).random((h, w, 1)) - .5) / 90
    return Image.fromarray(np.dstack([np.clip(rgb * 255, 0, 255), al]).round().astype('uint8'), 'RGBA')


def contact(names, out, size=128, cols=8, src=None, bg=(70, 44, 120, 255), frames=None):
    src = src or os.environ.get('ART_OUT', '/tmp/art3d'); cells = []
    for n in names:
        fs = sorted(glob.glob(f'{src}/{n}/*.png'))
        for f in (fs if frames is None else [fs[i] for i in frames if i < len(fs)]): cells.append(finish(f, size))
    r = -(-len(cells) // cols); sh = Image.new('RGBA', (cols * size, r * size), bg)
    for i, c in enumerate(cells): sh.alpha_composite(c, (i % cols * size, i // cols * size))
    sh.save(out)


if __name__ == '__main__': contact(sys.argv[2].split(','), sys.argv[1], int(sys.argv[3]) if len(sys.argv) > 3 else 128, frames=[int(x) for x in sys.argv[4].split(',')] if len(sys.argv) > 4 else None)
