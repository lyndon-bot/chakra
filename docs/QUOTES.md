# Zen Monkey Quote Library — P1.8 Accepted

**Feature:** F-006 (P1.8 quote library) · **Prepared:** 2026-12-30 · **Status:** accepted 2026-12-30 and merged as `70959af` (D-49 confirmed); not wired into F-006/P2.6 yet. The review build adds a Contract-tab library page. Legal/credit review and Spanish localization review remain release gates.

This catalogue accompanies `assets/data/quotes.json`. It holds **62 quotes** from the required traditions: Eastern Zen/Buddhism, Greek philosophy, Stoicism, and pre-Qin Daoism. Greek philosophy includes one genuine Hippocratic passage (Q-032) because SPEC §9 names Hippocrates for the color-diversity milestone; it is not one of the four required traditions. The popular “let food be thy medicine” quote is apocryphal and is deliberately excluded.

The library is designed for Zen Awakening cards: wisdom traditions plus 1–2 sentences of modern commentary. It is not motivational copy, not medical advice, and not an app feature yet. Wiring into P2.6 remains separate work.

## At a glance

| Tradition | Count | Core sources | Milestone fit |
|---|---:|---|---|
| Zen / Buddhism | 16 | Pali Canon (Dhammapada, MN 131) and Chan/Zen records (Yunmen, Zhaozhou, Dazhu, Nanquan, Huineng, Mazu, Linji) | rest/awakening, presence, practice, friends, impermanence |
| Greek philosophy | 16 | Heraclitus; Plato; Aristotle; Epicurus; Hippocrates | whole-and-parts, balance, practice, friendship, food/attention |
| Stoicism | 15 | Seneca; Epictetus; Marcus Aurelius | persistence/time, equanimity, attention, practice |
| Pre-Qin Daoism | 15 | Laozi (Daodejing); Zhuangzi | balance/naturalness, rest, enough, ease |
| **Total** | **62** | | |

**Source-family counts:** sutta-central 8, chinese-wikisource 23, perseus 26, latin-library 5.

## Source, translation, and license method

- **Original-language texts.** Pali root texts come from SuttaCentral bilara-data; Chinese texts from Chinese Wikisource transcriptions of pre-modern works; Greek texts from Perseus Digital Library editions; Latin texts from The Latin Library. Full edition details are recorded per entry and in the source-family table below.
- **English and Spanish renderings.** All 62 English renderings and all 62 Spanish renderings were written fresh for this review. No modern copyrighted translation was copied. Some famous short phrases inevitably resemble long-standing public-domain renderings (for example, “Every day is a good day”); that is noted here for transparency.
- **Commentary.** Every commentary is original, 1–2 sentences, in English with a real Spanish translation. It is philosophical companionship, not a slogan, and it does not claim that the historical author endorsed Zen Monkey or wellness advice.
- **No medical claims.** The library makes no diagnostic, treatment, cure, or causal health claims. Quotes that mention death, suffering, pain, food, or rest are literary/philosophical texts, not clinical guidance; per-entry tone notes flag the sensitive ones.
- **Short excerpts, normalized punctuation.** Chinese excerpts use normalized punctuation and, where the source page was simplified, traditional glyph forms; Taishō page/line locators are supplied as scholarly references. No site annotation or modern translation is reproduced.
- **Attribution for release.** The repository MIT license covers the project code and original content, but third-party attribution/license terms for SuttaCentral, Chinese Wikisource, Perseus Digital Library, and The Latin Library still need to appear in release credits (see caveats).

### Source families and license evidence

