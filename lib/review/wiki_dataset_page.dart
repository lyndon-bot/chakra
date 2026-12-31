import 'package:flutter/material.dart';

import '../theme/zen_tokens.dart';

const _serif = 'serif';
const _eyebrow = TextStyle(
  fontSize: 10.5,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.6,
  color: ZenColors.brand,
);
const _display = TextStyle(
  fontSize: 29,
  height: 1.08,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.4,
  color: ZenColors.ink,
);
const _body = TextStyle(fontSize: 14.5, height: 1.45, color: ZenColors.ink);
const _bodySmall = TextStyle(fontSize: 12, height: 1.4, color: ZenColors.muted);

class WikiDatasetPage extends StatelessWidget {
  const WikiDatasetPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('P1.12 wiki dataset')),
      backgroundColor: ZenColors.paper,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
        children: [
          const Text(
            'PHASE 1 · P1.12 WIKI DATASET · ACCEPTED',
            style: _eyebrow,
          ),
          const SizedBox(height: 6),
          const Text('A cited wiki layer, accepted', style: _display),
          const SizedBox(height: 8),
          const Text(
            'An accepted content slice for all 897 pinned exercises, the 24 canonical muscle groups and 63 regions, and a 120-term glossary and hotlink registry. The local JSON assets carry EN/ES prose, claim-level evidence, citations, and aliases; they are accepted and merged as 9d3a18d but are not seeded into production or wired into P2.12 runtime surfaces.',
            style: _body,
          ),
          const SizedBox(height: 14),
          const _SummaryCard(),
          const SizedBox(height: 14),
          const _InfoCard(
            icon: Icons.info_outline_rounded,
            text:
                'Accepted and merged as 9d3a18d. The P1.12 wiki dataset slice is accepted; P2.12 UI/search/hotlink runtime and production seeding remain pending and are not part of this acceptance. No Drift schema, migration, production widget, or production table is changed by this content slice. This page is static copy and does not load the JSON datasets.',
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Coverage & technical flags'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RuleRow(
                  icon: Icons.language_outlined,
                  title: '897/897 EN/ES names + prose',
                  detail:
                      'All 897 exercises have EN/ES names, summaries, technique summaries, and claim-backed prose. The 24 groups and 63 regions have EN/ES names/summaries, and 120/120 terms have EN/ES labels and summaries.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.precision_manufacturing_outlined,
                  title: '137/137 null equipment resolved with provenance',
                  detail:
                      'All 137 source exercises with null equipment were resolved with record-level basis and confidence (0 unresolved); every exercise has one primary variant and the catalog covers the 7 families / 66 subtypes.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.hub_outlined,
                  title: '3 unassociated regions / 2 groups preserved',
                  detail:
                      'achilles-tendon, iliotibial-band, and intercostals have no source exercise association. Their groups tendons and ribs are preserved and no exercise mapping was fabricated.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.flag_outlined,
                  title:
                      '28 other movement patterns · 37 medium-confidence calls flagged',
                  detail:
                      '28 movement_pattern: other rows and 37 medium-confidence classification/equipment refinements are flagged for review rather than forced; source labels, basis, and provenance are retained.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Evidence honesty'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RuleRow(
                  icon: Icons.fact_check_outlined,
                  title: 'Muscle claims: 96 E2 · 54 E3 · 24 E4',
                  detail:
                      'All 174 muscle claims are approved with 104 citations; 150 E1–E3 claims are cited, while the 24 E4 taxonomy classification claims remain uncited.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.description_outlined,
                  title: 'Exercise claims: 2,691 E4 approved',
                  detail:
                      'Three approved E4 claims per exercise; 106 citations = 64 journal + 40 institutional + 2 reference-work. Direct E4 citations are reference works only and do not satisfy D-23.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.notes_outlined,
                  title: 'Term claims: 120 E4 approved · 0 citations',
                  detail:
                      'One approved E4 definition claim per term with EN/ES text and caveat; no term citations were added and definitions remain project vocabulary.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.flag_outlined,
                  title: 'No fabricated E1–E3 exercise/term claims',
                  detail:
                      'No E1–E3 exercise or term claims were created and there is no exercise-wide evidence grade; the muscle slice remains the only approved E1–E3 claim set.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Acceptance state & remaining gates'),
          const SizedBox(height: 10),
          const _InfoCard(
            icon: Icons.lock_clock_outlined,
            text:
                'Accepted and merged as 9d3a18d on 2026-12-30. P2.12 UI/search/hotlink runtime and production seeding remain pending and are not part of this acceptance. Spanish prose and aliases are machine-assisted text and should be treated as a localization caveat; do not seed production tables from these JSON assets.',
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Generators & validation'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MiniLabel('DETERMINISTIC GENERATORS'),
                SizedBox(height: 6),
                _FileRow(
                  path: 'tool/build_exercise_wiki.py',
                  detail:
                      'Rebuilds exercise_wiki.json (exercise prose, technique summaries, claims, citations) from the pinned catalog, how-to steps, and muscle citation library.',
                ),
                SizedBox(height: 10),
                _FileRow(
                  path: 'tool/build_wiki_terms.py',
                  detail:
                      'Rebuilds wiki_terms.json (120-term glossary, equipment, and hotlink registry) from the catalog and muscle alias registry.',
                ),
                SizedBox(height: 14),
                _MiniLabel('VALIDATION TESTS'),
                SizedBox(height: 6),
                Text(
                  'test/muscle_wiki_test.dart · test/exercise_catalog_test.dart · test/exercise_wiki_test.dart · test/wiki_terms_test.dart',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11.5,
                    height: 1.4,
                    color: ZenColors.brandDeep,
                  ),
                ),
                SizedBox(height: 14),
                _MiniLabel('COMPLETENESS REPORTS'),
                SizedBox(height: 6),
                _FileRow(
                  path: 'docs/EXERCISE_WIKI_COMPLETENESS.md',
                  detail:
                      '897 exercise prose, claims, and citation completeness.',
                ),
                SizedBox(height: 10),
                _FileRow(
                  path: 'docs/MUSCLE_WIKI_COMPLETENESS.md',
                  detail:
                      '24 groups, 63 regions, 174 claims, and 104 citations.',
                ),
                SizedBox(height: 10),
                _FileRow(
                  path: 'docs/EXERCISE_CATALOG_COMPLETENESS.md',
                  detail:
                      'Structural base, 137 equipment resolutions, and flagged judgments.',
                ),
                SizedBox(height: 10),
                _FileRow(
                  path: 'docs/WIKI_TERMS_COMPLETENESS.md',
                  detail: '120 terms, 938 aliases, and 359 hotlink rows.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Center(child: _BuildLine()),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ZenColors.line),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('CONTENT SCOPE', style: _eyebrow),
          SizedBox(height: 6),
          Text(
            '897 exercises · 24 groups · 63 regions · 120 terms',
            style: TextStyle(
              fontFamily: _serif,
              fontSize: 19,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: ZenColors.ink,
            ),
          ),
          SizedBox(height: 10),
          Text(
            '2,691 exercise claims · 174 muscle claims · 120 term claims · 106 citations',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: ZenColors.brandDeep,
            ),
          ),
          SizedBox(height: 6),
          Text(
            '7/7 equipment families and 66/66 subtypes · 359 hotlink-enabled aliases of 938',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: ZenColors.brandDeep,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Four accepted JSON assets: muscle_wiki.json, exercise_catalog.json, exercise_wiki.json, and wiki_terms.json.',
            style: _bodySmall,
          ),
        ],
      ),
    );
  }
}

class _MiniLabel extends StatelessWidget {
  const _MiniLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: ZenColors.brandDeep,
      ),
    );
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow({required this.path, required this.detail});

  final String path;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          path,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: ZenColors.brandDeep,
          ),
        ),
        const SizedBox(height: 2),
        Text(detail, style: _bodySmall),
      ],
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: ZenColors.brand),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: ZenColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(detail, style: _bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: ZenColors.brand),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: ZenColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ZenColors.line),
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: _eyebrow.copyWith(color: ZenColors.ink, letterSpacing: 1.3),
    );
  }
}

class _BuildLine extends StatelessWidget {
  const _BuildLine();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'P1.12 wiki dataset accepted (9d3a18d) · 897 exercises · 120 terms · static review page · no production seeding · no P2.12 runtime',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 10.5, color: ZenColors.muted),
    );
  }
}
