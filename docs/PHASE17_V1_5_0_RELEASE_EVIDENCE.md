# Phase 17 — v1.5.0 Navigation Rework Production Release

**Date:** 2027-01-01 (America/Mexico_City; published 2027-01-02T00:26:45Z UTC)
**Owner direction:** “make next production release.”
**Approval:** D-77 — owner-authorized v1.5.0 production release of D-76 navigation/tab rework.
**Status:** **published** as stable production release
[v1.5.0](https://github.com/lyndon-bot/chakra/releases/tag/v1.5.0) on 2027-01-01.

## Release identity

| Field | Value |
|---|---|
| Version/build | `1.5.0+21` (`versionName 1.5.0`, `versionCode 21`) |
| Tag / merge commit | `v1.5.0` → `4e756bfde73469af91ec03d2fa7708533ca2c4e0` |
| Release-prep commit | `72375f214742ef20b583f0d4b5e9b842bd276124` |
| Feature commits | `a514ea2ac717a17cea8310c2bf515d701e4b3464` (navigation), `1fa20b3385dc5c7fe1b9b429229cf0bdfaed517c` (research/evidence) |
| Production workflow | [run 53221719366](https://github.com/lyndon-bot/chakra/actions/runs/53221719366) — completed success |
| Release page | <https://github.com/lyndon-bot/chakra/releases/tag/v1.5.0> |
| APK asset | `zen-monkey-production-v1.5.0.apk` — **140,973,483 bytes** |
| APK SHA-256 | `7be71f5dd2e6089bc6f4c6e750d7ff6d6b22583e7128e9da3daa81d617ae8352` |
| Checksum asset | `SHA256SUMS-v1.5.0.txt` (99 bytes) |
| Production certificate SHA-256 | `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0` |
| Published | 2027-01-02T00:26:45Z UTC (2027-01-01 local) |

The release contains the D-76 navigation/tab rework: four-destination floating
dock (Home, Training, Nutrition, Wellbeing), top-bar Profile avatar, separate
quick-log bubble with progressive bottom sheet (Start workout / Log meal / Add
water), animated Training section tabs, and the ambient garden behind the full
shell. It retains the v1.4.1 animation-smoothness fix, the v1.4.0 T6
launch/ambient/shimmer/wipe/sound extension, and the 2D SVG body-map baseline.
No schema, account, permission, network, or local-data changes were introduced.

## Verification

- **Local gates:** analyzer clean; full suite **1023/1023** passed (1015
  pre-existing + 7 navigation chrome tests + 1 full-shell quick-log water test).
- **Local production-signed candidate:** 140,973,483 bytes, SHA-256
  `8ef0cf7d4cacbfbc6e6a4472142f63979289f03409a5121fc32a2bb2e49520a7`;
  production certificate `3446dedd…eef0`; zero `INTERNET`; version
  `1.5.0+21`; 394 animation frames, 280 T6 asset entries, nine WAVs;
  starter profile present and no private review/profile/PDF files.
- **Published artifact (downloaded and re-audited):**
  - `SHA256SUMS-v1.5.0.txt` verified with `sha256sum -c` → OK.
  - `apksigner` production certificate SHA-256
    `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0`.
  - `aapt dump permissions` contains **no `android.permission.INTERNET`**.
  - `versionName='1.5.0'`, `versionCode='21'`, package
    `com.lyndonbot.zen_monkey`.
  - T6 assets present: 264 T6 frames (launch 36, ambient 48/72/72, shimmer 24,
    wipe 12), six T6 manifests, nine WAVs and sound manifest; **394 animation
    frames total** including T5. `starter_profile.json` present; no
    `review_profile.json`/`Workout.pdf`.
  - Release notes contain the v1.5.0 navigation/tab section, version/build
    `1.5.0+21`, the “Updating from v1.4.1” data-preservation note, and the
    included v1.4.1/v1.4.0 content; release is published (not draft/pre).
- **CI:** `CI` on main and develop at `4e756bfd` completed success.
- **Visual review:** review-signed profile build installed over review data on
  `emulator-5558` only; Home, Training, quick-log sheet, and Profile checked
  at 1080×2400 with no Flutter/RenderFlex errors. Owner API 34 production
  data was not installed, cleared, or modified. Screenshots are recorded in
  [NAVIGATION_REWORK.md](NAVIGATION_REWORK.md).

## Carried follow-ups (not waived)

Independent Tester review of the navigation/T5/T6 surfaces, audible sound
playback, Android silent-mode/media-volume confirmation, and real-device
performance/smoothness remain manual follow-ups. Also open: the truncated
eighth library link from the D-76 brief, P1.8 quote legal/credits/native-Spanish
review, F-028 legal/copy, B-012, physical F-031, P1.6 remote branch protection,
and P5.3 design/wiring gates. Deferred navigation polish (global
typography/density, Progress tab restyle, tablet rail, chart-tooltip pass) is
documented in NAVIGATION_REWORK.md.