| Family | Used for | License / evidence | Notes |
|---|---|---|---|
| SuttaCentral / bilara-data | Pali root texts (Dhammapada; Majjhima Nikāya 131) | Pali root text: public domain. SuttaCentral bilara-data translations/editions: CC0 1.0 Universal public-domain dedication. [evidence](https://suttacentral.net/licensing); [evidence](https://github.com/suttacentral/bilara-data/blob/published/LICENSE.md) | Only the original-language Pali root text was used. No modern English translation from SuttaCentral was copied. SuttaCentral asks that its site not be scraped for generative-AI datasets; this library uses the public-domain root text and cites SuttaCentral as the reference edition. |
| Chinese Wikisource | Chan/Zen records and Laozi/Zhuangzi texts | Pre-modern Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0, with Wikimedia site terms. [evidence](https://zh.wikisource.org/wiki/Wikisource:%E7%89%88%E6%9D%83%E4%BF%A1%E6%81%AF); [evidence](https://creativecommons.org/licenses/by-sa/4.0/) | Only short excerpts. Punctuation and, where needed, glyph forms (simplified to traditional) were normalized. No modern translation or commentary from the site was copied. Taishō page/line locators are given as scholarly references. |
| Perseus Digital Library | Ancient Greek texts (Heraclitus, Plato, Aristotle, Epicurus, Hippocrates, Epictetus, Marcus Aurelius) | Ancient source text: public domain. Perseus digital text: CC BY-SA 3.0 US on the Hopper pages cited; CC BY-SA 4.0 on the Perseus beta (Scaife) pages cited for Heraclitus. The Perseus site also states that its overall compilation is protected and requests attribution. [evidence](https://www.perseus.tufts.edu/hopper/help/copyright); [evidence](https://creativecommons.org/licenses/by-sa/3.0/us/); [evidence](https://creativecommons.org/licenses/by-sa/4.0/) | Short excerpts from the editions listed per entry. No Perseus translation, annotation, or editorial matter was copied. The Politics text follows W. D. Ross (1957) and is used under the Perseus CC BY-SA 3.0 US page license; the Heraclitus fragments are from the Perseus beta pages under CC BY-SA 4.0; other editions are older public-domain texts. Legal review is recommended if the project is commercialized. |
| The Latin Library | Seneca Latin texts | Ancient Latin text: public domain. No explicit site-wide license was found on the cited pages; used only as a transcription reference for public-domain works. [evidence](https://www.thelatinlibrary.com/sen.html) | No modern translation is hosted or copied. All English and Spanish renderings are original. |

### License and provenance caveats

1. **Perseus.** The Hopper text pages cited are marked CC BY-SA 3.0 US; the Perseus beta (Scaife) pages cited for Heraclitus are marked CC BY-SA 4.0. The Perseus copyright page states that Tufts holds overall copyright and that commercial use or publication requires authorization. Keep attribution; obtain legal review before a commercial release. Most editions used are old public-domain texts (Burnet 1903; Bywater 1894; Diels 1922; Schenkl 1916; Leopold 1908), but the Politics excerpt follows W. D. Ross (1957) and is used under the Perseus CC BY-SA 3.0 US page license; Jones’s Hippocrates is a 1923 Loeb text and Hicks’s Diogenes Laertius a 1925 Loeb text, both used via Perseus.
2. **Chinese Wikisource.** The pre-modern Chinese works are public domain; the Wikisource transcription pages are CC BY-SA 4.0. Only short excerpts are used. Taishō locators (for example, T 48, no. 2005) are standard scholarly references; CBETA’s XML was consulted only to verify locators, not copied as app content. CBETA’s digital edition carries CC BY-NC-SA 4.0 terms, which is another reason not to ship CBETA-specific material.
3. **SuttaCentral.** Pali root texts are public domain and bilara-data is CC0 1.0. SuttaCentral requests that its site not be scraped or used to build generative-AI datasets; this library uses the public-domain root text and cites the edition. No Sujato/Bodhi/etc. translation is copied.
4. **The Latin Library.** No explicit site-wide license was found on the cited pages. The Latin works are ancient and public domain; the site is cited as a transcription reference. A release-credits review is still prudent.
5. **Spanish quote text.** Spanish `text_es` fields are available for all entries and are marked as original project renderings. If the app shows only English quotes plus commentary, the Spanish quote text can remain provenance material; if it shows Spanish quotes, review them during the Spanish localization pass—they are original project translations, not a published literary translation.

## Tone and audience review

**Overall.** The library reads as calm, reflective companionship. It is deliberately not a set of “keep going!” slogans; the commentary avoids prescriptive, calorie-, weight-, or medical-claim language, and words like “productivity” appear only in the tone notes as risks to watch. The commentaries connect to the app’s themes—practice, balance, rest, food colors, attention, impermanence, friendship, enough—without claiming that an ancient author endorsed the product.

**Per-entry tone review.** Every quote entry below includes a **Tone review** line. The main groups to watch are:
- **Death, suffering, pain, or judgment language:** Q-003, Q-006, Q-008, Q-020, Q-022, Q-039, Q-045, Q-046. These are contemplative/philosophical texts; do not turn them into therapy claims or use them to dismiss real pain.
- **Food, rest, or restriction-adjacent language:** Q-011, Q-032, Q-041, Q-055. Q-032 is a historical passage about food and regimen, not dietary advice. Q-041 is about non-grasping, not restricting intake. Q-055 is about enoughness, not quitting practice.
- **Time, effort, and productivity-adjacent language:** Q-033, Q-034, Q-037, Q-043, Q-044, Q-056. The commentary frames attention, belonging, and steadiness rather than optimization. Q-044 is the genuine Meditations 5.20 passage behind the modern phrase “the obstacle is the way.”
- **Cryptic/koan-like or context-dependent:** Q-010, Q-013, Q-016. Q-010 and Q-013 are ordinary/puzzle-like; use the commentary so they do not read as riddles or jokes. Q-016 is calm on its own, but the surrounding Linji passage contains “kill the Buddha” imagery; only the curated line should be shown.
- **Imagery of war or butchery:** Q-022 (soldier’s post), Q-059 (Cook Ding’s knife). The commentary reframes these as steadiness and attention; keep the curated text and commentary together.
- **Textual history:** Q-014 (Platform Sutra received text vs earlier Dunhuang recensions). The provenance note is part of the entry; do not present the verse as a simple slogan.
- **Friendship and non-attachment:** Q-035, Q-061, Q-062. The fish image in Q-061 can sound like neglect; the commentary clarifies non-possessive care. Q-062 emphasizes responsive presence, not numbness.

### Recommended tone/copy changes before approval

- Update SPEC §9’s Hippocrates / “food as medicine” direction to “Hippocrates — food, regimen, and attention” (or similar) so the milestone is anchored to Q-032 and does not imply that food treats disease. The popular “let food be thy medicine” line is apocryphal and must not be used in app copy.
- Keep Q-043 (Marcus 5.1), Q-033/Q-034/Q-037 (Seneca on time), and Q-056 (Laozi 64) away from productivity or morning-optimization copy; their commentary frames attention and belonging, not output.
- Keep Q-041 (Epictetus, dinner party) and Q-032/Q-055 food-related cards away from restriction, dieting, or “good/bad food” language.
- Show Q-010 and Q-013 with their commentary and context; they are deliberately ordinary/koan-like and should not be presented as standalone riddles or jokes.
- Never surface the surrounding passages for Q-016 (Linji) or Q-059 (Cook Ding) on the card; the curated line is calm, but the surrounding classical text contains violent or butcher imagery.
- Add attribution to SuttaCentral, Chinese Wikisource, Perseus Digital Library, and The Latin Library on the in-app sources/licenses page before release, and record the CC BY-SA attribution for Perseus (3.0 US / 4.0) and Wikisource (4.0). The repository MIT license does not erase third-party attribution requirements.
- If the app later displays original-language text, verify Pali, Greek, and Chinese font coverage and text-direction/line-breaking; the current app is EN/ES and this library supplies originals for provenance, not necessarily for UI display.
- Keep Spanish tone consistent with the product glossary: the commentaries use impersonal constructions and informal second person where natural; avoid adding clinical or coaching language in localization.
- Plan the card typography/height for quotes ranging from about 50 to 340 English characters. Q-001 (two Dhammapada verses) is the longest; verse 2 alone is the shorter card option if the layout needs it. Q-008, Q-038, Q-043, Q-045 and Q-061 also run 200+ characters.

## Milestone crosswalk (SPEC §9)

| Trigger | SPEC direction | Recommended quote IDs (primary first) | Review note |
|---|---|---|---|
| seven consecutive four dimension targets | Laozi / Zhuangzi — balance, naturalness | Q-049, Q-052, Q-048, Q-054, Q-057, Q-060 | Primary: Q-049 (water) and Q-052 (humans follow earth, earth follows heaven). Alternates keep the Daoist balance/naturalness direction. |
| first full muscle coverage | Aristotle — whole and parts | Q-029, Q-025, Q-024, Q-050, Q-057 | Primary: Q-029 (whole prior to part; commentary uses the hand example). Q-025 supplies the civic/common-good variant. |
| hundred cumulative workouts | Seneca — persistence, time | Q-033, Q-034, Q-037, Q-026, Q-056, Q-059 | Primary: Q-033 and Q-034 (Seneca on time); alternates add Aristotle’s one-swallow image and Daoist/Zhuangzian persistence. |
| fourteen consecutive sleep targets | Buddha / Zen — rest, awakening | Q-008, Q-009, Q-011, Q-051, Q-062 | Primary: Q-008 (not pursuing past/future) and Q-009 (every day is a good day); Q-011 (eat/sleep) and Q-051/Q-062 extend the rest theme. |
| thirty consecutive days with four or more colors | Hippocrates — food as medicine | Q-032, Q-041, Q-055, Q-011, Q-030 | Q-032 is a verified Hippocratic passage about food and regimen. The popular “let food be thy medicine” quote is apocryphal and is excluded. Q-041 (dinner party), Q-055 (enough/stop) and Q-011 (eat when hungry) are alternates for a food-and-attention tone without medical claims. |

## Omitted or replaced attributions

The following popular sayings were deliberately not included. This directly addresses R-015 (copyright/licensing and tone risk) and the requirement to omit apocryphal, misattributed, or inspirational-site confabulations.

| Saying (common form) | Common attribution | Why omitted / replacement | Decision |
|---|---|---|---|
| Let food be thy medicine and medicine be thy food. | Hippocrates | Not found in the Hippocratic corpus; widely treated as apocryphal. Replaced by Q-032, a verified sentence from On Ancient Medicine 3. | omitted; replacement Q-032 |
| We are what we repeatedly do. Excellence, then, is not an act, but a habit. | Aristotle | A modern summary by Will Durant of Aristotle’s ethics, not an Aristotle quotation. The genuine Aristotle passage is Q-027. | omitted; Q-027 uses the genuine text |
| The happiness of your life depends upon the quality of your thoughts. | Marcus Aurelius | A loose modern attribution not reliably traceable to a Meditations passage. Genuine Marcus passages are used instead. | omitted |
| Luck is what happens when preparation meets opportunity. | Seneca | Misattribution; no reliable Seneca source. | omitted |
| The obstacle is the way. | Marcus Aurelius | A modern paraphrase and book title, not a translation. Q-044 gives a fresh, close rendering of Meditations 5.20. | replaced by Q-044 |
| No man ever steps in the same river twice. | Heraclitus | A later paraphrase. Q-017 (DK B49a) and Q-018 (DK B60) give genuine fragments. | replaced by Q-017/Q-018 |
| Thousands of candles can be lighted from a single candle, and the life of the candle will not be shortened. | The Buddha | Widespread inspirational misattribution; not located in the Pali Canon. | omitted |
| Before enlightenment, chop wood, carry water; after enlightenment, chop wood, carry water. | Zen | No reliable primary source located; popular inspirational paraphrase. | omitted |
| A day without work is a day without food. | Baizhang Huaihai | Attributed in later Chan tradition, but not located in the early Jingde Chuandeng Lu text checked for this pass. Omitted pending stronger primary-source verification. | omitted; candidate for a later verified addition |
| A person standing on the top of a hundred-foot pole... | Changsha Jingcen | Quoted in Wumenguan case 46 as the saying of an unnamed “ancient worthy”; later attribution to Changsha needs separate verification. Omitted for now. | omitted; candidate for a later verified addition |
| In the beginner’s mind there are many possibilities... | Shunryu Suzuki | Modern (20th-century) copyrighted work; not public domain and no permission recorded. | omitted |

## Theme vocabulary

Themes are a controlled vocabulary for milestone matching. They are descriptive tags, not medical claims.

| Theme | Count | Theme | Count |
|---|---:|---|---:|
| balance | 15 | self-knowledge | 10 |
| naturalness | 10 | moderation | 5 |
| rest | 8 | enough | 9 |
| persistence | 11 | simplicity | 9 |
| time | 6 | community | 7 |
| whole-and-parts | 7 | equanimity | 9 |
| food-attention | 5 | change | 6 |
| impermanence | 9 | awakening | 1 |
| friendship | 4 | ease | 5 |
| practice | 26 | courage | 3 |
| presence | 8 | discernment | 4 |
| attention | 24 | | |

## Catalogue index

### Zen / Buddhism (16)

| ID | Author | Work / locator | Themes |
|---|---|---|---|
| Q-001 | Attributed to the Buddha; Dhammapada tradition | Dhammapada (Khuddakanikāya) — Dhammapada 1–2 (Yamakavagga) | attention, practice, equanimity |
| Q-002 | Attributed to the Buddha; Dhammapada tradition | Dhammapada (Khuddakanikāya) — Dhammapada 5 | equanimity, community, practice |
| Q-003 | Attributed to the Buddha; Dhammapada tradition | Dhammapada (Khuddakanikāya) — Dhammapada 21 | attention, persistence, practice |
| Q-004 | Attributed to the Buddha; Dhammapada tradition | Dhammapada (Khuddakanikāya) — Dhammapada 118 | practice, persistence, ease |
| Q-005 | Attributed to the Buddha; Dhammapada tradition | Dhammapada (Khuddakanikāya) — Dhammapada 183 | practice, simplicity, attention |
| Q-006 | Attributed to the Buddha; Dhammapada tradition | Dhammapada (Khuddakanikāya) — Dhammapada 277 | impermanence, change, equanimity |
| Q-007 | Attributed to the Buddha; Dhammapada tradition | Dhammapada (Khuddakanikāya) — Dhammapada 331 | friendship, community, enough, impermanence |
| Q-008 | Attributed to the Buddha | Majjhima Nikāya 131, Bhaddekaratta Sutta — MN 131, Bhaddekaratta Sutta, opening verses | presence, rest, impermanence, attention |
| Q-009 | Yunmen Wenyan (雲門文偃) | Biyan Lu (碧巖錄), case 6; also Record of Yunmen (雲門匡真禪師廣錄), T. 1988 — Biyan Lu case 6; Record of Yunmen, T 47, no. 1988, p. 563b18 | presence, enough, practice, awakening |
| Q-010 | Zhaozhou Congshen (趙州從諗) | Wumenguan (無門關), case 7 — Wumenguan case 7; T 48, no. 2005, p. 293c27–29 | practice, attention, simplicity |
| Q-011 | Dazhu Huihai (大珠慧海) | Jingde Chuandeng Lu (景德傳燈錄), fasc. 6 — Jingde Chuandeng Lu, fasc. 6; T 51, no. 2076, p. 247c02–06 | rest, food-attention, attention, practice |
| Q-012 | Nanquan Puyuan (南泉普願) | Wumenguan (無門關), case 19; also Jingde Chuandeng Lu, fasc. 9 — Wumenguan case 19; T 48, no. 2005, p. 295b14–18; same dialogue in Jingde Chuandeng Lu, fasc. 9, T 51, no. 2076, p. 276c14–19 | presence, practice, naturalness, enough |
| Q-013 | Zhaozhou Congshen (趙州從諗) | Wumenguan (無門關), case 37 — Wumenguan case 37; T 48, no. 2005, p. 297c05–06 | presence, attention, simplicity |
| Q-014 | Huineng (惠能), traditional attribution | Platform Sutra (六祖大師法寶壇經), received Zongbao recension — Platform Sutra, fasc. 1; T 48, no. 2008, p. 349a07–08 (received Zongbao recension) | simplicity, impermanence, self-knowledge, practice |
| Q-015 | Mazu Daoyi (馬祖道一) | Mazu Yulu (四家語錄/馬祖道一禪師廣錄); also Jingde Chuandeng Lu, fasc. 28 — Mazu Yulu; Jingde Chuandeng Lu, fasc. 28, T 51, no. 2076, p. 440a03–05 | naturalness, ease, practice, simplicity |
| Q-016 | Linji Yixuan (臨濟義玄) | Linji Lu (鎮州臨濟慧照禪師語錄) — Linji Lu; T 47, no. 1985, p. 500b21–22 | discernment, attention, self-knowledge |

### Greek philosophy (16)

| ID | Author | Work / locator | Themes |
|---|---|---|---|
| Q-017 | Heraclitus of Ephesus | Fragments (Die Fragmente der Vorsokratiker, DK 22) — DK B49a (Diels–Kranz); Perseus fragment 49a | impermanence, change, balance |
| Q-018 | Heraclitus of Ephesus | Fragments (Die Fragmente der Vorsokratiker, DK 22) — DK B60 (Diels–Kranz) | balance, change |
| Q-019 | Heraclitus of Ephesus | Fragments (Die Fragmente der Vorsokratiker, DK 22) — DK B50 (Diels–Kranz) | whole-and-parts, attention, balance |
| Q-020 | Plato (speaking through Socrates) | Apology — Apology 38a | self-knowledge, attention |
| Q-021 | Plato (speaking through Socrates) | Apology — Apology 21d | self-knowledge, attention, discernment |
| Q-022 | Plato (speaking through Socrates) | Apology — Apology 28d | practice, persistence, courage |
| Q-023 | Plato | Timaeus — Timaeus 37d | time, impermanence, change |
| Q-024 | Plato (speaking through Socrates) | Republic — Republic 368e | whole-and-parts, attention, self-knowledge |
| Q-025 | Aristotle | Nicomachean Ethics — Nicomachean Ethics I.2, 1094b | whole-and-parts, community, balance |
| Q-026 | Aristotle | Nicomachean Ethics — Nicomachean Ethics I.7, 1098a | persistence, time, practice |
| Q-027 | Aristotle | Nicomachean Ethics — Nicomachean Ethics II.1, 1103b | practice, persistence, moderation |
| Q-028 | Aristotle | Nicomachean Ethics — Nicomachean Ethics II.6, 1106b | balance, moderation, discernment |
| Q-029 | Aristotle | Politics — Politics I.2, 1253a | whole-and-parts, community, balance |
| Q-030 | Epicurus | Principal Doctrines (in Diogenes Laertius, Lives of the Eminent Philosophers X) — Principal Doctrines 15 (Diogenes Laertius X.144) | enough, moderation, food-attention, simplicity |
| Q-031 | Epicurus | Principal Doctrines (in Diogenes Laertius, Lives of the Eminent Philosophers X) — Principal Doctrines 27 (Diogenes Laertius X.148) | friendship, community, enough |
| Q-032 | Hippocrates | On Ancient Medicine (De prisca medicina) — On Ancient Medicine 3 | food-attention, attention, practice, time |

### Stoicism (15)

| ID | Author | Work / locator | Themes |
|---|---|---|---|
| Q-033 | Seneca the Younger | De Brevitate Vitae (On the Shortness of Life) — De Brevitate Vitae 1.3 | time, persistence, attention |
| Q-034 | Seneca the Younger | Epistulae Morales ad Lucilium (Letters to Lucilius) — Epistulae Morales 1.3 | time, presence, practice |
| Q-035 | Seneca the Younger | Epistulae Morales ad Lucilium (Letters to Lucilius) — Epistulae Morales 7.8 | friendship, community, practice |
| Q-036 | Seneca the Younger | Epistulae Morales ad Lucilium (Letters to Lucilius) — Epistulae Morales 13.4 | rest, equanimity, attention |
| Q-037 | Seneca the Younger | De Brevitate Vitae (On the Shortness of Life) — De Brevitate Vitae 2.1 | time, persistence, enough |
| Q-038 | Epictetus | Enchiridion (Manual) — Enchiridion 1 | balance, attention, practice, equanimity |
| Q-039 | Epictetus | Enchiridion (Manual) — Enchiridion 5 | equanimity, attention, self-knowledge |
| Q-040 | Epictetus | Enchiridion (Manual) — Enchiridion 8 | equanimity, balance, presence |
| Q-041 | Epictetus | Enchiridion (Manual) — Enchiridion 15 | food-attention, moderation, attention, enough |
| Q-042 | Epictetus | Enchiridion (Manual) — Enchiridion 17 | practice, equanimity, courage |
| Q-043 | Marcus Aurelius | Meditations (Ta eis heauton) — Meditations 5.1 | practice, persistence, attention |
| Q-044 | Marcus Aurelius | Meditations (Ta eis heauton) — Meditations 5.20 | balance, practice, persistence, courage |
| Q-045 | Marcus Aurelius | Meditations (Ta eis heauton) — Meditations 8.36 | rest, presence, attention |
| Q-046 | Marcus Aurelius | Meditations (Ta eis heauton) — Meditations 8.47 | equanimity, attention, self-knowledge |
| Q-047 | Marcus Aurelius | Meditations (Ta eis heauton) — Meditations 10.16 | practice, persistence, self-knowledge |

### Pre-Qin Daoism (15)

| ID | Author | Work / locator | Themes |
|---|---|---|---|
| Q-048 | Laozi (attributed) | Daodejing (道德經), Wang Bi recension — Daodejing ch. 2 | balance, naturalness, change |
| Q-049 | Laozi (attributed) | Daodejing (道德經), Wang Bi recension — Daodejing ch. 8 | balance, naturalness, ease, practice |
| Q-050 | Laozi (attributed) | Daodejing (道德經), Wang Bi recension — Daodejing ch. 11 | whole-and-parts, rest, simplicity |
| Q-051 | Laozi (attributed) | Daodejing (道德經), Wang Bi recension — Daodejing ch. 16 | rest, naturalness, balance, impermanence |
| Q-052 | Laozi (attributed) | Daodejing (道德經), Wang Bi recension — Daodejing ch. 25 | naturalness, balance, whole-and-parts |
| Q-053 | Laozi (attributed) | Daodejing (道德經), Wang Bi recension — Daodejing ch. 33 | self-knowledge, attention, discernment |
| Q-054 | Laozi (attributed) | Daodejing (道德經), Wang Bi recension — Daodejing ch. 37 | ease, naturalness, practice, balance |
| Q-055 | Laozi (attributed) | Daodejing (道德經), Wang Bi recension — Daodejing ch. 44 | food-attention, enough, moderation, simplicity |
| Q-056 | Laozi (attributed) | Daodejing (道德經), Wang Bi recension — Daodejing ch. 64 | practice, persistence |
| Q-057 | Zhuangzi (Zhuang Zhou) | Zhuangzi, chapter 2 (Qiwulun, 齊物論) — Zhuangzi ch. 2 (Qiwulun) | whole-and-parts, balance, naturalness |
| Q-058 | Zhuangzi (Zhuang Zhou) | Zhuangzi, chapter 2 (Qiwulun, 齊物論) — Zhuangzi ch. 2 (Qiwulun) | impermanence, change, self-knowledge |
| Q-059 | Zhuangzi (Zhuang Zhou) | Zhuangzi, chapter 3 (Yangshengzhu, 養生主) — Zhuangzi ch. 3 (Yangshengzhu) | practice, ease, naturalness, attention |
| Q-060 | Zhuangzi (Zhuang Zhou) | Zhuangzi, chapter 4 (Renjianshi, 人間世) — Zhuangzi ch. 4 (Renjianshi) | rest, enough, simplicity |
| Q-061 | Zhuangzi (Zhuang Zhou) | Zhuangzi, chapter 6 (Dazongshi, 大宗師) — Zhuangzi ch. 6 (Dazongshi) | friendship, naturalness, community |
| Q-062 | Zhuangzi (Zhuang Zhou) | Zhuangzi, chapter 7 (Yingdiwang, 應帝王) — Zhuangzi ch. 7 (Yingdiwang) | attention, rest, presence, impermanence |

## Quote entries

Each entry is approved as part of P1.8. When a source page is public domain but the hosting site adds terms, both are recorded.

### Zen / Buddhism

#### Q-001 — Dhammapada 1–2 (Yamakavagga)

- **Tradition:** Zen / Buddhism · **Author:** Attributed to the Buddha; Dhammapada tradition · **Work:** Dhammapada (Khuddakanikāya)
- **Locator:** Dhammapada 1–2 (Yamakavagga)
- **Original (Pali):** Manopubbaṅgamā dhammā, manoseṭṭhā manomayā; manasā ce paduṭṭhena, bhāsati vā karoti vā; tato naṁ dukkhamanveti, cakkaṁva vahato padaṁ. Manopubbaṅgamā dhammā, manoseṭṭhā manomayā; manasā ce pasannena, bhāsati vā karoti vā; tato naṁ sukhamanveti, chāyāva anapāyinī.
- **English (original rendering):** Mind precedes all things; mind is their chief, and they are mind-made. If one speaks or acts with a corrupt mind, suffering follows, as the wheel follows the hoof of the ox. Mind precedes all things; mind is their chief, and they are mind-made. If one speaks or acts with a clear mind, happiness follows, like a shadow that never leaves.
- **Español (original rendering):** La mente precede a todas las cosas; la mente es su soberana y por ella están hechas. Si alguien habla o actúa con una mente corrompida, el sufrimiento lo sigue, como la rueda sigue la huella del buey. La mente precede a todas las cosas; la mente es su soberana y por ella están hechas. Si alguien habla o actúa con una mente serena, la felicidad lo sigue, como una sombra que no se aparta.
- **Themes:** attention, practice, equanimity
- **Commentary (EN):** Before a session is logged or a meal is chosen, there is already an attitude toward it. The verse places that quiet beginning—the direction of the mind—at the center of the day, without turning it into a test.
- **Commentary (ES):** Antes de registrar una sesión o de elegir una comida, ya existe una actitud hacia ello. El verso sitúa ese comienzo silencioso —la dirección de la mente— en el centro del día, sin convertirlo en una prueba.
- **Tone review:** Contemplative and non-prescriptive; the 'suffering follows' clause is religious language, not a medical claim. Fine for a practice milestone card.
- **Provenance:** [SuttaCentral root text](https://suttacentral.net/dhp1-20/pli/ms)
- **Source edition:** Pali root text (Khuddakanikāya, Dhammapada), SuttaCentral bilara-data (Mahāsaṅgīti edition).
- **License:** Pali root text: public domain. SuttaCentral bilara-data: CC0 1.0. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-002 — Dhammapada 5

- **Tradition:** Zen / Buddhism · **Author:** Attributed to the Buddha; Dhammapada tradition · **Work:** Dhammapada (Khuddakanikāya)
- **Locator:** Dhammapada 5
- **Original (Pali):** Na hi verena verāni, sammantīdha kudācanaṁ; averena ca sammanti, esa dhammo sanantano.
- **English (original rendering):** Hatred is never appeased by hatred here and now; hatred is appeased by non-hatred. This is an ancient law.
- **Español (original rendering):** El odio nunca se apacigua con odio aquí y ahora; solo con la ausencia de odio se apacigua el odio. Esta es una ley antigua.
- **Themes:** equanimity, community, practice
- **Commentary (EN):** This is a teaching about response, not about suppressing anger. In a day of small frictions, it points to the space between a provocation and what we do with it.
- **Commentary (ES):** Esta enseñanza trata de la respuesta, no de reprimir la ira. En un día de pequeñas fricciones, señala el espacio que hay entre una provocación y lo que hacemos con ella.
- **Tone review:** Firm and calm; does not demand passivity or excuse harm, and makes no medical claim.
- **Provenance:** [SuttaCentral root text](https://suttacentral.net/dhp1-20/pli/ms)
- **Source edition:** Pali root text (Khuddakanikāya, Dhammapada), SuttaCentral bilara-data (Mahāsaṅgīti edition).
- **License:** Pali root text: public domain. SuttaCentral bilara-data: CC0 1.0. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-003 — Dhammapada 21

- **Tradition:** Zen / Buddhism · **Author:** Attributed to the Buddha; Dhammapada tradition · **Work:** Dhammapada (Khuddakanikāya)
- **Locator:** Dhammapada 21
- **Original (Pali):** Appamādo amatapadaṁ, pamādo maccuno padaṁ; appamattā na mīyanti, ye pamattā yathā matā.
- **English (original rendering):** Careful attention is the path to the deathless; carelessness is the path to death. Those who are attentive do not die; those who are careless are like the dead.
- **Español (original rendering):** La atención cuidadosa es el camino hacia lo que no muere; la negligencia es el camino hacia la muerte. Quienes atienden no mueren; quienes descuidan son como muertos.
- **Themes:** attention, persistence, practice
- **Commentary (EN):** This is devotional language, not a promise about the body. Its practical edge is smaller: what is done with care tends to be done differently from what is done on autopilot.
- **Commentary (ES):** Este es un lenguaje devocional, no una promesa sobre el cuerpo. Su alcance práctico es más modesto: lo que se hace con cuidado suele hacerse de manera distinta a lo que se hace en piloto automático.
- **Tone review:** Mention of death and the deathless is religious; the commentary frames it as care rather than a health promise.
- **Provenance:** [SuttaCentral root text](https://suttacentral.net/dhp21-32/pli/ms)
- **Source edition:** Pali root text (Khuddakanikāya, Dhammapada), SuttaCentral bilara-data (Mahāsaṅgīti edition).
- **License:** Pali root text: public domain. SuttaCentral bilara-data: CC0 1.0. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-004 — Dhammapada 118

- **Tradition:** Zen / Buddhism · **Author:** Attributed to the Buddha; Dhammapada tradition · **Work:** Dhammapada (Khuddakanikāya)
- **Locator:** Dhammapada 118
- **Original (Pali):** Puññañce puriso kayirā, kayirā naṁ punappunaṁ; tamhi chandaṁ kayirātha, sukho puññassa uccayo.
- **English (original rendering):** If a person does good, let them do it again and again; let them take pleasure in it. The growth of good is happiness.
- **Español (original rendering):** Si una persona hace el bien, que lo haga una y otra vez; que encuentre gusto en ello. El crecimiento del bien es felicidad.
- **Themes:** practice, persistence, ease
- **Commentary (EN):** Repetition is how a value becomes a habit, and how a habit becomes a place to rest. The verse treats the repetition itself—not a tally—as the source of ease.
- **Commentary (ES):** La repetición es la forma en que un valor se vuelve hábito, y en que un hábito se vuelve un lugar de descanso. El verso considera la repetición misma —no una cuenta— como fuente de sosiego.
- **Tone review:** Warm and steady; keep the 'accumulation' metaphor away from productivity scoring.
- **Provenance:** [SuttaCentral root text](https://suttacentral.net/dhp116-128/pli/ms)
- **Source edition:** Pali root text (Khuddakanikāya, Dhammapada), SuttaCentral bilara-data (Mahāsaṅgīti edition).
- **License:** Pali root text: public domain. SuttaCentral bilara-data: CC0 1.0. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-005 — Dhammapada 183

- **Tradition:** Zen / Buddhism · **Author:** Attributed to the Buddha; Dhammapada tradition · **Work:** Dhammapada (Khuddakanikāya)
- **Locator:** Dhammapada 183
- **Original (Pali):** Sabbapāpassa akaraṇaṁ, kusalassa upasampadā; sacittapariyodapanaṁ, etaṁ buddhāna sāsanaṁ.
- **English (original rendering):** Not doing evil, undertaking what is good, and purifying one's own mind: this is the teaching of the Buddhas.
- **Español (original rendering):** No hacer el mal, emprender el bien y purificar la propia mente: esta es la enseñanza de los budas.
- **Themes:** practice, simplicity, attention
- **Commentary (EN):** It is a compact map: conduct, cultivation, and inner clarity are held together rather than ranked. The order is less a checklist than a reminder that outer action and inner attention lean on each other.
- **Commentary (ES):** Es un mapa compacto: la conducta, el cultivo y la claridad interior se sostienen juntos en lugar de ordenarse. El orden es menos una lista que un recordatorio de que la acción exterior y la atención interior se apoyan mutuamente.
- **Tone review:** Ethical and clarifying; avoid a 'purification' reading that implies shame.
- **Provenance:** [SuttaCentral root text](https://suttacentral.net/dhp179-196/pli/ms)
- **Source edition:** Pali root text (Khuddakanikāya, Dhammapada), SuttaCentral bilara-data (Mahāsaṅgīti edition).
- **License:** Pali root text: public domain. SuttaCentral bilara-data: CC0 1.0. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-006 — Dhammapada 277

- **Tradition:** Zen / Buddhism · **Author:** Attributed to the Buddha; Dhammapada tradition · **Work:** Dhammapada (Khuddakanikāya)
- **Locator:** Dhammapada 277
- **Original (Pali):** Sabbe saṅkhārā aniccāti, yadā paññāya passati; atha nibbindati dukkhe, esa maggo visuddhiyā.
- **English (original rendering):** All conditioned things are impermanent. When one sees this with wisdom, one turns away from suffering; this is the path of purification.
- **Español (original rendering):** Todo lo condicionado es impermanente. Cuando se ve esto con sabiduría, uno se aparta del sufrimiento; este es el camino de la purificación.
- **Themes:** impermanence, change, equanimity
- **Commentary (EN):** Impermanence is not a reason to dismiss what is happening; it is a description of how things pass. A changing mood, a missed day, a good session—none of them is the whole story.
- **Commentary (ES):** La impermanencia no es una razón para descartar lo que está ocurriendo; es una descripción de cómo pasan las cosas. Un ánimo cambiante, un día perdido, una buena sesión: ninguno de ellos es toda la historia.
- **Tone review:** Touches on suffering; keep it observational, not therapeutic, and avoid implying a cure.
- **Provenance:** [SuttaCentral root text](https://suttacentral.net/dhp273-289/pli/ms)
- **Source edition:** Pali root text (Khuddakanikāya, Dhammapada), SuttaCentral bilara-data (Mahāsaṅgīti edition).
- **License:** Pali root text: public domain. SuttaCentral bilara-data: CC0 1.0. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-007 — Dhammapada 331

- **Tradition:** Zen / Buddhism · **Author:** Attributed to the Buddha; Dhammapada tradition · **Work:** Dhammapada (Khuddakanikāya)
- **Locator:** Dhammapada 331
- **Original (Pali):** Atthamhi jātamhi sukhā sahāyā, tuṭṭhī sukhā yā itarītarena; puññaṁ sukhaṁ jīvitasaṅkhayamhi, sabbassa dukkhassa sukhaṁ pahānaṁ.
- **English (original rendering):** Friends are a comfort when need arises; contentment with what is at hand is a comfort; merit is a comfort at the end of life; the letting go of all suffering is a comfort.
- **Español (original rendering):** Los amigos son un consuelo cuando surge la necesidad; la satisfacción con lo que hay es un consuelo; el mérito es un consuelo al final de la vida; soltar todo sufrimiento es un consuelo.
- **Themes:** friendship, community, enough, impermanence
- **Commentary (EN):** The verse begins with friends and ends with letting go, which is a generous pairing. Companionship and enoughness are presented as ordinary comforts, not rewards for a perfect record.
- **Commentary (ES):** El verso comienza con los amigos y termina con el desprendimiento, una combinación generosa. La compañía y la suficiencia se presentan como consuelos ordinarios, no como premios por un registro perfecto.
- **Tone review:** Mentions merit and the end of life; keep the commentary on friendship and enoughness, not on earning.
- **Provenance:** [SuttaCentral root text](https://suttacentral.net/dhp320-333/pli/ms)
- **Source edition:** Pali root text (Khuddakanikāya, Dhammapada), SuttaCentral bilara-data (Mahāsaṅgīti edition).
- **License:** Pali root text: public domain. SuttaCentral bilara-data: CC0 1.0. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-008 — MN 131, Bhaddekaratta Sutta, opening verses

- **Tradition:** Zen / Buddhism · **Author:** Attributed to the Buddha · **Work:** Majjhima Nikāya 131, Bhaddekaratta Sutta
- **Locator:** MN 131, Bhaddekaratta Sutta, opening verses
- **Original (Pali):** Atītaṁ nānvāgameyya, nappaṭikaṅkhe anāgataṁ; yadatītaṁ pahīnaṁ taṁ, appattañ ca anāgataṁ. Paccuppannañ ca yo dhammaṁ, tattha tattha vipassati; asaṁhīraṁ asaṅkuppaṁ, taṁ vidvā manubrūhaye.
- **English (original rendering):** Do not pursue the past; do not long for the future. The past is left behind; the future has not been reached. Whoever sees the present as it is, here and now, unmoved and unshaken—let that wise one strengthen this.
- **Español (original rendering):** No persigas el pasado; no anheles el futuro. El pasado queda atrás; el futuro aún no ha llegado. Quien ve el presente tal como es, aquí y ahora, sin inquietarse ni vacilar, que ese sabio lo afiance.
- **Themes:** presence, rest, impermanence, attention
- **Commentary (EN):** This is less a command to forget history than an invitation to stop living on credit against tomorrow. The breath, the next rep, the next glass of water: the present is where attention can actually meet them.
- **Commentary (ES):** Más que una orden de olvidar la historia, es una invitación a dejar de vivir a crédito contra el mañana. La respiración, la siguiente repetición, el siguiente vaso de agua: el presente es donde la atención puede encontrarse con ellos.
- **Tone review:** Calm and present-focused; the original continues into urgency about death, so the excerpt stops before that.
- **Provenance:** [SuttaCentral root text](https://suttacentral.net/mn131/pli/ms)
- **Source edition:** Pali root text (Majjhima Nikāya 131), SuttaCentral bilara-data (Mahāsaṅgīti edition).
- **License:** Pali root text: public domain. SuttaCentral bilara-data: CC0 1.0. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-009 — Biyan Lu case 6; Record of Yunmen, T 47, no. 1988, p. 563b18

- **Tradition:** Zen / Buddhism · **Author:** Yunmen Wenyan (雲門文偃) · **Work:** Biyan Lu (碧巖錄), case 6; also Record of Yunmen (雲門匡真禪師廣錄), T. 1988
- **Locator:** Biyan Lu case 6; Record of Yunmen, T 47, no. 1988, p. 563b18
- **Original (Classical Chinese (Traditional)):** 日日是好日。
- **English (original rendering):** Every day is a good day.
- **Español (original rendering):** Cada día es un buen día.
- **Themes:** presence, enough, practice, awakening
- **Commentary (EN):** Yunmen offered this as a substitute reply to a question about the day after the fifteenth—a way of meeting time without waiting for a better occasion. It does not say every day is easy; it says the day is not disqualified before it begins.
- **Commentary (ES):** Yunmen lo ofreció como respuesta sustituta a una pregunta sobre el día después del quince: una forma de recibir el tiempo sin esperar una ocasión mejor. No dice que cada día sea fácil; dice que el día no queda descalificado antes de empezar.
- **Tone review:** The reference-quality line; keep it plain and resist an uplifting poster tone. The provenance note preserves that it was a 'substitute reply' (代云).
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E7%A2%A7%E5%B7%96%E9%8C%84/%E5%8D%B7%E7%AC%AC%E4%B8%80)
- **Source edition:** Biyan Lu (碧巖錄), vol. 1, case 6, Wikisource transcription; Taishō reference T 48, no. 2003, p. 145c14–15.
- **Provenance note:** The saying is also recorded in Yunmen's own record (T 47, no. 1988, p. 563b18). The English wording is the standard literal sense; the commentary notes that it was an alternate reply (代云), not a standalone aphorism.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-010 — Wumenguan case 7; T 48, no. 2005, p. 293c27–29

- **Tradition:** Zen / Buddhism · **Author:** Zhaozhou Congshen (趙州從諗) · **Work:** Wumenguan (無門關), case 7
- **Locator:** Wumenguan case 7; T 48, no. 2005, p. 293c27–29
- **Original (Classical Chinese (Traditional)):** 洗缽盂去。
- **English (original rendering):** Wash your bowl.
- **Español (original rendering):** Lava tu cuenco.
- **Themes:** practice, attention, simplicity
- **Commentary (EN):** The monk had just finished breakfast; Zhaozhou's instruction was the next ordinary thing. Attention is not always a special exercise—sometimes it is simply the task already in your hands.
- **Commentary (ES):** El monje acababa de terminar el desayuno; la instrucción de Zhaozhou era la siguiente cosa ordinaria. La atención no siempre es un ejercicio especial: a veces es simplemente la tarea que ya tienes entre manos.
- **Tone review:** Very short and ordinary; needs the context in commentary so it does not read as a riddle or a joke.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E7%84%A1%E9%96%80%E9%97%9C)
- **Source edition:** Wumenguan (無門關), case 7, Wikisource transcription; Taishō reference T 48, no. 2005, p. 293c27–29.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-011 — Jingde Chuandeng Lu, fasc. 6; T 51, no. 2076, p. 247c02–06

- **Tradition:** Zen / Buddhism · **Author:** Dazhu Huihai (大珠慧海) · **Work:** Jingde Chuandeng Lu (景德傳燈錄), fasc. 6
- **Locator:** Jingde Chuandeng Lu, fasc. 6; T 51, no. 2076, p. 247c02–06
- **Original (Classical Chinese (Traditional)):** 饑來喫飯，困來即眠。
- **English (original rendering):** When hungry, eat; when tired, sleep.
- **Español (original rendering):** Con hambre, comer; con sueño, dormir.
- **Themes:** rest, food-attention, attention, practice
- **Commentary (EN):** The record adds a sharp turn: most people do not actually eat when eating or sleep when sleeping—they are busy with a hundred demands. The line is not a license to ignore the day, but a call to let one thing be one thing.
- **Commentary (ES):** El registro añade un giro agudo: la mayoría de la gente no come cuando come ni duerme cuando duerme; está ocupada con cien exigencias. La frase no es permiso para ignorar el día, sino una invitación a dejar que cada cosa sea una sola cosa.
- **Tone review:** Good for the rest/sleep milestone; do not turn 'eat when hungry' into dietary advice, and do not present 'sleep when tired' as a sleep-hygiene prescription.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E6%99%AF%E5%BE%B7%E5%82%B3%E7%87%88%E9%8C%84_(%E5%9B%9B%E9%83%A8%E5%8F%A2%E5%88%8A%E6%9C%AC)/%E5%8D%B7%E7%AC%AC%E5%85%AD)
- **Source edition:** Jingde Chuandeng Lu (景德傳燈錄), fasc. 6, Wikisource transcription (Sibu Congkan edition); Taishō reference T 51, no. 2076, p. 247c02–06.
- **Provenance note:** The full record adds that most people do not eat when eating or sleep when sleeping; the translation here follows the short saying.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-012 — Wumenguan case 19; T 48, no. 2005, p. 295b14–18; same dialogue in Jingde Chuandeng Lu, fasc. 9, T 51, no. 2076, p. 276c14–19

- **Tradition:** Zen / Buddhism · **Author:** Nanquan Puyuan (南泉普願) · **Work:** Wumenguan (無門關), case 19; also Jingde Chuandeng Lu, fasc. 9
- **Locator:** Wumenguan case 19; T 48, no. 2005, p. 295b14–18; same dialogue in Jingde Chuandeng Lu, fasc. 9, T 51, no. 2076, p. 276c14–19
- **Original (Classical Chinese (Traditional)):** 平常心是道。
- **English (original rendering):** The ordinary mind is the Way.
- **Español (original rendering):** La mente ordinaria es el camino.
- **Themes:** presence, practice, naturalness, enough
- **Commentary (EN):** Nanquan's answer arrives in a conversation about the Way, and it points back to the mind that is already here—not a special state added on top of the day. The ordinary mind is not an empty or passive mind; it is the mind that meets what is in front of it.
- **Commentary (ES):** La respuesta de Nanquan llega en una conversación sobre el camino y señala de vuelta a la mente que ya está aquí, no a un estado especial que se añade al día. La mente ordinaria no es una mente vacía ni pasiva; es la mente que se encuentra con lo que tiene delante.
- **Tone review:** Could be misread as 'just relax' or as quietism; the commentary clarifies that ordinary mind is attentive, not passive.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E7%84%A1%E9%96%80%E9%97%9C)
- **Source edition:** Wumenguan (無門關), case 19, Wikisource transcription; Taishō reference T 48, no. 2005, p. 295b14–18; parallel in Jingde Chuandeng Lu, fasc. 9.
- **Provenance note:** The exchange is between Zhaozhou and Nanquan; the same dialogue is recorded in Jingde Chuandeng Lu. The saying also appears in Mazu's recorded discourse; this entry follows the Wumenguan attribution to Nanquan.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-013 — Wumenguan case 37; T 48, no. 2005, p. 297c05–06

- **Tradition:** Zen / Buddhism · **Author:** Zhaozhou Congshen (趙州從諗) · **Work:** Wumenguan (無門關), case 37
- **Locator:** Wumenguan case 37; T 48, no. 2005, p. 297c05–06
- **Original (Classical Chinese (Traditional)):** 庭前柏樹子。
- **English (original rendering):** The cypress tree in the courtyard.
- **Español (original rendering):** El ciprés del patio.
- **Themes:** presence, attention, simplicity
- **Commentary (EN):** Zhaozhou answers a question about the ancestors' deepest meaning with a tree that anyone could see. It is not a riddle to solve so much as a turn toward the ordinary world, where attention can land.
- **Commentary (ES):** Zhaozhou responde a una pregunta sobre el sentido más profundo de los antepasados con un árbol que cualquiera podía ver. Más que un acertijo que resolver, es un giro hacia el mundo ordinario, donde la atención puede posarse.
- **Tone review:** Cryptic if shown alone; commentary should not over-explain it into a slogan. The Chinese is 'cypress' (柏), not the later 'oak' rendering.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E7%84%A1%E9%96%80%E9%97%9C)
- **Source edition:** Wumenguan (無門關), case 37, Wikisource transcription; Taishō reference T 48, no. 2005, p. 297c05–06.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-014 — Platform Sutra, fasc. 1; T 48, no. 2008, p. 349a07–08 (received Zongbao recension)

- **Tradition:** Zen / Buddhism · **Author:** Huineng (惠能), traditional attribution · **Work:** Platform Sutra (六祖大師法寶壇經), received Zongbao recension
- **Locator:** Platform Sutra, fasc. 1; T 48, no. 2008, p. 349a07–08 (received Zongbao recension)
- **Original (Classical Chinese (Traditional)):** 本來無一物，何處惹塵埃。
- **English (original rendering):** From the start there is not a single thing—where could dust settle?
- **Español (original rendering):** Desde el principio no existe una sola cosa: ¿dónde podría posarse el polvo?
- **Themes:** simplicity, impermanence, self-knowledge, practice
- **Commentary (EN):** The verse answers a poem about polishing a mirror, and it can sound like a denial of practice. Read as a loosening of self-image, it leaves room for the ordinary care of keeping things clean.
- **Commentary (ES):** El verso responde a un poema sobre pulir un espejo y puede sonar como una negación de la práctica. Leído como un aflojar la imagen de sí mismo, deja espacio para el cuidado ordinario de mantener las cosas limpias.
- **Tone review:** Textual history matters: the received Platform Sutra differs from earlier Dunhuang manuscripts. Keep the provenance note visible and avoid presenting the verse as a simple slogan.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E5%85%AD%E7%A5%96%E5%A4%A7%E5%B8%AB%E6%B3%95%E5%AF%B6%E5%A3%87%E7%B6%93)
- **Source edition:** Platform Sutra (六祖大師法寶壇經), received Zongbao recension, Wikisource transcription; Taishō reference T 48, no. 2008, p. 349a07–08. Glyphs normalized to Traditional Chinese.
- **Provenance note:** Attribution to Huineng is traditional; the received Zongbao recension (Yuan) has this wording, while earlier Dunhuang manuscripts differ. The verse is presented as Huineng's response to Shenxiu's mirror verse.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-015 — Mazu Yulu; Jingde Chuandeng Lu, fasc. 28, T 51, no. 2076, p. 440a03–05

- **Tradition:** Zen / Buddhism · **Author:** Mazu Daoyi (馬祖道一) · **Work:** Mazu Yulu (四家語錄/馬祖道一禪師廣錄); also Jingde Chuandeng Lu, fasc. 28
- **Locator:** Mazu Yulu; Jingde Chuandeng Lu, fasc. 28, T 51, no. 2076, p. 440a03–05
- **Original (Classical Chinese (Traditional)):** 道不用脩，但莫汙染。
- **English (original rendering):** The Way needs no cultivation; just do not defile it.
- **Español (original rendering):** El camino no requiere cultivarse; basta con no mancharlo.
- **Themes:** naturalness, ease, practice, simplicity
- **Commentary (EN):** Mazu does not say effort is useless; he says the Way is not a project to be manufactured. The instruction is mostly negative: stop adding what obscures it.
- **Commentary (ES):** Mazu no dice que el esfuerzo sea inútil; dice que el camino no es un proyecto que deba fabricarse. La instrucción es sobre todo negativa: dejar de añadir lo que lo oscurece.
- **Tone review:** Could be heard as anti-practice; the commentary keeps it about not adding extra striving, not about skipping effort.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E5%9B%9B%E5%AE%B6%E8%AA%9E%E9%8C%84/%E9%A6%AC%E7%A5%96%E9%81%93%E4%B8%80%E7%A6%AA%E5%B8%AB%E5%BB%A3%E9%8C%84)
- **Source edition:** Mazu Yulu (四家語錄/馬祖道一禪師廣錄), Wikisource transcription; parallel in Jingde Chuandeng Lu, fasc. 28, Taishō reference T 51, no. 2076, p. 440a03–05.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-016 — Linji Lu; T 47, no. 1985, p. 500b21–22

- **Tradition:** Zen / Buddhism · **Author:** Linji Yixuan (臨濟義玄) · **Work:** Linji Lu (鎮州臨濟慧照禪師語錄)
- **Locator:** Linji Lu; T 47, no. 1985, p. 500b21–22
- **Original (Classical Chinese (Traditional)):** 道流！爾欲得如法見解，但莫受人惑。
- **English (original rendering):** Followers of the Way, if you want right understanding, just do not let yourselves be deceived by others.
- **Español (original rendering):** Seguidores del camino: si quieren una comprensión correcta, no se dejen engañar por otros.
- **Themes:** discernment, attention, self-knowledge
- **Commentary (EN):** The surrounding passage is fierce—it speaks of meeting Buddha and ancestors with a kind of radical freedom—but this sentence itself is quieter. Understanding begins with noticing what one has absorbed secondhand.
- **Commentary (ES):** El pasaje que lo rodea es feroz: habla de encontrarse con el Buda y los antepasados con una libertad radical. Esta frase, sin embargo, es más serena: comprender empieza por advertir lo que se ha absorbido de segunda mano.
- **Tone review:** Chosen excerpt is calm, but the surrounding passage contains 'if you meet the Buddha, kill the Buddha' imagery; only this line should be shown on a card.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E9%8E%AE%E5%B7%9E%E8%87%A8%E6%BF%9F%E6%85%A7%E7%85%A7%E7%A6%AA%E5%B8%AB%E8%AA%9E%E9%8C%84)
- **Source edition:** Linji Lu (鎮州臨濟慧照禪師語錄), Wikisource transcription; Taishō reference T 47, no. 1985, p. 500b21–22.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

### Greek philosophy

#### Q-017 — DK B49a (Diels–Kranz); Perseus fragment 49a

- **Tradition:** Greek philosophy · **Author:** Heraclitus of Ephesus · **Work:** Fragments (Die Fragmente der Vorsokratiker, DK 22)
- **Locator:** DK B49a (Diels–Kranz); Perseus fragment 49a
- **Original (Ancient Greek):** ποταμοῖς τοῖς αὐτοῖς ἐμβαίνομέν τε καὶ οὐκ ἐμβαίνομεν, εἴμέν τε καὶ οὐκ εἴμεν.
- **English (original rendering):** We step and do not step into the same rivers; we are and we are not.
- **Español (original rendering):** Entramos y no entramos en los mismos ríos; somos y no somos.
- **Themes:** impermanence, change, balance
- **Commentary (EN):** Heraclitus does not choose between sameness and change; he lets both stand. A practice can be the same practice each day and still be a different day's practice.
- **Commentary (ES):** Heráclito no elige entre la identidad y el cambio; deja que ambos se sostengan. Una práctica puede ser la misma práctica cada día y seguir siendo la práctica de otro día.
- **Tone review:** Paradoxical but calm; avoid turning it into a wellness slogan about 'going with the flow.'
- **Provenance:** [Perseus text](https://beta.perseus.tufts.edu/urn:cts:greekLit:tlg0626.tlg002.1st1K-grc1:49a/)
- **Source edition:** Diels, Die Fragmente der Vorsokratiker, Vol. 1 (Berlin, 1922), Greek text via Perseus Digital Library.
- **Provenance note:** DK fragment numbering. Popular paraphrases such as 'everything flows' and 'no man ever steps in the same river twice' are not quoted here.
- **License:** Ancient Greek text: public domain. Perseus beta digital text: CC BY-SA 4.0. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-018 — DK B60 (Diels–Kranz)

- **Tradition:** Greek philosophy · **Author:** Heraclitus of Ephesus · **Work:** Fragments (Die Fragmente der Vorsokratiker, DK 22)
- **Locator:** DK B60 (Diels–Kranz)
- **Original (Ancient Greek):** ὁδὸς ἄνω κάτω μία καὶ ὡυτή.
- **English (original rendering):** The way up and the way down are one and the same.
- **Español (original rendering):** El camino de subida y el camino de bajada son uno y el mismo.
- **Themes:** balance, change
- **Commentary (EN):** The sentence is an image of cycles: ascent and descent belong to a single road. A week of good sessions and a week of missed ones can be read as one movement rather than a verdict.
- **Commentary (ES):** La frase es una imagen de los ciclos: la subida y la bajada pertenecen a un mismo camino. Una semana de buenas sesiones y una de sesiones perdidas pueden leerse como un solo movimiento, no como un veredicto.
- **Tone review:** Could be misread as saying effort does not matter; pair with balance and naturalness commentary.
- **Provenance:** [Perseus text](https://beta.perseus.tufts.edu/urn:cts:greekLit:tlg0626.tlg002.1st1K-grc1:60/)
- **Source edition:** Diels, Die Fragmente der Vorsokratiker, Vol. 1 (Berlin, 1922), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus beta digital text: CC BY-SA 4.0. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-019 — DK B50 (Diels–Kranz)

- **Tradition:** Greek philosophy · **Author:** Heraclitus of Ephesus · **Work:** Fragments (Die Fragmente der Vorsokratiker, DK 22)
- **Locator:** DK B50 (Diels–Kranz)
- **Original (Ancient Greek):** οὐκ ἐμοῦ, ἀλλὰ τοῦ λόγου ἀκούσαντας ὁμολογεῖν σοφόν ἐστιν ἓν πάντα εἶναι.
- **English (original rendering):** Listening not to me but to the Logos, it is wise to agree that all things are one.
- **Español (original rendering):** Escuchando no a mí sino al lógos, es sabio reconocer que todas las cosas son una.
- **Themes:** whole-and-parts, attention, balance
- **Commentary (EN):** The line asks for attention to a pattern larger than the speaker's opinion. It is a useful companion for whole-and-parts moments: the separate logs and days belong to one life.
- **Commentary (ES):** La frase pide atención a un patrón más amplio que la opinión del que habla. Es una buena compañía para los momentos del todo y las partes: los registros y los días separados pertenecen a una sola vida.
- **Tone review:** The word Logos is philosophical; keep it untranslated and unexplained beyond a phrase.
- **Provenance:** [Perseus text](https://beta.perseus.tufts.edu/urn:cts:greekLit:tlg0626.tlg002.1st1K-grc1:50/)
- **Source edition:** Diels, Die Fragmente der Vorsokratiker, Vol. 1 (Berlin, 1922), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus beta digital text: CC BY-SA 4.0. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-020 — Apology 38a

- **Tradition:** Greek philosophy · **Author:** Plato (speaking through Socrates) · **Work:** Apology
- **Locator:** Apology 38a
- **Original (Ancient Greek):** ὁ δὲ ἀνεξέταστος βίος οὐ βιωτὸς ἀνθρώπῳ.
- **English (original rendering):** A life without examination is not worth living for a human being.
- **Español (original rendering):** Una vida sin examen no vale la pena vivirla para un ser humano.
- **Themes:** self-knowledge, attention
- **Commentary (EN):** Socrates says this in a trial where his life is at stake, which gives the sentence its weight. It is not a demand for constant self-analysis, but a regard for the question of how one is living.
- **Commentary (ES):** Sócrates lo dice en un juicio donde está en juego su vida, y eso da peso a la frase. No es una exigencia de autoanálisis constante, sino una atención a la pregunta de cómo se está viviendo.
- **Tone review:** Famous and severe; preserve the trial context and avoid using it to shame a missed day.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0169:text=Apol.:section=38a)
- **Source edition:** Plato, Platonis Opera, ed. John Burnet (Oxford, 1903), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-021 — Apology 21d

- **Tradition:** Greek philosophy · **Author:** Plato (speaking through Socrates) · **Work:** Apology
- **Locator:** Apology 21d
- **Original (Ancient Greek):** ἃ μὴ οἶδα οὐδὲ οἴομαι εἰδέναι.
- **English (original rendering):** What I do not know, I do not even think I know.
- **Español (original rendering):** Lo que no sé, ni siquiera creo saberlo.
- **Themes:** self-knowledge, attention, discernment
- **Commentary (EN):** This is the modesty that makes inquiry possible. In a practice of tracking, it is a reminder that the numbers are records, not total knowledge of oneself.
- **Commentary (ES):** Esta es la modestia que hace posible la indagación. En una práctica de registro, recuerda que los números son registros, no conocimiento total de uno mismo.
- **Tone review:** Humble and light; good for reflection, with no medical claim.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0169:text=Apol.:section=21d)
- **Source edition:** Plato, Platonis Opera, ed. John Burnet (Oxford, 1903), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-022 — Apology 28d

- **Tradition:** Greek philosophy · **Author:** Plato (speaking through Socrates) · **Work:** Apology
- **Locator:** Apology 28d
- **Original (Ancient Greek):** οὗ ἄν τις ἑαυτὸν τάξῃ ἡγησάμενος βέλτιστον εἶναι ἢ ὑπ᾽ ἄρχοντος ταχθῇ, ἐνταῦθα δεῖ, ὡς ἐμοὶ δοκεῖ, μένοντα κινδυνεύειν
- **English (original rendering):** Wherever a person stations themselves, believing it best, or is stationed there by a ruler, there it is right, as I see it, to remain and face the danger.
- **Español (original rendering):** Allí donde alguien se coloque, creyendo que es lo mejor, o donde un gobernante lo haya puesto, allí conviene, según creo, permanecer y afrontar el peligro.
- **Themes:** practice, persistence, courage
- **Commentary (EN):** The setting is a soldier's station and a philosopher's trial; the sentence is about steadiness in a chosen place. It can be read as fidelity to a practice, not as a demand to endure harm.
- **Commentary (ES):** El contexto es el puesto de un soldado y el juicio de un filósofo; la frase trata de la firmeza en un lugar elegido. Puede leerse como fidelidad a una práctica, no como una exigencia de soportar el daño.
- **Tone review:** Context includes war and death; make clear the app does not ask anyone to ignore danger or stay in harmful situations.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0169:text=Apol.:section=28d)
- **Source edition:** Plato, Platonis Opera, ed. John Burnet (Oxford, 1903), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-023 — Timaeus 37d

- **Tradition:** Greek philosophy · **Author:** Plato · **Work:** Timaeus
- **Locator:** Timaeus 37d
- **Original (Ancient Greek):** εἰκὼ δ᾽ ἐπενόει κινητόν τινα αἰῶνος ποιῆσαι, καὶ διακοσμῶν ἅμα οὐρανὸν ποιεῖ μένοντος αἰῶνος ἐν ἑνὶ κατ᾽ ἀριθμὸν ἰοῦσαν αἰώνιον εἰκόνα, τοῦτον ὃν δὴ χρόνον ὠνομάκαμεν.
- **English (original rendering):** He planned to make a moving image of eternity, and as he set the heavens in order, he made an eternal image, moving according to number, of the eternity that abides in one—this we have named time.
- **Español (original rendering):** Planeó hacer una imagen móvil de la eternidad y, al ordenar el cielo, hizo una imagen eterna, que avanza según el número, de la eternidad que permanece en lo uno: a eso lo llamamos tiempo.
- **Themes:** time, impermanence, change
- **Commentary (EN):** The image treats time as something measured and moving, yet held by something still. It sits gently beside impermanence: the day moves, and the observing mind can find a still point within the movement.
- **Commentary (ES):** La imagen presenta el tiempo como algo medido y en movimiento, sostenido a la vez por algo inmóvil. Se sitúa con suavidad junto a la impermanencia: el día se mueve, y la mente que observa puede encontrar un punto quieto dentro del movimiento.
- **Tone review:** Cosmological, not a physics claim; keep it as an image.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0179:text=Tim.:section=37d)
- **Source edition:** Plato, Platonis Opera, ed. John Burnet (Oxford, 1903), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-024 — Republic 368e

- **Tradition:** Greek philosophy · **Author:** Plato (speaking through Socrates) · **Work:** Republic
- **Locator:** Republic 368e
- **Original (Ancient Greek):** δικαιοσύνη, φαμέν, ἔστι μὲν ἀνδρὸς ἑνός, ἔστι δέ που καὶ ὅλης πόλεως; ... οὐκοῦν μεῖζον πόλις ἑνὸς ἀνδρός; ... ἴσως τοίνυν πλείων ἂν δικαιοσύνη ἐν τῷ μείζονι ἐνείη καὶ ῥᾴων καταμαθεῖν.
- **English (original rendering):** Justice, we say, belongs to one person and surely also to a whole city. ... Is not a city larger than one person? ... Then perhaps justice is more abundant in the larger and easier to learn.
- **Español (original rendering):** La justicia, decimos, pertenece a una persona y también, sin duda, a toda una ciudad. ... ¿No es la ciudad más grande que una persona? ... Entonces quizá la justicia sea más abundante en lo más grande y más fácil de aprender.
- **Themes:** whole-and-parts, attention, self-knowledge
- **Commentary (EN):** Socrates looks for a large version of something before inspecting the small one. It is the same instinct behind seeing a whole week's pattern before judging a single day—not to lose the detail, but to understand it in context.
- **Commentary (ES):** Sócrates busca una versión grande de algo antes de examinar la pequeña. Es el mismo instinto que hay detrás de mirar el patrón de una semana entera antes de juzgar un solo día: no para perder el detalle, sino para entenderlo en contexto.
- **Tone review:** Methodological, not political advocacy; use the larger/smaller image, not the Republic's political program.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0167:book=2:section=368e)
- **Source edition:** Plato, Platonis Opera, ed. John Burnet (Oxford, 1903), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-025 — Nicomachean Ethics I.2, 1094b

- **Tradition:** Greek philosophy · **Author:** Aristotle · **Work:** Nicomachean Ethics
- **Locator:** Nicomachean Ethics I.2, 1094b
- **Original (Ancient Greek):** εἰ γὰρ καὶ ταὐτόν ἐστιν ἑνὶ καὶ πόλει, μεῖζόν γε καὶ τελειότερον τὸ τῆς πόλεως φαίνεται καὶ λαβεῖν καὶ σῴζειν.
- **English (original rendering):** For even if the good is the same for one person and a city, the good of the city seems greater and more complete, both to attain and to preserve.
- **Español (original rendering):** Pues aunque el bien sea el mismo para una persona y para una ciudad, el bien de la ciudad parece mayor y más completo, tanto para alcanzarlo como para conservarlo.
- **Themes:** whole-and-parts, community, balance
- **Commentary (EN):** Aristotle is thinking about the shared good, not just private comfort. The line gives the whole-and-parts theme a civic shape: what is good for one person is also part of a larger common life.
- **Commentary (ES):** Aristóteles piensa en el bien compartido, no solo en la comodidad privada. La frase da al tema del todo y las partes una forma cívica: lo que es bueno para una persona también forma parte de una vida común más amplia.
- **Tone review:** Civic language; avoid sounding collectivist or dismissive of individual needs.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0053:bekker+page=1094b)
- **Source edition:** Aristotle, Ethica Nicomachea, ed. J. Bywater (Oxford, 1894), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-026 — Nicomachean Ethics I.7, 1098a

- **Tradition:** Greek philosophy · **Author:** Aristotle · **Work:** Nicomachean Ethics
- **Locator:** Nicomachean Ethics I.7, 1098a
- **Original (Ancient Greek):** μία γὰρ χελιδὼν ἔαρ οὐ ποιεῖ, οὐδὲ μία ἡμέρα.
- **English (original rendering):** For one swallow does not make a spring, nor does one day.
- **Español (original rendering):** Pues una golondrina no hace primavera, ni un solo día.
- **Themes:** persistence, time, practice
- **Commentary (EN):** The sentence is a caution against drawing a large conclusion from a single appearance. One good day is a good day, not yet a season; the same holds for one difficult one.
- **Commentary (ES):** La frase es una advertencia contra sacar una conclusión grande de una sola aparición. Un buen día es un buen día, todavía no una estación; lo mismo vale para un día difícil.
- **Tone review:** Folk-wisdom feel; good for the 100-workout milestone, not a reason to discount small beginnings.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0053:bekker+page=1098a)
- **Source edition:** Aristotle, Ethica Nicomachea, ed. J. Bywater (Oxford, 1894), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-027 — Nicomachean Ethics II.1, 1103b

- **Tradition:** Greek philosophy · **Author:** Aristotle · **Work:** Nicomachean Ethics
- **Locator:** Nicomachean Ethics II.1, 1103b
- **Original (Ancient Greek):** οὕτω δὴ καὶ τὰ μὲν δίκαια πράττοντες δίκαιοι γινόμεθα, τὰ δὲ σώφρονα σώφρονες, τὰ δ᾽ ἀνδρεῖα ἀνδρεῖοι.
- **English (original rendering):** Thus we become just by doing just things, temperate by doing temperate things, and brave by doing brave things.
- **Español (original rendering):** Así, al actuar con justicia nos volvemos justos; al actuar con templanza, templados; al actuar con valentía, valientes.
- **Themes:** practice, persistence, moderation
- **Commentary (EN):** Character is described as something made in action, not something waited for. The day's small, repeated choices are where a way of being takes shape.
- **Commentary (ES):** El carácter se describe como algo que se hace en la acción, no como algo que se espera. Las pequeñas decisiones repetidas de cada día son el lugar donde toma forma una manera de ser.
- **Tone review:** Closely aligned with the app's practice theme; avoid making it a performance or self-optimization slogan.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0053:bekker+page=1103b)
- **Source edition:** Aristotle, Ethica Nicomachea, ed. J. Bywater (Oxford, 1894), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-028 — Nicomachean Ethics II.6, 1106b

- **Tradition:** Greek philosophy · **Author:** Aristotle · **Work:** Nicomachean Ethics
- **Locator:** Nicomachean Ethics II.6, 1106b
- **Original (Ancient Greek):** ἔστιν ἄρα ἡ ἀρετὴ ἕξις προαιρετική, ἐν μεσότητι οὖσα τῇ πρὸς ἡμᾶς.
- **English (original rendering):** Excellence is a chosen disposition, a mean relative to us.
- **Español (original rendering):** La excelencia es una disposición elegida, un término medio en relación con nosotros.
- **Themes:** balance, moderation, discernment
- **Commentary (EN):** The mean is not an average or a rule for everyone; it is what fits this person in this situation. That makes balance a matter of attention rather than a fixed formula.
- **Commentary (ES):** El término medio no es un promedio ni una regla para todos; es lo que le corresponde a esta persona en esta situación. Eso convierte el equilibrio en una cuestión de atención más que en una fórmula fija.
- **Tone review:** Avoid suggesting there is a single correct amount of anything; the 'relative to us' clause is the point.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0053:bekker+page=1106b)
- **Source edition:** Aristotle, Ethica Nicomachea, ed. J. Bywater (Oxford, 1894), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-029 — Politics I.2, 1253a

