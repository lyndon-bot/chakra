# Navigation and Tab Rework — Research and Implementation

**Owner direction (2027-01-01, D-76):** “rework the tabs and navigation do app
research on most effective navigation and ui, pull inspiration from this 8
libraries…”

**Status:** **shipped in v1.5.0+21** (D-77). Published as stable production release
[v1.5.0](https://github.com/lyndon-bot/chakra/releases/tag/v1.5.0) on 2027-01-01
(workflow run `53221719366`).

## Research

The brief listed eight libraries but the list was cut off at “7. magi…”. The
research covered the seven identifiable libraries (AffectUI, Devault, HorizonX,
EvilCharts, beUI, React Bits, and Magic UI) plus platform and mobile-navigation
guidance. The eighth link can be folded into a later pass.

| Source | What it offered | What this rework borrowed |
|---|---|---|
| [AffectUI Segmented Control](https://www.affectui.com/components/segmented-control) | A raised pill/underline that glides and stretches for 2–6 options, icons/counts, 40px+ touch options, selected semantics, roving focus, edge fade for overflow. | Training’s Plans/Library/Log switcher is now a compact animated tray; selected state is exposed to accessibility semantics; a pill glides between options. |
| [AffectUI Tooltip](https://www.affectui.com/components/tooltip) | Icon-only controls keep a real accessible name; tooltips are supplementary, never the only label; show on focus/long-press; touch has no hover. | Profile and quick-log are icon-only with explicit semantic labels plus tooltips for sighted users. Their names do not depend on the tooltip. |
| [Devault React component library](https://devault.design/react-component-library) and [MCP](https://devault.design/mcp) | A large curated corpus of crafted interaction components, usable by agents through MCP/design tokens. | Benchmark for replacing stock platform controls with app-specific, tactile, state-rich chrome. No Devault code or dependency was added. |
| [HorizonX](https://horizonx.so/) | UI kits, textures, shaders, and design assets for polished surfaces. | The T6 ambient garden now sits behind the *entire* shell, so it remains visible around the floating dock and transparent header instead of stopping at an opaque bottom bar. |
| [EvilCharts](https://evilcharts.com/) | Animated, interactive charts; motion serves comprehension rather than decoration. | Existing chart motion (`ZenChartReveal`) is left intact and not interrupted by the shell. Chart-specific motion/tooltips remain a separate content-polish pass; the navigation pass does not crowd data views. |
| [beUI animated tabs](https://beui.dev/guides/framer-motion-animated-tabs) | Sliding indicator shared across tabs, spring settle without much overshoot, selected icons opening, pill/segment/underline variants, reduced-motion jumps, WAI-ARIA-style selection. | The dock selection pill glides with an ease-out settle; selected icons grow slightly; tabs have selected/button semantics; reduced motion sets every duration to zero. |
| [React Bits](https://www.reactbits.dev/c/components) — [Dock](https://reactbits.dev/components/dock), [Pill Nav](https://reactbits.dev/components/pill-nav), Bubble Menu | macOS-style floating dock with magnification/launch bounce; pill navigation with a sliding active dot; a floating circular action that expands into items. | Floating navigation dock with a gliding active pill, and a circular quick-log bubble that opens a staggered action sheet. Heavy magnification/3D hover effects were deliberately not used on touch. |
| [Magic UI](https://magicui.design/) | Landing-page moving backgrounds and text effects. | Used as restraint guidance: rich motion belongs in the ambient garden and reward moments, not in persistent navigation chrome. No new moving text or glass layers were added to the shell. |
| [Apple HIG — Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars) | Tab bars navigate, not act; keep them visible; fewer tabs are easier; include labels; floating bottom surface; reserve badges for critical information. | Four labelled destination tabs in the dock; Profile moved out to an identity control; quick logging is a separate action, not a fake tab. Labels are always visible. |
| [UXPin — Mobile navigation design 2026](https://www.uxpin.com/studio/blog/mobile-navigation-examples/) | 3–5 primary destinations; bottom placement for thumb reach; FABs for one dominant action; bottom sheets for progressive disclosure; 44/48px targets; clear active state; familiar patterns. | Four primary destinations plus a separate quick-log action; quick-log opens a bottom sheet; 48dp actions; selected pills/labels; no novel gesture required. |
| [Oura — How to use the Oura app](https://support.ouraring.com/hc/en-us/articles/360058599753-How-to-Use-the-Oura-App) | Three main sections, a `+` action for logging, and profile/settings via an account/menu affordance rather than a primary section. | Reinforced the “navigation regions + separate capture action + account identity” split. Profile is now the top-right identity avatar; quick log is a distinct action. |

## Final navigation map

- **Top bar:** brand mark/name at left; **Profile avatar** at right.
  - The avatar opens the existing Profile surface (still screen index 4 for
    local usage-event context). There is no fifth dock tab.
  - Selected Profile state is a filled brand avatar with a gold ring.
- **Floating dock:** four labelled destinations — Home, Training, Nutrition,
  Wellbeing — with a sliding active pill and selected icon state.
  - The dock is constrained to 520dp max width and floats above the ambient
    canvas.
  - If Profile is active, the dock pill fades out and holds its last position;
    it glides back when a destination is chosen.
- **Quick log:** a separate circular action bubble beside the dock (not inside
  it, never selected). It opens a bottom sheet with Start workout, Log meal,
  and Add water; the shell owns the actual navigation/logging side effects.
- **Training section tabs:** Plans / Library / Log now use
  `ZenSegmentedTabs` (gliding tray pill) instead of the stock Material
  segmented button.
- **Existing motion retained:** the T6 300ms tab crossfade, tab mist wipe, and
  `tab_swipe.wav` still run for top-level changes, including opening Profile
  from the avatar.

### Why this shape

- Four labelled primary destinations follow the 3–5 rule and keep every label
  readable at phone width.
- Profile is secondary identity/settings, not a daily practice destination;
  moving it to the top bar frees the dock for four equal destinations.
- Quick logging is an action, so it is separate from navigation (AffectUI/
  Apple HIG pattern) and uses progressive disclosure via a bottom sheet.
- The review build and UI tests keep the existing T6 wipe/sound rather than
  adding a second competing transition system.
- No React/JavaScript runtime, package, permission, schema, or network path was
  added. The inspiration is translated into Flutter-native widgets.

## Interaction and accessibility contract

- Dock items and quick-log meet 48dp touch targets; dock labels always render.
- Dock and segment tabs expose button + selected semantics with explicit
  labels; text children are excluded from duplicate announcements.
- The top-bar avatar exposes `button`, `selected`, and label `Profile`.
- Quick-log exposes label `Quick log` and hint “Start a workout, log a meal, or
  add water”; its three sheet rows expose full title+subtitle labels.
- Reduced motion:
  - dock pill/icon motion and segment pills jump instantly;
  - top-bar ring/initial transition is zero-duration;
  - quick-log press scale is zero-duration;
  - the quick-log sheet uses `AnimationStyle.noAnimation`.
- Labels use scale-down fitting inside fixed dock slots so 200% text does not
  overflow or push the dock; the quick-log sheet is scrollable with text
  scaling.
- The T6 tab wipe/overlay remains reduced-motion aware.

## Implementation

- [`lib/app/app_navigation.dart`](../lib/app/app_navigation.dart): destination
  model, top bar, dock, quick-log bubble.
- [`lib/app/quick_log_sheet.dart`](../lib/app/quick_log_sheet.dart):
  presentation-only bottom sheet returning a `QuickLogAction`.
- [`lib/theme/zen_segmented_tabs.dart`](../lib/theme/zen_segmented_tabs.dart):
  reusable animated segment tray used by Training.
- [`lib/app/app_shell.dart`](../lib/app/app_shell.dart): moved ambient backdrop
  behind the transparent Scaffold; four-tab dock + Profile avatar + quick-log
  action; existing tab stack retained.
- [`lib/features/workout/workout_module_page.dart`](../lib/features/workout/workout_module_page.dart):
  Training sections now use `ZenSegmentedTabs`.
- Tests: new `test/navigation_rework_test.dart` (dock selection/semantics,
  hidden pill under Profile, profile avatar, quick-log bubble, sheet actions,
  segment semantics, 200% text at 320dp) and a full-shell quick-log water test
  in `test/p2_integration_test.dart`. Existing shell/navigation tests now use
  dock/profile keys.

### Review screenshots (review emulator, 1080×2400)

- [Home shell](evidence/navigation/home-shell.png)
- [Training tabs](evidence/navigation/training-tabs.png)
- [Quick-log sheet](evidence/navigation/quick-log-sheet.png)
- [Profile selected state](evidence/navigation/profile-state.png)

## Verification

- Analyzer clean; full suite **1023/1023** (1015 pre-existing + 7 new navigation
  chrome tests + 1 full-shell quick-log water test).
- Review-signed profile APK built and installed **on review emulator
  `emulator-5558` only** (review data preserved); Home, Training, quick-log
  sheet, and Profile screens were checked at 1080×2400. No RenderFlex/Flutter
  errors were observed; owner API 34 data was not touched.
- Released as v1.5.0+21 under D-77: production tag `v1.5.0` at merge commit
  `4e756bf`, workflow run `53221719366` success, published APK 140,973,483 bytes
  and SHA-256 `7be71f5dd2e6089bc6f4c6e750d7ff6d6b22583e7128e9da3daa81d617ae8352`;
  downloaded checksum, production certificate, zero `INTERNET`, version 1.5.0+21,
  and all animation/sound assets verified. See
  [PHASE17_V1_5_0_RELEASE_EVIDENCE.md](PHASE17_V1_5_0_RELEASE_EVIDENCE.md).

## Deliberately deferred

- Global typography/density pass and page-level progressive-disclosure pass.
- Progress page’s Material `TabBar`/surface tabs and settings/form segmented
  controls.
- Tablet navigation rail/sidebar adaptation.
- EvilCharts-inspired chart hover/tooltip pass; current chart reveal is
  retained.
- Owner review of the eighth library link that was truncated in the brief.
