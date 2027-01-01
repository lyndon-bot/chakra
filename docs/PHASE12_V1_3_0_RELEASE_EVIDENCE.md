# Phase 12 — v1.3.0 Production Release Evidence

**Date:** 2027-01-01 (America/Mexico_City)
**Owner approval:** D-71 — after T5 Tester PASS, the owner directed "merge and give me a deploy"
and selected **Production v1.3.0 release**. T5 is recorded as the owner-approved F-036
interactive-motion extension (no separate F-ID).
**Status:** **published** — stable production release `v1.3.0` on GitHub.

## Release identity

| Field | Value |
|---|---|
| Tag | [`v1.3.0`](https://github.com/lyndon-bot/chakra/releases/tag/v1.3.0) |
| Main commit (tag target) | `cda8555c0ae2bd4823f88478480a895b60259548` |
| Production workflow run | [`53168022136`](https://github.com/lyndon-bot/chakra/actions/runs/53168022136) — success |
| Artifact | `zen-monkey-production-v1.3.0.apk` |
| Artifact size | **108,617,908 bytes** |
| Artifact SHA-256 | `b43952ea5c02527243948ad5e7e5a5db174a64119e532e1c6d83cfa238140fc3` |
| Production signing certificate SHA-256 | `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0` |
| Version / build | `1.3.0+18` (versionCode 18), minSdk 24, targetSdk 36 |
| Permissions | **No `INTERNET` permission** (production main manifest audit + independent aapt check) |
| Release checksum asset | `SHA256SUMS-v1.3.0.txt` |

## Included scope

- **T5 interaction animations (F-036 extension):** six locally rendered animation packages
  (loading, tutorial tap/swipe coach-marks, one-shot add burst, one-shot chakra ignite, scoreboard
  idle glow), shared 100 ms/150 ms press-scale button feedback across production controls, and
  reduced-motion static/skip rules.
- **F-036 3D visual passes:** 3D scene/figure/front avatar layers, WebP idle flipbook, polished
  body atlas and 21 masks, production exercise how-to illustrations, and all 411 polished exercise
  renders; the accepted SVG/photo baselines remain behind `ZEN_3D_VISUAL_PASSES`.
- **F-027:** schema v5 set/rep timing (`timing_active_ms`, `workout_rep_timings`), explicit
  Start/Mark timers, completed-new-set persistence, no app-kill resume, storage only.
- **F-031:** protocol-v2 shared dual mode, consent on both phones, host queue cap 20, live
  active-item set count/latest set, immediate stop/revoke, no persistence/cloud/merged logs.
- **F-032:** real-boot quote loading view with local quote/attribution/license/P1.8 gate copy,
  honest fallbacks, no artificial delay, no profile gating.
- **F-034:** preferences-only read-only formula reference from live domain rules.
- **B-018:** malformed shared-workout inputs fail closed; F-027 rep-timing invariant hardened.
- Bundled docs, assets, and version `1.3.0+18`; schema v5 migration tests and the release workflow
  passed.

## Verification

- **Production GitHub Actions run `53168022136`:** `Verify stable tag on main and version match`,
  toolchain pins, signing-key installation, `flutter analyze`, `flutter test` (release workflow test step succeeded; local full suite
  995 tests passed), release APK build, asset/permission/signing audit, release notes, and
  GitHub release publication all succeeded.
- **Independent download check:** downloaded the published
  `zen-monkey-production-v1.3.0.apk`; SHA-256 and byte size match the published checksum asset;
  `apksigner` confirms the production certificate; `aapt` confirms package
  `com.lyndonbot.zen_monkey`, version `1.3.0` (versionCode 18), no `INTERNET`; APK contains
  all 130 animation frames and six manifests.
- **Pre-release verification:** analyzer clean; local full suite **995 tests passed**; independent
  Tester re-review **PASS** at `9cadec0`; owner approval recorded as D-71.
- **Release notes:** the published release body contains the v1.3.0 section for the full bundled
  scope and the existing data-boundary/upgrade guidance.

## Data and compatibility

- Upgrading a production v1.2.1 install in place preserves local data and applies schema v5
  locally; no upload/account/network is involved.
- Review-signed installs cannot update over the production signature; uninstall/re-import is
  required for those installs (as stated in the release notes).
- This release action did **not** install the APK over the owner API 34 production data; the
  published production-signed APK is ready for the owner to install in place. Review emulators are
  separate and were not part of the production release step.

## Open follow-ups (not waived)

P1.8 quote legal/credits/native-Spanish review, F-028 final legal/copy review, B-012 cold-start /
phone confirmation, physical two-phone F-031 confirmation, P1.6 remote branch protection, and
P5.3 design/wiring remain documented follow-ups. No production data was seeded into the release.
