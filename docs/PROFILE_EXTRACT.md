# Initial Profile Extract — Workout History

**Status:** Preliminary planning assessment. Not a medical assessment and not a completed profile import.  
**Source:** `Workout.pdf`, supplied by the Approver as the first profile extract.  
**Source copy:** `private/profile/Workout.pdf` — local, read-only source retained at mode 600 and gitignored.  
**Date assessed:** 2026-12-29

> **Update (2026-12-29):** the Approver requested best-guess dates for the early undated section.
> The source still has no recorded year or early dates; §9 records the review-prototype inference
> (year 2026, 18 early sessions). Treat that section as a labelled estimate for review, not as
> source-recorded history.

This document contains **aggregate findings only**. It deliberately does not reproduce the raw
workout log, the cover image, or the complete sequence of personal measurements.

---

## 1. What the source is

- **54 PDF pages** total (confirmed with `pypdf`; the `file` utility under-reported the page count).
- **Page 1** is a Pinterest screenshot of a “Top 8 Exercises to Strengthen Your Pelvic Floor”
  infographic. It is not a workout log and is not part of the recorded history.
- **Pages 2–54** contain a personal workout journal.
- The journal uses Spanish weekday/month abbreviations with English exercise terminology.
- The first explicit dated heading is **June 23**; the last is **December 28**. **The year is not
  recorded anywhere in the extracted text.**
- Pages 2–10 contain workout logs but no date headings. They precede the first dated heading
  (June 23) in page order.

## 2. Aggregate content

| Measure | Finding |
|---|---|
| Distinct date-stamped sessions | **85** (latest layout-preserving pass; earlier count 84; June 23 through December 28; year unknown), roughly **3.1 dated sessions per week** across the 27-week inclusive span |
| Undated log section | 9 pages before the first date heading; additional sessions exist there but cannot be assigned to weeks |
| Recorded body-weight readings | **10** all in the undated early section; first **103.6 kg**, last **99.8 kg**; range **99.8–103.6 kg** |
| Body-weight unit consistency | Mostly kg; one reading (100.1) has no unit printed |
| Cardio | Appears intermittently, frequently as a **10-minute** bout appended to a strength session; longer bike/run sessions appear later in the year |
| Strength structure | Frequent supersets, mixed machines/cables/free weights/bodyweight, consistent core work |
| Missing data categories | **No food/color, sleep, water, RPE, strength-session duration, or rest-day records** |

The count is now **85** from a layout-preserving re-extraction on 2026-12-29. The earlier preliminary
pass reported 84; that pass missed date headings containing a `del` variant and a month typo. The
review-only preview (D-35) uses 85 and exposes the discrepancy. P1.7 must reconcile this count before
locking any baseline. The date labels are abbreviated and sometimes misspelled; some dated sessions
are followed by additional undated prose. The count excludes the undated pages.

Weight movement from 103.6 kg to 99.8 kg is visible in the early, undated section. The dates and
measurement conditions are unknown, so the app must not infer a rate, cause, or medical conclusion.
The app displays weight only as trend arrows and range color bands; it never displays the decimal
values. This document does not create a weight-loss goal.

## 3. Training emphasis (preliminary, not yet validated against the muscle map)

| Area | Observed emphasis |
|---|---|
| Lower body / glutes | Leg press, squats, hip abduction, deadlifts, leg extension/curl, calf raises, hip-thrust/glute work — appears throughout the journal |
| Back | Rows (wide/center/single-arm), pulldowns, pullovers, back extensions — frequent split-day blocks |
| Chest | Presses, flys/cable flys, declines/inclines — frequent split-day blocks |
| Shoulders / arms | Raises, presses, shrugs, curls, triceps work — frequent, often supersetted |
| Core | Planks, leg raises, crunches, Russian twists, Roman chair, hanging work — common across sessions |
| Cardio | Mostly short (often 10 minutes); longer cycling/running blocks appear in the later months |

These are observational categories from the extracted text, not yet a canonical mapping to the
handoff's **24 muscle groups** or a clinical assessment of balance. A manual vocabulary pass is
required because the journal uses inconsistent exercise names.

