# Phase 19 — v1.6.0 Production Release Evidence

**Date:** 2027-01-01 (America/Mexico_City; published 2027-01-02T03:33:08Z UTC)
**Owner direction:** “publish release.” Release-scope confirmation selected **Enable
loading v2 by default**.
**Approval:** D-81 — owner-authorized v1.6.0 production release of D-78 (Home
timeline/lazy revision and 3D accessories), D-79 (loading-loop v2 activation
under the F-036 interactive-motion extension), and D-80 (Home Shared exercise
room button).
**Status:** **published** as stable production release
[v1.6.0](https://github.com/lyndon-bot/chakra/releases/tag/v1.6.0) on 2027-01-01
(2027-01-02T03:33:08Z UTC).

## Release identity

| Field | Value |
|---|---|
| Version/build | `1.6.0+22` (`versionName 1.6.0`, `versionCode 22`) |
| Tag / merge commit | `v1.6.0` → `823d07923c989d3d9d4a7632cb96f9bd22059ab1` |
| Release-prep commit | `3eb08cc17db85c46ce7e7880ec1c62e94cc483d5` |
| Feature commits | `a59cb08d9c9aca36fa31f6f662ae99756714d4e6` (Home timeline/lazy + 3D accessories), `384ad64a6a49d7f4645b8e1ffbcda91be733139b` (loading v2), `6fff086a6898e7052f48fba4f2212a200ded07a2` (Home shared-room button) |
| Production workflow | [run 53241488678](https://github.com/lyndon-bot/chakra/actions/runs/53241488678) — completed success |
| Release page | <https://github.com/lyndon-bot/chakra/releases/tag/v1.6.0> |
| APK asset | `zen-monkey-production-v1.6.0.apk` — **153,362,346 bytes** |
| APK SHA-256 | `b5131364210e6b69a9a8cb1594ab287e3583599dd530be78b8f55a6201f265d9` |
| Checksum asset | `SHA256SUMS-v1.6.0.txt` (99 bytes) |
| Production certificate SHA-256 | `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0` |
| Published | 2027-01-02T03:33:08Z UTC (2027-01-01 local) |

The release contains:

- D-78: lazy top-level and Training tab stack with a real outgoing/incoming
  crossfade; lazy Home slivers with retained state and reveal; the Recent
  Ledger/Logs latest-five hub with full ledger and 30-day Recent logs views;
  last-five ledger and Session-log timelines with show-all controls; and seven
  shaded 3D monkey accessory kinds (headband, glasses, blossom crown, scarf,
  beads, sash, wristbands) tinted per seed with the 2D fallback retained.
- D-79: loading loop v2 enabled by default under the F-036 interactive-motion
  extension; loading v1 remains packaged and selectable with
  `ZEN_LOADING_V2=false` for A/B.
- D-80: dedicated full-width **Shared exercise room** action in Home's Today
  hero, opening the existing local-only F-031 Bluetooth room; the Training >
  Log Shared workout entry remains.

It retains all v1.5.0 navigation/tab and quick-log work, the v1.4.1 animation
smoothness fix, the v1.4.0 T6 launch/ambient/shimmer/wipe/sound extension, the
T5 interaction animations, and the accepted 2D SVG body-map baseline. The 3D
body atlas is not returned (D-72); the 2D accessory painter remains the
`kUse3dVisualPasses = false` baseline. No schema, account, permission, network,
or data changes were introduced; existing local data (schema v5) is preserved.

## Verification

- **Local gates:** analyzer clean; full suite **1036/1036** with loading v2 as
  the default. The v1 A/B boot/asset target passed **26/26** with
  `ZEN_LOADING_V2=false`.
- **Local production-signed candidate:** 153,362,346 bytes, SHA-256
  `0c859a7d3b152b0dd9b77423ffaceeb5d6c4ed0bb7fdd5de117f2601ae69a5fe`;
  production certificate `3446dedd…eef0`; zero `INTERNET`; version `1.6.0+22`;
  442 animation frames (loading v1 and v2 both 48 frames), 13 animation
  manifests, nine 3D accessory WebPs, nine WAVs, and the starter profile; no
  private review/profile/PDF assets.
- **Published artifact (downloaded and re-audited):**
  - `SHA256SUMS-v1.6.0.txt` verified with `sha256sum -c` → OK.
  - APK SHA-256 `b5131364210e6b69a9a8cb1594ab287e3583599dd530be78b8f55a6201f265d9`.
  - `apksigner` production certificate SHA-256
    `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0`.
  - `aapt dump permissions` contains **no `android.permission.INTERNET`**.
  - `versionName='1.6.0'`, `versionCode='22'`, package
    `com.lyndonbot.zen_monkey`; minSdk 24, targetSdk 36.
  - 442 animation frames, 13 manifests, nine accessory WebPs, nine WAVs,
    `starter_profile.json` present; no `review_profile.json`/`Workout.pdf`.
  - Release notes contain the v1.6.0 sections, Home timeline/3D accessories/
    shared-room/loading-v2 notes, version/build `1.6.0+22`, the “Updating from
    v1.5.0” data-preservation note, and the production scope; release is
    published (not draft/pre-release).
- **CI:** [main CI run 53241481237](https://github.com/lyndon-bot/chakra/actions/runs/53241481237)
  and [develop CI run 53241484380](https://github.com/lyndon-bot/chakra/actions/runs/53241484380)
  both completed success at `823d079`.
- **Visual review:** review-signed profile build installed on `emulator-5558`
  only; Home top/Recent hub, Recent logs page, 3D scarf/sash, Training Session
  log, and the new Home shared-room button-to-room flow checked at 1080×2400.
  Loading v2 was reviewed from its rendered contact sheet and launched through
  the dual-flag boot tests; review data was preserved and owner API 34 emulator
  `emulator-5554` was not installed, cleared, or modified. Evidence screenshots
  are in `docs/evidence/home_timeline/`, `docs/evidence/loading_v2/`, and
  `docs/evidence/shared_room/`.

## Data and signing notes

- Production and review signing keys are separate; installing production over
  a review-signed install requires uninstalling the review app (which removes
  its local data) per the channel rules.
- No private profile, raw journal, account, or personal data is included in the
  public release artifact.
- The production APK retains the accepted zero-`INTERNET` manifest; all runtime
  storage and shared-room Bluetooth behavior remains local-only.
