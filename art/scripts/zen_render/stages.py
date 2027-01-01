"""Per-stage Fivefold Garden configuration."""

from __future__ import annotations

from dataclasses import dataclass, field

from . import palette


@dataclass(frozen=True)
class StageConfig:
    number: int
    name: str
    bg_bottom: str
    bg_top: str
    glow: str
    glow_strength: float
    robe: str
    robe_deep: str
    sash: str
    eyes: str  # closed | half | open
    stars: int
    arch_leaves: int
    leaf_colors: list[str]
    halo_rings: int
    moon: bool = False
    mandala: bool = False
    lotus_scale: float = 0.6
    lotus_color: str = palette.LOTUS_PINK
    lotus_center: str = palette.LOTUS_CREAM
    seedling: bool = False
    blossoms: int = 0
    exposure: float = 0.0
    key_energy: float = 420.0
    key_color: str = "#FFF3E0"
    fill_color: str = "#D8E4DC"


STAGES: dict[int, StageConfig] = {
    1: StageConfig(
        number=1, name="Still Seed",
        bg_bottom=palette.STAGE_BG[1][0], bg_top=palette.STAGE_BG[1][1],
        glow=palette.STAGE_BG[1][2], glow_strength=0.45,
        robe=palette.STAGE_ROBES[1][0], robe_deep=palette.STAGE_ROBES[1][1],
        sash="#93A79B", eyes="closed", stars=26, arch_leaves=5,
        leaf_colors=[palette.LEAF_GOLD, "#A08E62"], halo_rings=0,
        lotus_scale=0.78, lotus_color="#D8DCC8", lotus_center="#F6DFA1", seedling=True, blossoms=0, exposure=-0.15,
        key_energy=330.0, key_color="#F2E8D8",
    ),
    2: StageConfig(
        number=2, name="First Breath",
        bg_bottom=palette.STAGE_BG[2][0], bg_top=palette.STAGE_BG[2][1],
        glow=palette.STAGE_BG[2][2], glow_strength=0.5,
        robe=palette.STAGE_ROBES[2][0], robe_deep=palette.STAGE_ROBES[2][1],
        sash="#A9BFAC", eyes="half", stars=30, arch_leaves=9,
        leaf_colors=[palette.LEAF_GOLD, palette.LEAF_GREEN], halo_rings=1,
        moon=True, lotus_scale=0.85, seedling=True, blossoms=2,
        key_energy=380.0,
    ),
    3: StageConfig(
        number=3, name="Rooted Balance",
        bg_bottom=palette.STAGE_BG[3][0], bg_top=palette.STAGE_BG[3][1],
        glow=palette.STAGE_BG[3][2], glow_strength=0.55,
        robe=palette.STAGE_ROBES[3][0], robe_deep=palette.STAGE_ROBES[3][1],
        sash="#C9B87A", eyes="open", stars=22, arch_leaves=14,
        leaf_colors=[palette.LEAF_GREEN, "#A8B87E", palette.LEAF_GOLD],
        halo_rings=2, lotus_scale=0.95, blossoms=3, exposure=0.1,
        key_energy=430.0, key_color="#FFF6E2",
    ),
    4: StageConfig(
        number=4, name="Clear Radiance",
        bg_bottom=palette.STAGE_BG[4][0], bg_top=palette.STAGE_BG[4][1],
        glow=palette.STAGE_BG[4][2], glow_strength=0.65,
        robe=palette.STAGE_ROBES[4][0], robe_deep=palette.STAGE_ROBES[4][1],
        sash="#EAD9A8", eyes="open", stars=18, arch_leaves=16,
        leaf_colors=["#C8A45C", "#A8894A", palette.LEAF_GOLD],
        halo_rings=2, lotus_scale=1.1, lotus_color="#E0A860",
        lotus_center="#F2CE7E", blossoms=5, exposure=0.25,
        key_energy=520.0, key_color="#FFE9C4", fill_color="#E8D0B0",
    ),
    5: StageConfig(
        number=5, name="Zen Bloom",
        bg_bottom=palette.STAGE_BG[5][0], bg_top=palette.STAGE_BG[5][1],
        glow=palette.STAGE_BG[5][2], glow_strength=0.7,
        robe=palette.STAGE_ROBES[5][0], robe_deep=palette.STAGE_ROBES[5][1],
        sash="#F0DFAE", eyes="open", stars=60, arch_leaves=10,
        leaf_colors=[palette.LEAF_GOLD, "#C8A45C"], halo_rings=2,
        mandala=True, lotus_scale=1.25, lotus_color="#D8A24E",
        lotus_center="#F6DFA1", blossoms=4, exposure=0.1,
        key_energy=480.0, key_color="#FFF0D4",
    ),
}
