# Phase 7 — Offline Sharing, Interactive Coverage, Motion, and Seeded Monkey Evidence

**Date:** 2026-12-31 (America/Mexico_City)
**Plan:** [PHASE7_PLAN.md](PHASE7_PLAN.md)
**Owner approval:** The owner explicitly selected **Production v1.1.0 on GitHub** and
**Image + caption via the Android share sheet** when asked how to handle the new build and
WhatsApp sharing. No link-preview web host or `INTERNET` permission is added.
**Status:** Implemented, verified, and **published as production `v1.1.0`** on 2026-12-31 local time
(2027-01-01 UTC). No private owner data is included in Git or the APK.
**Published release:** <https://github.com/lyndon-bot/chakra/releases/tag/v1.1.0> (run
`53061486010`). See §6 for the published asset hash and verification.

## 1. What shipped

| Area | Implementation |
|---|---|
| Workout image sharing | History cards have a share action. A modal preview renders a local 360×640 card (monkey stage art, workout kind/effort/date/stage, minutes/sets/exercises, target muscle-group coverage, confetti backdrop, "Shared from Zen Monkey" footer) and captures a 1080×1920 PNG. The caption and image are handed to Android's share chooser through `share_plus`; no upload, account, or link-preview service is used. Notes/profile names/raw logs are excluded. |
| Interactive muscle-group coverage | The Home/Avatar card replaced chip-only coverage with a front/back `MuscleCoverageBodyMap` plus 24 tappable group-image tiles. Group selection highlights the body-map layer and shows a live coverage detail (with animated percentage). The existing keys/semantics labels for groups/body areas were preserved. |
| Motion | Shared `ZenReveal`, `ZenAnimatedNumber`, and `ZenChartReveal` widgets; fl_chart duration/curve on every production line/bar/radar chart; image reveal/scale transitions on onboarding, exercise-library, muscle-map, shared-workout, and avatar images; count-up headline numbers on Home, Progress, Avatar, Economy, and Insight cards; animated stage path and avatar transitions. |
| Seeded data-driven monkey | `MonkeyAppearance` derives a stable per-profile seed (SHA-256 of local profile id + creation timestamp) and deterministic coat-hue shift, body form, height/width scales, and clothing. Completed practice count, recent strength/cardio/mobility counts, workout streak, visual levels, and Fivefold Garden stage change those traits. Approved stage SVGs are split (scene/figure/front) with no new anatomy; original project clothing overlays render on the figure. |
| Appearance UI | Home avatar card shows the seeded form/palette/outfit summary and an animated Fivefold Garden stage path. The avatar remains free of text/scores; labels stay outside the art. |
| Credits/attribution | The visible credits page lists `share_plus` and a local share-image entry; [ATTRIBUTIONS.md](ATTRIBUTIONS.md) records the package and derived monkey-art note. |
| Privacy guard | `test/phase3_privacy_offline_test.dart` now permits `package:share_plus/` only in `lib/features/workout/workout_share.dart`, requires `mimeType: 'image/png'`, and keeps the zero-`INTERNET`/launcher/API checks intact. |

## 2. Automated verification

- `fvm flutter analyze` — **No issues found**.
- `fvm flutter test` — **668 tests passed** on the final working tree.
- New coverage:
  - `test/workout_share_test.dart` — local summary, no private notes in share data/caption,
    English/Spanish copy, card rendering, shared local PNG capture passed to an injected launcher.
  - `test/monkey_appearance_test.dart` — seed stability/variation, deterministic traits, stage
    progression, practice/strength/cardio/mobility/streak unlocks, form evolution, bounds.
  - `test/monkey_avatar_interactive_test.dart` — coverage body image, tappable group tiles, and
    selected coverage detail.
  - Existing avatar, progress, economy, charts, insights, and full-app tests were kept passing.
- Privacy/offline guard still passes; production manifest remains zero-`INTERNET`.

## 3. Final local candidate audit

- Local production-signed APK: `build/app/outputs/flutter-apk/app-release.apk`
- Version: `1.1.0+11` (versionCode 11), package `com.lyndonbot.zen_monkey`
- Size: **79,936,270 bytes**
- SHA-256: `9c65f5a639d02b88080504308ad2472121db99fb946efe4708872a689e8e8ef1`
- Signing certificate: production key
  `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0`
