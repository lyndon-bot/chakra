# Home Timeline, Lazy-Load, and 3D Accessory Revision

**Status:** shipped in **v1.6.0+22** (D-81), production release [v1.6.0](https://github.com/lyndon-bot/chakra/releases/tag/v1.6.0).
**Owner direction (2027-01-01):** “fix tab transition animiation, make all components lazy load with animations, reorganize the home page using the same modern ui elements that we previously looked at, but conduct further research and make a new revision, for sections like recent ledger, add design pricipals like show last 5, make this section more like a timeline, do research of components, do the same thing for the logs, also make sure the accesories for the monkey are also in 3d”

This revision shipped with the loading-loop v2 activation and the Home shared-room
button. Release evidence: [PHASE19_V1_6_0_RELEASE_EVIDENCE.md](PHASE19_V1_6_0_RELEASE_EVIDENCE.md).

## 1. Research pass

The revision reuses the component corpus from the navigation research and adds
focused research on activity feeds, timelines, progressive disclosure, and
scroll reveal.

| Source | What it contributed | Application in this revision |
|---|---|---|
| [AffectUI — Agent Activity Log](https://www.affectui.com/components/agent-activity-log) | Log entries read as sentences; kind icons; relative + absolute time; groups can mute less important events; live additions at the bottom; rail is decorative and must be hidden from assistive tech. | A single accessible local-log sentence per entry; kind icon + accent; friendly relative day label for today/yesterday and a concrete date for older rows; one decorative rail; list semantics. |
| [beUI](https://beui.dev/) timeline and scroll-reveal components | Vertical rail with icon nodes, compact rows instead of stacked cards, subtle entrance. | `ZenTimeline` rail/node/row primitive; a single reveal per section; per-entry stagger is short and not replayed on every rebuild. |
| [shadcn.io — Timeline blocks](https://www.shadcn.io/timeline-block) | Day/quiet-time labels, current-event emphasis, compact activity rows, and a hard distinction between preview and full timeline. | Ledger and local logs are previewed as **latest 5**; “Open ledger” / “View all logs” lead to the complete timeline. Day boundaries are visible without extra chrome. |
| [AI Design Components — Displaying timelines](https://raw.githubusercontent.com/ancoleman/ai-design-components/main/pages/docs/skills/frontend/displaying-timelines.md) | Chronological order, one metadata line, readable relative and absolute timestamps, compact visual rhythm, virtualization for long runs. | Newest-first order; compact single-line metadata; semantic day labels (relative for today/yesterday, date otherwise); full 30-day views load a limited recent slice, not an unbounded history. |
| [NN/g — Progressive disclosure](https://www.nngroup.com/articles/progressive-disclosure/) | Defer secondary detail and keep the primary decision in the first glance; provide a clear continuation path. | Home answers “what happened recently?” with five items per family, then offers the full ledger/logs. Deeper Home modules remain available in a lazy-loaded scroll rather than being deleted. |
| [React Bits — Animated List](https://reactbits.dev/components/animated-list) | Rows can settle in with a small translation/fade without turning the list into a carousel; selection motion is separate from content motion. | Timeline rows use a short upward fade on first build; whole Home sections use one reveal wrapper so children do not duplicate motion. |
| [Oura — How to use the Oura app](https://support.ouraring.com/hc/en-us/articles/360058599753-How-to-Use-the-Oura-App) | Main sections surface current state and logging, with deeper history elsewhere in the app. | Today hero first, Recent hub second, and the full ledger/log experiences behind one tap. |

Earlier navigation research — AffectUI, Devault, HorizonX, EvilCharts, beUI,
React Bits, Magic UI (the brief’s eighth link remains truncated after “magi…”),
Apple HIG, UXPin, and Oura — still governs the dock, tabs, pill motion, and
component language. No new library dependency was added.

## 2. Design decisions

### 2.1 Recent hub

- Home has one compact **Recent** section with a `LAST 5` badge and a segmented
  Ledger/Logs switch instead of an embedded full economy module card wall.
- **Ledger** is a live stream of the newest five transactions. **Logs** starts
  its four-source query only when its segment is first selected.
- Each preview keeps its own error/empty/loading state and a footer action.
  **Open ledger** opens `EconomyScoreboardPage`; **View all logs** opens
  `RecentLogsPage`.
- “Latest 5” is a preview boundary, not a truncation of stored data. The full
  pages show every entry in their window.

### 2.2 Timeline primitive

`lib/theme/zen_timeline.dart` provides `ZenTimeline`, `ZenTimelineEntry`, and
`ZenTimelineTextItem`:

- vertical decorative rail with one icon node per entry;
- rows rather than a stack of nested cards;
- a single semantics sentence per row and an excluded rail;
- staggered `ZenReveal` on first build, zero under reduced motion;
- date/day metadata supplied by the caller so relative labels stay honest.

`ZenLedgerTimeline` and `LocalLogTimeline` adapt their domain values into this
primitive. The full ledger page uses the same timeline and now defaults to the
latest five with **Show all N entries**; the workout Session log defaults to
the latest five with **Show all N sessions**.

### 2.3 Local log model

`lib/features/activity/local_logs.dart` aggregates manual local rows from
workouts, meals, sleep, and water for the last 30 days:

- filters empty manually started workouts (no completed sets or metadata);
- sorts newest first with a deterministic tie-break;
- derives friendly `Today` / `Yesterday` / `Jan 1` labels from the shared
  local-day service;
- returns both the limited preview and the total count.

`RecentLogsPage` shows loading shimmer, a retry state, an honest empty state,
and the full 30-day timeline. The page footer reports the window and total.

### 2.4 Lazy loading with animation

The scope implemented is deliberately concrete:

- **Top-level tabs:** `ZenTabStack` builds a destination on first access and
  preserves its state afterward. The previous and next pages are onstage
  together during the transition; outgoing fades/slides out while incoming
  fades/slides in, rather than swapping instantly and animating only inward.
  Inactive pages are `Offstage`, their tickers are muted, and pointer events
  are ignored. The existing T6 mist wipe can still play over the crossfade.
- **Training inner tabs:** Plans/Library/Log use the same lazy stack with its
  own 220 ms transition and no mist wipe.
- **Home sections:** `CustomScrollView` + `SliverList` build sections as they
  approach the viewport (`cacheExtent: 400`). Each section is kept alive after
  first build and wrapped in one `ZenReveal`, so state is not lost while
  scrolling away. Heavy modules are therefore not constructed at startup.
- **Hub and full pages:** Ledger subscribes immediately (live); logs are read
  on first selection; the full Recent logs page reads on open. Loading is
  represented by the existing shimmer.
- **3D accessories:** a worn accessory's image layers are loaded only when the
  item is equipped and fade in on first decode; outfit changes crossfade.
- **Not claimed:** every leaf widget in every module is not independently
  lazily built. The lazy boundaries above are the tested contract.

### 2.5 3D accessory layers

The 2D vector clothing painter was replaced by shaded 3D renders for the normal
app path, keeping the old painter as the explicit `kUse3dVisualPasses = false`
fallback:

- `art/scripts/zen_render/accessories.py` procedurally builds the seven
  accessory kinds in Blender on the same 600×760 stage camera/lights and the
  same monkey coordinate system:
  headband, glasses, blossom crown, scarf, beads, sash, wristbands.
- Each kind renders as a neutral shaded base WebP; blossom crowns and beads
  also render an accent layer for their cores. Layers are converted to
  grayscale WebP so Flutter's `ColorFiltered`/`BlendMode.modulate` applies the
  seeded base and accent colors while preserving 3D lighting.
- Accessories reuse the same geometry across all five stages and stay static
  at the rest pose, matching the previous overlays. They are composited below
  the stage front pass and above the figure, as the 2D overlays were.
- Layers live at `assets/avatars/3d/accessories/` and are included in the
  asset manifest. All seven accessory kinds and both accent layers have
  render asset tests. The 2D fallback remains original project vector work.

### 2.6 Home information architecture

New order: compact header → Today hero → **Recent** hub → daily quote →
workout momentum → monkey avatar → progress → encouragement → goals → charts
→ weekly recap → insights → local footer. The embedded full economy module
was removed from Home in favor of the hub; the quote hero keeps the first
glance short, and the deeper analytic sections remain after the core identity
and capture modules. The header uses `headlineSmall` instead of the previous
larger title so the first viewport reaches the hub sooner.

## 3. Implementation map

| Concern | Files |
|---|---|
| Lazy tab stack / crossfade | `lib/app/zen_tab_stack.dart`, `lib/app/app_shell.dart`, `lib/features/workout/workout_module_page.dart` |
| Timeline primitive | `lib/theme/zen_timeline.dart` |
| Local log aggregation/page | `lib/features/activity/local_logs.dart`, `local_log_timeline.dart`, `recent_logs_page.dart` |
| Recent hub | `lib/app/home_recent_hub.dart` |
| Lazy Home slivers | `lib/app/home_page.dart` |
| Ledger timeline + show all | `lib/features/economy/economy_timeline.dart`, `economy_scoreboard_page.dart` |
| 3D accessories | `art/scripts/zen_render/accessories.py`, `art/scripts/render_accessories.py`, `art/scripts/pack_accessory_webp.py`, `lib/features/avatar/avatar_accessory_assets.dart`, `lib/features/avatar/monkey_avatar_view.dart`, `assets/avatars/3d/accessories/` |
| Art masters | `art/renders/accessories/*.png` |

No schema, permission, network, or dependency changes. The production Android
manifest remains zero-`INTERNET`.

## 4. Verification

- Analyzer: clean (`fvm flutter analyze --no-pub`).
- Full release-gate suite: **1036/1036** (the original Home revision gate was
  1032/1032; loading v2 added three tests and the shared-room button one).
- New coverage: lazy tab state preservation and motion; 3D accessory bundle and
  layer composition; local-log sorting/limit/day labels and empty state; Home
  logs tab lazy load + last 5 + full page; ledger latest-five + expand; workout
  Session log latest-five + expand; loading-loop v2 A/B; Home shared-room
  navigation.
- Published production release: v1.6.0+22, APK **153,362,346 bytes**
  (SHA-256 `b5131364210e6b69a9a8cb1594ab287e3583599dd530be78b8f55a6201f265d9`),
  merge `823d079`, workflow run `53241488678`; see
  [PHASE19_V1_6_0_RELEASE_EVIDENCE.md](PHASE19_V1_6_0_RELEASE_EVIDENCE.md).
- Review-signed profile build of the normal app (`lib/main.dart`) installed on
  the review emulator `emulator-5558` only at 1080×2400; the existing review
  data (profile R, imported logs) remained visible. Owner API 34 emulator
  `emulator-5554` was not installed, cleared, or modified. Screenshots below
  were captured from this build with no Flutter/RenderFlex errors in the
  checked flows.

## 5. Review screenshots (review emulator, 1080×2400)

- [Home top / Recent ledger hub](evidence/home_timeline/home-top.png)
- [Recent logs hub after selecting Logs](evidence/home_timeline/home-recent-logs-hub.png)
- [Full Recent logs page](evidence/home_timeline/recent-logs-page.png)
- [3D scarf and sash on the avatar](evidence/home_timeline/avatar-3d-accessories.png)
- [Training Session log timeline](evidence/home_timeline/training-session-log.png)

## 6. Out of scope / follow-ups

- Not a production release; separate owner instruction required.
- A full global typography/token audit, Progress tabs, and tablet navigation
  rail remain deferred from the navigation research.
- Charts keep their existing tooltip/interaction pass.
- 3D accessories are static, like the previous accessories; a per-frame
  accessory flipbook would be a separate render and motion approval.
- Sleep/nutrition deep-history pages remain their existing modules; the new
  unified log is the 30-day recent activity surface.
