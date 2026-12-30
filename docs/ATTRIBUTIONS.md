# Third-Party Attributions and License Ledger

**Status:** Maintenance ledger; content sources are pinned below. Full license texts and shipped
app credits must be included in the release asset/license inventory before release (P4.3).  
**Owner:** Planner/Infra with Design and Exercise Scientist review.  
**Related:** [DESIGN.md](DESIGN.md), [EXERCISE_WIKI.md](EXERCISE_WIKI.md),
[MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md), [RISK.md](RISK.md) R-016/R-039.

| Source | Pin | License / attribution | Used for | Not used |
|---|---|---|---|---|
| [`founden-bot/muscle-map`](https://github.com/founden-bot/muscle-map) | Tag `1.2.2`, commit `e88b959104a10209901834404c7e6160af413a3b` | Code and name/group data: MIT, © 2026 Humanome. Artwork: CC BY-SA 4.0 (separate). | 63 region names, 24 group memberships, source aliases, 897 exercise muscle mappings, and the derived `assets/data/exercise_muscles.json` reference map (D-31/D-33/D-40). | Humanome/Z-Anatomy/BodyParts3D body SVG paths or artwork. |
| [`free-exercise-db`](https://github.com/yuhonas/free-exercise-db) | Via the pinned `muscle-map` exercise rows | Unlicense / public domain. | Exercise IDs, names, categories, and source equipment labels. | Exercise images or instruction text. |
| [`flutter_body_atlas`](https://pub.dev/packages/flutter_body_atlas) | Package `0.2.3` (review use) | Artwork: CC BY 4.0, Ryan Graves. Package code: BSD 3-Clause. | Interactive body-map rendering (DESIGN.md §3); 24 review group thumbnails and the exercise-detail body-map base/highlight layers derived from the atlas SVG paths with recoloring (warm map neutrals; no geometry edits). | Not used for the Fivefold Garden avatar art. Three groups have no direct atlas layer and are marked `Atlas pending`; exact 63-region visual-ID mapping remains P1.2/P1.11/P1.12. |
| Zen Monkey Fivefold Garden avatar art | Repo assets `assets/avatars/stage_1.svg`–`stage_5.svg` | Original project artwork; no third-party license. | P1.1 mockups and the design-review build. | Not yet final production layered avatars (P2.4 will build those). |

## Required notices before release

- Attribute **Humanome / founden-bot** (`muscle-map`) and **free-exercise-db** project in app
  credits or an in-app "Sources and licenses" page.
- Attribute **Ryan Graves** for `flutter_body_atlas` artwork (CC BY 4.0), preserve the package
  BSD 3-Clause notice, and record the changes in
  [docs/licenses/FLUTTER_BODY_ATLAS.md](licenses/FLUTTER_BODY_ATLAS.md).
- Include the full MIT, CC BY 4.0, CC BY-SA 4.0, and Unlicense texts wherever required by the
  redistribution terms.
- Confirm that no Humanome/Z-Anatomy/BodyParts3D body artwork is copied into the app or tests
  (D-31). The project body map must use the approved `flutter_body_atlas` artwork.
- Record the source pin and license review date in the release verification evidence.

The `muscle-map`/`free-exercise-db` data establishes reference provenance only; it does not
satisfy the D-23 evidence standard for exercise claims.
