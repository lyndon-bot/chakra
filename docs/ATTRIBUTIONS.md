# Third-Party Attributions and License Ledger

**Status:** Maintenance ledger; content sources are pinned below. A visible in-app credits screen
(P5.4) now exposes the required credits, source notices, and package licenses; the full license
inventory/legal review and native-Spanish review remain a release gate (P4.3).
**Owner:** Planner/Infra with Design and Exercise Scientist review.
**Related:** [DESIGN.md](DESIGN.md), [EXERCISE_WIKI.md](EXERCISE_WIKI.md),
[MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md), [RISK.md](RISK.md) R-016/R-039.

| Source | Pin | License / attribution | Used for | Not used |
|---|---|---|---|---|
| [`founden-bot/muscle-map`](https://github.com/founden-bot/muscle-map) | Tag `1.2.2`, commit `e88b959104a10209901834404c7e6160af413a3b` | Code and name/group data: MIT, © 2026 Humanome. Artwork: CC BY-SA 4.0 (separate). | 63 region names, 24 group memberships, source aliases, 897 exercise muscle mappings, and the derived `assets/data/exercise_muscles.json` reference map (D-31/D-33/D-40). | Humanome/Z-Anatomy/BodyParts3D body SVG paths or artwork. |
| [`free-exercise-db`](https://github.com/yuhonas/free-exercise-db) | Source JSON via the pinned `muscle-map` rows; review instructions at commit `a304abf2afcf2d2e89db658431f2a1ae52b5ebf1` | Exercise data JSON: Unlicense; see [licenses/FREE_EXERCISE_DB.md](licenses/FREE_EXERCISE_DB.md). | Exercise IDs, names, categories, source equipment labels, and English technique steps for the review how-to guides (D-44). | Exercise image files (copyright unresolved). |
| [`RepDB`](https://huggingface.co/datasets/RepDB/exercise-dataset) | Free-tier dataset, commit `f0347a22f309cfef33139a273f2391b69e0254a5` | RepDB Free Tier License v1.0; see [licenses/REPDB.md](licenses/REPDB.md). Required visible credit: "Exercise data by RepDB (repdb.co)". | Licensed flat exercise illustrations (start/peak/main) and exercise names used as the base-movement mapping for the review how-to cards (D-44). | RepDB paid-tier/premium samples, animations, and the full dataset are not redistributed; images are not used as AI training input. |
| [`flutter_body_atlas`](https://pub.dev/packages/flutter_body_atlas) | Package `0.2.3` (review use) | Artwork: CC BY 4.0, Ryan Graves. Package code: BSD 3-Clause. | Interactive body-map rendering (DESIGN.md §3); 24 review group thumbnails and the exercise-detail body-map base/highlight layers derived from the atlas SVG paths with recoloring (warm map neutrals; no geometry edits). | Not used for the Fivefold Garden avatar art. Three groups have no direct atlas layer and are marked `Atlas pending`; a proposed 63-region visual-ID mapping is in `assets/data/body_region_visual_map.json` (28 mapped / 35 unresolved, Design review pending). |
| Zen Monkey Fivefold Garden avatar art | Repo assets `assets/avatars/stage_1.svg`–`stage_5.svg`, plus derived `stage_N_scene.svg`, `stage_N_figure.svg`, and `stage_N_front.svg` (Phase 7) | Original project artwork; no third-party license. | P1.1 mockups, the design-review build, the exercise-library monkey stage preview (D-45), and the data-driven Home avatar. The scene/figure/front variants are original project derivatives of the approved stages, used so the figure can be recoloured and dressed without new anatomy; the overlay clothing is also original project vector work. | No third-party body art, generated human imagery, or new stage count. |
| Quote-library sources (P1.8 / F-006, accepted) | Per-quote pins/URLs in [QUOTES.md](QUOTES.md): SuttaCentral bilara-data Pali root texts; Chinese Wikisource transcriptions; Perseus Digital Library Greek texts; The Latin Library Seneca texts | Pali root text public domain; bilara-data CC0 1.0; Wikisource transcription CC BY-SA 4.0; Perseus pages CC BY-SA 3.0 US (Hopper) and CC BY-SA 4.0 (beta/Scaife Heraclitus pages); Latin works public domain. | Original-language excerpts, themes, sources, and provenance in `assets/data/quotes.json` and `docs/QUOTES.md`; all EN/ES renderings and commentary are original project content. | Modern translations, CBETA digital-edition material, and Perseus translations/annotations are not included. |
| P1.12 muscle-wiki citations (F-017 accepted 2026-12-30) | `assets/data/muscle_wiki.json`; source metadata checked 2026-12-30 (PubMed/NCBI Bookshelf/OpenStax) | Journal articles: bibliographic metadata and paraphrased takeaways only; articles retain their own copyright. StatPearls/NCBI Bookshelf: metadata and paraphrased takeaways; NCBI Bookshelf terms apply. OpenStax *Anatomy and Physiology 2e*: CC BY 4.0, Rice University. See [licenses/MUSCLE_WIKI_CITATIONS.md](licenses/MUSCLE_WIKI_CITATIONS.md). | 104 citation records and EN/ES paraphrased takeaways supporting the accepted 24-group/63-region muscle wiki slice; the same 104 records are reused unchanged as optional indirect context in the accepted 897-exercise wiki dataset. In-app credits/notices are available from Profile → Sources & licenses. | Full article/chapter/textbook text, figures, tables, and images. |
| P1.12 exercise-wiki prose/claims (F-017 accepted 2026-12-30) | `assets/data/exercise_wiki.json`; reference metadata checked 2026-12-30 (GitHub tag/commit APIs, README/LICENSE) | 2,691 E4 claims, 897 EN/ES summaries and technique summaries, 104 reused muscle citations, and 2 new `reference_work` citations: `founden-bot/muscle-map` tag 1.2.2 (MIT code/name/group data; artwork CC BY-SA 4.0 excluded) and `yuhonas/free-exercise-db` commit `a304abf` (Unlicense exercise JSON; images not used). Reference works are not D-23 evidence. See [EXERCISE_WIKI_COMPLETENESS.md](EXERCISE_WIKI_COMPLETENESS.md). | Complete accepted exercise-wiki dataset over all 897 pinned source IDs; claims approved at E4 and citations `reviewed`; seeded locally at startup by P5.2 (2026-12-31). | Full article/chapter/textbook text, figures, tables, and images; muscle-map artwork, free-exercise-db images, RepDB images, and any medical advice. |
| Exercise video links (Phase 6 D-56) | Direct links in `assets/data/exercise_videos.json`; verified via YouTube oEmbed 2026-12-31 | Link metadata only; videos remain on YouTube and are governed by YouTube/creator terms. Titles/channels are attributed in-app; no video content is copied or bundled. | 14 verified exercise tutorial links plus YouTube search fallback (external browser/YouTube app hand-off only). | Video files, thumbnails, transcripts, or in-app web playback. |
| [`url_launcher`](https://pub.dev/packages/url_launcher) | Package `6.3.3` | BSD 3-Clause (Flutter Authors); see the package LICENSE. | D-56 external YouTube link hand-off; production manifest keeps zero `INTERNET`. | No in-app browser or other network use. |
| [`shared_preferences`](https://pub.dev/packages/shared_preferences) | Package `2.5.6` | BSD 3-Clause; see the package LICENSE. | Phase 8B local preference flags (haptics/sounds defaults; replay/tutorial and upcoming notification settings). Pure on-device preference storage; no network. | No account, cloud, or network transport; license notices remain available through the package-license page. |
| [`share_plus`](https://pub.dev/packages/share_plus) | Package `13.3.1` | BSD 3-Clause (Flutter Community Plus); see the package LICENSE. | Phase 7 local workout share-image hand-off to Android's system share chooser (WhatsApp appears when installed); no in-app upload or network use. | No link-preview web host, upload, or cloud relay; the app's zero-`INTERNET` manifest is unchanged. |
| [`flutter_classic_bluetooth`](https://pub.dev/packages/flutter_classic_bluetooth) | Package `1.3.0` (pinned for Flutter 3.41 compatibility) | MIT, Copyright (c) 2026 Masum; see the package LICENSE. | D-58 paired-phone Bluetooth Classic RFCOMM shared-workout room; connect permission for host/paired list and connect+scan for guest RFCOMM (scan never-for-location on API 31+; legacy location capped at API 30 retained by the plugin), hardware optional. | No app-driven discovery/listing of unpaired devices, no advertising, file sharing, or cloud relay; scan is used only for the plugin's pre-connect cancelDiscovery. |

P1.12 datasets were accepted on 2026-12-30 (merged as `9d3a18d`; acceptance states `f6f2c89`).
Review states are approved for 174 muscle claims, 2,691 exercise claims, and 120 term claims;
citations remain `reviewed`; evidence grades/caveats are unchanged. P2.12 runtime
UI/search/hotlinks is implemented and P5.2 seeds the accepted wiki tables locally at startup;
search remains the accepted asset-backed local scan. P1.8 legal/credit and Spanish localization
gates remain.

## Required notices before release

- D-56 video links are attribution-only pointers to YouTube; preserve creator/channel attribution from `assets/data/exercise_videos.json` when displaying them. The new `url_launcher` and `flutter_classic_bluetooth` packages add BSD-3-Clause and MIT notices respectively to the release license inventory.

- Attribute **Humanome / founden-bot** (`muscle-map`) and **free-exercise-db** project in app
  credits or an in-app "Sources and licenses" page (implemented in P5.4 as Profile → Sources &
  licenses; the narrative/legal review of that screen remains open).
- Attribute **Ryan Graves** for `flutter_body_atlas` artwork (CC BY 4.0), preserve the package
  BSD 3-Clause notice, and record the changes in
  [docs/licenses/FLUTTER_BODY_ATLAS.md](licenses/FLUTTER_BODY_ATLAS.md).
- Include the full MIT, CC BY 4.0, CC BY-SA 4.0, Unlicense, and RepDB Free Tier License texts
  wherever required by the redistribution terms. P5.4 bundles the RepDB, free-exercise-db,
  muscle-map, flutter_body_atlas, wiki-citation, quote-source, and consolidated ledger notices in
  the in-app license page; full CC legal-code texts and final legal review remain open.
- Confirm that no Humanome/Z-Anatomy/BodyParts3D body artwork is copied into the app or tests
  (D-31). The project body map must use the approved `flutter_body_atlas` artwork.
- Attribute **RepDB** visibly as "Exercise data by RepDB (repdb.co)" in app credits and the
  project README; preserve the RepDB Free Tier License and do not redistribute the dataset or use
  its images for generative-AI training. See [licenses/REPDB.md](licenses/REPDB.md).
- Record the source pins and license review dates in the release verification evidence.
- Keep the muscle-wiki citation source list and verification dates with the release evidence. If any OpenStax text or other source text is ever reproduced rather than paraphrased, include the CC BY 4.0 attribution for OpenStax *Anatomy and Physiology 2e* and the applicable source notice. This slice uses only metadata and original paraphrased takeaways.
- Keep the exercise-wiki citation table, the two pinned reference-work records (`muscle-map` tag 1.2.2 and `free-exercise-db` commit `a304abf`), and their 2026-12-30 verification date with the release evidence. The 104 reused muscle citations remain governed by the muscle-wiki license note; the exercise-wiki prose is original project text, and no exercise image files are included.
- Attribute the quote-library sources listed in [QUOTES.md](QUOTES.md) (SuttaCentral, Chinese Wikisource, Perseus Digital Library, The Latin Library) in the release credits, and preserve the Perseus CC BY-SA 3.0 US / CC BY-SA 4.0 and Wikisource CC BY-SA 4.0 notices if the original-language excerpts are shipped.

The `muscle-map`/`free-exercise-db` data establishes reference provenance only; it does not
satisfy the D-23 evidence standard for exercise claims.
