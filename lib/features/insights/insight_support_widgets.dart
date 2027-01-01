/// Shared loading/error chrome for P2.11 insight surfaces.
library;

import 'package:flutter/material.dart';

import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'insight_copy.dart';
import '../../theme/zen_buttons.dart';

/// Calm loading card.
class InsightLoadingCard extends StatelessWidget {
  /// Creates a loading card.
  const InsightLoadingCard({super.key, required this.copy});

  /// Localized copy.
  final InsightCopy copy;

  @override
  Widget build(BuildContext context) {
    return ZenCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const ExcludeSemantics(
            child: Icon(Icons.hourglass_empty, color: ZenColors.muted),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              copy.text('insights.loading'),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: ZenColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Error card with a local retry action.
class InsightErrorCard extends StatelessWidget {
  /// Creates an error card.
  const InsightErrorCard({
    super.key,
    required this.copy,
    required this.onRetry,
    this.retryKey,
  });

  /// Localized copy.
  final InsightCopy copy;

  /// Retry callback.
  final VoidCallback onRetry;

  /// Optional retry button key.
  final Key? retryKey;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(
                child: Icon(Icons.info_outline, color: ZenColors.brand),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      copy.text('insights.error.title'),
                      style: textTheme.titleSmall?.copyWith(
                        color: ZenColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      copy.text('insights.error.message'),
                      style: textTheme.bodyMedium?.copyWith(
                        color: ZenColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ZenOutlinedButton.icon(
            key: retryKey,
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(copy.text('insights.retry')),
          ),
        ],
      ),
    );
  }
}
