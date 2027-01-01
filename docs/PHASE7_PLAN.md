# Phase 7 — v1.1.0 Release Follow-Up (Share, Interaction, Motion, Seeded Monkey)

**Owner-directed:** 2026-12-31 (America/Mexico_City)
**Version:** production `v1.1.0` (final versionCode 11; local candidate 1.1.0+11)
**Status:** Implemented, verified, and published as production v1.1.0 (run `53061486010`).
**Approval:** The owner explicitly selected **Production v1.1.0 on GitHub** and
**Image + caption via the Android share sheet** when asked how to handle the new
build and WhatsApp sharing. No link-preview web host is added; the app remains
zero-`INTERNET` and local-first.

## Requested scope

1. Share workouts as a locally generated fun image plus caption through
   Android's share chooser (WhatsApp is the primary target when installed).
2. Make muscle-group coverage an interactive image rather than static chips.
3. Animate images, numbers, and charts more broadly across the app.
4. Make the Zen Monkey's appearance data-driven:
   - stable random seed per local profile;
   - seeded colour palette, form, height/proportions, and clothing;
   - changes driven by completed practice times, recent strength/cardio/mobility
     activity, workout streak, visual levels, and progression stage.
5. Publish a production `v1.1.0` GitHub release after verification.

## Constraints

- Keep the production APK zero-`INTERNET` and data-free.
- Do not bundle owner journals, profile rows, raw logs, or private screenshots.
- Never send workout notes/profile names/raw logs in share artifacts.
- No link-preview embeds: those require an external web host and were explicitly
  replaced by offline image+caption sharing via the share chooser.
- Keep existing local data and migrations intact.
- Only the owner-authorized production workflow publishes a stable `v*` release.

## Implementation outline

- `share_plus` local png/caption bridge in one guarded production file; Android
  share chooser; no network dependency.
- Workout history share action, preview sheet, locally-rendered `RepaintBoundary`
  card with stage art, summary stats, and target-group coverage body image.
- Shared `ZenReveal`, `ZenAnimatedNumber`, and `ZenChartReveal` motion widgets;
  fl_chart durations/curves; image reveal/switch transitions; count-up stats on
  Home, Progress, Avatar, Economy, and Insights.
- Interactive Avatar coverage card: body-map image + tappable group images with
  weekly coverage states and percentage detail.
- Seeded `MonkeyAppearance` domain + split approved stage assets (scene/figure/
  front) with original clothing overlays; profile-created seed; activity/streak/
  progression-driven colour, form, height, and outfits.
- Evidence, tests, attribution updates, release notes, and production tag/release.
