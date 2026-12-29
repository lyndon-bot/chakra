# Muscle Taxonomy — Canonical 63 Regions and 24 Groups

**Version:** 1.0 (normative Appendix A to [EXERCISE_WIKI.md](EXERCISE_WIKI.md))  
**Date:** 2026-12-29 (America/Mexico_City)  
**Owner:** Exercise Scientist. **Consumers:** Design, Data Analyst, Infra/P1.4, Coder/P1.12–P2.13.  
**Status:** Contract finalized for Phase 1 review. The 897-exercise content is populated in P1.12.  

This appendix publishes the canonical IDs, names, group membership, and aliases for the 63
group-bearing source regions and 24 groups confirmed by D-33. It is the single naming source for
exercise mappings, the body map, analytics, and wiki/hotlink targets. It does not contain
exercise evidence or summaries; those are P1.12 content.

## 1. Source and validation

Extracted from [`founden-bot/muscle-map`](https://github.com/founden-bot/muscle-map) tag `1.2.2`
(commit `e88b959104a10209901834404c7e6160af413a3b`): `src/names.ts` and `src/exercise-rows.ts`.
The repository HEAD adds only documentation; the data files are unchanged from the tag.

| Check | Result |
|---|---:|
| Source body-map regions total | 118 |
| Group-bearing canonical regions (D-33) | **63** |
| Canonical muscle regions | 61 |
| Canonical tendon regions | 2 (`iliotibial-band`, `achilles-tendon`) |
| Canonical groups | **24** |
| Region-to-group memberships | 77 |
| Source exercise rows | **897** (897 unique IDs, 897 unique names) |
| Exercise muscle tokens that resolve | 67 of 67, no unresolved tokens |
| Exercise tokens that are regions | 49 (48 region-only plus `obliques`, which is also a group ID) |
| Exercise tokens that are group IDs | 18 group-only; all groups expand through the table below |
| Canonical regions reached by exercise expansion | 60 of 63 |
| Canonical regions not directly targeted by any source exercise | `intercostals`, `iliotibial-band`, `achilles-tendon` |
| Source exercise equipment values that are null | 137; P1.12 must resolve, not guess |

The 55 source regions with no group are non-muscle body areas (for example `hands`, `knees`,
`forehead`). They are intentionally outside D-33's 63-region scope. Do not add them as muscle
IDs or silently promote them into the user-facing muscle taxonomy.

> **Evidence vs. reference data:** the source project and free-exercise-db establish IDs, names,
> and muscle mapping provenance. They do **not** satisfy the D-23 evidence standard for exercise
> claims. P1.12 still needs claim-level journal and institutional citations.

## 2. Identifier rules

- Canonical **region IDs** are the 63 source slugs below (for example `upper-chest`,
  `achilles-tendon`). Canonical **group IDs** are the 24 source slugs below (for example
  `quadriceps`, `upper-back`).
- IDs are case-sensitive, ASCII, kebab-case, and must not be re-slugged in code or analytics.
- `obliques` is the only slug used by both a group and a region: the group has one member, the
  external-oblique region. Region and group are separate entity kinds in separate tables. Any
  reference that is not already in a typed column must use `region:<id>` or `group:<id>`.
- The 24 groups are an anatomical/analytics roll-up, not an alternative region set. Exercise
  muscle contributions are stored against the 63 regions only; group roll-ups are derived.
- `primary_group` is the first group in the source order and is used for compact display and
  filtering. All listed groups remain part of the region for group coverage; do not delete
  secondary groups.

## 3. Canonical groups (24)

| Group ID | Display name (EN) | Regions | Body-area roll-up |
|---|---|---:|---|
| `abductors` | Hip abductors | 3 | lower_body |
| `abs` | Abdominals | 3 | core |
| `adductors` | Adductors | 2 | lower_body |
| `biceps` | Biceps | 3 | upper_body |
| `calves` | Calves | 5 | lower_body |
| `chest` | Chest | 3 | upper_body |
| `core` | Core | 7 | core |
| `deltoids` | Shoulders (deltoids) | 3 | upper_body |
| `forearms` | Forearms | 4 | upper_body |
| `glutes` | Glutes | 4 | lower_body |
| `hamstrings` | Hamstrings | 3 | lower_body |
| `hip-flexors` | Hip flexors | 4 | lower_body |
| `lower-back` | Lower back | 2 | core |
| `neck` | Neck | 3 | upper_body |
| `obliques` | Obliques | 1 | core |
| `quadriceps` | Quadriceps | 4 | lower_body |
| `ribs` | Ribs | 1 | upper_body |
| `rotator-cuff` | Rotator cuff | 4 | upper_body |
| `serratus` | Serratus | 1 | upper_body |
| `shins` | Shins | 3 | lower_body |
| `tendons` | Tendons | 2 | lower_body |
| `trapezius` | Trapezius | 3 | upper_body |
| `triceps` | Triceps | 3 | upper_body |
| `upper-back` | Upper back | 6 | upper_body |

The group-level body-area roll-up is a display/filter rule, not a numeric metric. It is defined
in [EXERCISE_WIKI.md](EXERCISE_WIKI.md) §6.4. `full_body` is derived per exercise, never a group.

## 4. Canonical regions (63)

`Canonical name (EN)` is the source descriptive name; `Short/display name (EN)` is the compact
label for chips and exercise cards. Where the source name includes an anatomical descriptor in
parentheses, it is part of the canonical name. P1.12 must provide the verified anatomical/common
pair, readable summary, Spanish name, and citations for every entry.

| Region ID | Canonical name (EN) | Short/display name (EN) | Groups | Primary group | Tissue |
|---|---|---|---|---|---|
| `upper-chest` | Upper chest (pectoralis major, collarbone part) | Upper chest | chest | chest | Muscle |
| `mid-chest` | Chest (pectoralis major) | Mid chest | chest | chest | Muscle |
| `pectoralis-minor` | Pectoralis minor | Pectoralis minor | chest | chest | Muscle |
| `front-deltoid` | Front deltoid | Front deltoid | deltoids | deltoids | Muscle |
| `side-deltoid` | Side deltoid | Side deltoid | deltoids | deltoids | Muscle |
| `rear-deltoid` | Rear deltoid | Rear deltoid | deltoids | deltoids | Muscle |
| `upper-trapezius` | Upper trapezius | Upper trapezius | trapezius | trapezius | Muscle |
| `middle-trapezius` | Middle trapezius | Middle trapezius | trapezius | trapezius | Muscle |
| `lower-trapezius` | Lower trapezius | Lower trapezius | trapezius | trapezius | Muscle |
| `latissimus-dorsi` | Latissimus dorsi (lats) | Latissimus dorsi | upper-back | upper-back | Muscle |
| `supraspinatus` | Supraspinatus | Supraspinatus | rotator-cuff | rotator-cuff | Muscle |
| `infraspinatus` | Infraspinatus | Infraspinatus | rotator-cuff, upper-back | rotator-cuff | Muscle |
| `teres-minor` | Teres minor | Teres minor | rotator-cuff, upper-back | rotator-cuff | Muscle |
| `subscapularis` | Subscapularis | Subscapularis | rotator-cuff | rotator-cuff | Muscle |
| `teres-major` | Teres major | Teres major | upper-back | upper-back | Muscle |
| `rhomboids` | Rhomboids | Rhomboids | upper-back | upper-back | Muscle |
| `levator-scapulae` | Levator scapulae | Levator scapulae | neck, upper-back | neck | Muscle |
| `erector-spinae` | Erector spinae | Erector spinae | lower-back, core | lower-back | Muscle |
| `quadratus-lumborum` | Quadratus lumborum | Quadratus lumborum | lower-back, core | lower-back | Muscle |
| `biceps-long-head` | Biceps, long head | Biceps, long head | biceps | biceps | Muscle |
| `biceps-short-head` | Biceps, short head | Biceps, short head | biceps | biceps | Muscle |
| `brachialis` | Brachialis | Brachialis | biceps | biceps | Muscle |
| `triceps-long-head` | Triceps, long head | Triceps, long head | triceps | triceps | Muscle |
| `triceps-lateral-head` | Triceps, lateral head | Triceps, lateral head | triceps | triceps | Muscle |
| `triceps-medial-head` | Triceps, medial head | Triceps, medial head | triceps | triceps | Muscle |
| `brachioradialis` | Brachioradialis | Brachioradialis | forearms | forearms | Muscle |
| `wrist-flexors` | Wrist and finger flexors | Wrist and finger flexors | forearms | forearms | Muscle |
| `pronators` | Pronators | Pronators | forearms | forearms | Muscle |
| `wrist-extensors` | Wrist and finger extensors | Wrist and finger extensors | forearms | forearms | Muscle |
| `upper-abs` | Upper abs (rectus abdominis) | Upper abs | abs, core | abs | Muscle |
| `lower-abs` | Lower abs (rectus abdominis) | Lower abs | abs, core | abs | Muscle |
| `obliques` | Obliques (external oblique) | Obliques | obliques, core | obliques | Muscle |
| `transversus-abdominis` | Transversus abdominis (deep core) | Transversus abdominis | abs, core | abs | Muscle |
| `serratus-anterior` | Serratus anterior | Serratus anterior | serratus, core | serratus | Muscle |
| `intercostals` | Intercostals (between the ribs) | Intercostals | ribs | ribs | Muscle |
| `sternocleidomastoid` | Sternocleidomastoid | Sternocleidomastoid | neck | neck | Muscle |
| `deep-neck` | Deep neck muscles | Deep neck muscles | neck | neck | Muscle |
| `gluteus-maximus` | Gluteus maximus | Gluteus maximus | glutes | glutes | Muscle |
| `gluteus-medius` | Gluteus medius | Gluteus medius | glutes, abductors | glutes | Muscle |
| `gluteus-minimus` | Gluteus minimus | Gluteus minimus | glutes, abductors | glutes | Muscle |
| `deep-hip-rotators` | Piriformis and deep hip rotators | Piriformis and deep hip rotators | glutes | glutes | Muscle |
| `tensor-fasciae-latae` | Tensor fasciae latae | Tensor fasciae latae | abductors, hip-flexors | abductors | Muscle |
| `iliopsoas` | Iliopsoas (deep hip flexor) | Iliopsoas | hip-flexors | hip-flexors | Muscle |
| `sartorius` | Sartorius | Sartorius | hip-flexors | hip-flexors | Muscle |
| `rectus-femoris` | Rectus femoris | Rectus femoris | quadriceps, hip-flexors | quadriceps | Muscle |
| `vastus-lateralis` | Vastus lateralis (outer quad) | Vastus lateralis | quadriceps | quadriceps | Muscle |
| `vastus-medialis` | Vastus medialis (inner quad) | Vastus medialis | quadriceps | quadriceps | Muscle |
| `vastus-intermedius` | Vastus intermedius | Vastus intermedius | quadriceps | quadriceps | Muscle |
| `main-adductors` | Adductors (longus, brevis, magnus) | Main adductors | adductors | adductors | Muscle |
| `gracilis` | Gracilis | Gracilis | adductors | adductors | Muscle |
| `biceps-femoris` | Biceps femoris | Biceps femoris | hamstrings | hamstrings | Muscle |
| `semitendinosus` | Semitendinosus | Semitendinosus | hamstrings | hamstrings | Muscle |
| `semimembranosus` | Semimembranosus | Semimembranosus | hamstrings | hamstrings | Muscle |
| `calf-medial-head` | Calf, inner head (gastrocnemius) | Calf, inner head | calves | calves | Muscle |
| `calf-lateral-head` | Calf, outer head (gastrocnemius) | Calf, outer head | calves | calves | Muscle |
| `soleus` | Soleus | Soleus | calves | calves | Muscle |
| `popliteus` | Popliteus | Popliteus | calves | calves | Muscle |
| `deep-calf` | Deep calf muscles | Deep calf muscles | calves | calves | Muscle |
| `tibialis-anterior` | Tibialis anterior (shin) | Tibialis anterior | shins | shins | Muscle |
| `toe-extensors` | Toe extensors | Toe extensors | shins | shins | Muscle |
| `fibularis` | Fibularis (outer shin) | Fibularis | shins | shins | Muscle |
| `iliotibial-band` | Iliotibial band (IT band) | Iliotibial band | tendons | tendons | Tendon |
| `achilles-tendon` | Achilles tendon | Achilles tendon | tendons | tendons | Tendon |

## 5. Alias registry (search and normalization)

These aliases come from the pinned source. They are candidate aliases for search/normalization;
they are **not** automatically hotlinkable. D-29 requires curated term IDs plus locale-specific
aliases; P1.12 may enable only aliases that are unambiguous in its approved content. Multi-target
aliases are search-only by default.

| Alias | Canonical target(s) |
|---|---|
| `ab` | `group:abs` |
| `abdominal` | `group:abs` |
| `abdominals` | `group:abs` |
| `abductor` | `group:abductors` |
| `achilles` | `region:achilles-tendon` |
| `adductor` | `group:adductors` |
| `anterior-deltoid` | `region:front-deltoid` |
| `arms` | `group:biceps`, `group:triceps`, `group:forearms` |
| `back` | `group:upper-back`, `group:trapezius`, `group:lower-back` |
| `back-deltoids` | `region:rear-deltoid` |
| `bicep` | `group:biceps` |
| `biceps-brachii` | `region:biceps-long-head`, `region:biceps-short-head` |
| `butt` | `group:glutes` |
| `calf` | `group:calves` |
| `deltoid` | `group:deltoids` |
| `delts` | `group:deltoids` |
| `erectors` | `region:erector-spinae` |
| `forearm` | `group:forearms` |
| `front-delt` | `region:front-deltoid` |
| `front-deltoids` | `region:front-deltoid` |
| `front-delts` | `region:front-deltoid` |
| `gastrocnemius` | `region:calf-medial-head`, `region:calf-lateral-head` |
| `glute` | `group:glutes` |
| `gluteal` | `group:glutes` |
| `grip` | `group:forearms` |
| `grip-muscles` | `group:forearms` |
| `hams` | `group:hamstrings` |
| `hamstring` | `group:hamstrings` |
| `hip-abductors` | `group:abductors` |
| `hip-adductors` | `group:adductors` |
| `hip-flexor` | `group:hip-flexors` |
| `inner-thigh` | `group:adductors` |
| `inner-thighs` | `group:adductors` |
| `it-band` | `region:iliotibial-band` |
| `lat` | `region:latissimus-dorsi` |
| `lateral-deltoid` | `region:side-deltoid` |
| `lateral-delts` | `region:side-deltoid` |
| `lats` | `region:latissimus-dorsi` |
| `legs` | `group:quadriceps`, `group:hamstrings`, `group:adductors`, `group:calves`, `group:shins` |
| `lower-arms` | `group:forearms` |
| `lower-chest` | `region:mid-chest` |
| `lower-legs` | `group:calves`, `group:shins` |
| `lower-traps` | `region:lower-trapezius` |
| `medial-deltoid` | `region:side-deltoid` |
| `mid-back` | `region:middle-trapezius`, `region:lower-trapezius`, `region:rhomboids` |
| `mid-traps` | `region:middle-trapezius` |
| `middle-back` | `region:middle-trapezius`, `region:lower-trapezius`, `region:rhomboids` |
| `middle-chest` | `region:mid-chest` |
| `middle-deltoid` | `region:side-deltoid` |
| `middle-traps` | `region:middle-trapezius` |
| `oblique` | `region:obliques` |
| `obliquus-externus-abdominis` | `region:obliques` |
| `pecs` | `region:upper-chest`, `region:mid-chest` |
| `pectoralis-major` | `region:upper-chest`, `region:mid-chest` |
| `pectorals` | `region:upper-chest`, `region:mid-chest` |
| `peroneals` | `region:fibularis` |
| `posterior-deltoid` | `region:rear-deltoid` |
| `psoas` | `region:iliopsoas` |
| `quad` | `group:quadriceps` |
| `quadriceps-femoris` | `group:quadriceps` |
| `quads` | `group:quadriceps` |
| `rear-delt` | `region:rear-deltoid` |
| `rear-deltoids` | `region:rear-deltoid` |
| `rear-delts` | `region:rear-deltoid` |
| `rectus-abdominis` | `region:upper-abs`, `region:lower-abs` |
| `rhomboid` | `region:rhomboids` |
| `serratus` | `region:serratus-anterior` |
| `shin` | `group:shins` |
| `shoulder` | `group:deltoids` |
| `shoulders` | `group:deltoids` |
| `side-delt` | `region:side-deltoid` |
| `side-deltoids` | `region:side-deltoid` |
| `side-delts` | `region:side-deltoid` |
| `spinal-erectors` | `region:erector-spinae` |
| `spine` | `region:erector-spinae` |
| `stomach` | `group:abs` |
| `teres` | `region:teres-major`, `region:teres-minor` |
| `thighs` | `group:quadriceps`, `group:hamstrings`, `group:adductors` |
| `tibialis` | `region:tibialis-anterior` |
| `trap` | `group:trapezius` |
| `traps` | `group:trapezius` |
| `tricep` | `group:triceps` |
| `triceps-brachii` | `group:triceps` |
| `upper-arms` | `group:biceps`, `group:triceps` |
| `upper-legs` | `group:quadriceps`, `group:hamstrings`, `group:adductors` |
| `upper-traps` | `region:upper-trapezius` |
| `waist` | `group:abs`, `region:obliques` |
| `wrist-extensor` | `region:wrist-extensors` |
| `wrist-flexor` | `region:wrist-flexors` |

Total retained aliases: 89. Source aliases `ankles` and `wrists` are excluded because they
point to non-group body regions outside the canonical muscle set.

## 6. Body-area roll-up used by exercise filters

Group membership maps to body-area tags as follows:

| Body-area tag | Groups |
|---|---|
| `upper_body` | `chest`, `deltoids`, `trapezius`, `upper-back`, `rotator-cuff`, `neck`, `biceps`, `triceps`, `forearms`, `serratus`, `ribs` |
| `lower_body` | `glutes`, `abductors`, `hip-flexors`, `quadriceps`, `adductors`, `hamstrings`, `calves`, `shins`, `tendons` |
| `core` | `lower-back`, `core`, `abs`, `obliques` |

For an exercise, the body-area tags are the union of the groups reached by its region
contributions. Add `full_body` when the exercise has at least one contribution in an upper-body
group and at least one in a lower-body group; it is a derived display tag, not a stored group.

## 7. Source attribution and license

- `muscle-map` v1.2.2, Humanome / founden-bot: code and name/group data under the MIT License;
  artwork is CC BY-SA 4.0 and is **not used**. Exercise list and IDs derive from
  [`free-exercise-db`](https://github.com/yuhonas/free-exercise-db) (Unlicense/public domain),
  with the muscle grading supplied by muscle-map. Attribute both projects in app credits and
  release notices.
- Do not copy muscle-map artwork or body SVG paths. The app body map remains the approved
  `flutter_body_atlas` asset per DESIGN.md.
- See [ATTRIBUTIONS.md](ATTRIBUTIONS.md) for the consolidated attribution/checklist.

## 8. Provenance notes for P1.12

- Preserve the source exercise ID and source name as provenance; localized display names may
  differ but canonical IDs stay unchanged.
- P1.12 must expand group muscle tokens to their member regions before writing
  `exercise_muscle_contributions`; never store a group ID in the region column.
- Three canonical regions (`intercostals`, `iliotibial-band`, `achilles-tendon`) have no source
  exercise contribution after expansion. They still receive wiki entries and can be shown in
  the body map; P1.12 must not fabricate an exercise association for them.
- The 137 null source-equipment rows require equipment enrichment during P1.12. Record the
  reason/provenance; do not silently guess a family.