- **Tradition:** Greek philosophy · **Author:** Aristotle · **Work:** Politics
- **Locator:** Politics I.2, 1253a
- **Original (Ancient Greek):** τὸ γὰρ ὅλον πρότερον ἀναγκαῖον εἶναι τοῦ μέρους.
- **English (original rendering):** For the whole must be prior to the part.
- **Español (original rendering):** Pues el todo es necesariamente anterior a la parte.
- **Themes:** whole-and-parts, community, balance
- **Commentary (EN):** Aristotle uses the example of a hand: apart from the whole body, it is no longer functionally a hand. The image suits a body map, where a muscle group is understood through the body that holds it.
- **Commentary (ES):** Aristóteles usa el ejemplo de la mano: separada del cuerpo entero, ya no es funcionalmente una mano. La imagen conviene a un mapa del cuerpo, donde un grupo muscular se entiende a través del cuerpo que lo contiene.
- **Tone review:** This is the key Aristotle quote for the full-muscle-coverage milestone; keep the hand example in commentary and avoid a purely political reading.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0057:book=1:section=1253a)
- **Source edition:** Aristotle, Politica, ed. W. D. Ross (Oxford, 1957), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-030 — Principal Doctrines 15 (Diogenes Laertius X.144)

- **Tradition:** Greek philosophy · **Author:** Epicurus · **Work:** Principal Doctrines (in Diogenes Laertius, Lives of the Eminent Philosophers X)
- **Locator:** Principal Doctrines 15 (Diogenes Laertius X.144)
- **Original (Ancient Greek):** Ὁ τῆς φύσεως πλοῦτος καὶ ὥρισται καὶ εὐπόριστός ἐστιν· ὁ δὲ τῶν κενῶν δοξῶν εἰς ἄπειρον ἐκπίπτει.
- **English (original rendering):** The wealth of nature is both limited and easy to obtain; the wealth of empty opinions runs off into infinity.
- **Español (original rendering):** La riqueza de la naturaleza es limitada y fácil de obtener; la riqueza de las opiniones vacías se pierde hacia el infinito.
- **Themes:** enough, moderation, food-attention, simplicity
- **Commentary (EN):** Epicurus sets a finite, obtainable good against a desire that never finds its end. The contrast is useful whenever enough is hard to feel: the question is not how much more, but which desire is speaking.
- **Commentary (ES):** Epicuro opone una riqueza finita y alcanzable a un deseo que nunca encuentra su fin. El contraste es útil cuando cuesta sentir que ya basta: la pregunta no es cuánto más, sino qué deseo está hablando.
- **Tone review:** No medical or wealth advice; 'wealth of nature' is philosophical, not a diet claim.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0257:book=10:chapter=1)
- **Source edition:** Diogenes Laertius, Lives of Eminent Philosophers X.144, ed. R. D. Hicks (Loeb, 1925; Perseus reprint 1972), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-031 — Principal Doctrines 27 (Diogenes Laertius X.148)

