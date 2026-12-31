# Phase 4 — Integration and Release Evidence (v1.0.0)

**Date:** 2026-12-30 (America/Mexico_City)  
**Approver direction:** after reviewing the Phase 3 package and review build, the Approver
replied “looks good proceed” (P3.6 acceptance); after the B-008 library-scroll report they chose
**“Keep it local”** for owner data continuity and **“Tag v1.0.0 now”** for release timing.

## 1. Gate and integration status

| Item | Status | Evidence |
|---|---|---|
| P3.6 / Phase 3 checkpoint | accepted by Approver 2026-12-30 | [PHASE3_TEST_EVIDENCE.md](PHASE3_TEST_EVIDENCE.md) §11 |
| P4.1 Phase 2 integration | done | Wave A/B/C merged; `92c1693` CI green; B-008 fix `c532f5a`, docs `fd86348`, version bump `78e3df6` |
| P4.2 production release build | done locally | 75.5 MB signed APK from `1.0.0+1`; see §2 |
| P4.3 release manifest/APK + static audit | done locally | zero `INTERNET`, no private data, production cert, offline test; see §3 |
| P4.4 merge `develop` → `main`, tag `v1.0.0` | release run recorded in §5 | tag `v1.0.0`; production workflow publishes the stable GitHub Release |

## 2. P4.2 production build

Commands (secrets loaded from the gitignored `private/signing/secrets.env`, never printed):

```text
set -a; . private/signing/secrets.env; set +a
export PRODUCTION_KEYSTORE_PATH="$PWD/private/signing/production.keystore"
/home/lyn-bot/fvm/bin/fvm flutter build apk --release
```

Result:

- `build/app/outputs/flutter-apk/app-release.apk`
- **75,505,316 bytes (75.5 MB)**
- Version: `versionName=1.0.0`, `versionCode=1`
- SHA-256: `16cc934da9d64cba718cb52a46ca711be7ceb16c9d51af033a692847d75296c2`
- Production signing certificate: `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0`
  (matches `PRODUCTION_CERT_SHA256` and D-37)
- Gradle `assembleRelease` completed successfully; Material icons tree-shaken.

## 3. P4.3 release audit

Run against the locally built release APK before tagging:

| Check | Result |
|---|---|
| Package/badging | `com.lyndonbot.zen_monkey`, label `Zen Monkey`, `versionName=1.0.0`, compile/target SDK 36 |
| Android permissions | only `com.lyndonbot.zen_monkey.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`; **zero `android.permission.INTERNET`** |
| Private data scan (`unzip -l`) | no `review_profile.json`, no `Workout.pdf`; **no private journal/profile data** |
| Approved starter | `assets/data/starter_profile.json` present (D-39) |
| Static network/offline test | `fvm flutter test test/phase3_privacy_offline_test.dart` — 3 tests passed; production inputs contain no network dependency/API and no private owner data path |
| Analyzer | clean on the fixed tree (earlier `fd86348`/`c532f5a` run; version bump only afterwards) |
| Full suite | **622 tests passed** after B-008 (`c532f5a`); no skips/weakened tests |
| CI | `fd86348` (B-008 + sign-off docs) green; `78e3df6` version bump CI result recorded below |

No release or review APK contains the owner's private journal. Per the Approver's “Keep it local”
choice and D-51, the owner's data remains on the emulator/private file and is preserved across
same-key updates; a production install on the emulator would require an uninstall/signature switch
and one local re-import from the private file.

## 4. Product scope included in v1.0.0

All merged Phase 2 work is included: production app shell, profile/onboarding, owner journal
import (D-50, per-session rewards/streak), body/muscle-image exercise search, exercise and muscle
wiki with claims/citations/terms/hotlinks, goals, insights/weekly recap, avatar, Zen Coin economy
and scoreboard, milestones/quotes, charts/muscle heatmap, workout structures and logging,
nutrition/sleep/water tracking, local-only analytics and optional local screen-view context.
See [PLAN.md](PLAN.md), [P2_WAVE_A_INTEGRATION.md](P2_WAVE_A_INTEGRATION.md),
[P2_WAVE_B_INTEGRATION.md](P2_WAVE_B_INTEGRATION.md), and
[P2_WAVE_C_INTEGRATION.md](P2_WAVE_C_INTEGRATION.md).

## 5. Stable release run

Recorded after the `develop` → `main` merge and `v1.0.0` tag push:

- Source/tag: `v1.0.0` (see release URL and workflow run below)
- Release URL: _pending workflow completion_
- Production workflow: `.github/workflows/production-release.yml`
- Asset: `zen-monkey-production-v1.0.0.apk` plus `SHA256SUMS-v1.0.0.txt`

## 6. Known gates not waived

- P1.6 remote `main`/`develop` branch protection still needs a GitHub administrator.
- P1.8 quote legal/credit and native-Spanish review remain gates before F-006/commercial use.
- Production wiki-table seeding and the 63-region visual-ID mapping remain follow-up work.
- Owner import limitations recorded in [P2.14_OWNER_IMPORT.md](P2.14_OWNER_IMPORT.md):
  860 unresolved entries notes-only, 239 undated skipped, 56 sessions without resolved sets,
  no update/undo path; imported history does not drive weekly/blind-spot bonuses, milestones,
  avatar, or analytics.
- Owner journal data is local-only by design; public artifacts remain data-free. The private
  continuity procedure is D-51.
- No system-browser citation handoff; API 36 device run not executed (API 34 device evidence only).
