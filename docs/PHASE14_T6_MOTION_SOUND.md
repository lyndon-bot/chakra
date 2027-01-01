# Phase 14 — T6 Launch, Ambient, Shimmer, Wipe, and Offline Sound

**Date:** 2027-01-01 (America/Mexico_City)
**Owner direction:** direct 2027-01-01 request to implement the companion T6
motion set: the 36-frame app-open garden reveal, three ambient scroll layers,
24-frame loading-card shimmer, 12-frame tab mist wipe, and the 9-file synthesized
sound library with manifest-driven event/gain/rate-limit/silent-mode rules.
**Status:** implemented and **shipped in the v1.4.0 production release**
(animation playback flicker fixed in the v1.4.1 hotfix; see
[PHASE16_V1_4_1_ANIMATION_HOTFIX.md](PHASE16_V1_4_1_ANIMATION_HOTFIX.md))
(published 2027-01-01; main merge/tag commit `6ff5710`, workflow run
`53187277329`). See [PHASE15_V1_4_0_RELEASE_EVIDENCE.md](PHASE15_V1_4_0_RELEASE_EVIDENCE.md)
for published artifact verification. Local analyzer/test and review-emulator
spot checks are recorded below; independent Tester review and full device UAT
(especially audible sound and mid-animation frame timing) remain open
follow-ups.

## Branches and commits

| Area | Commit | Notes |
|---|---|---|
| Base | `2def8bb` | `fix/body-2d-map` (post-v1.3.0 owner-directed 2D body-map revert) |
| T6 branch | `feature/t6-motion-sound` | Stacked on the body-map fix so the next review build includes both owner requests |
| Companion T6 merge | `f169e28` | Merges companion `2a4555c`, `945a3a5`, `18f39ba`: T6 frames/manifests, review GIFs, scripts, sound WAVs, and handoff docs |
| App integration | `031e7bc` | Packages/wiring, tests, docs |

## What was integrated

### T6 animation packages

All packages are copied under `assets/anim/` with their `manifest.json`
(264 new RGBA PNG frames; 36,495,995 bytes across 270 files including the six
manifests) alongside the 10-file sound library (278,699 bytes):

| Package | Frames / size | Rate | Loop | Reduced motion |
|---|---|---|---|---|
| `launch` | 36 @ 600×760 | 12 fps (3 s) | once | final frame `f0035` statically |
| `ambient/far` | 48 @ 512² | 12 fps | yes | hide; parallax 0.15, opacity 0.5 |
| `ambient/mid` | 72 @ 512² | 12 fps | yes | hide; parallax 0.4, opacity 0.35 |
| `ambient/near` | 72 @ 512² | 12 fps | yes | hide; parallax 0.75, opacity 0.22 |
| `card_shimmer` | 24 @ 512×320 | 12 fps | yes | static `f0000` |
| `tab_wipe` | 12 @ 512² | 300 ms playback | once | skip wipe (instant crossfade) |

`zen_animation_package.dart` gains T6 metadata and `aspectRatio`, parallax
factor, and opacity fields; `zen_frame_animation.dart` gains non-square aspect
handling and an optional playback-duration override. The existing T5 loading,
tutorial, burst, ignite, and idle-glow behavior is unchanged.

Wiring:

- **Launch:** `AppLaunchReveal` (`lib/features/animations/app_launch_reveal.dart`)
  is a non-dismissible overlay above `ActivityFeedbackOverlay`, enabled by
  production `lib/main.dart` with `showLaunchReveal: true`. It plays once for
  the 3 s package, holds the static final frame under reduced motion, fades out
  over 420 ms under normal motion (instant removal under reduced motion), blocks
  pointer/semantics input with a modal barrier/`BlockSemantics`, and triggers
  no sound. The flag defaults to false in `ZenMonkeyApp` so widget tests and
  embedding harnesses can interact immediately.
- **Ambient backdrop:** `ZenAmbientBackdrop`
  (`lib/features/animations/zen_ambient_backdrop.dart`) sits behind the
  `AppShell` tab stack. A depth-0 **vertical** `ScrollNotification` listener
  supplies the active offset; each layer translates by `offset × factor`,
  wraps modulo 512 px, and applies the manifest opacity cap. Reduced motion
  removes the entire backdrop; offstage/route-covered tickers pause through
  `TickerMode`. Frames decode at 256 px with `scale: 0.5` (keeping the logical
  512 px tile), use `gaplessPlayback` so a newly requested frame never blanks
  the layer, and apply opacity through `Image.opacity` rather than a full-screen
  `Opacity`/saveLayer. The opaque launch overlay disables underlying tickers
  until it has finished fading, so the launch's own loop, loading view, and
  ambient backdrop cannot burn frames behind the reveal.
- **Loading cards:** `ZenCardShimmer`
  (`lib/features/animations/zen_card_shimmer.dart`) replaces card-level loading
  spinners on the Home reflection card, economy scoreboard, workout module and
  its plan/history tabs, nutrition, sleep/water, progress tabs, muscle progress,
  and milestone/reflection library loading states. Loading semantics labels are
  preserved and `f0000` is used under reduced motion.
- **Tab switch:** the shell crossfade is now 300 ms and `_ZenTabStack` overlays
  the 12-frame `ZenTabMistWipe` over that window (the manifest's suggested
  24 fps / 500 ms is overridden to match the required 300 ms crossfade).
  `tab_swipe.wav` plays once on tab selection; the wipe is skipped under
  reduced motion.
