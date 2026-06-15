#!/usr/bin/env python3
"""Downscale scenario maps so they fit within the GPU's max texture size.

The Raspberry Pi's V3D GPU can't upload textures larger than ~4096px on a side,
which is why the full 7030px maps showed up black in-game. We shrink the long
side to <= MAX_SIDE using NEAREST resampling so the flat faction colours stay
exact (important for pixel-colour nation lookup). Originals are kept in
assets/full/.
"""
import os
from PIL import Image

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(BASE, "assets")
FULL = os.path.join(ASSETS, "full")
MAX_SIDE = 4096
MAPS = ["Bad_Beginning.png", "Good_Ending.png", "The_World.png"]

os.makedirs(FULL, exist_ok=True)
for name in MAPS:
    src = os.path.join(ASSETS, name)
    if not os.path.exists(src):
        continue
    im = Image.open(src)
    w, h = im.size
    if max(w, h) <= MAX_SIDE:
        print(f"{name}: {w}x{h} already within limit, skipping")
        continue
    # Preserve the untouched original once.
    backup = os.path.join(FULL, name)
    if not os.path.exists(backup):
        im.save(backup)
    scale = MAX_SIDE / max(w, h)
    new = (round(w * scale), round(h * scale))
    im.resize(new, Image.NEAREST).save(src)
    print(f"{name}: {w}x{h} -> {new[0]}x{new[1]}  (original kept in assets/full/)")