- **Tradition:** Greek philosophy · **Author:** Epicurus · **Work:** Principal Doctrines (in Diogenes Laertius, Lives of the Eminent Philosophers X)
- **Locator:** Principal Doctrines 27 (Diogenes Laertius X.148)
- **Original (Ancient Greek):** Ὧν ἡ σοφία παρασκευάζεται εἰς τὴν τοῦ ὅλου βίου μακαριότητα, πολὺ μέγιστόν ἐστιν ἡ τῆς φιλίας κτῆσις.
- **English (original rendering):** Of all the things that wisdom provides for the happiness of a whole life, by far the greatest is the possession of friendship.
- **Español (original rendering):** De todas las cosas que la sabiduría procura para la felicidad de toda la vida, la mayor con mucho es la posesión de la amistad.
- **Themes:** friendship, community, enough
- **Commentary (EN):** Friendship is named as the largest thing wisdom can secure, not as a pleasant extra. It gives friendship a high place alongside the private work of attention.
- **Commentary (ES):** La amistad es nombrada como lo más grande que la sabiduría puede asegurar, no como un extra agradable. Le da un lugar alto, junto al trabajo privado de la atención.
- **Tone review:** Warm and clear; avoids romanticizing friendship or implying it replaces other care.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0257:book=10:chapter=1)
- **Source edition:** Diogenes Laertius, Lives of Eminent Philosophers X.148, ed. R. D. Hicks (Loeb, 1925; Perseus reprint 1972), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-032 — On Ancient Medicine 3

