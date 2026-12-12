"""Slice Gemini background sheets (black gutters) into per-zone backdrops.
usage: python3 slice_bg_sheets.py sheet1 sheet2 sheet3 outdir"""
import sys
from PIL import Image
s1, s2, s3, out = sys.argv[1:5]
SIZE = 512
CUTS3 = [(0, 664), (669, 1331), (1336, 2000)]
CUTS2 = [(0, 995), (1005, 2000)]
plan = [
    (s1, CUTS3, ["bg_zone_1", "bg_zone_2", "bg_world_blocklands", "bg_zone_3", "bg_zone_4", "bg_world_backrooms", "bg_zone_5", "bg_zone_6", "bg_world_pixel"]),
    (s2, CUTS3, ["bg_zone_7", "bg_zone_8", "bg_world_brainrot", "bg_zone_9", "bg_zone_10", "bg_world_orbit", "bg_zone_11", "bg_zone_12", "bg_world_obby"]),
    (s3, CUTS2, ["bg_zone_13", "bg_zone_14", "bg_zone_15", "bg_lobby"]),
]
for path, cuts, keys in plan:
    im = Image.open(path).convert("RGB")
    n = len(cuts)
    for k, key in enumerate(keys):
        (x0, x1), (y0, y1) = cuts[k % n], cuts[k // n]
        m = 6  # trim any gutter bleed
        cell = im.crop((x0 + m, y0 + m, x1 - m, y1 - m)).resize((SIZE, SIZE), Image.LANCZOS)
        cell.save(f"{out}/{key}.png")
        print(key, cell.size)
