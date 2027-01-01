"""Approved Zen Monkey palette (from assets/avatars/*.svg and lib/theme/zen_tokens.dart).

Values are sRGB hex; converted to linear for Blender shaders.
"""

from __future__ import annotations


def srgb(hex_str: str) -> tuple[float, float, float]:
    h = hex_str.lstrip("#")
    r, g, b = (int(h[i : i + 2], 16) / 255.0 for i in (0, 2, 4))
    return (r, g, b)


def linear(hex_str: str) -> tuple[float, float, float, float]:
    def _c(v: float) -> float:
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4

    r, g, b = srgb(hex_str)
    return (_c(r), _c(g), _c(b), 1.0)


# --- Avatar art (from approved stage SVGs) -----------------------------------
BG_DEEP = "#1E2B28"       # bg gradient start
BG_SOFT = "#35463F"       # bg gradient end
SKY_GLOW = "#6E8A7C"      # radial glow behind figure
HALO_GOLD = "#B8A77D"     # halo / frame stroke
FUR = "#7B6D64"           # monkey fur (gradient top in SVG)
FUR_DEEP = "#5E534D"      # monkey fur (gradient bottom)
FACE_CREAM = "#E9DFCB"    # face mask / inner ear / muzzle
ROBE = "#6D7B72"          # stage-1 robe top
ROBE_DEEP = "#58685E"     # stage-1 robe bottom
INK_DARK = "#3A2E28"      # eyes / mouth strokes
STAR_WARM = "#F6DFA1"     # warm stars
STAR_COOL = "#E6E8D1"     # cool stars
LEAF_GOLD = "#8F7E5A"     # arch leaves
LEAF_GREEN = "#8CA394"    # stage-3 leaves
STEM_DARK = "#24332C"     # stems / line work
LOTUS_PINK = "#D8A8A0"    # blossoms
LOTUS_CREAM = "#E8C9B0"   # blossom centers
ACCENT_SOIL = "#8C8269"   # seedling soil

# Stage-specific robes (read off docs/design/avatar_stage_sheet.png).
STAGE_ROBES = {
    1: ("#5F6E68", "#4A5754"),  # muted blue-teal grey
    2: ("#4E6E5D", "#3C5648"),  # brand green
    3: ("#8A7B4A", "#6E6140"),  # olive ochre
    4: ("#B08D46", "#8F7038"),  # warm gold
    5: ("#C89B44", "#A67F36"),  # deep gold / amber
}

# Stage backgrounds.
STAGE_BG = {
    1: ("#1E2B28", "#2E3D3A", "#5E7A6E"),
    2: ("#1E2E2A", "#2F4439", "#6E8A7C"),
    3: ("#22372E", "#3A5541", "#7C9A7E"),
    4: ("#33291F", "#57452C", "#B8935A"),
    5: ("#16211F", "#26363A", "#C8A45C"),
}
