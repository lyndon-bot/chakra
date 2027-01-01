#!/usr/bin/env python3
"""Synthesize the Zen Monkey interaction sound library.

Short, soft, offline-bundled WAV effects (22050 Hz mono 16-bit) with a
singing-bowl voice for the chakra reward. No external samples; everything is
generated from oscillators/noise here, so the set is re-creatable and
license-clean (P-001/P-002 safe).

Output: art/renders/sound/*.wav + manifest.json
"""

from __future__ import annotations

import json
import os
import wave

import numpy as np

SR = 22050
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "renders", "sound"))


def t_axis(seconds: float) -> np.ndarray:
    return np.arange(int(SR * seconds)) / SR


def env_exp(n: int, decay: float, attack: float = 0.004) -> np.ndarray:
    t = np.arange(n) / SR
    a = np.minimum(1.0, t / max(attack, 1e-6))
    return a * np.exp(-t * decay)


def sine(freq, t) -> np.ndarray:
    return np.sin(2 * np.pi * np.asarray(freq) * t)


def apply_fades(x: np.ndarray, fade_ms: float = 8.0) -> np.ndarray:
    k = int(SR * fade_ms / 1000.0)
    if 2 * k >= len(x):
        return x
    ramp = np.linspace(0.0, 1.0, k)
    x[:k] *= ramp
    x[-k:] *= ramp[::-1]
    return x


def lowpass(x: np.ndarray, alpha) -> np.ndarray:
    """One-pole lowpass; alpha may be scalar or per-sample array."""
    out = np.empty_like(x)
    acc = 0.0
    if np.isscalar(alpha):
        for i in range(len(x)):
            acc += alpha * (x[i] - acc)
            out[i] = acc
    else:
        for i in range(len(x)):
            acc += alpha[i] * (x[i] - acc)
            out[i] = acc
    return out


def normalize(x: np.ndarray, peak: float = 0.85) -> np.ndarray:
    m = np.max(np.abs(x)) or 1.0
    return x * (peak / m)


