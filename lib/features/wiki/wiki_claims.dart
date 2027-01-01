/// Claim, citation, and attribution widgets for the exercise wiki.
///
/// Claims are rendered individually with their own E1–E4 badge, caveat,
/// citations, and review date. No exercise-wide grade is derived. Citation
/// links are displayed locally; the explicit copy action uses the local
/// clipboard only (no in-app network or URL launch).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/repositories/exercise_wiki_repository.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'wiki_badges.dart';
import 'wiki_copy.dart';
import '../../theme/zen_buttons.dart';

/// Empty-state note used across wiki sheets.
class WikiEmptyNote extends StatelessWidget {
  /// Creates an empty-state note.
  const WikiEmptyNote({super.key, required this.message});

  /// Visible message.
  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: ZenColors.muted, height: 1.4),
    );
  }
}

/// Renders claim-level evidence rows with citations and caveats.
class WikiClaimsSection extends StatelessWidget {
  /// Creates a claims section.
  const WikiClaimsSection({
    super.key,
    required this.claims,
    required this.copy,
    this.titleKey = 'wiki.section.claims',
  });

  /// Displayable claims.
  final List<WikiEvidenceClaim> claims;

  /// Wiki copy.
  final WikiCopy copy;

  /// Section heading key.
  final String titleKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ZenSectionTitle(copy.text(titleKey)),
        const SizedBox(height: 8),
        if (claims.isEmpty)
          WikiEmptyNote(message: copy.text('wiki.no_claims'))
        else
          for (final claim in claims) ...[
            _ClaimCard(claim: claim, copy: copy),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _ClaimCard extends StatelessWidget {
  const _ClaimCard({required this.claim, required this.copy});

  final WikiEvidenceClaim claim;
  final WikiCopy copy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final keyId = claim.claim.stableId ?? '${claim.claim.id}';
    return Container(
      key: ValueKey('wiki.claim.$keyId'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              WikiMetaChip(
                label: copy.claimTypeLabel(claim.claim.claimType),
                icon: Icons.fact_check_outlined,
              ),
              WikiEvidenceBadge(grade: claim.claim.evidenceGrade, copy: copy),
              if (claim.claim.lastReviewed != null)
                WikiMetaChip(
                  label:
                      '${copy.text('wiki.label.last_reviewed')}: '
                      '${claim.claim.lastReviewed!.iso8601}',
                  icon: Icons.event_available_outlined,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            claim.claim.text.text,
            style: textTheme.bodyMedium?.copyWith(height: 1.4),
          ),
          if (claim.claim.text.usedFallback) ...[
            const SizedBox(height: 6),
            WikiFallbackChip(copy: copy),
          ],
          if (claim.claim.caveat != null &&
              claim.claim.caveat!.text.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    '${copy.text('wiki.label.caveat')}: '
                    '${claim.claim.caveat!.text}',
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                      height: 1.4,
                    ),
                  ),
                ),
                if (claim.claim.caveat!.usedFallback) ...[
                  const SizedBox(width: 6),
                  WikiFallbackChip(copy: copy),
                ],
              ],
            ),
          ],
          const SizedBox(height: 10),
          Text(
            '${copy.text('wiki.section.citations')} · '
            '${copy.citationCount(claim.citations.length)}',
            style: textTheme.labelLarge?.copyWith(
              color: ZenColors.brandDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          if (claim.citations.isEmpty)
            WikiEmptyNote(message: copy.text('wiki.no_citations'))
          else
            for (final citation in claim.citations) ...[
              WikiCitationTile(
                citation: citation,
                copy: copy,
                keyPrefix: 'wiki.citation.direct',
              ),
              const SizedBox(height: 8),
            ],
          if (claim.indirectCitations.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              copy.text('wiki.section.indirect_citations'),
              style: textTheme.labelLarge?.copyWith(
                color: ZenColors.brandDeep,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: WikiEmptyNote(
                    message: copy.indirectNote(
                      claim.indirectCitationNote?.text,
                    ),
                  ),
                ),
                if (claim.indirectCitationNote?.usedFallback ?? false) ...[
                  const SizedBox(width: 6),
                  WikiFallbackChip(copy: copy),
                ],
              ],
            ),
            const SizedBox(height: 6),
            for (final citation in claim.indirectCitations) ...[
              WikiCitationTile(
                citation: citation,
                copy: copy,
                keyPrefix: 'wiki.citation.indirect',
              ),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}

/// One citation with bibliographic fields, takeaway, and local URL display.
class WikiCitationTile extends StatelessWidget {
  /// Creates a citation tile.
  const WikiCitationTile({
    super.key,
    required this.citation,
    required this.copy,
    this.keyPrefix = 'wiki.citation',
  });

  /// Verified citation.
  final WikiCitation citation;

  /// Wiki copy.
  final WikiCopy copy;

  /// Stable key prefix for tests.
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final stableId = citation.stableId ?? '${citation.id}';
    final url = citation.url;
    return Container(
      key: ValueKey('$keyPrefix.$stableId'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ZenColors.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            citation.title,
            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            '${citation.authorsOrOrg} (${citation.year})',
            style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
          ),
          if (citation.venue.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              citation.venue,
              style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              WikiMetaChip(
                label: copy.sourceKindLabel(citation.sourceKind),
                icon: Icons.menu_book_outlined,
              ),
              WikiMetaChip(
                label:
                    '${copy.text('wiki.label.last_verified')}: '
                    '${citation.lastVerified.iso8601}',
                icon: Icons.verified_outlined,
              ),
            ],
          ),
          if (citation.sourceKind == CitationSourceKind.referenceWork) ...[
            const SizedBox(height: 6),
            WikiEmptyNote(message: copy.text('wiki.label.reference_work_note')),
          ],
          const SizedBox(height: 6),
          Text(
            '${copy.text('wiki.label.takeaway')}: ${citation.takeaway.text}',
            style: textTheme.bodySmall?.copyWith(height: 1.4),
          ),
          if (citation.takeaway.usedFallback) ...[
            const SizedBox(height: 4),
            WikiFallbackChip(copy: copy),
          ],
          if (citation.doiOrPmid != null) ...[
            const SizedBox(height: 4),
            Text(
              '${copy.text('wiki.label.doi_pmid')}: ${citation.doiOrPmid}',
              style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
            ),
          ],
          if (url != null && url.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: SelectableText(
                    url,
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.brandDeep,
                    ),
                  ),
                ),
                IconButton(
                  key: ValueKey('$keyPrefix.copy.$stableId'),
                  tooltip: copy.text('wiki.label.copy_citation_url'),
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  onPressed: () => _copyUrl(context, url),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _copyUrl(BuildContext context, String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(copy.text('wiki.label.citation_url_copied'))),
    );
  }
}

