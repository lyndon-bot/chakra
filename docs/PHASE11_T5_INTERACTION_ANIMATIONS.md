# Phase 11 — T5 Interaction Animation Integration

**Date:** 2027-01-01 (America/Mexico_City)
**Owner direction:** direct 2027-01-01 request to integrate the companion T5 work
from `feature/3d-visual-passes` (`c47ecce`) into Zen Monkey: six frame packages,
the procedural button press contract, and the polished muscle/exercise renders.
**Status:** implemented, Tester PASS, merged to `develop` at `56d6978`, and
**published in the v1.3.0 production release** on 2027-01-01 ([GitHub release](https://github.com/lyndon-bot/chakra/releases/tag/v1.3.0)).
T5 is recorded as the owner-approved F-036 interactive-motion extension (D-71, no
separate F-ID). See `docs/RELEASES.md` and
`docs/PHASE12_V1_3_0_RELEASE_EVIDENCE.md` for the production artifact and
release evidence.

## Commits

| Area | Commit | Notes |
|---|---|---|
| Companion art/docs merge | `c0e3825` | Merges companion `2cdca09`, `8acc0d2`, `c47ecce`: animation packages/manifests, review GIFs, render scripts, polished atlas/exercises, `MOTION_SPEC.md`, and the T5 brief. |
| Package + wiring integration | `aaeefcd` | Packages under `assets/anim/`; `ZenAnimationPackage`/`ZenFrameAnimation`; F-032 loading replacement; tutorial coach-marks; F-021 burst/ignite; scoreboard idle glow; polished atlas/exercise assets. |
| T5 tests | `f1ca224` | Manifest/frame/parity tests, animation playback/reduced-motion/TickerMode tests, coach-mark/overlay/scoreboard wiring tests. |
| Shared button contract | `5878ccb` | `ZenFilledButton`/`ZenOutlinedButton`/`ZenTextButton` wrappers, all 155 production button constructor call sites migrated, button tests. |
| Motion docs | `cb97e9e` | Integration status, manifest cadence, and scope notes. |
| Tutorial contrast + semantics | `dd0b4a3` | Dark badge behind the white swipe coach-mark; explicit wrapper button-semantics test. |
| Doc corrections | `6ec2974` | Correct T5 branch label and document the flat-theme elevation adaptation. |

## What was integrated

### Animation packages

All six packages are packaged under `assets/anim/` with their `manifest.json`
and **130 RGBA PNG frames** (~14.4 MB on disk):

| Package | Frames / size | Rate | Loop | Reduced motion |
|---|---|---|---|---|
| `loading` | 48 @ 512² | 12 fps | yes (4 s) | static `f0000` |
| `gestures/tap` | 16 @ 256² | 16 fps | yes | static `f0000` |
| `gestures/swipe` | 16 @ 256² | 16 fps | yes | static `f0000` |
| `burst` | 18 @ 512² | 24 fps | once (750 ms) | skip; existing static confirmation remains |
| `chakra/ignite` | 20 @ 256² | 24 fps | once (~833 ms) | static final bead `f0019` (no flash) |
| `chakra/idle_glow` | 12 @ 256² | 24 fps | yes (500 ms) | static `f0000` |

`lib/features/animations/zen_animation_package.dart` mirrors the packaged
manifests; `test/interaction_animation_assets_test.dart` checks names, frame
counts, dimensions, fps, loop flags, and all frame files. The app and
`art/renders/anim/` copies are byte-identical (Tester-verified).

`lib/features/animations/zen_frame_animation.dart` plays the frame sequences
at the manifest rate, stops one-shot packages on their final frame, supports
reduced-motion static/hide rules, respects `TickerMode`, uses bounded image
decode widths, and exposes a completion callback for one-shot packages.

### Wiring

- **Loading:** `lib/features/milestones/boot_quote_loading_view.dart` now shows
  the T5 breathing-monkey loop in the root profile-gate loading row instead of
  the `CircularProgressIndicator`. The F-032 quote view and stream-driven profile
  gate are unchanged: no timer or artificial minimum duration was added. Under
  reduced motion the row shows `f0000`; the profile-transition tests use two
  zero-duration frame turns to flush the stream microtask because the static
  path intentionally has no ticker. Elapsed time remains zero.
- **Tutorial:** `lib/features/tutorial/first_use_tutorial.dart` overlays the
  tap loop on the training-page timer illustration and the swipe-down loop on
  the first page near the existing drag handle. The swipe track has a dark
  focus-canvas badge so its white/gold frames are visible on the cream bar.
  Existing tutorial keys, Skip/Next/Back flow, and draft/swipe-down dismissal
  are preserved; the hint carries the semantics label "Swipe down to close".
- **Data adds:** `lib/features/feedback/activity_feedback_overlay.dart` adds the
  one-shot burst behind the existing check in the F-021 confirmation card. All
  production `confirmLogged()` save paths (workout, meal, water, sleep, cardio,
  body composition) share this card, so the data-add celebration covers the
  required four surfaces. The burst is not anchored to each source control;
  the existing central F-021 overlay is the confirmation surface.
- **Zen Coin rewards:** the F-021 reward notice also plays the one-shot chakra
  ignite after the existing `rewardAppends` stream (the authoritative D-07
  reward path), stays finite, and keeps the reduced-motion static bead. The
  scoreboard heading in `lib/features/economy/economy_scoreboard_page.dart`
  carries the idle-glow coin, visible in both the embedded Home scoreboard and
  the standalone page.
- **Buttons:** `lib/theme/zen_buttons.dart` provides shared wrappers for
  `FilledButton` (plain/icon/tonal/tonalIcon), `OutlinedButton`
  (plain/icon), and `TextButton` (plain/icon). Press-down animates at 100 ms
  `Curves.easeIn` toward 0.97 scale; release animates at 150 ms
  `Curves.easeOut` back to 1.0. The standard Material ripple is retained.
  Reduced motion holds scale at 1.0; disabled buttons do not animate. Caller
  keys are forwarded to the inner Material button so existing keys, semantics,
  and tests remain valid. All 155 production constructor call sites under
  `lib/` were migrated; `styleFrom` helpers remain Material. The flat Zen theme
  has no resting elevation to reduce, so no shadow was invented (documented in
  `MOTION_SPEC.md`).

### Muscle/exercise polish

- `assets/taxonomy/3d/` now carries the polished `body_front.png`,
  `body_back.png`, and 21 `layer_*.png` masks from
  `art/renders/atlas/` (23 files total; the three no-layer groups remain
  absent by design).
- All 411 `assets/exercises/repdb_3d/*.webp` renders are the polished
  mannequin masters and remain filename-identical to `assets/exercises/repdb/`.
- `test/polished_visual_assets_test.dart` byte-compares the 23 atlas files and
  all 411 renders against `art/renders/atlas` and
  `art/renders/exercises`; existing `repdb_3d` compatibility and
  `kUse3dVisualPasses` fallback tests also pass.

## Verification

- **Analyzer:** `$HOME/fvm/bin/fvm flutter analyze` — no issues.
- **Full suite at `6ec2974`:** `flutter test` — **995 tests passed**.
- **Tester review:** independent Tester review at `cb97e9e` confirmed the
  functional implementation, assets, reduced-motion/TickerMode behavior, button
  contract, prior-feature tests, and full-suite/analyzer results. Its only
  blocker was the then-missing evidence document; that document is this file,
  and the related branch-label/elevation documentation corrections are in
  `6ec2974`. Tester also flagged coverage/adaptation notes, addressed by the
  wrapper semantics test and the documented adaptations below.
- **Tester re-review at `9cadec0`:** **PASS** — analyzer clean, 995/995 tests,
  missing-doc/links resolved, branch and flat-theme elevation notes confirmed,
  wrapper semantics test and swipe badge present, review APK bytes/signing and
  asset parity independently checked. No remaining defects in the requested
  scope. Feature-ID/Approver and production-release gates remain pending.
- **Final clean review build:** clean profile build at `6ec2974` with the stable
  review keystore:
  - `build/app/outputs/flutter-apk/app-profile.apk`
  - **134,781,485 bytes** (134.8 MB reported by Flutter)
  - SHA-256
    `7adb32d96744ec2ade34067f891eb7290f94ccf189b4d1c524a662f1327a2ae1`
  - Signer certificate SHA-256
    `1bdd88912bd32ef1f944c90ebaf63ba0a3db2a87ff2a897dfc57116bd020cf48`
    (stable review key)
  - Profile builds carry the existing development-only `INTERNET` permission;
    the production main manifest still has no `INTERNET` permission. The
    production signing/release path was not invoked.
- **Prior features:** F-021, F-027, F-031, F-032, F-034, F-036 and F-036 fallback
  behavior remain green in the full suite. No schema, protocol, or pre-existing
  baseline asset was removed.

## Device / emulator UAT

The clean review build was installed with `adb install -r` on both review
emulators (`emulator-5558` and `emulator-5560`, stable review key), preserving
review data. The owner API 34 production emulator (`emulator-5554`) was not
installed on or altered. Evidence screenshots are local under
`private/review/t5-animations/` and are not committed.

- **Scoreboard:** Home's "Zen coins" heading shows the subtle glowing coin;
  captured from the final build (`43-final-scoreboard.png`).
- **Tutorial:** replaying the app tour showed the first-page swipe coach badge
  (the white/gold trail is visible once frames decode; `41-final-tutorial-swipe-*.png`)
  and the training-page tap ring (`42-final-tutorial-training.png`).
- **Data add:** tapping Home's "Add water" showed the "Logged" confirmation with
  the petal burst behind the check (`32-final-water-burst-device.png`). The
  card auto-dismissed; this was a review-profile data change only.
- Loading loop, chakra ignite, and the press-scale gesture are not represented
  by still UAT screenshots; they are covered by the focused widget tests,
  analyzer, and independent Tester code review.

## Adaptations, limits, and remaining gates

- **Feature/Approval gate:** resolved by owner direction D-71: T5 is recorded as
  the owner-approved F-036 interactive-motion extension (no separate F-ID), was
  merged to `develop` at `56d6978`, and shipped in the v1.3.0 production
  release. Legal/device follow-ups outside this feature remain documented and
  are not waived.
- **Packaging footprint:** the six frame packages remain RGBA PNG as delivered
  (masters in `art/renders/anim/`). They add ~14.4 MB to the profile APK; a
  WebP packaging pass analogous to F-036's idle pack would reduce size but was
  not part of the delivered contract. The final profile APK is 134,781,485 bytes
  versus 119,267,740 bytes for the prior bundle candidate.
- **Burst anchoring:** the burst plays in the existing F-021 confirmation card,
  not anchored over each source control; this avoids touching every save flow
  while preserving the one-shot feedback.
- **Idle cadence:** the packaged manifest and review GIF run `idle_glow` at
  24 fps (12 frames = 0.5 s). The earlier prose in `MOTION_SPEC.md` said 2 s; the
  implementation follows the manifest and the prose was corrected.
- **Button elevation:** the flat Zen button theme has no resting shadow; the
  press/release scale and Material ripple are implemented, while the specs'
  elevation arrow is a no-op and is now documented instead of fabricating a
  mismatched shadow.
- **Loading scope:** the T5 loading package replaces the root profile-gate
  spinner (the F-032 `BootQuoteLoadingView` row), not every local progress
  spinner in the application.
- **Tutorial coverage:** structural tutorial tests default to reduced motion for
  determinism; one dedicated motion-enabled test verifies the tap/swipe frame
  loops, and device UAT confirms both marks are visible.
