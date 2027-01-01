/// Pure notification content builder for F-022 local daily-wisdom reminders.
///
/// Content comes only from the accepted local P1.8 quote library. Each quote
/// notification carries attribution, source, license, the required credit line,
/// and the open P1.8 gate notice; no final legal or Spanish approval is
/// claimed. When the local library is empty, a generic local reflection
/// reminder is used instead of invented quote content. No network is used.
library;

import '../../data/repositories/quote_repository.dart';
import '../../domain/milestones/quote_release_gates.dart';

/// Notification channel ID used by the daily-wisdom reminders.
const String kDailyWisdomChannelId = 'daily_wisdom';

/// Human-readable notification channel name.
const String kDailyWisdomChannelName = 'Daily reflection';

/// Notification channel description.
const String kDailyWisdomChannelDescription =
    'Optional local daily reflection reminders at 08:00 device local time.';

/// Notification title used for quote and fallback reminders.
const String kDailyWisdomNotificationTitle = 'Daily reflection';

/// Generic reminder used when the local quote library is empty or unreadable.
const String kDailyWisdomGenericReminder =
    'A quiet moment for today: breathe slowly, notice how you feel, and choose '
    'one small, kind action. Open Zen Monkey when you are ready.';

/// Notification title/body pair.
final class DailyWisdomNotificationContent {
  /// Creates notification content.
  const DailyWisdomNotificationContent({
    required this.title,
    required this.body,
  });

  /// Notification title.
  final String title;

  /// Notification body (also used as the Android BigText).
  final String body;
}

/// Content for the generic local reflection fallback.
const DailyWisdomNotificationContent kDailyWisdomFallbackContent =
    DailyWisdomNotificationContent(
      title: kDailyWisdomNotificationTitle,
      body: kDailyWisdomGenericReminder,
    );

/// Builds local daily-wisdom notification content.
///
/// Pass a quote from the accepted local library for a quote reminder, or null
/// to use the generic local reflection fallback. The body keeps the quote's
/// attribution/source/license, the P1.8 gate notice, and the required source
/// attribution line visible.
DailyWisdomNotificationContent buildDailyWisdomNotificationContent({
  required QuoteCard? quote,
}) {
  if (quote == null) return kDailyWisdomFallbackContent;

  final text = quote.text.text.trim();
  if (text.isEmpty) return kDailyWisdomFallbackContent;

  final lines = <String>['“$text”'];
  final attribution = (quote.attribution ?? '').trim();
  final source = quote.source.trim();
  if (attribution.isNotEmpty && source.isNotEmpty) {
    lines.add('— $attribution · $source');
  } else if (attribution.isNotEmpty) {
    lines.add('— $attribution');
  } else if (source.isNotEmpty) {
    lines.add('— $source');
  }

  final license = quote.license.trim();
  if (license.isNotEmpty) {
    lines.add('License: $license');
  }
  if (quote.text.usedFallback) {
    lines.add(quoteFallbackNotice(requestedLocale: 'en'));
  }
  lines.add(quoteGateNotice(showingSpanish: false));
  lines.add(kQuoteRequiredAttributionLine);

  return DailyWisdomNotificationContent(
    title: kDailyWisdomNotificationTitle,
    body: lines.join('\n'),
  );
}