## 4. Data-quality and interpretation issues

1. **No year.** Leap-year, weekday, and year-boundary validation cannot be completed; any streak
   calculation across the missing year is unsafe.
2. **Undated early section.** Pages 2–10 cannot be placed on the calendar; they must not be
   assumed to be January–June.
3. **Mixed units.** kg and lb are both used (and “KGS” appears). A canonical unit and conversion
   audit are required before normalized volume calculations.
4. **Ambiguous set/rep syntax.** Entries mix `sets x reps`, `reps x sets`, and prose; a
   machine weight such as `20kgx8` may be a stack/add-on notation rather than 8 sets.
5. **Supersets and combined blocks.** Some exercise rows are supersets or combined machine work;
   parsing must not create fictitious independent sets.
6. **Inconsistent exercise vocabulary.** Typos (“Chess press”, “Sholder”, “Bumbell”), synonyms, and
   machine-specific names require a controlled mapping with confidence flags.
7. **Cardio units are ambiguous.** “kl”, “mi”, “mil”, “km”, and “kn” appear; distances should not be
   used until normalized and corrected.
8. **No duration/RPE for strength.** The economy's intensity-based workout reward cannot be
   reconstructed from most entries; do not infer RPE from load.
9. **One discomfort note.** The journal contains at least one note about arm discomfort; this is
   not medical data and is not diagnosed. The app should preserve user notes without turning them
   into advice or scores.
10. **No diet, sleep, or water data.** The extract cannot seed the Coat Luster, Mental Vitality, or
    complete Zen Aura dimensions.

## 5. What this means for the first profile

| Avatar dimension | Can the supplied data initialize it? |
|---|---|
| Muscle Definition | **Partially**, after exercise→muscle mapping and coverage/volume normalization |
| Posture Lightness | **Partially**, from cardio presence and weight-trend direction only; no dates/rate |
| Coat Luster | **No** — no food-color data |
| Mental Vitality | **No** — no sleep data |
| Zen Aura | **Not yet** — requires the four-dimension balance score and the missing dimensions |

**No-penalty rule:** missing dimensions must have an explicit “not enough data/unknown” state.
P1.9 must define how unknown values are displayed and scored; it must not quietly treat them as
zero, failure, or poor health. This is D-06.

**No retroactive economy:** the imported history must not automatically award historical Zen
Coins, streaks, or milestones (including “100 cumulative workouts”) unless a separate policy is
approved (D-07/D-09). Imported data is baseline context, not proof of an in-app streak.

## 6. Handling and privacy

- The raw PDF is stored at `private/profile/Workout.pdf`, mode 600, and `/private/` is in
  `.gitignore`. It is **not** tracked.
- Do not place the PDF, the cover image, or raw extracted logs in tests, fixtures, CI artifacts,
  issues, PRs, or commits.
- Only aggregate summaries may enter tracked docs. If the Approver prefers less detail in this
  document, the range/counts can be removed or further generalized.
- The Pinterest cover image is reference material, not a source of user measurements. The
  pelvic-floor topic is outside the approved v1.0 feature set (D-10/PLAN.md §6).
- The app has no network permission; this file is local planning content.

## 7. Immediate next step (P1.7)

**Proposed owner:** Data Analyst, with Design review (D-20; see [ANALYTICS.md](ANALYTICS.md)). The
Data Analyst role was added in planning iteration 2.

1. Re-extract or verify the dated sessions (latest pass: 85; earlier pass: 84) and the undated early section, preserving page
   provenance.
2. Normalize into proposed session records with explicit `needs_review` flags for missing year,
   ambiguous dates, mixed units, and ambiguous set notation.
3. Map exercises to the canonical exercise library and the approved 24 muscle groups; record
   mapping confidence and unresolved vocabulary.
4. Produce a local normalized seed file only (no raw data committed), a local baseline trend report
   (monthly session frequency, category/muscle coverage, cardio composition, weight direction only)
   with page/date/action provenance and confidence flags, and update this aggregate assessment with
   reconciliation counts.