- Permissions: legacy `BLUETOOTH`/`BLUETOOTH_ADMIN` and capped legacy location (maxSdk 30),
  `BLUETOOTH_SCAN` (`neverForLocation`), `BLUETOOTH_CONNECT`, and the app's dynamic-receiver
  permission. **Zero `android.permission.INTERNET`.**
- `share_plus` contributes its non-exported FileProvider and pending-intent receiver; it adds no
  network permission. Production signing is verified by `apksigner`; the production workflow also
  rejects `INTERNET` and private profile content.
- APK remains data-free: no owner journal/database/profile is bundled.

## 4. Device verification (local candidate and published artifact)

- API 34 (`emulator-5554`) production-signed +11 installed in place over the owner-data candidate.
- Owner data preserved after install: **103 logs / 2,545 sets / 957 owner-import entries /
  2,060 coins**, schema v4; wiki tables 2,985 claims / 106 citations / 4,115 direct links /
  120 terms / 748 aliases / 12,402 localized rows.
- Home showed the seeded appearance summary (`Sturdy form`, `Amber palette`,
  `Bloom crown · Beads · Sash · Bands`), animated progression path, and data-driven outfit.
- Coverage tabs showed the front/back image; tapping the Chest tile selected it and displayed the
  **100%** coverage detail.
- The first history card's share sheet opened with the locally rendered card, caption, and
  **Share image to WhatsApp** button. Pressing it opened Android's "Sharing image" chooser with
  the image thumbnail and caption. The generated cache image was a **1080×1920** PNG
  (379,665 bytes).
- **WhatsApp was not installed on the test emulator**, so the final hand-off to WhatsApp itself
  could not be exercised there; the Android share chooser is the implemented hand-off and the
  image/caption were verified in it. Link-preview embeddings are intentionally not implemented.
- Cold launch on API 34 measured 3.5–8.7 seconds across installs/loads; the earlier B-012
  cold-start input ANR remains tracked and not reproduced on warm runs. No app FATAL EXCEPTION was
  observed for the final candidate.

## 5. Known limitations / owner follow-ups

- **WhatsApp target selection** still needs a real device with WhatsApp installed; the emulator
  chooser did not contain WhatsApp.
- **Link-preview embeds** are not supported by design; the owner selected image+caption via the
  Android share sheet, which requires no server.
- **Physical two-phone Bluetooth check** remains recommended (B-011).
- **B-012 cold-start input ANR** remains in progress; warm runs were responsive and the final
  candidate cold-started in 3.5–8.7s on the emulator. A physical-phone confirmation is still
  recommended.
- **Legal/native-Spanish review** of the credits and full chrome localization, **P5.3 mapping
  design review/wiring**, and **B-010 v1.0.2 owner phone confirmation** remain open follow-ups.
- The release remains subject to this repository's production workflow checks/signing.

## 6. Release publication (published)

- Tag: **`v1.1.0`** on `main`, tag object `ba9a65a88d453d9a59d12712b81961652407dc47`, release
  commit **`e5801c2b2f0216d0c9fdcd5a56a20b75dbdc20ee`**.
- Production workflow run: **`53061486010`**, conclusion **success**:
  <https://github.com/lyndon-bot/chakra/actions/runs/53061486010>.
- CI runs for the release commit on `develop` (`53061478664`) and `main` (`53061481762`) also
  concluded success.
- Published release: <https://github.com/lyndon-bot/chakra/releases/tag/v1.1.0>
  (published 2027-01-01T00:30:29Z; 2026-12-31 18:30:29 America/Mexico_City).
- Published asset `zen-monkey-production-v1.1.0.apk`, **79,936,270 bytes**, SHA-256
  **`1d850a6755040d121ca343b627b9dbf33b74d362462465ea88d95243fb1f2ed3`**.
- Published checksum file `SHA256SUMS-v1.1.0.txt` (99 bytes), SHA-256
  `26342258d09e066da3e5c54953cb73befdbddb9346aa9b993e61241d787633c8`, listing the APK hash
  above.
- The downloaded published APK was audited: versionCode 11 / versionName 1.1.0, no `INTERNET`,
  production certificate `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0`,
  no private profile/journal/raw PDF entries. It was installed over the API 34 owner data
  (103 logs / 2,545 sets / 957 owner mappings / 2,060 coins; schema v4, wiki rows intact) and
  cold-launched successfully (8.4s measured). The local candidate hash was `9c65f5a6…9e8e8ef1`;
  the workflow rebuild from the same tag/commit produced the published hash above with the same
  byte size. The verified published hash is authoritative for downloads.