- **Tradition:** Greek philosophy · **Author:** Hippocrates · **Work:** On Ancient Medicine (De prisca medicina)
- **Locator:** On Ancient Medicine 3
- **Original (Ancient Greek):** τὰ δὲ νῦν διαιτήματα εὑρημένα καὶ τετεχνημένα ἐν πολλῷ χρόνῳ γεγενῆσθαί μοι δοκεῖ.
- **English (original rendering):** The present ways of living and eating seem to me to have been discovered and crafted over a long time.
- **Español (original rendering):** Los modos actuales de vivir y de comer me parecen haber sido descubiertos y elaborados a lo largo de mucho tiempo.
- **Themes:** food-attention, attention, practice, time
- **Commentary (EN):** Hippocrates is describing how food practices accumulate slowly, not delivering a rule about what to eat. It is a grounded companion for the color-diversity milestone: nourishment has a history, and attention to it is learned.
- **Commentary (ES):** Hipócrates describe cómo las prácticas alimentarias se acumulan lentamente; no ofrece una regla sobre qué comer. Es un compañero sereno para el hito de la diversidad de colores: la alimentación tiene historia, y la atención a ella se aprende.
- **Tone review:** A genuine Hippocratic passage replaces the popular but apocryphal 'let food be thy medicine' line; the commentary must not turn it into dietary advice.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0249:text=VM:section=3)
- **Source edition:** Hippocrates, De prisca medicina 3, ed. W. H. S. Jones (Loeb, 1923), Greek text via Perseus Digital Library.
- **Provenance note:** The popular saying 'Let food be thy medicine and medicine be thy food' is not found in the Hippocratic corpus and is excluded. This is a verified Hippocratic sentence on food and regimen.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

