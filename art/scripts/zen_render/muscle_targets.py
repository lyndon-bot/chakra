"""Per-muscle placement targets derived from the static layer_*.svg
        silhouettes (improvement pass 1 → pass 2). Positions are world units;
        depth (y scale) derives from width. Regenerate via
        analyze_muscle_layers.py + the generator in git history.
"""

MUSCLE_TARGETS: dict[str, tuple[tuple[float, float, float], tuple[float, float, float]]] = {
    "abductors": ((0.523, 0.0, 6.344), (0.565, 0.339, 0.583)),
    "abs": ((0.0, 0.0, 6.962), (0.564, 0.338, 1.427)),
    "adductors": ((0.262, 0.0, 5.272), (0.283, 0.17, 1.148)),
    "biceps": ((0.92, 0.0, 8.112), (0.985, 0.591, 0.882)),
    "calves": ((0.529, 0.0, 2.596), (0.571, 0.343, 1.051)),
    "chest": ((0.625, 0.0, 8.811), (0.675, 0.405, 0.62)),
    "core": ((0.0, 0.0, 6.982), (1.049, 0.629, 1.447)),
    "deltoids": ((0.827, 0.0, 8.92), (0.893, 0.536, 0.634)),
    "forearms": ((0.98, 0.0, 7.069), (1.332, 0.799, 1.079)),
    "glutes": ((0.523, 0.0, 5.977), (0.565, 0.339, 0.979)),
    "hamstrings": ((0.496, 0.0, 4.246), (0.536, 0.322, 1.563)),
    "hip-flexors": ((0.466, 0.0, 5.043), (0.503, 0.302, 1.54)),
    "neck": ((0.0, 0.0, 9.717), (0.58, 0.348, 0.456)),
    "obliques": ((0.499, 0.0, 7.278), (0.539, 0.323, 1.168)),
    "quadriceps": ((0.56, 0.0, 4.898), (0.605, 0.363, 1.593)),
    "rotator-cuff": ((0.702, 0.0, 8.813), (0.758, 0.455, 0.47)),
    "shins": ((0.529, 0.0, 2.039), (0.571, 0.343, 1.346)),
    "tendons": ((0.561, 0.0, 5.816), (0.606, 0.364, 0.843)),
    "trapezius": ((0.0, 0.0, 9.17), (1.285, 0.771, 1.303)),
    "triceps": ((0.9, 0.0, 8.043), (1.031, 0.619, 0.832)),
    "upper-back": ((0.702, 0.0, 8.054), (0.758, 0.455, 1.29)),
}
