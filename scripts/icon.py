#!/usr/bin/env python3
"""Draws the game's icon and builds Assets/Icon/AppIcon.icns from it.

  scripts/icon.py [picture]          draw one picture (default: the one named in PICK) as the icon
  scripts/icon.py --options out.png  draw every picture side by side, to choose between

Each picture is a 32 by 32 pixel grid drawn below. The game is called Counted: the lamps on the
ford road were lit at dusk "that we be counted". No dependencies beyond Python and the macOS tools
sips and iconutil.
"""
import os, struct, subprocess, sys, zlib, shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Assets", "Icon")
N = 32
PICK = "road"

def rgb(h): return ((h >> 16) & 255, (h >> 8) & 255, h & 255)
def mix(a, b, t): return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))

g = [[(0, 0, 0)] * N for _ in range(N)]
def put(x, y, c):
    if 0 <= x < N and 0 <= y < N: g[y][x] = rgb(c) if isinstance(c, int) else c
def rect(x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): put(x, y, c)
def glow(cx, cy, r, c, strength=0.75):
    """Warm light around a point, fading with distance."""
    for y in range(N):
        for x in range(N):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if d <= r: g[y][x] = mix(g[y][x], rgb(c), strength * (1 - d / r) ** 1.5)
def sky(top, low, until):
    for y in range(N):
        for x in range(N): put(x, y, mix(rgb(top), rgb(low), min(1, y / until)))
def lamp(x, foot, height, lit, big=False):
    """A way-lamp on a post: `foot` is the ground row, the flame sits `height` above it."""
    top = foot - height
    rect(x, top + 1, x, foot, 0x2A2230)
    if lit: glow(x, top, 5 if big else 3.5, 0xF2B030)
    if big:
        rect(x - 1, top - 1, x + 1, top + 1, 0xF2B030 if lit else 0x3A3444)
        put(x, top - 2, 0x2A2230); rect(x - 1, top + 2, x + 1, top + 2, 0x2A2230)
        if lit: put(x, top, 0xFFF6C8); put(x, top - 1, 0xFFE080)
    else:
        put(x, top, 0xFFE9A0 if lit else 0x3A3444)
        if lit: put(x, top - 1, 0xF2B030)

def road():
    """Dusk on the ford road: the lamps lit from the ford to the stone, and one of them dark."""
    sky(0x15122E, 0x74405E, 20)
    for x, y in [(3, 3), (9, 6), (14, 2), (6, 10), (22, 4), (18, 8), (1, 13)]: put(x, y, 0xE8E0C0)
    # The hill the road climbs, and the boundary stone on top of it.
    for x in range(N):
        h = round(27 - 14 * (x / 31) ** 1.3)
        rect(x, h, x, N - 1, 0x231C36)
        put(x, h, 0x34294A)
    rect(28, 9, 29, 13, 0x6A6A78); put(28, 8, 0x6A6A78); put(29, 9, 0x8A8A98)
    # The road, a paler line up the slope.
    for x in range(0, 28):
        y = round(29 - 14 * (x / 31) ** 1.3)
        put(x, y, 0x5E4E3C); put(x, y + 1, 0x4A3E32)
    # Five lamps, nearest largest. The fourth is out.
    for x, lit, h, big in [(3, True, 8, True), (10, True, 7, True), (16, True, 6, False), (21, False, 5, False), (25, True, 4, False)]:
        lamp(x, round(28 - 14 * (x / 31) ** 1.3), h, lit, big)

