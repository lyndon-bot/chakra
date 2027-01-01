# Phase 15 — v1.4.0 Production Release Evidence

**Date:** 2027-01-01 (America/Mexico_City)
**Owner approval:** D-74 — after reviewing the T6 implementation and review build,
the owner directed: “push a deploy to production when done.”
**Status:** **published** as the stable production release
[v1.4.0](https://github.com/lyndon-bot/chakra/releases/tag/v1.4.0) on 2027-01-01.

## Release identity

| Field | Value |
|---|---|
| Version/build | `1.4.0+19` (`versionName 1.4.0`, `versionCode 19`) |
| Tag | `v1.4.0` (commit `6ff571079b44ffd9056341139ecf82a5ad40b5a7`) |
| Main merge / tag commit | `6ff571079b44ffd9056341139ecf82a5ad40b5a7` — `merge: bring v1.4.0 production release into main` |
| Release-prep commit | `1f4db22ff21429a76a0873f2f98f038ee3ab8082` — `chore: prepare v1.4.0 production release` |
| Production workflow | [run 53187277329](https://github.com/lyndon-bot/chakra/actions/runs/53187277329) — completed success |
| Release page | <https://github.com/lyndon-bot/chakra/releases/tag/v1.4.0> |
| APK asset | `zen-monkey-production-v1.4.0.apk` — **140,973,459 bytes** |
| APK SHA-256 | `9d44b766e2f3618eca46219004f98fea8d66db247172fe2a60c5dcde0eff4bf1` |
| Checksum asset | `SHA256SUMS-v1.4.0.txt` (99 bytes) |
| Production certificate SHA-256 | `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0` |
| Published | 2027-01-01T19:32:07Z |

## Included in v1.4.0

- T6 interactive-motion and ambient package (owner-approved F-036 extension):
  silent app-open 36-frame garden reveal, far/mid/near ambient parallax layers,
  card shimmer loading states, and the 300 ms tab mist wipe; reduced-motion
  behavior and local assets.
- T6 offline sound library: nine generated 22.05 kHz WAVs plus manifest and
  local Android SoundPool channel; sounds remain off by default and honor
  manifest gains/rate limits, silent mode, media volume, reduced-motion gain
  caps, and the launch gate.
- Shared muscle body maps reverted to the accepted 2D SVG baseline (D-72); the
  23 app 3D body-atlas PNGs were removed from packaging while 3D avatar and
  exercise-technique illustrations remain.
- All v1.3.0 features (F-027 timing, F-031 shared dual mode, F-032 boot quote
  loader, F-034 formula reference, F-036 3D visual passes/T5 motion, B-018
  hardening) remain in the app. No schema changes were introduced in v1.4.0.

## Verification

- **Local gates:** analyzer clean; full suite **1013/1013** passed; T6
  asset/manifest parity and review-emulator spot checks recorded in
  [PHASE14_T6_MOTION_SOUND.md](PHASE14_T6_MOTION_SOUND.md).
- **Local production-signed candidate:** 140,973,459 bytes, SHA-256
  `d8b32d520c4e09f90348f000fb911891d509d783b35d385e95e55e246d2a2ad8`;
  production certificate matched; zero `INTERNET`.
- **Published artifact (downloaded and re-audited):**
  - `SHA256SUMS-v1.4.0.txt` verified with `sha256sum -c` → OK.
  - `apksigner` signer certificate SHA-256 `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0`.
  - `aapt dump permissions` contains **no `android.permission.INTERNET`**.
  - `versionName='1.4.0'`, `versionCode='19'`, package `com.lyndonbot.zen_monkey`.
  - T6 assets present: 264 T6 frames (launch 36, ambient 48/72/72, shimmer 24,
    wipe 12), six T6 manifests, nine WAV files and the sound manifest; 394
    animation frames total including T5. `assets/data/starter_profile.json`
    present; no `review_profile.json` or `Workout.pdf`.
  - GitHub release notes contain the v1.4.0 sections for T6 and the 2D body-map
    baseline, and the release is marked published (not draft/pre-release).
- **CI:** `CI` runs for main `6ff57107` and develop `6ff57107` both completed
  success.
- **Owner production data:** the owner API 34 emulator/data was not installed,
  cleared, or otherwise modified by this release step.

## Known follow-ups (not waived)

Independent Tester review of T6 was not completed before the owner's direct
release direction (D-74); audible sound playback, Android silent-mode/media-volume
behavior, and real-device performance confirmation remain manual follow-ups.
Existing P1.8 legal/credits/ES, F-028 legal/copy, B-012, physical F-031, P1.6
remote branch protection, and P5.3 design/wiring gates remain open and are not
waived by this release. Review-gate artifacts remain separate unstable
pre-releases.