- **Sound library:** 9 generated WAVs (275,136 bytes; 268.7 KiB) plus
  `manifest.json` are packaged under `assets/sound/`. `ZenSoundService`
  mirrors the manifest's files, gains, per-second limits, loop flag, reduced
  motion cap (0.5) / loading-pad disable, sounds-enabled preference, and
  never-autoplay gate. A local Android `SoundPool` channel
  (`zen_monkey/interaction_sound`, no new pub dependency) preloads the assets,
  suppresses playback in `RINGER_MODE_SILENT` or at zero media volume, uses the
  media stream, and implements loop start/stop for `loading_pad.wav`.

Sound trigger wiring: shared `Zen*` buttons (`tap_soft`), tab controller
(`tab_swipe`), settings/reminder switches (`toggle_on`/`toggle_off`), card and
sheet opens (`card_open`), log confirmations via `FeedbackService` when the
handler is attached (`data_add`, replacing the legacy OS click to avoid a
double cue), chakra reward notices (`chakra_reward`), profile-form validation
failures (`error_soft`), and the F-032 loading row (`loading_pad`, gated until
the launch has finished and disabled under reduced motion).

## Metadata corrections

The companion card-shimmer manifest recorded 512² despite the rendered 512×320
frames; it now records the actual size and the static `f0000` rule. The copied
ambient/tab-wipe reduced-motion strings were clarified, and
`art/scripts/render_anim_ambient.py` was updated so regenerated manifests keep
the corrected dimensions/rules. Frame bytes were not changed. App and
`art/renders/anim/` copies remain byte-identical (checked by test).

## Tests and verification

- **Analyzer:** `fvm flutter analyze --no-pub` reports no issues.
- **Full suite:** `fvm flutter test --no-pub` — **1013 passed** (final run 3:24 under emulator load), including
  the new T6 tests.
- **Animation asset test:** all twelve T5/T6 packages match their manifests and
  frames (394 frames total; 264 T6 frames), and all T6 packaged frames/manifests
  byte-match `art/renders/anim/`.
- **T6 widget tests:** launch playback/fade/removal, static final frame under
  reduced motion, ambient opacity caps/parallax wrap/reduced-motion omission,
  half-resolution decode metadata, shimmer 512:320 geometry and static
  fallback, tab wipe 300 ms timing and reduced-motion skip.
- **Sound tests:** manifest/file parity and all nine files, sounds-enabled
  silence, event-file/gain mapping, one-second rate limits, reduced-motion gain
  cap and loading-pad disable, `canPlay` silent/zero-volume suppression, launch
  gating and loop stop, save confirmation using `data_add` instead of the OS
  click, and shared-button event emission under reduced motion.
- **App-open integration:** the full `ZenMonkeyApp` boot test with
  `showLaunchReveal: true` confirms the launch overlay covers the boot canvas
  and removes itself after the hold.
- **Pre-release review build:** all-ABI review-signed profile APK at
  `build/app/outputs/flutter-apk/app-profile.apk` — **168,929,136 bytes**
  (168.9 MB); SHA-256
  `fae0e808d11a5b8162d78a997674a98ae1a783c958be754aca840f0614faf675`;
  review certificate SHA-256
  `1bdd88912bd32ef1f944c90ebaf63ba0a3db2a87ff2a897dfc57116bd020cf48`.
  It contains all three ABIs and the T6 assets. The profile build carries the
  existing development-only `INTERNET` permission; the production main manifest
  remains free of it. No production signing/release path was invoked.
- **Review-emulator spot check (emulator-5558):** the final all-ABI review
  build installed and launched without fatal errors. The T6 launch overlay
  mounts on cold start (dark canvas + light system-bar icons) and the app
  transitions to Home; the ambient layers render behind Home and Training
  content without blocking interaction. The profile emulator was heavily
  CPU-constrained (the pre-T6/T5 profile app also showed high CPU on its
  software renderer) and `screencap` calls took multi-second latency, so the
  mid-reveal animation and 300 ms wipe were not captured as device stills;
  those are covered by widget timing/golden checks instead. The native
  SoundPool channel initialized at startup without crashing; audible output,
  silent-mode suppression, and media-volume behavior still need an independent
  listen/silent-mode check. Local evidence is under
  `private/review/t6-motion-sound/` (ignored by git).

## Assets, permissions, and release state

- New app assets are ~36.5 MB uncompressed (frames plus manifests) and ~0.28 MB sound; this is
  intentionally a review-stage addition and is called out for size review.
  Profile APK size and signing are reported above.
- No new third-party audio dependency was added. The production
  `android/app/src/main/AndroidManifest.xml` remains free of `INTERNET`;
  profile builds retain the existing development-only `INTERNET` permission
  from `android/app/src/profile/AndroidManifest.xml`.
- No release, tag, push, or merge to `main`/`develop` was performed. The body-map
  2D revert remains in this branch's history.
- Existing legal/device gates (P1.8 legal/credits/ES, F-028 legal/copy, B-012,
  physical F-031 confirmation, P1.6 remote branch protection, P5.3 design/wiring)
  are not waived. Sound output requires real-device/emulator verification of
  silent mode, media volume, and the native channel; see verification below.