def noon():
    """The lamp over the Hall door, lit at noon for three hundred years."""
    sky(0x7EC0EC, 0xCFE8F4, 30)
    rect(25, 2, 28, 5, 0xFFF6C8); put(24, 3, 0xFFF6C8); put(29, 4, 0xFFF6C8); put(26, 1, 0xFFF6C8); put(27, 6, 0xFFF6C8)
    # The Hall's wall, its courses of stone, and the door.
    rect(0, 9, 22, N - 1, 0x8C8478); rect(0, 9, 22, 9, 0xA69E90)
    for y in range(12, N, 4):
        rect(0, y, 22, y, 0x766E64)
        for x in range((y // 4) % 2 * 3, 23, 6): rect(x, y - 3, x, y - 1, 0x766E64)
    rect(23, 26, N - 1, N - 1, 0x5C8A48); rect(23, 26, N - 1, 26, 0x78A860)
    rect(4, 16, 14, N - 1, 0x4A3220); rect(5, 15, 13, 15, 0x4A3220); rect(6, 14, 12, 14, 0x4A3220)
    rect(9, 15, 9, N - 1, 0x38261A); put(11, 24, 0xC8A040)
    # The bracket and the lamp, burning in full sun.
    rect(17, 12, 20, 12, 0x2A2230); rect(20, 12, 20, 14, 0x2A2230)
    glow(20, 17, 7, 0xFFD060, 0.8)
    rect(19, 15, 21, 15, 0x2A2230); rect(19, 16, 21, 19, 0xF2B030); rect(19, 20, 21, 20, 0x2A2230)
    put(20, 17, 0xFFF6C8); put(20, 18, 0xFFF6C8); put(20, 16, 0xFFE080)

def tally():
    """A tally of five, kept in lamps: four standing, and the stroke across them."""
    sky(0x100E26, 0x2A2046, 30)
    for x, y in [(2, 2), (8, 4), (15, 1), (23, 3), (29, 6), (12, 7), (27, 28), (4, 29)]: put(x, y, 0xB8B0C8)
    rect(0, 27, N - 1, N - 1, 0x1A1630); rect(0, 27, N - 1, 27, 0x2C2444)
    for x in (6, 12, 18, 24): lamp(x, 26, 16, True, True)
    # The fifth stroke: a line of light from low on the left to high on the right.
    for i in range(27):
        x = 2 + i; y = round(23 - i * 0.5)
        glow(x, y, 2, 0xF2B030, 0.35)
    for i in range(27):
        x = 2 + i; y = round(23 - i * 0.5)
        put(x, y, 0xFFE9A0)

PICTURES = {"road": road, "noon": noon, "tally": tally}

def png(px, w, h):
    raw = b"".join(b"\x00" + bytes(v for p in row for v in p) for row in px)
    def chunk(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")

# 1024 square: the picture fills an 832 rounded square in the middle, as macOS icons do.
S, CELL, R = 1024, 26, 184
M = (S - N * CELL) // 2
def inside(x, y):
    lo, hi = M, S - M - 1
    cx = min(max(x, lo + R), hi - R); cy = min(max(y, lo + R), hi - R)
    return lo <= x <= hi and lo <= y <= hi and (x - cx) ** 2 + (y - cy) ** 2 <= R * R
def render(name):
    global g
    g = [[(0, 0, 0)] * N for _ in range(N)]
    PICTURES[name]()
    return [[g[(y - M) // CELL][(x - M) // CELL] + (255,) if inside(x, y) else (0, 0, 0, 0) for x in range(S)] for y in range(S)]

if len(sys.argv) > 2 and sys.argv[1] == "--options":
    sheets = [render(n) for n in PICTURES]
    open(sys.argv[2], "wb").write(png([[p for sh in sheets for p in sh[y][::2]] for y in range(0, S, 2)], S // 2 * len(sheets), S // 2))
    print("Wrote", sys.argv[2], "(left to right:", ", ".join(PICTURES) + ")")
    sys.exit(0)

rows = render(sys.argv[1] if len(sys.argv) > 1 else PICK)
os.makedirs(OUT, exist_ok=True)
big_png = os.path.join(OUT, "icon.png")
open(big_png, "wb").write(png(rows, S, S))

iconset = os.path.join(OUT, "AppIcon.iconset")
shutil.rmtree(iconset, ignore_errors=True); os.makedirs(iconset)
for size in (16, 32, 128, 256, 512):
    for scale in (1, 2):
        px = size * scale
        name = f"icon_{size}x{size}{'@2x' if scale == 2 else ''}.png"
        subprocess.run(["sips", "-z", str(px), str(px), big_png, "--out", os.path.join(iconset, name)], check=True, capture_output=True)
subprocess.run(["iconutil", "-c", "icns", iconset, "-o", os.path.join(OUT, "AppIcon.icns")], check=True)
shutil.rmtree(iconset)
print("Wrote Assets/Icon/icon.png and Assets/Icon/AppIcon.icns")
