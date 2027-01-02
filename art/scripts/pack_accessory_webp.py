#!/usr/bin/env python3
"""Pack the 3D accessory PNG masters as app WebP layers.

The neutral master layers are desaturated so Flutter can tint them
deterministically with the seeded accessory color while preserving the 3D
shading. PNG masters remain under art/renders/accessories/.

Usage (from repository root):
    python3 art/scripts/pack_accessory_webp.py [quality]
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

QUALITY = int(sys.argv[1]) if len(sys.argv) > 1 else 92
ROOT = Path(__file__).resolve().parents[2]
MASTERS = ROOT / "art" / "renders" / "accessories"
ASSETS = ROOT / "assets" / "avatars" / "3d" / "accessories"


def main() -> None:
    ASSETS.mkdir(parents=True, exist_ok=True)
    total_png = total_webp = count = 0
    for png in sorted(MASTERS.glob("*.png")):
        im = Image.open(png).convert("RGBA")
        rgb = im.convert("RGB").convert("L").convert("RGB")
        gray = Image.merge("RGBA", (*rgb.split(), im.getchannel("A")))
        out = ASSETS / f"{png.stem}.webp"
        gray.save(out, "WEBP", quality=QUALITY, method=6)
        total_png += png.stat().st_size
        total_webp += out.stat().st_size
        count += 1
    print(
        f"packed {count} layers: {total_png} PNG bytes -> {total_webp} WebP bytes "
        f"(quality {QUALITY}); masters remain in art/renders/accessories"
    )


if __name__ == "__main__":
    main()
