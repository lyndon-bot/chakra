/// P2.11 / F-016 insight card and weekly recap exports.
///
/// Insights consume P2.10 analytics engine outputs and never recompute metric
/// values, baselines, coverage, or domain formulas. Local usage context is
/// consent-gated by the engine/source contract; this module never writes
/// usage events or health logs.
library;

export 'insight_card_view.dart';
export 'insight_cards_view.dart';
export 'insight_contributor_sheet.dart';
export 'insight_copy.dart';
export 'insight_data.dart';
export 'insight_formatters.dart';
export 'insight_presentation_service.dart';
export 'insight_support_widgets.dart';
export 'insight_visuals.dart';
export 'weekly_recap_view.dart';
