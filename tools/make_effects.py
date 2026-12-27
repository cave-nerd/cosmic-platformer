#!/usr/bin/env python3
"""Draws the particle sprites in textures/. Each is a strip of 8 frames, 16x16, in greys that the game colours."""
import math
from pathlib import Path
from PIL import Image

SIZE = 16
FRAMES = 8
OUT = Path(__file__).resolve().parent.parent / "textures"


def flame(x, y, t):
    # A teardrop with a wavering tip that burns down.
    grow = 1.0 - 0.75 * t
    up = (13.0 - y) / (12.0 * grow)
    if not -0.15 <= up <= 1.0:
        return 0.0
    sway = math.sin(t * 9.0 + up * 3.0) * 2.0 * up
    half = 5.0 * grow * math.sqrt(max(up + 0.15, 0.0)) * (1.0 - up) * 1.9
    return 1.25 - abs(x - 7.5 - sway) / half if half > 0.3 else 0.0


def petal(x, y, t):
    # Turns over as it falls.
    angle = math.pi / 2 + t * math.tau
    dx, dy = x - 7.5, y - 7.5
    along = dx * math.cos(angle) + dy * math.sin(angle)
    across = (dy * math.cos(angle) - dx * math.sin(angle)) / (0.45 + 0.55 * abs(math.cos(t * math.tau)))
    half = 3.2 * math.sqrt(max(1.0 - (along / 6.0) ** 2, 0.0)) * (0.7 + along / 20.0)
    return 1.3 - abs(across) / half if half > 0.3 else 0.0


def spark(x, y, t):
    reach = 5.5 * (1.0 - 0.8 * t)
    dist = math.hypot(x - 7.5, y - 7.5)
    return 1.6 - dist / reach * 1.4


def star(x, y, t):
    # Four points that open and close.
    reach = 7.5 * math.sin(math.pi * (0.12 + 0.8 * t))
    dx, dy = abs(x - 7.5), abs(y - 7.5)
    return 1.5 - (math.sqrt(dx) + math.sqrt(dy)) ** 2 / max(reach, 0.5)


for kind in (flame, petal, spark, star):
    strip = Image.new("RGBA", (SIZE * FRAMES, SIZE))
    for frame in range(FRAMES):
        for y in range(SIZE):
            for x in range(SIZE):
                level = kind(x, y, frame / (FRAMES - 1.0))
                if level > 0.25:
                    grey = 255 if level > 0.85 else 205 if level > 0.55 else 140
                    strip.putpixel((frame * SIZE + x, y), (grey, grey, grey, 255))
    strip.save(OUT / f"effect_{kind.__name__}.png")
