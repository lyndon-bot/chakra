# Review releases

**Status:** Active review pipeline (D-36 / P-018).  
**Workflow:** [`.github/workflows/review-release.yml`](../.github/workflows/review-release.yml)  
**Releases page:** <https://github.com/lyndon-bot/chakra/releases>

## What triggers a release

Every push to a branch matching `review/**` triggers one release for the pushed commit.
`workflow_dispatch` is also available for a rerun. The `review/phase1-ci-wiki` branch is the current
review line.

The workflow runs analysis and tests, builds the two APKs below, verifies their permissions, and
publishes the release with the GitHub Actions token. The release tag is:

```text
review-<7-char-commit>
```

The release title is `Review build <short-sha> — <branch>`, and the release is linked to the same
commit used for the emulator handoff (P-017/P-018).

## Assets

| Asset | Build | Purpose |
|---|---|---|
| `zen-monkey-review-profile-<sha>.apk` | `flutter build apk --profile -t lib/main_review_gate.dart` | The review artifact. It includes the local account/profile preview and carries the tooling `INTERNET` permission allowed for review scope (D-34/D-35). |
| `zen-monkey-production-release-<sha>.apk` | `flutter build apk --release` | Offline production-scope check. The workflow fails if `android.permission.INTERNET` appears. The review account/profile UI is not part of this entrypoint. |
| `SHA256SUMS-<sha>.txt` | `sha256sum` | Download-integrity check for both APKs. |

Both APKs currently use the repository's debug signing configuration. They are review artifacts, not
Play Store-signed production deliverables.

## Data boundary

The release contains **no** journal PDF, profile JSON, seed, screenshots, or personal health data.
The workflow checks both APKs for profile-file markers before upload. The review APK's local account
and profile preview only work when the private file is provisioned on that device; the release does
not make the file downloadable. Never upload a private profile or seed to a release, issue, or PR.

Review releases are published as normal GitHub Releases so the newest revision is easy to find.
The title and body identify them as review artifacts; they are not a production release approval.

## Download and verify

Open <https://github.com/lyndon-bot/chakra/releases>, choose the revision by tag/commit, and download:

```bash
# review APK (profile mode, INTERNET permission)
adb install -r zen-monkey-review-profile-<sha>.apk

# optional offline audit build (release mode, zero INTERNET)
adb install -r zen-monkey-production-release-<sha>.apk

# checksum verification
sha256sum -c SHA256SUMS-<sha>.txt
```

On first launch, create a local display name and 4–8 digit passcode in **Account**. The account and
the mapped preview stay in the app's on-device support storage; clearing app data removes them.
The review build makes no network calls for this flow.

## Handoff and failure rules

- A handoff is not complete until the same commit has a GitHub Release URL and the review APK has
  been installed/verified for the emulator handoff (P-017/P-018).
- If the workflow fails, no release exists for that revision; fix the failure and push a new
  revision. Do not hand off a failed-but-tagged revision.
- A rerun for a commit that already has a release is a no-op; the same commit does not get a second
  release.
- The workflow must retain `contents: write` for release creation and must keep the fixed asset list
  and APK audits in place.
- Report the exact release URL, branch, commit, and which asset to install in the handoff.
