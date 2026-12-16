"""PICKAXE BLOCKS: the game's own blocky pixel display font (original, hand-drawn 5x7 grid).
Every pixel is drawn as a chunky beveled block (light top/left, dark bottom/right) with a thick
dark outline and a drop shadow, then packed into a glyph atlas Roblox can tint with ImageColor3.
Writes art/glyphs.png + src/shared/GlyphData.luau (same format Glyph.luau already reads).
usage: python3 tools/dev/make_pixel_font.py [repo_root]"""
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
P, OUT, SH, H, PAD, ATLAS = 12, 6, 6, 128, 2, 1024
ROWS = 7
TOP = (H - ROWS * P) // 2 - 2

F = {
"A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
"B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
"C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
"D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
"E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
"F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
"G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".####"],
"H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
"I": ["###", ".#.", ".#.", ".#.", ".#.", ".#.", "###"],
"J": ["..###", "...#.", "...#.", "...#.", "#..#.", "#..#.", ".##.."],
"K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
"L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
"M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
"N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
"O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
"P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
"Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
"R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
"S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
"T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
"U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
"V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
"W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "##.##", "#...#"],
"X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
"Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
"Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
"0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
"1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
"2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
"3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
"4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
"5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
"6": [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."],
"7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
"8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
"9": [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."],
"!": ["#", "#", "#", "#", "#", ".", "#"],
"?": [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."],
".": [".", ".", ".", ".", ".", ".", "#"],
",": ["..", "..", "..", "..", "..", ".#", "#."],
"'": ["#", "#", ".", ".", ".", ".", "."],
"+": [".....", "..#..", "..#..", "#####", "..#..", "..#..", "....."],
"-": ["....", "....", "....", "####", "....", "....", "...."],
"%": ["##..#", "##.#.", "...#.", "..#..", ".#...", ".#.##", "#..##"],
":": [".", "#", ".", ".", ".", "#", "."],
"/": ["....#", "...#.", "...#.", "..#..", ".#...", ".#...", "#...."],
"&": [".##..", "#..#.", "#.#..", ".#...", "#.#.#", "#..#.", ".##.#"],
"#": [".#.#.", ".#.#.", "#####", ".#.#.", "#####", ".#.#.", ".#.#."],
"*": [".....", "#.#.#", ".###.", "#####", ".###.", "#.#.#", "....."],
"(": [".#", "#.", "#.", "#.", "#.", "#.", ".#"],
")": ["#.", ".#", ".#", ".#", ".#", ".#", "#."],
"$": ["..#..", ".####", "#.#..", ".###.", "..#.#", "####.", "..#.."],
"=": [".....", ".....", "#####", ".....", "#####", ".....", "....."],
"<": ["...#", "..#.", ".#..", "#...", ".#..", "..#.", "...#"],
">": ["#...", ".#..", "..#.", "...#", "..#.", ".#..", "#..."],
}

def glyph(rows):
    cols = len(rows[0])
    w = cols * P + 2 * OUT + SH + 2
    ox = OUT + 1
    mask = Image.new("L", (w, H), 0)
    md = ImageDraw.Draw(mask)
    cells = [(c, r) for r, line in enumerate(rows) for c, ch in enumerate(line) if ch == "#"]
    for c, r in cells:
        x, y = ox + c * P, TOP + r * P
        md.rectangle([x, y, x + P - 1, y + P - 1], fill=255)
    # square kernel keeps the outline blocky (pixel look)
    outline = mask.filter(ImageFilter.MaxFilter(2 * OUT + 1))
    shadow = ImageChops.offset(outline, SH // 2, SH)
    img = Image.new("RGBA", (w, H), (0, 0, 0, 0))
    img.paste((10, 4, 24, 255), (0, 0), shadow.point(lambda v: int(v * 0.85)))
    img.paste((14, 8, 30, 255), (0, 0), outline)
    d = ImageDraw.Draw(img)
    on = set(cells)
    for c, r in cells:
        x, y = ox + c * P, TOP + r * P
        # base, then a bevel: light where the neighbour above/left is empty, dark below/right
        top_half = r < ROWS / 2
        base = 236 if top_half else 214
        d.rectangle([x, y, x + P - 1, y + P - 1], fill=(base, base, min(255, base + 8), 255))
        if (c, r - 1) not in on:
            d.rectangle([x, y, x + P - 1, y + 2], fill=(255, 255, 255, 255))
        if (c - 1, r) not in on:
            d.rectangle([x, y, x + 1, y + P - 1], fill=(250, 250, 255, 255))
        if (c, r + 1) not in on:
            d.rectangle([x, y + P - 3, x + P - 1, y + P - 1], fill=(160, 160, 178, 255))
        if (c + 1, r) not in on:
            d.rectangle([x + P - 2, y, x + P - 1, y + P - 1], fill=(182, 182, 198, 255))
        # tiny pixel sparkle in the corner of each top-left block
        if (c, r - 1) not in on and (c - 1, r) not in on:
            d.rectangle([x + 3, y + 3, x + 4, y + 4], fill=(255, 255, 255, 255))
    return img, cols * P + P + OUT, w

glyphs, x, y = {}, 0, 0
atlas = Image.new("RGBA", (ATLAS, ATLAS), (0, 0, 0, 0))
for ch, rows in F.items():
    assert all(len(r) == len(rows[0]) for r in rows) and len(rows) == ROWS, ch
    img, adv, w = glyph(rows)
    if x + w > ATLAS:
        x, y = 0, y + H + PAD
    atlas.paste(img, (x, y))
    glyphs[ch] = (x, y, w, adv)
    x += w + PAD
rows_px = y + H
atlas = atlas.crop((0, 0, ATLAS, rows_px))
atlas.save(ROOT + "/art/glyphs.png")
with open(ROOT + "/src/shared/GlyphData.luau", "w") as f:
    f.write("-- generated by tools/dev/make_pixel_font.py (PICKAXE BLOCKS, original pixel font). x, y, width, advance in atlas pixels.\nreturn {\n")
    f.write(f"\tH = {H},\n\tSpace = {3 * P},\n\tOverhang = {OUT},\n\tGlyphs = {{\n")
    for ch, (gx, gy, w, adv) in glyphs.items():
        key = ch.replace("\\", "\\\\").replace('"', '\\"')
        f.write(f'\t\t["{key}"] = {{ {gx}, {gy}, {w}, {adv} }},\n')
    f.write("\t},\n}\n")
print("atlas", ATLAS, rows_px, len(glyphs))
