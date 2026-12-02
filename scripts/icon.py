#!/usr/bin/env python3
"""Draws the game's icon and builds Assets/Icon/AppIcon.icns from it.

  scripts/icon.py

The picture is a 32 by 32 pixel grid drawn below: a runner making for the zone line with a train
of orcs behind. No dependencies beyond Python and the macOS tools sips and iconutil.
"""
import os, struct, subprocess, zlib, shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Assets", "Icon")
N = 32

def rgb(h): return ((h >> 16) & 255, (h >> 8) & 255, h & 255)
def mix(a, b, t): return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))

g = [[(0, 0, 0)] * N for _ in range(N)]
def put(x, y, c):
    if 0 <= x < N and 0 <= y < N: g[y][x] = rgb(c) if isinstance(c, int) else c
def rect(x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): put(x, y, c)
def stamp(rows, x, y, pal):
    for dy, row in enumerate(rows):
        for dx, ch in enumerate(row):
            if ch != ".": put(x + dx, y + dy, pal[ch])

# Sky at dusk, a few stars, hills, and the ground.
for y in range(N):
    for x in range(N): put(x, y, mix(rgb(0x1B1638), rgb(0x6A3A5E), min(1, y / 22)))
for x, y in [(3, 3), (9, 6), (14, 2), (6, 10), (17, 8), (11, 12), (1, 14), (19, 4)]: put(x, y, 0xE8E0C0)
for x in range(N):
    h = 22 - (1 if x % 11 in (4, 5, 6) else 0)
    rect(x, h, x, 22, 0x2E2440)
rect(0, 23, N - 1, N - 1, 0x2F4A2C)
rect(0, 23, N - 1, 23, 0x4C7040)
for x in range(0, N, 3): put(x + (1 if x % 2 else 0), 26 + x % 4, 0x3C5C34)
# The path to the zone line.
rect(0, 25, 21, 26, 0x6E5A3C)
for x in range(1, 21, 4): put(x, 25, 0x8A7450)

# The zone line: a stone arch with light pouring through it.
rect(20, 6, 30, 26, 0x5A5A66)
rect(20, 6, 30, 6, 0x8A8A98); rect(20, 6, 20, 26, 0x7A7A88)
for y in range(8, 27, 3):
    for x in (21, 29): put(x, y, 0x44444E)
for y in range(9, 27):
    for x in range(22, 29):
        d = abs(x - 25) / 3.5
        put(x, y, mix(rgb(0xFFF6C8), rgb(0xF2B030), min(1, d * 0.8 + (y - 9) / 60)))
for x, y in [(22, 9), (28, 9), (22, 10), (28, 10)]: put(x, y, 0x5A5A66)   # round the top of the opening
put(20, 5, 0x5A5A66); put(30, 5, 0x5A5A66); rect(23, 4, 27, 5, 0x6A6A78); put(25, 3, 0xF2B030)
# Light spilling onto the path.
for i, x in enumerate(range(21, 15, -1)): rect(x, 25, x, 26, mix(rgb(0xF2C860), rgb(0x6E5A3C), i / 6))

# The runner, arms up, a step from safety.
runner = ["..hh.", ".hss.", "a.ss.", ".bbba", ".bbb.", ".bbb.", "l..l.", "l...l"]
stamp(runner, 14, 17, {"h": 0x7A4A20, "s": 0xF0C8A0, "b": 0x3C78D8, "a": 0xF0C8A0, "l": 0x3A2A1A})
put(13, 20, 0xC8C8D8); put(12, 19, 0xC8C8D8)      # a sword, forgotten in one hand

# The train: orcs, and something bigger at the back.
orc = [".gg.", "grgr", "gggg", "mmmm", "mmmm", "g..g"]
pal = {"g": 0x5E8C4A, "r": 0xFF4030, "m": 0x6A4A2A}
stamp(orc, 8, 19, pal)
stamp(orc, 3, 19, {**pal, "g": 0x4F7D3C})
big = ["..gggg", ".grggr", ".ggggg", "ggmmmm", "g.mmmm", "..mmmm", "..g..g", "..g..g"]
stamp(big, -3, 16, {**pal, "g": 0x8A6A4A, "m": 0x5A3A2A})
for x, y in [(12, 23), (7, 23), (1, 22)]: put(x, y, 0x9A8A6A)   # dust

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
rows = []
for y in range(S):
    row = []
    for x in range(S):
        if inside(x, y):
            row.append(g[(y - M) // CELL][(x - M) // CELL] + (255,))
        else: row.append((0, 0, 0, 0))
    rows.append(row)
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
