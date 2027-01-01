# Phase 16 — v1.4.1 Animation Smoothness Hotfix

**Date:** 2027-01-01 (America/Mexico_City)
**Owner direction:** “the animations flicker and are not smooth fix this and deploy hotfix.”
**Approval:** D-75 — owner-directed v1.4.1 production hotfix.
**Status:** **published** as the stable production hotfix
[v1.4.1](https://github.com/lyndon-bot/chakra/releases/tag/v1.4.1) on 2027-01-01.

## Root cause and fix

Every `ZenFrameAnimation` and ambient layer passed the current frame as the
`Image` widget's key. A new key each 1/12–1/40 s remounted `ImageState`, so
`gaplessPlayback` could not retain the outgoing frame while the next image
decoded. On real playback this produced empty/alternating frames and visible
flicker, especially in the T6 launch reveal, ambient layers, loading shimmer,
and tab wipe.

The hotfix:

- Keeps one stable `Image` widget/element mounted per animation package and
  swaps only its `ImageProvider`, so `gaplessPlayback` actually retains the
  outgoing frame until the incoming frame decodes.
- Prefetches the next four frames into the image cache ahead of playback for
  both the shared frame player and ambient layers; prefetch is skipped under
  reduced motion.
- Preserves the established `zen-animation-<package>-<frame>` keys on a
  zero-size marker so existing tests/tooling can still observe frames, while
  the visible `Image` uses a stable `zen-animation-image-<package>` key.
- Stops building/prefetching the ambient subtree while `TickerMode` is muted
  (covered route or the app launch overlay), so the launch reveal cannot
  compete with ambient decode work.
- Adds regression tests asserting the visible `Image` element remains the same
  across frame swaps (with a changing provider/gapless playback), and that
  ambient layers are omitted while muted.

## Release identity

| Field | Value |
|---|---|
| Version/build | `1.4.1+20` (`versionName 1.4.1`, `versionCode 20`) |
| Tag / release commit | `v1.4.1` → `08be5c9e4db1231607d8843195de1cd2994d0879` |
| Fix commit | `a3eaac885e80ae258c65cdba2332940e07004d96` |
| Release-prep commit | `70b7a5528397a5feb5e92a14610310bf3ca005c8` |
| Production workflow | [run 53212701794](https://github.com/lyndon-bot/chakra/actions/runs/53212701794) — completed success |
| Release page | <https://github.com/lyndon-bot/chakra/releases/tag/v1.4.1> |
| APK asset | `zen-monkey-production-v1.4.1.apk` — **140,973,455 bytes** |
| APK SHA-256 | `595ed3f490adb0d309cefc992ea7d7fa6eb9993a6ed555ac6a14cbe5f9d491be` |
| Checksum asset | `SHA256SUMS-v1.4.1.txt` (99 bytes) |
| Production certificate SHA-256 | `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0` |
| Published | 2027-01-01T23:05:17Z |

The published release includes the v1.4.0 T6 launch/ambient/shimmer/wipe/sound
extension and the 2D SVG body-map baseline; no schema, account, permission,
network, or local-data changes were introduced in v1.4.1.

## Verification

- **Local gates:** analyzer clean; full suite **1015/1015** passed, including
  the two new flicker regression tests.
- **Local production-signed candidate:** 140,973,455 bytes, SHA-256
  `75ea62b0d6d777784fb410d5d0ed4a757c2685bb3d535011aec1561bd7b90f96`;
  production certificate matched; zero `INTERNET`.
- **Published artifact (downloaded and re-audited):**
  - `SHA256SUMS-v1.4.1.txt` verified with `sha256sum -c` → OK.
  - `apksigner` production certificate SHA-256 `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0`.
  - `aapt dump permissions` contains **no `android.permission.INTERNET`**.
  - `versionName='1.4.1'`, `versionCode='20'`, package `com.lyndonbot.zen_monkey`.
  - T6 assets present: 264 T6 frames (launch 36, ambient 48/72/72, shimmer 24,
    wipe 12), six T6 manifests, nine WAVs and the sound manifest; 394 animation
    frames total including T5. `starter_profile.json` present; no private
    `review_profile.json`/`Workout.pdf`.
  - GitHub release notes contain the v1.4.1 animation-smoothness section and the
    included v1.4.0 T6/body-map content; release is published (not draft/pre).
- **CI:** `CI` on main `08be5c9e` completed success.
- **Owner production data:** the owner API 34 emulator/data was not installed,
  cleared, or modified by this hotfix step.

## Carried follow-ups (not waived)

Independent Tester review of T5/T6 motion, audible sound playback, Android
silent-mode/media-volume confirmation, and real-device performance/smoothness
remain manual follow-ups, as do the existing P1.8 legal/credits/ES, F-028
legal/copy, B-012, physical F-031, P1.6 branch protection, and P5.3 gates.
