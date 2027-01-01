#!/usr/bin/env python3
"""F-036 packaging helper: pack idle-frame PNG masters as app WebP frames.

The Blender flipbook masters remain lossless PNG under
art/renders/stage_N/figure_idle/. The Flutter app ships compact RGBA WebP
frames under assets/avatars/idle/stage_N/ to keep the APK footprint down.

Usage (from repository root):
    python3 art/scripts/pack_idle_webp.py [quality]
"""
from __future__ import annotations

import shutil
import sys
from pathlib import Path

from PIL import Image

QUALITY = int(sys.argv[1]) if len(sys.argv) > 1 else 92
ROOT = Path(__file__).resolve().parents[2]
MASTERS = ROOT / "art" / "renders"
ASSETS = ROOT / "assets" / "avatars" / "idle"


def main() -> None:
    total_png = total_webp = 0
    for stage in range(1, 6):
        src = MASTERS / f"stage_{stage}" / "figure_idle"
        dst = ASSETS / f"stage_{stage}"
        dst.mkdir(parents=True, exist_ok=True)
        for png in sorted(src.glob("f*.png")):
            im = Image.open(png)
            if im.mode != "RGBA":
                im = im.convert("RGBA")
            out = dst / f"{png.stem}.webp"
            im.save(out, "WEBP", quality=QUALITY, method=6)
            total_png += png.stat().st_size
            total_webp += out.stat().st_size
        manifest = src / "manifest.json"
        if manifest.exists():
            shutil.copy2(manifest, dst / "manifest.json")
    print(
        f"packed {total_png} PNG bytes -> {total_webp} WebP bytes "
        f"(quality {QUALITY}); masters remain in art/renders"
    )


if __name__ == "__main__":
    main()