/// Shared attribution, review-disclosure, and educational-use footer.
class WikiAttributionFooter extends StatelessWidget {
  /// Creates the footer.
  const WikiAttributionFooter({super.key, required this.copy});

  /// Wiki copy.
  final WikiCopy copy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      key: const ValueKey('wiki.attribution-footer'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ZenSectionTitle(copy.text('wiki.section.attribution')),
          const SizedBox(height: 8),
          Text(
            copy.text('wiki.attribution.body'),
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            copy.text('wiki.review_disclosure'),
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Embedded exercise-detail wiki evidence section with full-entry action.
///
/// Used by the production exercise detail page when a wiki repository is
/// wired. It loads only approved claims/citations and handles missing wiki
/// data with neutral states.
class ExerciseWikiEvidenceSection extends StatefulWidget {
  /// Creates the embedded evidence section.
  const ExerciseWikiEvidenceSection({
    super.key,
    required this.repository,
    required this.exerciseId,
    required this.locale,
    this.onOpenEntry,
  });

  /// Wiki repository.
  final ExerciseWikiRepository repository;

  /// Canonical exercise ID.
  final String exerciseId;

  /// Requested locale.
  final String locale;

  /// Opens the complete wiki entry sheet when supplied.
  final VoidCallback? onOpenEntry;

  @override
  State<ExerciseWikiEvidenceSection> createState() =>
      _ExerciseWikiEvidenceSectionState();
}

class _ExerciseWikiEvidenceSectionState
    extends State<ExerciseWikiEvidenceSection> {
  late Future<ExerciseWikiEntry?> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant ExerciseWikiEvidenceSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.exerciseId != widget.exerciseId ||
        oldWidget.locale != widget.locale) {
      _future = _load();
    }
  }

  Future<ExerciseWikiEntry?> _load() => widget.repository.readExerciseWiki(
    widget.exerciseId,
    locale: widget.locale,
  );

  void _retry() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = WikiCopy(widget.locale);
    return ZenCard(
      key: const ValueKey('workout.detail.wiki_section'),
      child: FutureBuilder<ExerciseWikiEntry?>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WikiEmptyNote(message: copy.text('wiki.error')),
                const SizedBox(height: 8),
                ZenOutlinedButton(
                  onPressed: _retry,
                  child: Text(copy.text('wiki.retry')),
                ),
              ],
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final entry = snapshot.data;
          if (entry == null) {
            return WikiEmptyNote(message: copy.text('wiki.not_found'));
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.onOpenEntry != null) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: ZenOutlinedButton.icon(
                    key: const ValueKey('workout.detail.open_wiki'),
                    onPressed: widget.onOpenEntry,
                    icon: const Icon(Icons.menu_book_outlined),
                    label: Text(copy.text('wiki.auth.open_entry')),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              WikiClaimsSection(claims: entry.claims, copy: copy),
              const SizedBox(height: 12),
              WikiAttributionFooter(copy: copy),
            ],
          );
        },
      ),
    );
  }
}
