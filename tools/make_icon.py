"""Draws the Nook app icon: a cat tucked into a little house, in the game's dotted-LCD pixel style.

    python3 tools/make_icon.py

Writes App/Assets.xcassets/AppIcon.appiconset/AppIcon.png (1024x1024, opaque, as the App Store wants).
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "App/Assets.xcassets/AppIcon.appiconset/AppIcon.png"

# the pastel palette from the game
OFF, BG, LIGHT, MID, DARK = "#d7eac6", "#e2f2d3", "#f3faeb", "#a9d08f", "#3b5537"
FRAME = "#cde7b8"
CODE = {"f": BG, "l": LIGHT, "m": MID, "k": DARK, "o": OFF}

N = 32  # pixel grid
grid = [["o"] * N for _ in range(N)]


def put(x, y, ch):
    if 0 <= x < N and 0 <= y < N:
        grid[y][x] = ch


def rect(x, y, w, h, ch):
    for j in range(h):
        for i in range(w):
            put(x + i, y + j, ch)


# sky-ish background with a few sparkles
rect(0, 0, N, N, "f")
for x, y in [(4, 4), (27, 6), (25, 3), (6, 9)]:
    put(x, y, "l")
# the house: roof, walls, chimney
for row in range(9):
    y = 3 + row
    half = row + 2
    for x in range(16 - half, 16 + half):
        put(x, y, "k" if row == 8 or x in (16 - half, 16 + half - 1) or (row % 3 == 2 and x % 2) else "m")
rect(22, 4, 3, 4, "k")
rect(23, 5, 1, 3, "m")
rect(4, 12, 24, 17, "k")
rect(6, 13, 20, 15, "m")
put(16, 6, "l"); put(15, 7, "l"); put(16, 7, "l"); put(17, 7, "l")   # little round window in the roof
# floor line
rect(2, 28, 28, 1, "k")
rect(2, 29, 28, 2, "m")

# the cat (same sprite as in the game) with a happy, blushing face
CAT = [".kk.........kk...", ".kmk.......kmk...", ".kfmk.....kmfk...", ".kfffkkkkkfffk...", "kfffffffffffffk..",
       "kfffffffffffffk..", "kfffffffffffffk..", "kfffffffffffffk..", "kfffffffffffffk.k", "kfffffffffffffk.k",
       ".kfffffffffffkkk.", ".kfffffffffffk...", "..kkkkkkkkkkk....", "..kk.......kk...."]
ox, oy = 8, 14
for j, row in enumerate(CAT):
    for i, ch in enumerate(row):
        if ch != ".":
            put(ox + i, oy + j, ch)
le, re, mo = (4, 6), (9, 6), (5, 8)
for dx, dy in [(-1, 1), (0, 0), (1, 1)]:   # arc eyes
    put(ox + le[0] + dx, oy + le[1] + dy, "k")
    put(ox + re[0] - dx, oy + re[1] + dy, "k")
for dx, dy in [(0, 0), (3, 0), (1, 1), (2, 1)]:   # smile
    put(ox + mo[0] + dx, oy + mo[1] + dy, "k")
put(ox + mo[0] - 2, oy + mo[1] - 1, "m")
put(ox + mo[0] + 5, oy + mo[1] - 1, "m")

# render as dotted LCD cells
S = 1024
cell = S / N
gap = round(cell * 0.12)
img = Image.new("RGB", (S, S), FRAME)
d = ImageDraw.Draw(img)
for y in range(N):
    for x in range(N):
        x0, y0 = round(x * cell), round(y * cell)
        x1, y1 = round((x + 1) * cell) - gap, round((y + 1) * cell) - gap
        d.rectangle([x0 + gap // 2, y0 + gap // 2, x1 + gap // 2, y1 + gap // 2], fill=CODE[grid[y][x]])

OUT.parent.mkdir(parents=True, exist_ok=True)
img.save(OUT)
print("wrote", OUT)