def write_wav(name: str, x: np.ndarray) -> str:
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    x = apply_fades(normalize(x))
    pcm = (np.clip(x, -1.0, 1.0) * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    return path


# --- Sound designs -------------------------------------------------------------

def tap_soft() -> np.ndarray:
    """80 ms soft wooden knock for button presses."""
    t = t_axis(0.08)
    body = sine(np.linspace(185, 95, len(t)), t) * env_exp(len(t), decay=42)
    click = np.random.default_rng(3).normal(0, 1, len(t)) * env_exp(len(t), decay=160, attack=0.001)
    return body * 0.7 + lowpass(click, 0.25) * 0.25


def toggle(direction: str) -> np.ndarray:
    """70 ms soft pluck; up for on, down for off."""
    f0, f1 = (523.25, 659.26) if direction == "on" else (659.26, 523.25)
    t = t_axis(0.07)
    freq = np.linspace(f0, f1, len(t))
    return sine(freq, t) * env_exp(len(t), decay=30) * 0.8


def tab_swipe() -> np.ndarray:
    """140 ms airy swish for tab switches."""
    t = t_axis(0.14)
    noise = np.random.default_rng(5).normal(0, 1, len(t))
    sweep = lowpass(noise, np.linspace(0.35, 0.06, len(t)))
    env = np.sin(np.pi * t / t[-1]) ** 0.7
    return sweep * env * 0.7


def card_open() -> np.ndarray:
    """200 ms paper flutter for card reveals/loading cards."""
    t = t_axis(0.2)
    noise = np.random.default_rng(7).normal(0, 1, len(t))
    flutter = 0.6 + 0.4 * np.sin(2 * np.pi * 33 * t)
    env = env_exp(len(t), decay=9)
    return lowpass(noise * flutter, 0.3) * env * 0.8


def data_add() -> np.ndarray:
    """450 ms gentle two-note chime for logged entries."""
    t = t_axis(0.45)
    n1 = sine(659.26, t) * env_exp(len(t), decay=7)
    t2 = np.maximum(0.0, t - 0.09)
    n2 = sine(987.77, t2) * env_exp(len(t), decay=8) * (t2 > 0)
    return n1 * 0.7 + n2 * 0.55


def chakra_reward() -> np.ndarray:
    """1000 ms singing-bowl strike for the chakra point (Zen Coin) event."""
    t = t_axis(1.0)
    base = 432.0
    voice = (
        sine(base, t) * env_exp(len(t), decay=2.6, attack=0.03) * 0.85
        + sine(base * 2.76, t) * env_exp(len(t), decay=4.2, attack=0.02) * 0.30
        + sine(base * 5.40, t) * env_exp(len(t), decay=6.5, attack=0.01) * 0.12
    )
    shimmer = 1.0 + 0.012 * np.sin(2 * np.pi * 5.2 * t)
    return voice * shimmer


def loading_pad() -> np.ndarray:
    """4000 ms loopable low breath pad for the loading screen (quiet)."""
    t = t_axis(4.0)
    noise = np.random.default_rng(9).normal(0, 1, len(t))
    pad = lowpass(noise, 0.04)
    # Loop-safe envelope: sin^2 over the full cycle.
    env = np.sin(np.pi * t / t[-1]) ** 2
    return pad * env * 0.5


def error_soft() -> np.ndarray:
    """220 ms low muted thud for gentle validation feedback."""
    t = t_axis(0.22)
    body = sine(np.linspace(110, 68, len(t)), t) * env_exp(len(t), decay=14)
    return lowpass(body, 0.5) * 0.7


DESIGNS = {
    "tap_soft.wav": tap_soft,
    "toggle_on.wav": lambda: toggle("on"),
    "toggle_off.wav": lambda: toggle("off"),
    "tab_swipe.wav": tab_swipe,
    "card_open.wav": card_open,
    "data_add.wav": data_add,
    "chakra_reward.wav": chakra_reward,
    "loading_pad.wav": loading_pad,
    "error_soft.wav": error_soft,
}

EVENT_MAP = {
    "tap_soft.wav": {
        "events": ["button_press", "primary_cta", "card_tap"],
        "gain": 0.8, "max_per_second": 6,
        "notes": "80 ms wooden knock; pairs with the 100 ms press scale",
    },
    "toggle_on.wav": {"events": ["toggle_enable"], "gain": 0.7, "max_per_second": 4},
    "toggle_off.wav": {"events": ["toggle_disable"], "gain": 0.7, "max_per_second": 4},
    "tab_swipe.wav": {
        "events": ["tab_switch", "page_swipe"],
        "gain": 0.55, "max_per_second": 2,
        "notes": "plays once during the 300 ms tab crossfade",
    },
    "card_open.wav": {"events": ["card_expand", "sheet_open"], "gain": 0.55, "max_per_second": 3},
    "data_add.wav": {
        "events": ["workout_logged", "meal_logged", "water_logged", "sleep_logged"],
        "gain": 0.75, "max_per_second": 1,
        "notes": "plays with anim/burst overlay",
    },
    "chakra_reward.wav": {
        "events": ["zen_coin_granted", "chakra_point_generated"],
        "gain": 0.8, "max_per_second": 1,
        "notes": "singing-bowl voice; plays with anim/chakra/ignite",
    },
    "loading_pad.wav": {
        "events": ["loading_loop"],
        "gain": 0.35, "loop": True,
        "notes": "loopable; stop on content ready; never autoplay on app open",
    },
    "error_soft.wav": {"events": ["form_invalid", "action_unavailable"], "gain": 0.6, "max_per_second": 2},
}


def main() -> None:
    written = {}
    for name, fn in DESIGNS.items():
        path = write_wav(name, fn())
        written[name] = {
            "file": name,
            "bytes": os.path.getsize(path),
            "sample_rate": SR,
            "channels": 1,
            "format": "pcm_s16le",
        }
    manifest = {
        "library": "zen-monkey-interaction-sounds",
        "version": 1,
        "offline": True,
        "license": "generated in-repo; no third-party samples",
        "sounds": written,
        "event_map": EVENT_MAP,
        "playback_rules": {
            "respect_silent_mode": True,
            "respect_media_volume": True,
            "reduced_motion_pairs": "when disableAnimations is set, keep sounds but cap gain at 0.5 and disable the loading pad",
            "never_autoplay_on_launch": True,
        },
    }
    with open(os.path.join(OUT, "manifest.json"), "w") as fh:
        json.dump(manifest, fh, indent=2)
    total = sum(s["bytes"] for s in written.values())
    print(f"WROTE {len(written)} sounds, {total//1024} KB total")


main()
