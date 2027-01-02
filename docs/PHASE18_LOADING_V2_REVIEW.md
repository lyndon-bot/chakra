# Phase 18 — Loading Loop v2 Review Proposal

**Date:** 2027-01-01 (America/Mexico_City)
**Owner direction:** direct request to implement the new animations from
`HANDOFF — Zen Monkey 3D Visual & Motion Package` (source:
`feature/3d-visual-passes`, worktree `../chakra-3d-visual-passes`, loading
commit `ca5183b`).
**Status:** implemented on `review/loading-v2` **only**; not merged, pushed,
published, or released. Loading v2 remains a proposal pending F-ID allocation
and Approver sign-off.

## 1. Handoff audit

The handoff's static passes and T5/T6 motion set are already integrated in the
current production line. The audit below avoids re-replacing assets that the
owner already accepted (or explicitly reverted).

| Handoff task | Current state | This branch |
|---|---|---|
| **T1 Avatar swap** | Owner-approved F-036; 3D scene/figure/front WebP passes and the `kUse3dVisualPasses` baseline toggle shipped in v1.3.0. | No change. |
| **T2 Idle flipbook** | 120 idle WebP frames (five stages × 24), ~12 fps, reduced-motion static frame, ticker pause, hue/clothing/semantics preservation; shipped. | No change. |
| **T3 Body atlas** | Explicitly superseded by owner direction **D-72**: body maps use the accepted 2D SVG diagrams; 3D atlas assets are not packaged (masters remain archived). | Not reintroduced. Awaiting a new explicit owner direction before reviving the 3D body atlas. |
| **T4 Exercise imagery** | Owner-approved F-036; all 411 staged `repdb_3d` WebPs are packaged behind the same visual-pass toggle while accepted RepDB baselines remain. | No change. |
| **T5 Interaction animations** | Loading v1, gestures, burst, chakra ignite/idle and their wiring shipped in v1.3.0. | **Loading v2** (the one missing package) added behind `ZEN_LOADING_V2`; v1 retained. |
| **T6 Ambient + sound** | Launch reveal, three ambient layers, card shimmer, tab wipe, nine WAV files + manifest, and wiring shipped in v1.4.0; playback flicker fixed in v1.4.1. | No change. |
| **Sound library** | `assets/sound/` has the nine generated WAVs and manifest; wiring and silent-mode rules remain as shipped. | No change. |

The handoff's `ca5183b` commit also updated `docs/MOTION_SPEC.md` with newer
motion-contract proposals (0.98 press + warm glow, card-tap scale, spring pill,
600 ms mode fade, 1,200 ms ring reveal, soft press/tab haptics). Those are
**not** applied here: they differ from the owner-approved, tested production
motion contract (0.97 flat press, ease-out dock/segment pills, existing
completion haptics) and need a separate explicit motion-direction decision.
This branch is scoped to the missing animation asset package.

## 2. Loading v2 implementation

- Source: companion commit `ca5183b`; 48 transparent 512×512 PNG frames, 12 fps,
  4 s seamless loop, reduced-motion static `f0000`, manifest name
  `loading_loop_v2`.
- Copied byte-identically into `art/renders/anim/loading_v2/` (masters) and
  `assets/anim/loading_v2/` (packaged), with `art/scripts/render_anim_loading2.py`
  for regeneration and `art/renders/review/anim_loading_v2.gif` for review.
- `lib/features/animations/zen_animation_package.dart` adds
  `zenLoadingAnimationV2`, `kUseLoadingLoopV2` and `zenActiveLoadingAnimation`.
- `lib/features/milestones/boot_quote_loading_view.dart` plays
  `zenActiveLoadingAnimation`; the loading-pad sound and semantics did not
  change.
- Package count is now 13 (both loading variants): **442 animation frames**
  (394 prior + 48 v2 frames).
- Review preview: [loading v2 GIF](../art/renders/review/anim_loading_v2.gif);
  [loading v2 contact sheet](evidence/loading_v2/loading-v2-contact-sheet.png).

![Loading v2 frames 0, 12, 24, and 36](evidence/loading_v2/loading-v2-contact-sheet.png)

### A/B switch

`ZEN_LOADING_V2` is a compile-time switch and **defaults to false**, so the
accepted v1 loading loop remains the baseline in normal builds. To preview the
proposal:

```bash
fvm flutter run --dart-define=ZEN_LOADING_V2=true
# review-signed profile build (normal app entrypoint):
set -a; . private/signing/secrets.env; set +a
REVIEW_KEYSTORE_PATH="$PWD/private/signing/review.keystore" \
  fvm flutter build apk --profile -t lib/main.dart \
  --dart-define=ZEN_LOADING_V2=true
```

Build with `--dart-define=ZEN_LOADING_V2=false` (or omit it) for the v1
baseline. The previous 3D visual-pass comparison remains
`--dart-define=ZEN_3D_VISUAL_PASSES=false`.

## 3. Tests

- `test/interaction_animation_assets_test.dart`: both loading variants included
  in manifest/frame validation, A/B selection test, and v2 master/packaged
  parity.
- `test/zen_frame_animation_test.dart`: loading v2 advances at the manifest rate.
- `test/boot_quote_loading_test.dart`: boot gate looks up the active package's
  frame key, so the same tests pass with and without `ZEN_LOADING_V2=true`.
- Analyzer clean.
- Targeted asset/frame/boot tests: **26/26** with default v1 and **26/26** with
  `--dart-define=ZEN_LOADING_V2=true`.
- Full suite: **1035/1035** with the default v1 baseline (three new tests
  versus the 1,032-test Home revision).
- Review build: review-signed profile APK built from this branch with
  `ZEN_LOADING_V2=true` (SHA-256
  `155e8f71d1a9ca3f0c624e39cd6d79984e72f3e92aea71daebc94605838b838c`)
  and installed on the review emulator `emulator-5558`; review data remained
  present and the app launched to Home with no observed Flutter/RenderFlex
  exceptions. The boot loading row is transient under the app-launch reveal,
  so its rendered frames were reviewed from the v2 contact sheet above and its
  in-app selection from the dual-flag boot widget tests. Owner API 34 emulator
  `emulator-5554` was untouched.

## 4. Gate and release state

- No F-ID has been allocated for loading v2 and no Approver sign-off has been
  recorded; it is an unreleased proposal.
- Current v1 assets remain packaged and selected by default; no accepted asset
  was overwritten.
- Body maps remain the accepted 2D SVG baseline per D-72.
- No production release, version bump, merge to `main`/`develop`, or unstable
  GitHub pre-release was performed.
- No schema, permission, network, or dependency changes; production manifest
  remains zero-`INTERNET`.