5. Wait for D-09 approval before any runtime import (PF-004) or economy/milestone effects.

The P1.7 spike is planning data work and produces no production code; any runtime import remains
subject to the feature-proposal process. The normalized history is also an input to the analytics
schema review (D-21): actual sets/loads in the source should not be promised as in-app strength
volume until those fields are approved.

## 8. Decisions requested from the Approver

- **D-09:** Confirm the source year/date range and whether this history is intended for
  `PF-004` runtime bootstrap.
- **D-09/D-07:** Confirm that no historical Zen Coins or milestone triggers are awarded from the
  imported history without a separate approved rule.
- **D-06:** Confirm that missing dimensions remain “unknown” rather than being scored as zero.
- If the pelvic-floor reference image was intended as a feature request, submit it separately; it is
  not in the current spec.


---

## 9. 2026-12-29 best-guess date and training-load update (review prototype)

The Approver directed the early undated data to receive best-guess dates from the patterns in the
dated section. This does not change the source facts: the source has no year and pages 2–10 have
no date headings.

- **Year inference:** 78 of the 80 dated headings that include a weekday name align with 2026;
  two weekday labels are inconsistent. The source year is therefore inferred as **2026**, not
  recorded. This is reflected in `meta.year_inferred`/`inferred_year` and the review UI.
- **Early-session guess:** the 239 undated entries are grouped in source order into **18 inferred
  sessions** dated **May 12–Jun 20, 2026**, using a 3-session/week Tue/Thu/Sat cadence ending before
  the first dated session (Jun 23). Confidence is **low**; there is no source date or explicit
  session marker for these pages, and the grouping/cadence assumptions are best guesses. The
  original `undated_entries` array remains in the starter JSON for provenance, and inferred sessions
  are marked `inferred_date: true` with `date_confidence: low`.
- **Parsed training load:** for the progress display, raw lines were parsed conservatively for
  `sets`, `reps`, and `load_kg` (lb normalized to kg). The current prototype parses **428 of 957**
  group-mapped entries with usable sets/reps/load. Missing sets, unit ambiguity, typos, combined
  machines, and superset headers make the result approximate. Headers may supply sets when an entry
  has none. The review UI labels this as training-load progress, not muscle size.
- **Mapping data:** all 897 source exercises have reference maps with relative contribution levels
  100/60/30 (group roll-up is the maximum of member regions). The source charts are reference
  muscle data, not P1.12 evidence claims; the exact 63-region visual-ID mapping, summaries, EN/ES
  content, and citations remain pending.
- **Body-weight privacy:** no raw body-weight values were added to the starter; body weight remains
  trend/range only. The raw PDF, local mapping/import files, and private account data remain local.

**Reconciliation still required (P1.7):** verify the year/date inference with the Approver, validate
session boundaries and parsed loads, reconcile the 85 dated headings against the earlier 84 count,
and replace guesses with source-confirmed values if the Approver supplies them. The inference is not
final production import data.

---

## 10. P1.7 aggregate baseline report cross-link (2026-12-30)

The P1.7 aggregate-only baseline trend report is in [PROFILE_ANALYSIS.md](PROFILE_ANALYSIS.md).
It reconciles the public starter mapping; it is not a new PDF extraction.

- **85 dated sessions** are confirmed in `assets/data/starter_profile.json` (all distinct dates); the
  preliminary **84** differs by one heading missed by the earlier pass (the `del` variant/month-typo
  form noted in §2). The count excludes the undated early lines.
- **18 inferred early sessions** (May 12–Jun 20, 2026; low confidence) regroup the **239 undated
  lines** and are held apart from the 85 dated sessions. The original undated lines remain
  provenance only. Year **2026** remains inferred, not recorded (D-42).
- The report adds aggregate-only monthly frequency, category/24-group presence coverage, cardio
  composition, body-weight direction (10 readings, down), a confidence table, and P1.9/Analytics
  validation steps. It produces **no runtime seed** and enables no import (F-014 inactive, D-09).
  No production code, schema, asset, or test was changed; no raw PDF, private profile, raw log
  lines, or exact body-weight values are added here or there.
