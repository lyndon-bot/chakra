# Zen Monkey Wellness Simulator

A local-only Android wellness-habit app built with Flutter. It has no runtime network
dependency and no `INTERNET` permission in the release app.

## Current release

[Zen Monkey v1.2.1](https://github.com/lyndon-bot/chakra/releases/tag/v1.2.1) is the current
stable production release (Android, production-signed, published 2027-01-01). It is a bugfix
release for the duplicate exercise-detail header and includes the full v1.2.0 feature set: the
modernized navigation/theme facelift, daily reflection and quote library, workout progress over
time, dedicated timer-driven Gym Mode, logged/points feedback, muscle-group training-load
progress, local plate-color meal scanning, first-use tutorial, smart set autofill, quick workout
planner, neutral load check, manual pause/stop timers, opt-in local daily-wisdom notifications,
and the cross-module consistency audit. The production app still has zero `INTERNET`, no account,
no upload, and no link-preview host. Release page:
<https://github.com/lyndon-bot/chakra/releases/tag/v1.2.1>; checksum:
`SHA256SUMS-v1.2.1.txt`. The release notes include the v1.2.1 bugfix section.

The F-036 3D visual-pass integration (rasters for avatar/idle/body/exercise imagery) was
owner-approved and merged to `develop` after v1.2.1; it is **not** part of v1.2.1. The owner
chose to bundle F-036 with the remaining approved features F-034/F-027/F-032/F-031 in a later
production release. Those four features are now implemented and Tester-verified on `develop` (read-only formula
reference, automatic schema-v5 set timing, real-boot quote loading view, and consent-gated
protocol-v2 shared queue); a fresh review pre-release is pending and no new production release
has been published.

## Local development

Toolchain: FVM 4.4.1, Flutter 3.41.9 (Dart 3.11.5), OpenJDK 17, Android SDK 36.

```bash
fvm install 3.41.9
fvm use 3.41.9
fvm flutter pub get
fvm flutter analyze
fvm flutter test
fvm flutter run -d emulator-5554
```

Plan, environment, analytics, and agent notes are under `docs/`.

FVM's Workspace SDK setting is `.fvm/flutter_sdk` in `.vscode/settings.json`.

## Design review build

A separate walkthrough entrypoint previews the Fivefold Garden avatar stages, the path across
stages, and the palette/display rules. It is a prototype, not the final app shell.

```bash
fvm flutter run -t lib/main_review.dart -d emulator-5554
fvm flutter build apk --release -t lib/main_review.dart
```

The review build uses local SVG assets in `assets/avatars/` and `flutter_svg`; the release
manifest must still have no `INTERNET` permission (D-34).

## Approval gate build

The current approval review is a separate entrypoint with the contract summary, the
63-region/24-group taxonomy browser with muscle-group SVG art, the P1.6 CI status, and a local
review account for the mapped workout-history preview. The Contract tab also opens the
exercise-detail prototype: all 897 reference exercise maps with target/supporting groups and
relative contribution percentages, how-to step-flow guides (897, with two review-authored gap fill-ins) and licensed
RepDB illustrations where matched (304), the Fivefold Garden monkey preview with all five stages,
the final Zen Coin HUD/ledger, training-load growth, saved Light/Steady/Hard tiers, and same-target
hot swap. Inferred early dates are marked in the Account profile. The Contract tab also opens the
P1.10 analytics contract (accepted): 18 metric IDs, windows/baselines, coverage gates, the
insight object, local usage context, and the P1.4 schema delta; the preview is synthetic and the
analytics engine is not in this build. The accepted P1.4 local schema is at **schema v2** (v1 is
frozen): 34 Drift tables, 27 indexes, the accepted P1.9 `v1 -> v2` migration
(`sleep_logs.recovery_feeling` and goal metric/lifecycle fields), append-only ledger triggers,
v1/v2 snapshots, and database/migration tests; no production data is migrated. The accepted P1.8
quote library adds 62 verified quotes with EN/ES renderings and commentary, original-language
provenance, license/source records, tone notes, and an EN/ES toggle. It is not wired into
F-006/P2.6; source attribution, commercial-use legal review, and Spanish localization review
remain release gates. The `review/phase1-p15-p17-p19` line added P1.5 repository interfaces, the
P1.7 aggregate-only baseline report, and the P1.9 D-06/D-08 decisions, each inspectable from the
Contract tab; all are accepted in `develop`.

The **Phase 1 Approver checkpoint was signed off on 2026-12-30**. On that date the Approver
accepted the P1.9 schema v2 migration and the full P1.12 wiki dataset by instructing "merge and
continue": the P1.9 migration merged as `3f3fce4`, the P1.12 dataset as `9d3a18d`, the acceptance
UI as `ec72f17`, and the dataset acceptance states as `f6f2c89`. The P1.12 dataset (897 exercises,
24 groups, 63 regions, 120 terms, prose/claims/citations and a terms/hotlink registry) has
approved review states for 174 muscle claims, 2,691 exercise claims, and 120 term claims; citations
remain `reviewed`; evidence grades/caveats are unchanged (muscle E2/E3/E4 = 96/54/24; all
exercise/term claims E4; 104 muscle, 106 exercise, 0 term citations). **Phase 2 is implemented and merged** (P2.0–P2.8, P2.10–P2.15), including owner journal import
(D-50), body-image exercise search (P2.15), goals, insight cards, workout structures, exercise/muscle
wiki UI, avatar, economy/scoreboard, milestones/quotes, and charts. The latest signed review build
is `review-8b6e842` (full Phase 2 production-app preview); Phase 3 testing is underway. P1.6 remote
branch protection, P1.8 legal/credit/Spanish review, production wiki-table seeding, and the
63-region visual-ID mapping remain outstanding. No production profile/journal data is seeded and
no stable production release exists. The full Phase 1 record is in
[docs/PHASE1_CHECKPOINT.md](docs/PHASE1_CHECKPOINT.md).

```bash
fvm flutter run --profile -t lib/main_review_gate.dart -d emulator-5554
fvm flutter build apk --profile -t lib/main_review_gate.dart
```

The approval-gate review build is built in profile mode because the D-35 review-only
local-account/profile preview needs the tooling `INTERNET` permission allowed by D-34. The production
release target (`lib/main.dart`, built without the review entrypoint) must remain zero-`INTERNET`;
do not ship this profile review artifact. For a local build that shows the correct branch and
commit, pass `--dart-define=REVIEW_BRANCH="$(git branch --show-current)"` and
`--dart-define=REVIEW_COMMIT="$(git rev-parse HEAD)"`; the release workflow does this automatically.

On first launch, create a display name and 4–8 digit passcode in the **Account** tab. The account and
the mapped journal preview are stored only in the app's on-device support storage. Use **Import
local data file** on the Account/Profile screen to choose a local `review_profile.json` mapping via
the Android system file picker; the validated copy stays on-device. The raw profile file is not
declared as an app asset and is not present in this repository; the review build's INTERNET
permission is present, but the account/profile/import code makes no network calls and normal use
remains offline. See D-35/D-38 in [docs/PLAN.md](docs/PLAN.md) and R-041 in [docs/RISK.md](docs/RISK.md).

Before any approval request, this build must be installed and left open on the emulator (P-017).
The review build shows its branch and build commit at the bottom of the Contract tab.

## Credits and licenses

- Exercise reference mapping: [`founden-bot/muscle-map`](https://github.com/founden-bot/muscle-map)
  1.2.2, with exercise IDs/names from
  [`free-exercise-db`](https://github.com/yuhonas/free-exercise-db) (Unlicense).
- Technique steps: `free-exercise-db` JSON at commit `a304abf2afcf2d2e89db658431f2a1ae52b5ebf1`
  (Unlicense); image files from that source are not used.
- Technique illustrations: **Exercise data by RepDB (repdb.co)**, RepDB Exercise Dataset (free
  tier), commit `f0347a22f309cfef33139a273f2391b69e0254a5`, under the RepDB Free Tier License.
- Muscle artwork: Ryan Graves, CC BY 4.0, via `flutter_body_atlas`.
- Fivefold Garden monkey stages: original project artwork.

Full notices: [docs/ATTRIBUTIONS.md](docs/ATTRIBUTIONS.md),
[docs/licenses/](docs/licenses/).

## GitHub review and production releases

Every push to a branch matching `review/**` triggers
[`.github/workflows/review-release.yml`](.github/workflows/review-release.yml). It runs
analysis/tests, builds the **profile-mode review APK**, audits its permissions/contents, and
publishes an **unstable GitHub pre-release** tagged `review-<7-char-commit>`.

Stable production releases are separate: pushing a `vMAJOR.MINOR.PATCH` tag on `main` (matching
`pubspec.yaml`) triggers
[`.github/workflows/production-release.yml`](.github/workflows/production-release.yml), which builds
and audits the release-mode production APK and publishes a normal GitHub Release. The production
entrypoint is the full Zen Monkey app; the current stable production release is **v1.2.0**.

- **Releases page:** <https://github.com/lyndon-bot/chakra/releases>
- **Review assets:** `zen-monkey-review-profile-<sha>.apk` and `SHA256SUMS-<sha>.txt`.
- **Production assets:** `zen-monkey-production-vX.Y.Z.apk` and `SHA256SUMS-vX.Y.Z.txt`.
- **Signing:** separate stable review and production keys live only in GitHub Actions secrets;
  reviews and production use different keys and the workflows verify certificate fingerprints.
  Local key backups are gitignored under `private/signing/`.
- **Data boundary:** the approved mapped starter JSON is public at
  `assets/data/starter_profile.json` and is bundled as the fallback profile (D-39); it now includes
  labelled best-guess early dates and parsed training-load estimates (D-40–D-43). The 897 reference
  muscle maps are public reference data at `assets/data/exercise_muscles.json`, derived from the
  pinned public exercise/atlas sources. The how-to guides use public-domain free-exercise-db step
  text and licensed RepDB free-tier illustrations for 304 exercises; the required visible credit
  is "Exercise data by RepDB (repdb.co)" (see [docs/ATTRIBUTIONS.md](docs/ATTRIBUTIONS.md)). The raw
  PDF, imported profile files, private account/device data, and private screenshots remain
  local-only; the review APK can replace the starter with **Import local data file** (D-38). Saved
  effort tiers, hot-swap choices, and the local Zen Coin ledger are device-local; imported/starter
  history never earns retroactive coins.
- **Reviews are unstable:** GitHub marks review releases as **Pre-release**. Production releases are
  the normal stable releases from `v*` tags on `main`.

Details, fingerprints, and failure rules are in [docs/RELEASES.md](docs/RELEASES.md). The review
build shows its branch and build commit at the bottom of the Contract tab.
