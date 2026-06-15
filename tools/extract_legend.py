#!/usr/bin/env python3
"""Extract the colored legend swatches from The_World.png.

mapchart.net renders a legend down the left side: a small colored square next to
each nation's label. We scan a vertical strip over those squares, find the
saturated (non-gray, non-white) pixels, cluster them into rows, and print the
average color of each swatch top-to-bottom. The order matches the legend text.

Run:  python3 tools/extract_legend.py
"""
from PIL import Image

SRC = "assets/The_World.png"

# Strip of x columns that cuts through the legend swatches. Tuned for a
# 7030-wide mapchart export; widen if swatches are missed.
X_START, X_END = 880, 1080


def saturated(r, g, b):
    mx, mn = max(r, g, b), min(r, g, b)
    if mx < 40:          # near-black
        return False
    if mx - mn < 35:     # gray / white / faint land
        return False
    return True


def main():
    im = Image.open(SRC).convert("RGB")
    w, h = im.size
    px = im.load()

    rows = []  # (y, (r,g,b))
    for y in range(0, h):
        hits = []
        for x in range(X_START, min(X_END, w), 2):
            r, g, b = px[x, y]
            if saturated(r, g, b):
                hits.append((r, g, b))
        if len(hits) >= 5:  # a real swatch spans many columns
            ar = sum(c[0] for c in hits) // len(hits)
            ag = sum(c[1] for c in hits) // len(hits)
            ab = sum(c[2] for c in hits) // len(hits)
            rows.append((y, (ar, ag, ab)))

    # Cluster consecutive y rows into swatches.
    swatches = []
    cur = []
    last_y = None
    for y, c in rows:
        if last_y is not None and y - last_y > 6:
            swatches.append(cur)
            cur = []
        cur.append((y, c))
        last_y = y
    if cur:
        swatches.append(cur)

    print(f"image {w}x{h}, found {len(swatches)} swatches:\n")
    for i, sw in enumerate(swatches):
        ys = [s[0] for s in sw]
        cr = sum(s[1][0] for s in sw) // len(sw)
        cg = sum(s[1][1] for s in sw) // len(sw)
        cb = sum(s[1][2] for s in sw) // len(sw)
        print(f"{i:2d}  y={ys[0]:4d}-{ys[-1]:4d}  rgb=({cr:3d},{cg:3d},{cb:3d})  #{cr:02x}{cg:02x}{cb:02x}")


if __name__ == "__main__":
    main()