### Stoicism

#### Q-033 — De Brevitate Vitae 1.3

- **Tradition:** Stoicism · **Author:** Seneca the Younger · **Work:** De Brevitate Vitae (On the Shortness of Life)
- **Locator:** De Brevitate Vitae 1.3
- **Original (Latin):** Non exiguum temporis habemus, sed multum perdidimus.
- **English (original rendering):** We do not have little time; we have wasted much of it.
- **Español (original rendering):** No tenemos poco tiempo; hemos desperdiciado mucho.
- **Themes:** time, persistence, attention
- **Commentary (EN):** Seneca's target is not busyness as such, but the unnoticed leakage of hours. The line is less a scolding than a change of accounting: time is not so much lacking as unclaimed.
- **Commentary (ES):** El blanco de Séneca no es la ocupación en sí, sino la fuga inadvertida de las horas. La frase es menos un reproche que un cambio de contabilidad: no es que falte tanto tiempo, sino que mucho queda sin reclamar.
- **Tone review:** Could sound like a productivity scold; keep it about noticing time, not about maximizing output.
- **Provenance:** [Latin Library text](https://www.thelatinlibrary.com/sen/sen.brevita.shtml)
- **Source edition:** Seneca, De Brevitate Vitae, The Latin Library transcription (public-domain Latin text).
- **License:** Ancient Latin text: public domain. The Latin Library transcription (no explicit site license). Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-034 — Epistulae Morales 1.3

- **Tradition:** Stoicism · **Author:** Seneca the Younger · **Work:** Epistulae Morales ad Lucilium (Letters to Lucilius)
- **Locator:** Epistulae Morales 1.3
- **Original (Latin):** Omnia, Lucili, aliena sunt, tempus tantum nostrum est.
- **English (original rendering):** All things, Lucilius, belong to others; time alone is ours.
- **Español (original rendering):** Todas las cosas, Lucilio, son ajenas; solo el tiempo es nuestro.
- **Themes:** time, presence, practice
- **Commentary (EN):** This is one of Seneca's strongest claims about what is actually ours, and it is double-edged: time is ours, but only while it is being spent. It can make a single day feel less like a resource to hoard and more like something to inhabit.
- **Commentary (ES):** Esta es una de las afirmaciones más fuertes de Séneca sobre lo que realmente nos pertenece, y tiene doble filo: el tiempo es nuestro, pero solo mientras se está gastando. Puede hacer que un solo día se sienta menos como un recurso que atesorar y más como algo que habitar.
- **Tone review:** Avoid framing time as a productivity asset; 'ours' is a Stoic exercise, not a hustle slogan.
- **Provenance:** [Latin Library text](https://www.thelatinlibrary.com/sen/seneca.ep1.shtml)
- **Source edition:** Seneca, Epistulae Morales, Book I, The Latin Library transcription (public-domain Latin text).
- **License:** Ancient Latin text: public domain. The Latin Library transcription (no explicit site license). Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-035 — Epistulae Morales 7.8

- **Tradition:** Stoicism · **Author:** Seneca the Younger · **Work:** Epistulae Morales ad Lucilium (Letters to Lucilius)
- **Locator:** Epistulae Morales 7.8
- **Original (Latin):** Recede in te ipse quantum potes; cum his versare qui te meliorem facturi sunt, illos admitte quos tu potes facere meliores.
- **English (original rendering):** Retreat into yourself as much as you can; associate with those who will make you better, and welcome those whom you can make better.
- **Español (original rendering):** Retírate a ti mismo cuanto puedas; frecuenta a quienes te harán mejor y acoge a quienes tú puedas hacer mejores.
- **Themes:** friendship, community, practice
- **Commentary (EN):** The sentence is mutual: company is not just for receiving improvement but for offering it. It makes friendship a practice rather than a mirror.
- **Commentary (ES):** La frase es mutua: la compañía no sirve solo para recibir mejora, sino para ofrecerla. Convierte la amistad en una práctica más que en un espejo.
- **Tone review:** The phrase 'make better' can sound paternalistic; the commentary frames it as mutual, not as fixing others.
- **Provenance:** [Latin Library text](https://www.thelatinlibrary.com/sen/seneca.ep1.shtml)
- **Source edition:** Seneca, Epistulae Morales, Book I, The Latin Library transcription (public-domain Latin text).
- **Provenance note:** Section numbering follows the Latin Library text; the passage is in Letter 7.
- **License:** Ancient Latin text: public domain. The Latin Library transcription (no explicit site license). Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-036 — Epistulae Morales 13.4

- **Tradition:** Stoicism · **Author:** Seneca the Younger · **Work:** Epistulae Morales ad Lucilium (Letters to Lucilius)
- **Locator:** Epistulae Morales 13.4
- **Original (Latin):** Plura sunt, Lucili, quae nos terrent quam quae premunt, et saepius opinione quam re laboramus.
- **English (original rendering):** There are more things, Lucilius, that frighten us than that crush us; we suffer more often in imagination than in reality.
- **Español (original rendering):** Son más las cosas, Lucilio, que nos asustan que las que nos oprimen; sufrimos más a menudo por la imaginación que por la realidad.
- **Themes:** rest, equanimity, attention
- **Commentary (EN):** Seneca is careful: he does not say fear is imaginary, only that imagination often runs ahead of events. It is a gentle invitation to check the story before the story writes the day.
- **Commentary (ES):** Séneca es cuidadoso: no dice que el miedo sea imaginario, sino que la imaginación suele adelantarse a los acontecimientos. Es una invitación serena a revisar la historia antes de que la historia escriba el día.
- **Tone review:** Not a dismissal of real fear or a mental-health claim; keeps the distinction between fear and event.
- **Provenance:** [Latin Library text](https://www.thelatinlibrary.com/sen/seneca.ep2.shtml)
- **Source edition:** Seneca, Epistulae Morales, Book II, The Latin Library transcription (public-domain Latin text).
- **License:** Ancient Latin text: public domain. The Latin Library transcription (no explicit site license). Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-037 — De Brevitate Vitae 2.1

- **Tradition:** Stoicism · **Author:** Seneca the Younger · **Work:** De Brevitate Vitae (On the Shortness of Life)
- **Locator:** De Brevitate Vitae 2.1
- **Original (Latin):** Vita, si uti scias, longa est.
- **English (original rendering):** Life is long if you know how to use it.
- **Español (original rendering):** La vida es larga si sabes usarla.
- **Themes:** time, persistence, enough
- **Commentary (EN):** The clause is conditional, and the condition is not productivity but knowing how to use time well. It pairs naturally with the 100-workout theme only if 'use' means attention rather than accumulation.
- **Commentary (ES):** La cláusula es condicional, y la condición no es la productividad sino saber usar bien el tiempo. Se une naturalmente al tema de las 100 sesiones solo si 'usar' significa atención y no acumulación.
- **Tone review:** Can sound like a productivity slogan; the commentary shifts the emphasis from output to attention.
- **Provenance:** [Latin Library text](https://www.thelatinlibrary.com/sen/sen.brevita.shtml)
- **Source edition:** Seneca, De Brevitate Vitae, The Latin Library transcription (public-domain Latin text).
- **License:** Ancient Latin text: public domain. The Latin Library transcription (no explicit site license). Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-038 — Enchiridion 1

- **Tradition:** Stoicism · **Author:** Epictetus · **Work:** Enchiridion (Manual)
- **Locator:** Enchiridion 1
- **Original (Ancient Greek):** τῶν ὄντων τὰ μέν ἐστιν ἐφ᾽ ἡμῖν, τὰ δὲ οὐκ ἐφ᾽ ἡμῖν. ἐφ᾽ ἡμῖν μὲν ὑπόληψις, ὁρμή, ὄρεξις, ἔκκλισις καὶ ἑνὶ λόγῳ ὅσα ἡμέτερα ἔργα· οὐκ ἐφ᾽ ἡμῖν δὲ τὸ σῶμα, ἡ κτῆσις, δόξαι, ἀρχαὶ καὶ ἑνὶ λόγῳ ὅσα οὐχ ἡμέτερα ἔργα.
- **English (original rendering):** Some things are in our power, others are not. In our power are judgment, impulse, desire, aversion—whatever is our own doing. Not in our power are the body, possessions, reputation, offices—whatever is not our own doing.
- **Español (original rendering):** Unas cosas están en nuestro poder y otras no. En nuestro poder están el juicio, el impulso, el deseo, la aversión y, en una palabra, lo que es obra nuestra; no están en nuestro poder el cuerpo, las posesiones, la reputación, los cargos y, en una palabra, lo que no es obra nuestra.
- **Themes:** balance, attention, practice, equanimity
- **Commentary (EN):** The list is not a map for controlling outcomes, though it is often read that way. It is a way of locating where effort can actually be spent—and where it becomes worry.
- **Commentary (ES):** La lista no es un mapa para controlar los resultados, aunque a menudo se lea así. Es una forma de localizar dónde se puede gastar realmente el esfuerzo, y dónde este se convierte en preocupación.
- **Tone review:** Could be misread as telling people to ignore bodily needs; the commentary keeps it about agency, not neglect.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0235:text=enc:chapter=1)
- **Source edition:** Epicteti Dissertationes ab Arriano digestae (with Enchiridion), ed. Heinrich Schenkl (Teubner, 1916), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-039 — Enchiridion 5

- **Tradition:** Stoicism · **Author:** Epictetus · **Work:** Enchiridion (Manual)
- **Locator:** Enchiridion 5
- **Original (Ancient Greek):** ταράσσει τοὺς ἀνθρώπους οὐ τὰ πράγματα, ἀλλὰ τὰ περὶ τῶν πραγμάτων δόγματα.
- **English (original rendering):** It is not things that disturb people, but their judgments about things.
- **Español (original rendering):** No son las cosas las que perturban a las personas, sino los juicios que tienen sobre ellas.
- **Themes:** equanimity, attention, self-knowledge
- **Commentary (EN):** This is not a denial that events hurt; it points to the layer of interpretation that can either tighten or loosen the hurt. A missed target is a datum before it becomes a verdict.
- **Commentary (ES):** Esto no niega que los acontecimientos duelan; señala la capa de interpretación que puede apretar o aflojar ese dolor. Un objetivo no alcanzado es un dato antes de convertirse en un veredicto.
- **Tone review:** Mentions death in the original; the excerpt omits it. Avoid using this to dismiss pain or imply symptoms are 'just thoughts.'
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0235:text=enc:chapter=5)
- **Source edition:** Epicteti Dissertationes ab Arriano digestae (with Enchiridion), ed. Heinrich Schenkl (Teubner, 1916), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-040 — Enchiridion 8

- **Tradition:** Stoicism · **Author:** Epictetus · **Work:** Enchiridion (Manual)
- **Locator:** Enchiridion 8
- **Original (Ancient Greek):** μὴ ζήτει τὰ γινόμενα γίνεσθαι ὡς θέλεις, ἀλλὰ θέλε τὰ γινόμενα ὡς γίνεται καὶ εὐροήσεις.
- **English (original rendering):** Do not seek to have events happen as you wish, but wish them to happen as they do, and your life will flow well.
- **Español (original rendering):** No busques que los acontecimientos sucedan como deseas, sino desea que sucedan como suceden, y tu vida fluirá bien.
- **Themes:** equanimity, balance, presence
- **Commentary (EN):** The instruction is not resignation; it is a shift from demanding a particular outcome to meeting the one that is here. Some days that is the only steady place to stand.
- **Commentary (ES):** La instrucción no es resignación; es un giro que va de exigir un resultado concreto a encontrarse con el que está aquí. Algunos días, ese es el único lugar firme donde estar.
- **Tone review:** Could sound like passivity; clarify that it does not mean not acting.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0235:text=enc:chapter=8)
- **Source edition:** Epicteti Dissertationes ab Arriano digestae (with Enchiridion), ed. Heinrich Schenkl (Teubner, 1916), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-041 — Enchiridion 15

- **Tradition:** Stoicism · **Author:** Epictetus · **Work:** Enchiridion (Manual)
- **Locator:** Enchiridion 15
- **Original (Ancient Greek):** μέμνησο, ὅτι ὡς ἐν συμποσίῳ σε δεῖ ἀναστρέφεσθαι. περιφερόμενον γέγονέ τι κατὰ σέ· ἐκτείνας τὴν χεῖρα κοσμίως μετάλαβε. παρέρχεται· μὴ κάτεχε.
- **English (original rendering):** Remember that you should behave as at a dinner party. Something is passed around and comes to you; stretch out your hand and take it in an orderly way. It passes by; do not hold it back.
- **Español (original rendering):** Recuerda que debes comportarte como en un banquete. Algo circula y te llega; extiende la mano y toma tu parte con mesura. Cuando pasa de largo, no lo retengas.
- **Themes:** food-attention, moderation, attention, enough
- **Commentary (EN):** The dinner-party image is about receiving and releasing with grace, not about restricting food. It gives attention to food a social, embodied setting: pleasure and measure can share a table.
- **Commentary (ES):** La imagen del banquete trata de recibir y soltar con gracia, no de restringir la comida. Da a la atención a la comida un marco social y corporal: el placer y la medida pueden compartir la mesa.
- **Tone review:** Strong food/attention fit, but avoid disordered-eating or restriction framing; the point is non-grasping, not intake control.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0235:text=enc:chapter=15)
- **Source edition:** Epicteti Dissertationes ab Arriano digestae (with Enchiridion), ed. Heinrich Schenkl (Teubner, 1916), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-042 — Enchiridion 17

- **Tradition:** Stoicism · **Author:** Epictetus · **Work:** Enchiridion (Manual)
- **Locator:** Enchiridion 17
- **Original (Ancient Greek):** μέμνησο, ὅτι ὑποκριτὴς εἶ δράματος, οἵου ἂν θέλῃ ὁ διδάσκαλος· ... σὸν γὰρ τοῦτ᾽ ἔστι, τὸ δοθὲν ὑποκρίνασθαι πρόσωπον καλῶς· ἐκλέξασθαι δ᾽ αὐτὸ ἄλλου.
- **English (original rendering):** Remember that you are an actor in a drama, of whatever sort the playwright chooses. ... Your task is to act well the part that is given to you; to choose it belongs to another.
- **Español (original rendering):** Recuerda que eres actor en un drama, del tipo que quiera el maestro. ... Tu tarea es representar bien el papel que se te da; elegirlo corresponde a otro.
- **Themes:** practice, equanimity, courage
- **Commentary (EN):** The image can sound fatalistic, but its emphasis is on the quality of the performance, not on the casting. It pairs well with the idea of balance: some conditions are given, and the response is still yours.
- **Commentary (ES):** La imagen puede sonar fatalista, pero su acento está en la calidad de la interpretación, no en el reparto. Se une bien al tema del equilibrio: algunas condiciones están dadas, y la respuesta sigue siendo tuya.
- **Tone review:** The 'actor' metaphor may feel like 'just play your role'; the commentary emphasizes agency in response, not compliance.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:1999.01.0235:text=enc:chapter=17)
- **Source edition:** Epicteti Dissertationes ab Arriano digestae (with Enchiridion), ed. Heinrich Schenkl (Teubner, 1916), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-043 — Meditations 5.1

