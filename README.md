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
review account for the mapped workout-history preview:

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
the mapped journal preview are stored only in the app's on-device support storage. The raw profile
file is provisioned locally, not declared as an app asset and not present in this repository; the
review build's INTERNET permission is present, but the account/profile code makes no network calls
and normal use remains offline. See D-35 in [docs/PLAN.md](docs/PLAN.md) and R-041 in
[docs/RISK.md](docs/RISK.md).

Before any approval request, this build must be installed and left open on the emulator (P-017).
The review build shows its branch and build commit at the bottom of the Contract tab.

## GitHub review releases

Every push to a branch matching `review/**` triggers
[`.github/workflows/review-release.yml`](.github/workflows/review-release.yml). GitHub Actions
runs analysis/tests, builds the **profile-mode review APK** and the **release-mode production
APK**, audits their manifests, and publishes a GitHub Release for the same commit.

- **Releases page:** <https://github.com/lyndon-bot/chakra/releases>
- **Tag format:** `review-<7-char-commit>`
- **Assets:** `zen-monkey-review-profile-<sha>.apk`,
  `zen-monkey-production-release-<sha>.apk`, and `SHA256SUMS-<sha>.txt`.
- **No personal data:** release assets never contain the journal, the profile file, a seed, or
  screenshots. The review APK's local account/profile preview only works with private data
  provisioned on-device.

The newest revision is published as the newest GitHub Release. Review releases are review
artifacts, not production-signing or Play Store deliverables. The workflow details and failure
rules are in [docs/RELEASES.md](docs/RELEASES.md).
