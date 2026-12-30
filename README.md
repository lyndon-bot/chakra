# Zen Monkey Wellness Simulator

A local-only Android wellness-habit app built with Flutter. It has no runtime network
dependency and no `INTERNET` permission in the release app.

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
relative contribution percentages, training-load growth, saved Light/Steady/Hard tiers, and
same-target hot swap. Inferred early dates are marked in the Account profile.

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

## GitHub review and production releases

Every push to a branch matching `review/**` triggers
[`.github/workflows/review-release.yml`](.github/workflows/review-release.yml). It runs
analysis/tests, builds the **profile-mode review APK**, audits its permissions/contents, and
publishes an **unstable GitHub pre-release** tagged `review-<7-char-commit>`.

Stable production releases are separate: pushing a `vMAJOR.MINOR.PATCH` tag on `main` (matching
`pubspec.yaml`) triggers
[`.github/workflows/production-release.yml`](.github/workflows/production-release.yml), which builds
and audits the release-mode production APK and publishes a normal GitHub Release. The production
entrypoint is still the Phase 1 scaffold, so no stable production release exists yet.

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
  pinned public exercise/atlas sources. The raw PDF, imported profile files, private account/device
  data, and private screenshots remain local-only; the review APK can replace the starter with
  **Import local data file** (D-38). Saved effort tiers and hot-swap choices are device-local.
- **Reviews are unstable:** GitHub marks review releases as **Pre-release**. Production releases are
  the normal stable releases from `v*` tags on `main`.

Details, fingerprints, and failure rules are in [docs/RELEASES.md](docs/RELEASES.md). The review
build shows its branch and build commit at the bottom of the Contract tab.
