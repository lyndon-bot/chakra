# Muscle-wiki citation sources — P1.12 accepted dataset

**Dataset:** `assets/data/muscle_wiki.json`  
**Feature/task:** F-017 / P1.12  
**Checked:** 2026-12-30 (America/Mexico_City)  
**Acceptance:** P1.12 accepted 2026-12-30 (merged as `9d3a18d`; acceptance states `f6f2c89`); claim review states are approved and citations remain `reviewed`. P2.12 runtime UI/search/hotlinks and P5.2 production seeding are implemented (2026-12-31); the approved claims/citations are seeded locally at startup.

This note records the provenance and license handling for the citation families used by the
accepted 24-group / 63-region muscle wiki dataset.

## Journal citations (64)

- Retrieved and verified through PubMed (NCBI E-utilities): bibliographic metadata, PMIDs,
  DOIs where supplied, and abstracts.
- Only bibliographic metadata and original paraphrased takeaways are stored. No article text,
  figures, tables, or supplementary files are copied.
- Journal articles retain their own copyright and license terms; consult the publisher/PubMed
  record before reproducing any content.

## StatPearls via NCBI Bookshelf (36)

- Chapter metadata and URLs verified through NCBI Bookshelf/PubMed records.
- Only chapter title, authors, year, NCBI Bookshelf URL, and an original paraphrased takeaway
  are stored. No chapter text is copied.
- StatPearls chapters are hosted on NCBI Bookshelf and are treated in this dataset as
  `institutional_education` (government educational platform with editorial provenance).
  This classification is documented for Approver review; every E1–E3 claim also cites OpenStax,
  so the D-23 institutional minimum is not dependent on this classification.

## OpenStax Anatomy and Physiology 2e (4 sections)

- **Title:** *Anatomy and Physiology 2e*
- **Publisher:** OpenStax, Rice University (2022)
- **License:** Creative Commons Attribution 4.0 International (CC BY 4.0)
  <https://creativecommons.org/licenses/by/4.0/>
- **Sections used as institutional educational citations:**
  - 11.3 Axial Muscles of the Head, Neck, and Back
  - 11.4 Axial Muscles of the Abdominal Wall and Thorax
  - 11.5 Muscles of the Pectoral Girdle and Upper Limbs
  - 11.6 Appendicular Muscles of the Pelvic Girdle and Lower Limbs
- Only section URLs, book metadata, and original paraphrased takeaways are stored. No OpenStax
  text, figures, or tables are copied.
- If OpenStax content is ever reproduced rather than paraphrased, preserve the CC BY 4.0
  attribution: “OpenStax, Anatomy and Physiology 2e, Rice University, CC BY 4.0.”

## Project reference data (not evidence)

- `founden-bot/muscle-map` (tag 1.2.2, commit
  `e88b959104a10209901834404c7e6160af413a3b`): MIT for code and name/group data, © 2026
  Humanome; artwork CC BY-SA 4.0 is not used.
- `free-exercise-db`: Unlicense/public domain; the 897-exercise dataset is in the accepted
  exercise-wiki dataset (see the last section).
- `flutter_body_atlas` 0.2.3: artwork CC BY 4.0, Ryan Graves; package code BSD 3-Clause. No
  artwork is embedded in the muscle-wiki JSON; the 63-region visual-ID mapping remains pending.

Reference data establishes IDs, names, and mappings only and does not satisfy the D-23 evidence
standard. See [../ATTRIBUTIONS.md](../ATTRIBUTIONS.md) for the consolidated ledger.

## Exercise-wiki reference works (accepted dataset)

The accepted 897-exercise dataset [`assets/data/exercise_wiki.json`](../../assets/data/exercise_wiki.json)
reuses the 104 muscle/region citations above unchanged as optional indirect context and adds two
`reference_work` citations:

- `founden-bot/muscle-map` tag 1.2.2, commit
  `e88b959104a10209901834404c7e6160af413a3b`: MIT for code and name/group data, © 2026 Humanome;
  artwork CC BY-SA 4.0 is not used.
- `free-exercise-db` commit `a304abf2afcf2d2e89db658431f2a1ae52b5ebf1`: Unlicense for the exercise
  data JSON; exercise images are not used.

Four muscle citations remain muscle-wiki-only because their regions have no source exercise
association (`intercostals`, `iliotibial-band`, `achilles-tendon`); no exercise association was
fabricated. See [../EXERCISE_WIKI_COMPLETENESS.md](../EXERCISE_WIKI_COMPLETENESS.md) and
[../ATTRIBUTIONS.md](../ATTRIBUTIONS.md).
