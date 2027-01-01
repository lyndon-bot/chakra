#!/usr/bin/env python3
"""Compare static layer_*.svg silhouettes with the rendered 3D masks.

Both live on the same canvas (587×1137 front / 596×1133 back, y-down px).
Outputs a per-group adjustment table: centroid and bbox deltas in scene units
(1 unit = 100 px, z-up), to feed body.py muscle bulge refinements.
"""

from __future__ import annotations

import json
import os
import re
import sys

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
STATIC = os.path.join(ROOT, "assets", "taxonomy")
MASKS = os.path.join(ROOT, "art", "renders", "atlas", "masks")

GROUPS = [
    "abs", "adductors", "biceps", "chest", "core", "deltoids", "forearms",
    "hip-flexors", "neck", "obliques", "quadriceps", "shins", "tendons",
    "abductors", "calves", "glutes", "hamstrings", "rotator-cuff",
    "trapezius", "triceps", "upper-back",
]

CMD_RE = re.compile(r"([MLCQSTVHZAmlcqstvhza])([^MLCQSTVHZAmlcqstvhza]*)")
NUM_RE = re.compile(r"-?\d*\.?\d+")


def svg_points(path_data: str) -> list[tuple[float, float]]:
    """Collect absolute (x,y) vertices/control points from path data."""
    pts: list[tuple[float, float]] = []
    cx = cy = 0.0
    for cmd, args in CMD_RE.findall(path_data):
        nums = [float(n) for n in NUM_RE.findall(args)]
        rel = cmd.islower()
        c = cmd.upper()
        if c == "Z":
            continue
        if c == "H":
            for n in nums:
                cx = cx + n if rel else n
                pts.append((cx, cy))
            continue
        if c == "V":
            for n in nums:
                cy = cy + n if rel else n
                pts.append((cx, cy))
            continue
        step = {"M": 2, "L": 2, "T": 2, "Q": 4, "S": 4, "C": 6, "A": 7}[c]
        for i in range(0, len(nums) - step + 1, step):
            x, y = nums[i + step - 2], nums[i + step - 1]
            if rel:
                x, y = cx + x, cy + y
            pts.append((x, y))
            if c in ("M", "L", "T"):
                cx, cy = x, y
            elif c in ("Q", "S"):
                cx, cy = x, y
            elif c == "C":
                cx, cy = x, y
            elif c == "A":
                cx, cy = x, y
    return pts


def metrics_px(pts: list[tuple[float, float]]) -> dict | None:
    if not pts:
        return None
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    return {
        "cx": sum(xs) / len(xs),
        "cy": sum(ys) / len(ys),
        "x0": min(xs), "y0": min(ys),
        "x1": max(xs), "y1": max(ys),
        "w": max(xs) - min(xs), "h": max(ys) - min(ys),
    }


def mask_metrics(path: str) -> dict | None:
    im = Image.open(path).convert("RGBA")
    a = im.split()[3]
    bbox = a.getbbox()
    if bbox is None:
        return None
    hist = a.histogram()
    total = sum(i * n for i, n in enumerate(hist))
    if total == 0:
        return None
    px = a.load()
    w, h = a.size
    sx = sy = 0.0
    for yy in range(h):
        for xx in range(w):
            v = px[xx, yy]
            sx += xx * v
            sy += yy * v
    return {
        "cx": sx / total, "cy": sy / total,
        "x0": bbox[0], "y0": bbox[1],
        "x1": bbox[2], "y1": bbox[3],
        "w": bbox[2] - bbox[0], "h": bbox[3] - bbox[1],
    }


def main() -> None:
    report = {}
    for g in GROUPS:
        svg_path = os.path.join(STATIC, f"layer_{g}.svg")
        png_path = os.path.join(MASKS, f"{g}.png")
        if not os.path.exists(svg_path) or not os.path.exists(png_path):
            continue
        text = open(svg_path).read()
        vb = re.search(r'viewBox="0 0 (\d+) (\d+)"', text)
        vw, vh = (int(vb.group(1)), int(vb.group(2))) if vb else (587, 1137)
        tags = re.findall(r"<path\b[^>]*>", text)
        paths = []
        for tag in tags:
            m = re.search(r'\sd="([^"]+)"', tag)
            if m:
                paths.append(m.group(1))
        pts: list[tuple[float, float]] = []
        for d in paths:
            pts.extend(svg_points(d))
        sm = metrics_px(pts)
        rm = mask_metrics(png_path)
        if not sm or not rm:
            report[g] = {"error": "no geometry"}
            continue
        # Normalise to the mask canvas if viewBox differs.
        sx = rm.get("canvas_w", vw) or vw
        entry = {
            "svg": sm, "render": rm,
            "d_centroid_px": (rm["cx"] - sm["cx"], rm["cy"] - sm["cy"]),
            "d_size_px": (rm["w"] - sm["w"], rm["h"] - sm["h"]),
        }
        report[g] = entry

    print(f"{'group':14s} {'svg_cx,cy':>16s} {'ren_cx,cy':>16s} {'dxy(px)':>14s} {'svg_w×h':>12s} {'ren_w×h':>12s}")
    for g, e in report.items():
        if "error" in e:
            print(f"{g:14s} {e['error']}")
            continue
        s, r = e["svg"], e["render"]
        print(
            f"{g:14s} ({s['cx']:6.1f},{s['cy']:6.1f}) "
            f"({r['cx']:6.1f},{r['cy']:6.1f}) "
            f"({e['d_centroid_px'][0]:+6.1f},{e['d_centroid_px'][1]:+6.1f}) "
            f"{s['w']:5.0f}×{s['h']:<6.0f} {r['w']:5.0f}×{r['h']:<6.0f}"
        )
    out = os.path.join(ROOT, "art", "renders", "atlas", "improvement_pass1.json")
    json.dump(report, open(out, "w"), indent=1)
    print("wrote", out)


if __name__ == "__main__":
    main()