- **Tradition:** Stoicism · **Author:** Marcus Aurelius · **Work:** Meditations (Ta eis heauton)
- **Locator:** Meditations 5.1
- **Original (Ancient Greek):** Ὄρθρου, ὅταν δυσόκνως ἐξεγείρῃ, πρόχειρον ἔστω ὅτι ἐπὶ ἀνθρώπου ἔργον ἐγείρομαι. ... οὐ βλέπεις τὰ φυτάρια, τὰ στρουθάρια, τοὺς μύρμηκας, τοὺς ἀράχνας, τὰς μελίσσας τὸ ἴδιον ποιούσας;
- **English (original rendering):** At dawn, when you are reluctant to get up, let this thought be at hand: I am rising for the work of a human being. ... Do you not see the plants, the sparrows, the ants, the spiders, the bees doing their own work?
- **Español (original rendering):** Al amanecer, cuando te cueste levantarte, ten a mano este pensamiento: me levanto para la obra propia de un ser humano. ... ¿No ves las plantas, los gorriones, las hormigas, las abejas haciendo lo suyo?
- **Themes:** practice, persistence, attention
- **Commentary (EN):** The passage is about belonging to a living world, not about rising early to optimize. On a sluggish morning, it may be enough to remember that the day has a place for you in it.
- **Commentary (ES):** El pasaje trata de pertenecer a un mundo vivo, no de madrugar para optimizar. En una mañana pesada, puede bastar recordar que el día tiene un lugar para ti.
- **Tone review:** Can be read as a morning-productivity push; keep it on participation and belonging, and do not turn it into a sleep/wake prescription.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:2008.01.0641:book=5:chapter=1)
- **Source edition:** Marcus Aurelius, M. Antonius Imperator Ad Se Ipsum, ed. Jan Hendrik Leopold (Teubner, 1908), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-044 — Meditations 5.20

- **Tradition:** Stoicism · **Author:** Marcus Aurelius · **Work:** Meditations (Ta eis heauton)
- **Locator:** Meditations 5.20
- **Original (Ancient Greek):** περιτρέπει γὰρ καὶ μεθίστησι πᾶν τὸ τῆς ἐνεργείας κώλυμα ἡ διάνοια εἰς τὸ προηγούμενον καὶ πρὸ ἔργου γίνεται τὸ τοῦ ἔργου τούτου ἐφεκτικὸν καὶ πρὸ ὁδοῦ τὸ τῆς ὁδοῦ ταύτης ἐνστατικόν.
- **English (original rendering):** For the mind turns every hindrance to action toward what comes next: what holds an action back becomes the way of that action, and what stands in the road becomes the road.
- **Español (original rendering):** Pues la mente convierte todo obstáculo a la acción en un impulso hacia lo que sigue: lo que detiene una acción se convierte en el camino de esa acción, y lo que obstruye el camino se convierte en el camino.
- **Themes:** balance, practice, persistence, courage
- **Commentary (EN):** The sentence is not a claim that obstacles are secretly good; it describes a shift in how the mind can hold them. A missed session or a cramped schedule can become the material of the next attempt rather than the end of the story.
- **Commentary (ES):** La frase no afirma que los obstáculos sean secretamente buenos; describe un cambio en la forma en que la mente puede sostenerlos. Una sesión perdida o una agenda apretada pueden convertirse en el material del siguiente intento en lugar del final de la historia.
- **Tone review:** Frequently paraphrased as 'the obstacle is the way'; the rendering stays close to the Greek and avoids hustle-culture appropriation.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:2008.01.0641:book=5:chapter=20)
- **Source edition:** Marcus Aurelius, M. Antonius Imperator Ad Se Ipsum, ed. Jan Hendrik Leopold (Teubner, 1908), Greek text via Perseus Digital Library.
- **Provenance note:** This is the Greek behind the popular paraphrase 'The obstacle is the way'; the English rendering here is fresh and stays close to the image of the road.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-045 — Meditations 8.36

- **Tradition:** Stoicism · **Author:** Marcus Aurelius · **Work:** Meditations (Ta eis heauton)
- **Locator:** Meditations 8.36
- **Original (Ancient Greek):** Μή σε συγχείτω ἡ τοῦ ὅλου βίου φαντασία, μηδὲ συμπερινόει ἐπίπονα οἷα καὶ ὅσα πιθανὸν ἐπιγεγενῆσθαι, ἀλλὰ καθ᾽ ἕκαστον τῶν παρόντων ἐπερώτα σεαυτόν· τί τοῦ ἔργου τὸ ἀφόρητον καὶ ἀνύποιστον; ... οὔτε τὸ μέλλον οὔτε τὸ παρῳχηκὸς βαρεῖ σε, ἀλλ᾽ ἀεὶ τὸ παρόν.
- **English (original rendering):** Do not let the thought of your whole life trouble you; do not gather up all the troubles that might come. Ask yourself of each thing present: what is unbearable about it? ... Neither the future nor the past weighs on you, but always the present.
- **Español (original rendering):** No dejes que te turbe la idea de toda tu vida; no reúnas todos los males que podrían sobrevenir. Pregúntate por cada cosa presente: ¿qué tiene de insoportable? ... Ni el futuro ni el pasado te pesan, sino siempre el presente.
- **Themes:** rest, presence, attention
- **Commentary (EN):** Marcus breaks a large worry into a smaller question about what is actually in front of him. It is a useful companion when a month's worth of goals tries to arrive all at once.
- **Commentary (ES):** Marco Aurelio divide una preocupación grande en una pregunta más pequeña sobre lo que realmente tiene delante. Es una buena compañía cuando los objetivos de un mes entero intentan llegar de golpe.
- **Tone review:** Good for the rest/sleep milestone; not therapy and no promise of relief. Keeps the present-focused move.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:2008.01.0641:book=8:chapter=36)
- **Source edition:** Marcus Aurelius, M. Antonius Imperator Ad Se Ipsum, ed. Jan Hendrik Leopold (Teubner, 1908), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-046 — Meditations 8.47

- **Tradition:** Stoicism · **Author:** Marcus Aurelius · **Work:** Meditations (Ta eis heauton)
- **Locator:** Meditations 8.47
- **Original (Ancient Greek):** Εἰ μὲν διά τι τῶν ἐκτὸς λυπῇ, οὐκ ἐκεῖνό σοι ἐνοχλεῖ, ἀλλὰ τὸ σὸν περὶ αὐτοῦ κρῖμα, τοῦτο δὲ ἤδη ἐξαλεῖψαι ἐπὶ σοί ἐστιν.
- **English (original rendering):** If you are pained by something outside, it is not that thing that troubles you, but your judgment about it; and it is in your power to erase that judgment now.
- **Español (original rendering):** Si algo exterior te duele, no es eso lo que te perturba, sino tu juicio sobre eso; y está en tu poder borrar ese juicio ahora.
- **Themes:** equanimity, attention, self-knowledge
- **Commentary (EN):** This is a strong claim, and it is not a warrant for telling anyone that pain is unreal. Its practical kernel is that the meaning we add to an event can be examined, even when the event itself cannot be changed.
- **Commentary (ES):** Es una afirmación fuerte, y no autoriza a decirle a nadie que el dolor no es real. Su núcleo práctico es que el significado que añadimos a un acontecimiento puede examinarse, incluso cuando el acontecimiento mismo no puede cambiar.
- **Tone review:** Contains pain; avoid stoic-solution shaming or denial. The 'erase judgment now' phrase can sound too easy, so the commentary softens it.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:2008.01.0641:book=8:chapter=47)
- **Source edition:** Marcus Aurelius, M. Antonius Imperator Ad Se Ipsum, ed. Jan Hendrik Leopold (Teubner, 1908), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-047 — Meditations 10.16

- **Tradition:** Stoicism · **Author:** Marcus Aurelius · **Work:** Meditations (Ta eis heauton)
- **Locator:** Meditations 10.16
- **Original (Ancient Greek):** Μηκέθ᾽ ὅλως περὶ τοῦ οἷόν τινα εἶναι τὸν ἀγαθὸν ἄνδρα διαλέγεσθαι, ἀλλὰ εἶναι τοιοῦτον.
- **English (original rendering):** No longer talk about what a good person should be; be one.
- **Español (original rendering):** Deja de hablar de cómo debería ser una buena persona; sé una.
- **Themes:** practice, persistence, self-knowledge
- **Commentary (EN):** The instruction is blunt, but it is not a demand for instant perfection. It turns attention from description to the next actual choice.
- **Commentary (ES):** La instrucción es directa, pero no exige una perfección instantánea. Desvía la atención de la descripción hacia la siguiente elección concreta.
- **Tone review:** Short and a bit sharp; keep it invitational, not a scold.
- **Provenance:** [Perseus text](https://www.perseus.tufts.edu/hopper/text?doc=Perseus:text:2008.01.0641:book=10:chapter=16)
- **Source edition:** Marcus Aurelius, M. Antonius Imperator Ad Se Ipsum, ed. Jan Hendrik Leopold (Teubner, 1908), Greek text via Perseus Digital Library.
- **License:** Ancient Greek text: public domain. Perseus digital text: CC BY-SA 3.0 US. Short excerpt. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

### Pre-Qin Daoism

#### Q-048 — Daodejing ch. 2

- **Tradition:** Pre-Qin Daoism · **Author:** Laozi (attributed) · **Work:** Daodejing (道德經), Wang Bi recension
- **Locator:** Daodejing ch. 2
- **Original (Classical Chinese (Traditional)):** 有無相生，難易相成。
- **English (original rendering):** Being and non-being give rise to each other; the difficult and the easy complete each other.
- **Español (original rendering):** El ser y el no-ser se engendran mutuamente; lo difícil y lo fácil se completan.
- **Themes:** balance, naturalness, change
- **Commentary (EN):** The pairs are not opposites to choose between; each makes the other legible. A day's effort and rest, a full meal and an empty plate, can be seen as parts of one rhythm.
- **Commentary (ES):** Los pares no son opuestos entre los que haya que elegir; cada uno hace legible al otro. El esfuerzo y el descanso de un día, una mesa llena y un plato vacío, pueden verse como partes de un mismo ritmo.
- **Tone review:** Relational, not dualistic; avoid using it to say 'everything is relative' or to dismiss distinctions.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E9%81%93%E5%BE%B7%E7%B6%93_(%E7%8E%8B%E5%BC%BC%E6%9C%AC))
- **Source edition:** Daodejing (道德經), Wang Bi recension, Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-049 — Daodejing ch. 8

- **Tradition:** Pre-Qin Daoism · **Author:** Laozi (attributed) · **Work:** Daodejing (道德經), Wang Bi recension
- **Locator:** Daodejing ch. 8
- **Original (Classical Chinese (Traditional)):** 上善若水。水善利萬物而不爭，處眾人之所惡。
- **English (original rendering):** The highest goodness is like water. Water benefits the ten thousand things and does not contend; it dwells where people dislike to be.
- **Español (original rendering):** La bondad suprema es como el agua. El agua beneficia a las diez mil cosas y no compite; habita donde la gente no quiere estar.
- **Themes:** balance, naturalness, ease, practice
- **Commentary (EN):** Water is not passive; it yields, finds low ground, and keeps giving itself to what grows. The image suits a practice of daily, unglamorous care more than any idea of winning.
- **Commentary (ES):** El agua no es pasiva: cede, encuentra el terreno bajo y sigue dándose a lo que crece. La imagen conviene más a una práctica de cuidado diario y poco llamativo que a cualquier idea de ganar.
- **Tone review:** Could be read as self-erasure; keep it about flexible strength and quiet benefit, not self-neglect.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E9%81%93%E5%BE%B7%E7%B6%93_(%E7%8E%8B%E5%BC%BC%E6%9C%AC))
- **Source edition:** Daodejing (道德經), Wang Bi recension, Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-050 — Daodejing ch. 11

- **Tradition:** Pre-Qin Daoism · **Author:** Laozi (attributed) · **Work:** Daodejing (道德經), Wang Bi recension
- **Locator:** Daodejing ch. 11
- **Original (Classical Chinese (Traditional)):** 三十輻共一轂，當其無，有車之用。
- **English (original rendering):** Thirty spokes meet in one hub; the usefulness of the cart lies in its emptiness.
- **Español (original rendering):** Treinta radios se reúnen en un cubo; la utilidad del carro está en su vacío.
- **Themes:** whole-and-parts, rest, simplicity
- **Commentary (EN):** The quote honors the empty center, not just the visible spokes. In a life of visible effort, the unfilled spaces—sleep, pause, the gap between sets—are part of what makes the movement useful.
- **Commentary (ES):** La frase honra el centro vacío, no solo los radios visibles. En una vida de esfuerzo visible, los espacios sin llenar —el sueño, la pausa, el descanso entre series— son parte de lo que vuelve útil el movimiento.
- **Tone review:** Good for rest and whole/parts; avoid reading it as anti-technology or anti-effort.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E9%81%93%E5%BE%B7%E7%B6%93_(%E7%8E%8B%E5%BC%BC%E6%9C%AC))
- **Source edition:** Daodejing (道德經), Wang Bi recension, Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-051 — Daodejing ch. 16

- **Tradition:** Pre-Qin Daoism · **Author:** Laozi (attributed) · **Work:** Daodejing (道德經), Wang Bi recension
- **Locator:** Daodejing ch. 16
- **Original (Classical Chinese (Traditional)):** 夫物芸芸，各復歸其根。歸根曰靜，是謂復命。
- **English (original rendering):** All things flourish and each returns to its root. Returning to the root is called stillness; stillness is called returning to the source.
- **Español (original rendering):** Todas las cosas florecen y cada una vuelve a su raíz. Volver a la raíz se llama quietud; la quietud se llama volver al origen.
- **Themes:** rest, naturalness, balance, impermanence
- **Commentary (EN):** The movement is circular, not regressive: growth and rest belong to the same process. It gives rest a cosmological tone without asking anyone to withdraw from the world.
- **Commentary (ES):** El movimiento es circular, no regresivo: el crecimiento y el descanso pertenecen al mismo proceso. Da al descanso un tono cosmológico, sin pedirle a nadie que se retire del mundo.
- **Tone review:** Quietist risk; frame as rhythm and return, not retirement from life.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E9%81%93%E5%BE%B7%E7%B6%93_(%E7%8E%8B%E5%BC%BC%E6%9C%AC))
- **Source edition:** Daodejing (道德經), Wang Bi recension, Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-052 — Daodejing ch. 25

