import 'package:flutter/material.dart';

import '../../domain/reference/formula_reference.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';

/// Read-only formula reference reached only from Profile & settings (F-034).
///
/// The page renders the approved D-64 field list from the shared domain
/// descriptor. It has no inputs, switches, editable rates, raw data dumps, or
/// mutation paths.
class FormulaReferencePage extends StatelessWidget {
  /// Creates the read-only reference page.
  const FormulaReferencePage({super.key});

  @override
  Widget build(BuildContext context) {
    final sections = formulaReferenceSections();
    return Scaffold(
      key: const Key('formula-reference-page'),
      appBar: AppBar(title: const Text(formulaReferencePageTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ZenPageHeading(
                title: formulaReferenceHeading,
                subtitle: formulaReferenceIntro,
              ),
              const SizedBox(height: 16),
              const ZenInfoCard(
                key: Key('formula-reference-readonly'),
                icon: Icons.lock_outline,
                title: formulaReferenceReadOnlyTitle,
                message: formulaReferenceReadOnlyMessage,
              ),
              for (final section in sections) ...[
                const SizedBox(height: 24),
                _FormulaReferenceSectionView(section: section),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FormulaReferenceSectionView extends StatelessWidget {
  const _FormulaReferenceSectionView({required this.section});

  final FormulaReferenceSection section;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      key: ValueKey('formula-section-${section.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ZenSectionTitle(section.title),
        const SizedBox(height: 8),
        ZenCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                section.summary,
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.ink,
                  height: 1.45,
                ),
              ),
              for (final item in section.items) ...[
                const SizedBox(height: 16),
                _FormulaReferenceItemView(
                  key: ValueKey('formula-item-${section.id}-${item.id}'),
                  item: item,
                ),
              ],
              const SizedBox(height: 16),
              const Divider(height: 1, color: ZenColors.line),
              const SizedBox(height: 10),
              Text(
                section.source,
                style: textTheme.labelSmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FormulaReferenceItemView extends StatelessWidget {
  const _FormulaReferenceItemView({super.key, required this.item});

  final FormulaReferenceItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.label,
          style: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: ZenColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          item.detail,
          style: textTheme.bodyMedium?.copyWith(
            color: ZenColors.ink,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}
