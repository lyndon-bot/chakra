#!/usr/bin/env python3
"""Composite rendered passes into review previews and a 5-up stage sheet.

Usage: python3 art/scripts/compose_sheet.py [renders_root] [out_dir]
"""

from __future__ import annotations

import os
import sys

from PIL import Image, ImageDraw

RENDERS = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "renders")
)


def composite(stage: int, renders: str, out_dir: str) -> str:
    d = os.path.join(renders, f"stage_{stage}")
    base = Image.open(os.path.join(d, "scene.png")).convert("RGBA")
    base.alpha_composite(Image.open(os.path.join(d, "figure.png")).convert("RGBA"))
    base.alpha_composite(Image.open(os.path.join(d, "front.png")).convert("RGBA"))
    out = os.path.join(out_dir, f"stage_{stage}_composite.png")
    base.save(out)
    return out


def sheet(stages: list[int], renders: str, out_dir: str) -> str:
    cards = [Image.open(composite(s, renders, out_dir)).convert("RGB") for s in stages]
    w, h = cards[0].size
    scale = 0.62
    tw, th = int(w * scale), int(h * scale)
    cards = [c.resize((tw, th), Image.LANCZOS) for c in cards]
    pad = 28
    cols, rows = 3, 2
    W = cols * tw + (cols + 1) * pad
    H = rows * th + (rows + 1) * pad
    canvas = Image.new("RGB", (W, H), (247, 243, 234))
    for i, card in enumerate(cards):
        x = pad + (i % cols) * (tw + pad)
        y = pad + (i // cols) * (th + pad)
        canvas.paste(card, (x, y))
    out = os.path.join(out_dir, "stage_sheet_3d.png")
    canvas.save(out)
    return out


if __name__ == "__main__":
    renders = sys.argv[1] if len(sys.argv) > 1 else RENDERS
    out_dir = sys.argv[2] if len(sys.argv) > 2 else os.path.join(renders, "review")
    os.makedirs(out_dir, exist_ok=True)
    stages = sorted(
        int(d.split("_")[1])
        for d in os.listdir(renders)
        if d.startswith("stage_") and os.path.isdir(os.path.join(renders, d))
    )
    print(sheet(stages, renders, out_dir))