- **Tradition:** Pre-Qin Daoism · **Author:** Laozi (attributed) · **Work:** Daodejing (道德經), Wang Bi recension
- **Locator:** Daodejing ch. 25
- **Original (Classical Chinese (Traditional)):** 人法地，地法天，天法道，道法自然。
- **English (original rendering):** Humans model themselves on the earth; the earth on heaven; heaven on the Way; and the Way on what is naturally so.
- **Español (original rendering):** El ser humano toma como modelo a la tierra; la tierra al cielo; el cielo al camino; y el camino a lo que es naturalmente así.
- **Themes:** naturalness, balance, whole-and-parts
- **Commentary (EN):** The chain ends not in a ruler but in naturalness, which makes the whole sequence a lesson in scale. A practice that follows one's actual conditions is more sustainable than one copied from someone else's blueprint.
- **Commentary (ES):** La cadena no termina en un gobernante sino en lo natural, lo que convierte toda la secuencia en una lección de escala. Una práctica que sigue las condiciones reales de cada quien es más sostenible que una copiada del modelo de otra persona.
- **Tone review:** Good for the balance milestone; avoid using 'natural' to mean 'whatever I already do' or to make health claims.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E9%81%93%E5%BE%B7%E7%B6%93_(%E7%8E%8B%E5%BC%BC%E6%9C%AC))
- **Source edition:** Daodejing (道德經), Wang Bi recension, Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-053 — Daodejing ch. 33

- **Tradition:** Pre-Qin Daoism · **Author:** Laozi (attributed) · **Work:** Daodejing (道德經), Wang Bi recension
- **Locator:** Daodejing ch. 33
- **Original (Classical Chinese (Traditional)):** 知人者智，自知者明。
- **English (original rendering):** To know others is wisdom; to know oneself is clarity.
- **Español (original rendering):** Conocer a los demás es sabiduría; conocerse a sí mismo es claridad.
- **Themes:** self-knowledge, attention, discernment
- **Commentary (EN):** The line ranks self-knowledge above social intelligence, but it does not discard the latter. In a practice of tracking, the data can become a mirror only when it is read with honesty rather than judgment.
- **Commentary (ES):** La frase sitúa el conocimiento de sí por encima de la inteligencia social, pero no descarta esta última. En una práctica de registro, los datos pueden convertirse en espejo solo cuando se leen con honestidad y no con juicio.
- **Tone review:** Reflective; avoid turning it into a demand for introspective certainty.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E9%81%93%E5%BE%B7%E7%B6%93_(%E7%8E%8B%E5%BC%BC%E6%9C%AC))
- **Source edition:** Daodejing (道德經), Wang Bi recension, Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-054 — Daodejing ch. 37

- **Tradition:** Pre-Qin Daoism · **Author:** Laozi (attributed) · **Work:** Daodejing (道德經), Wang Bi recension
- **Locator:** Daodejing ch. 37
- **Original (Classical Chinese (Traditional)):** 道常無為而無不為。
- **English (original rendering):** The Way does not strive, yet nothing is left undone.
- **Español (original rendering):** El camino no forcejea, y sin embargo nada queda sin hacer.
- **Themes:** ease, naturalness, practice, balance
- **Commentary (EN):** The paradox is not an excuse to do nothing; it describes an action so aligned with the situation that it does not feel like forcing. It is a useful image for practice that is steady rather than strained.
- **Commentary (ES):** La paradoja no es una excusa para no hacer nada; describe una acción tan alineada con la situación que no se siente como forzar. Es una buena imagen para una práctica sostenida más que forzada.
- **Tone review:** Could be misread as passivity; keep the emphasis on non-forcing, not on inaction.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E9%81%93%E5%BE%B7%E7%B6%93_(%E7%8E%8B%E5%BC%BC%E6%9C%AC))
- **Source edition:** Daodejing (道德經), Wang Bi recension, Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-055 — Daodejing ch. 44

- **Tradition:** Pre-Qin Daoism · **Author:** Laozi (attributed) · **Work:** Daodejing (道德經), Wang Bi recension
- **Locator:** Daodejing ch. 44
- **Original (Classical Chinese (Traditional)):** 知足不辱，知止不殆，可以長久。
- **English (original rendering):** Whoever knows contentment is not disgraced; whoever knows when to stop is not in danger; thus they can long endure.
- **Español (original rendering):** Quien sabe contentarse no se deshonra; quien sabe detenerse no se pone en peligro; así puede perdurar.
- **Themes:** food-attention, enough, moderation, simplicity
- **Commentary (EN):** This is not a counsel to stop caring, but a recognition that more is not always the next step. The color-diversity milestone is a good place to remember that abundance and enough are different questions.
- **Commentary (ES):** No es un consejo de dejar de interesarse, sino el reconocimiento de que más no siempre es el siguiente paso. El hito de la diversidad de colores es un buen lugar para recordar que la abundancia y la suficiencia son preguntas distintas.
- **Tone review:** Great fit for food/attention; avoid framing 'stop' as quitting practice or as restrictive eating.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E9%81%93%E5%BE%B7%E7%B6%93_(%E7%8E%8B%E5%BC%BC%E6%9C%AC))
- **Source edition:** Daodejing (道德經), Wang Bi recension, Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-056 — Daodejing ch. 64

- **Tradition:** Pre-Qin Daoism · **Author:** Laozi (attributed) · **Work:** Daodejing (道德經), Wang Bi recension
- **Locator:** Daodejing ch. 64
- **Original (Classical Chinese (Traditional)):** 千里之行，始於足下。
- **English (original rendering):** A journey of a thousand miles begins beneath one's feet.
- **Español (original rendering):** Un viaje de mil millas empieza bajo los pies.
- **Themes:** practice, persistence
- **Commentary (EN):** The line is often used as a commencement slogan, but its context is patient attention to small beginnings. The first step matters because it is the only one that is actually here.
- **Commentary (ES):** La frase se usa a menudo como lema de inicio, pero su contexto es la atención paciente a los pequeños comienzos. El primer paso importa porque es el único que está realmente aquí.
- **Tone review:** Extremely familiar; keep the commentary fresh and avoid pure motivational-poster phrasing.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E9%81%93%E5%BE%B7%E7%B6%93_(%E7%8E%8B%E5%BC%BC%E6%9C%AC))
- **Source edition:** Daodejing (道德經), Wang Bi recension, Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-057 — Zhuangzi ch. 2 (Qiwulun)

- **Tradition:** Pre-Qin Daoism · **Author:** Zhuangzi (Zhuang Zhou) · **Work:** Zhuangzi, chapter 2 (Qiwulun, 齊物論)
- **Locator:** Zhuangzi ch. 2 (Qiwulun)
- **Original (Classical Chinese (Traditional)):** 天地與我並生，而萬物與我為一。
- **English (original rendering):** Heaven and earth were born together with me, and the ten thousand things and I are one.
- **Español (original rendering):** El cielo y la tierra nacieron junto conmigo, y las diez mil cosas y yo somos uno.
- **Themes:** whole-and-parts, balance, naturalness
- **Commentary (EN):** The sentence dissolves the hard boundary between self and world without making the self disappear. It is a spacious companion for the whole-and-parts theme: the body, the day, and the many lives around it share one field.
- **Commentary (ES):** La frase disuelve el límite duro entre el yo y el mundo sin hacer desaparecer al yo. Es una buena compañía para el tema del todo y las partes: el cuerpo, el día y las muchas vidas que lo rodean comparten un mismo campo.
- **Tone review:** Metaphysical; keep it as an image of connection, not a claim about literal identity or a medical statement.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E8%8E%8A%E5%AD%90/%E9%BD%8A%E7%89%A9%E8%AB%96)
- **Source edition:** Zhuangzi, chapter 2 (Qiwulun), Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-058 — Zhuangzi ch. 2 (Qiwulun)

- **Tradition:** Pre-Qin Daoism · **Author:** Zhuangzi (Zhuang Zhou) · **Work:** Zhuangzi, chapter 2 (Qiwulun, 齊物論)
- **Locator:** Zhuangzi ch. 2 (Qiwulun)
- **Original (Classical Chinese (Traditional)):** 不知周之夢為胡蝶與？胡蝶之夢為周與？
- **English (original rendering):** I do not know whether I was Zhou dreaming I was a butterfly, or a butterfly dreaming it was Zhou.
- **Español (original rendering):** No sé si fui Zhou soñando que era una mariposa, o una mariposa soñando que era Zhou.
- **Themes:** impermanence, change, self-knowledge
- **Commentary (EN):** The dream does not resolve into a lesson about which side is real; it keeps the question open. It sits lightly with impermanence: the self that wakes is not quite the self that slept.
- **Commentary (ES):** El sueño no se resuelve en una lección sobre cuál lado es real; mantiene la pregunta abierta. Se acomoda con ligereza a la impermanencia: el yo que despierta no es exactamente el yo que durmió.
- **Tone review:** Light and speculative; avoid turning it into dissociation or anti-identity claims.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E8%8E%8A%E5%AD%90/%E9%BD%8A%E7%89%A9%E8%AB%96)
- **Source edition:** Zhuangzi, chapter 2 (Qiwulun), Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-059 — Zhuangzi ch. 3 (Yangshengzhu)

- **Tradition:** Pre-Qin Daoism · **Author:** Zhuangzi (Zhuang Zhou) · **Work:** Zhuangzi, chapter 3 (Yangshengzhu, 養生主)
- **Locator:** Zhuangzi ch. 3 (Yangshengzhu)
- **Original (Classical Chinese (Traditional)):** 依乎天理，批大郤，導大窾，因其固然。
- **English (original rendering):** I follow the natural grain, cut through the great gaps, guide the knife through the hollows, and go by what is already so.
- **Español (original rendering):** Sigo la veta natural, corto por las grandes aberturas, guío el cuchillo por los huecos y voy según lo que ya es así.
- **Themes:** practice, ease, naturalness, attention
- **Commentary (EN):** Cook Ding's skill is not force but a long conversation with the material. It offers a different ideal for practice: ease that comes from paying attention, not from pushing harder.
- **Commentary (ES):** La habilidad del cocinero Ding no es fuerza, sino una larga conversación con el material. Ofrece otro ideal para la práctica: la soltura que nace de prestar atención, no de empujar más fuerte.
- **Tone review:** Butcher imagery; the card should focus on the grain and the patience, not the knife. No medical or manual-therapy claim.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E8%8E%8A%E5%AD%90/%E9%A4%8A%E7%94%9F%E4%B8%BB)
- **Source edition:** Zhuangzi, chapter 3 (Yangshengzhu), Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-060 — Zhuangzi ch. 4 (Renjianshi)

- **Tradition:** Pre-Qin Daoism · **Author:** Zhuangzi (Zhuang Zhou) · **Work:** Zhuangzi, chapter 4 (Renjianshi, 人間世)
- **Locator:** Zhuangzi ch. 4 (Renjianshi)
- **Original (Classical Chinese (Traditional)):** 人皆知有用之用，而莫知無用之用也。
- **English (original rendering):** Everyone knows the usefulness of the useful, but no one knows the usefulness of the useless.
- **Español (original rendering):** Todos conocen la utilidad de lo útil, pero nadie conoce la utilidad de lo inútil.
- **Themes:** rest, enough, simplicity
- **Commentary (EN):** The sentence is a defense of what does not immediately pay off, not a command to be idle. It leaves room for rest, play, and the unmeasured parts of a day that make the measured ones possible.
- **Commentary (ES):** La frase defiende lo que no rinde de inmediato; no ordena permanecer ocioso. Deja lugar para el descanso, el juego y las partes no medidas de un día que hacen posibles las medidas.
- **Tone review:** Fits the app's anti-hustle stance; avoid using it to justify neglecting commitments or health.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E8%8E%8A%E5%AD%90/%E4%BA%BA%E9%96%93%E4%B8%96)
- **Source edition:** Zhuangzi, chapter 4 (Renjianshi), Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-061 — Zhuangzi ch. 6 (Dazongshi)

- **Tradition:** Pre-Qin Daoism · **Author:** Zhuangzi (Zhuang Zhou) · **Work:** Zhuangzi, chapter 6 (Dazongshi, 大宗師)
- **Locator:** Zhuangzi ch. 6 (Dazongshi)
- **Original (Classical Chinese (Traditional)):** 泉涸，魚相與處於陸，相呴以濕，相濡以沫，不如相忘於江湖。
- **English (original rendering):** When the springs dry up, the fish are stranded together on land. They moisten each other with breath and wet each other with spit, but it would be better for them to forget each other in the rivers and lakes.
- **Español (original rendering):** Cuando los manantiales se secan, los peces quedan varados juntos en tierra. Se humedecen unos a otros con el aliento y se mojan con saliva, pero sería mejor que se olvidaran unos de otros en los ríos y las lagunas.
- **Themes:** friendship, naturalness, community
- **Commentary (EN):** The image does not praise neglect; it contrasts a cramped, clinging care with the ease of creatures who can simply live. Friendship can include letting each other return to the wider waters.
- **Commentary (ES):** La imagen no elogia el abandono; contrasta un cuidado estrecho y aferrado con la soltura de criaturas que pueden simplemente vivir. La amistad puede incluir dejar que cada uno vuelva a las aguas más amplias.
- **Tone review:** Could be misread as arguing against mutual aid; keep the contrast between clinging and spacious care.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E8%8E%8A%E5%AD%90/%E5%A4%A7%E5%AE%97%E5%B8%AB)
- **Source edition:** Zhuangzi, chapter 6 (Dazongshi), Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

#### Q-062 — Zhuangzi ch. 7 (Yingdiwang)

- **Tradition:** Pre-Qin Daoism · **Author:** Zhuangzi (Zhuang Zhou) · **Work:** Zhuangzi, chapter 7 (Yingdiwang, 應帝王)
- **Locator:** Zhuangzi ch. 7 (Yingdiwang)
- **Original (Classical Chinese (Traditional)):** 至人之用心若鏡，不將不迎，應而不藏。
- **English (original rendering):** The true person's mind is like a mirror: it does not go out to meet things, does not push them away; it responds, and yet it keeps nothing.
- **Español (original rendering):** La mente de la persona realizada es como un espejo: no va al encuentro de las cosas ni las rechaza; responde, pero no retiene nada.
- **Themes:** attention, rest, presence, impermanence
- **Commentary (EN):** The mirror is not indifferent; it reflects accurately and then releases the image. It offers a quiet image of presence without possession, for attention and rest alike.
- **Commentary (ES):** El espejo no es indiferente: refleja con precisión y luego suelta la imagen. Ofrece una imagen serena de presencia sin posesión, tanto para la atención como para el descanso.
- **Tone review:** Could sound detached or dissociative; clarify responsiveness, not numbness. Good for the rest/sleep milestone.
- **Provenance:** [Chinese Wikisource transcription](https://zh.wikisource.org/wiki/%E8%8E%8A%E5%AD%90/%E6%87%89%E5%B8%9D%E7%8E%8B)
- **Source edition:** Zhuangzi, chapter 7 (Yingdiwang), Chinese Wikisource transcription; punctuation normalized.
- **License:** Ancient Chinese text: public domain. Wikisource transcription: CC BY-SA 4.0. Short excerpt; punctuation/script normalized. Original EN/ES renderings: Zen Monkey review 2026 (project).
- **Translation status:** Original rendering by Zen Monkey review 2026; no modern copyrighted translation used.
- **Spanish rendering status:** Original rendering by Zen Monkey review 2026 (Spanish).

## Reviewer checklist

- [ ] Confirm 62 quotes and the distribution 16 / 16 / 15 / 15.
- [ ] Confirm tone, especially the groups listed in “Tone and audience review.”
- [ ] Confirm the Spanish commentary reads as a real translation (not machine noise).
- [ ] Confirm the Hippocrates replacement (Q-032) and the proposed SPEC §9 wording change.
- [ ] Confirm release-credit attribution for SuttaCentral, Chinese Wikisource, Perseus, and The Latin Library.
- [ ] Confirm no app UI, dependency, or unrelated-doc changes are included in this task.

— End of catalogue —
