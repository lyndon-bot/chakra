# Phase 18 — Loading Loop v2 Review and Activation

**Date:** 2027-01-01 (America/Mexico_City)
**Owner direction:** direct request to implement the new animations from
`HANDOFF — Zen Monkey 3D Visual & Motion Package` (source:
`feature/3d-visual-passes`, worktree `../chakra-3d-visual-passes`, loading
commit `ca5183b`), followed by an explicit release-scope selection to
**enable loading v2 by default** for production release v1.6.0.
**Status:** owner-approved activation and **shipped in v1.6.0+22** (D-81).
Loading v2 is enabled by default under the F-036 interactive-motion extension;
v1 remains packaged and can be selected with `ZEN_LOADING_V2=false` for A/B.
Release evidence: [PHASE19_V1_6_0_RELEASE_EVIDENCE.md](PHASE19_V1_6_0_RELEASE_EVIDENCE.md).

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
| **T5 Interaction animations** | Loading v1, gestures, burst, chakra ignite/idle and their wiring shipped in v1.3.0. | **Loading v2** (the one missing package) added and activated for v1.6.0; v1 retained behind `ZEN_LOADING_V2=false`. |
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

`ZEN_LOADING_V2` is a compile-time switch and **defaults to true** for v1.6.0.
Loading v2 is therefore the production loading loop; the accepted v1 loop stays
packaged for comparison:

```bash
fvm flutter run                                  # loading v2 (default)
fvm flutter run --dart-define=ZEN_LOADING_V2=false  # v1 baseline A/B
```

The 3D visual-pass comparison remains `--dart-define=ZEN_3D_VISUAL_PASSES=false`.

## 3. Tests and release verification

- `test/interaction_animation_assets_test.dart`: both loading variants included
  in manifest/frame validation, A/B selection test, and v2 master/packaged
  parity.
- `test/zen_frame_animation_test.dart`: loading v2 advances at the manifest rate.
- `test/boot_quote_loading_test.dart`: boot gate looks up the active package's
  frame key, so the same tests pass with either loading variant.
- Analyzer clean.
- Targeted asset/frame/boot tests: **26/26** with loading v2 default and
  **26/26** with `ZEN_LOADING_V2=false`.
- Full release-gate suite: **1036/1036** with loading v2 default.
- Published production release: [v1.6.0](https://github.com/lyndon-bot/chakra/releases/tag/v1.6.0)
  — merge `823d079`, workflow run `53241488678`, APK **153,362,346 bytes**
  (SHA-256 `b5131364210e6b69a9a8cb1594ab287e3583599dd530be78b8f55a6201f265d9`),
  production certificate `3446dedd…eef0`, zero `INTERNET`, version `1.6.0+22`.
  The published APK contains 442 animation frames (both loading loops, 13
  manifests), nine WAVs, nine 3D accessory WebPs, and the starter profile; no
  private profile/PDF assets. See
  [PHASE19_V1_6_0_RELEASE_EVIDENCE.md](PHASE19_V1_6_0_RELEASE_EVIDENCE.md).
- Review: loading v2 was reviewed from the contact sheet above and through the
  dual-flag boot widget tests; the loading row is transient under the
  app-launch reveal. Review builds were installed only on emulator-5558;
  review data was preserved and owner API 34 emulator-5554 was untouched.

## 4. Gate and release state

- The owner explicitly selected **Enable loading v2 by default** for v1.6.0 on
  2027-01-01. Loading v2 is recorded as a continuation of the F-036
  interactive-motion extension (no separate new F-ID was created, following the
  T5/T6 precedent). The owner’s activation is the sign-off for this release.
- Both loading variants remain packaged; v1 is selectable with
  `ZEN_LOADING_V2=false`. No accepted asset was overwritten; loading v1 is
  retained as the A/B baseline.
- Body maps remain the accepted 2D SVG baseline per D-72.
- **Published** in v1.6.0+22 under D-81; merge `823d079` and tag `v1.6.0`.
  Evidence: [PHASE19_V1_6_0_RELEASE_EVIDENCE.md](PHASE19_V1_6_0_RELEASE_EVIDENCE.md).
- No schema, permission, network, or dependency changes; production manifest
  remains zero-`INTERNET`.
