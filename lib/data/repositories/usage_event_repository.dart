/// Local usage-event consent, capture, retention, and purge contract.
///
/// D-24/P1.10 policy: off by default; explicit in-app opt-in; only allowlisted
/// screen IDs and event timestamps/local dates (no notes, inputs, or content);
/// disabling purges all rows immediately; events older than 30 local days are
/// purged; local-only, no network or third-party SDK. Usage events are context
/// refs only and never evidence of a health outcome.
library;

import 'local_day.dart';

/// Fixed usage-event policy constants from D-24/P1.10.
final class UsageEventPolicy {
  const UsageEventPolicy._();

  /// Events older than this many local days are purged.
  static const int retentionDays = 30;

  /// Maximum context refs per insight (P1.10 §3.1).
  static const int maxContextRefsPerInsight = 20;

  /// The only supported event type.
  static const String screenViewType = 'screen_view';
}

/// A local screen-view event.
///
/// Carries only screen ID, UTC timestamp, captured local date, and a local row
/// ID. There are no notes/input/content columns by design.
final class UsageEvent {
  /// Creates a usage-event read model.
  const UsageEvent({
    required this.id,
    required this.screenId,
    required this.occurredAtUtc,
    required this.localDate,
    required this.createdAtUtc,
  });

  /// Stable local row ID.
  final int id;

  /// Allowlisted screen ID.
  final String screenId;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;

  /// Captured local date using the shared D-07 local-day service.
  final LocalDate localDate;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;
}

/// Input for recording one screen-view event.
///
/// The shape itself prevents notes/input/content/network identifiers.
final class ScreenViewDraft {
  /// Creates a screen-view draft.
  const ScreenViewDraft({
    required this.screenId,
    required this.occurredAtUtc,
    required this.localDate,
  });

  /// Allowlisted screen ID; free text is rejected.
  final String screenId;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;

  /// Captured local date using the shared D-07 local-day service.
  final LocalDate localDate;
}

/// Whether a screen-view record was stored.
enum UsageEventRecordStatus {
  /// Stored because consent is on and the screen ID is allowlisted.
  recorded,

  /// Consent is off; nothing was stored.
  optedOut,

  /// The screen ID is not in the allowlisted registry; nothing was stored.
  screenNotAllowed,
}

/// Result of recording a screen-view event.
final class UsageEventRecordResult {
  /// Creates a record result.
  const UsageEventRecordResult({required this.status, this.event});

  /// Outcome.
  final UsageEventRecordStatus status;

  /// Stored event when [status] is [UsageEventRecordStatus.recorded].
  final UsageEvent? event;
}

/// Local usage-event repository (aggregate root: `usage_events` + consent flag).
///
/// This repository is the single writer for `user_profiles.usage_events_opt_in`
/// so enabling/disabling and purging are consistent; [ProfileRepository]
/// exposes the flag read-only. Implementations validate `screenId` against the
/// app's allowlisted registry and capture local dates via the injected D-07
/// [LocalDayService]. Retention is not automatic in `AppDatabase`; P2 must
/// call [purgeExpired] at open/periodic/foreground hooks and on disable.
/// Disabling/purging must invalidate analytics context/caches immediately.
abstract interface class UsageEventRepository {
  /// Watches explicit consent; false by default.
  Stream<bool> watchOptIn();

  /// Reads current consent.
  Future<bool> isOptInEnabled();

  /// Enables the local usage-event stream after an explicit in-app opt-in.
  ///
  /// Enabling starts a new event stream; it does not backfill events.
  Future<void> enableOptIn();

  /// Disables consent and deletes every stored usage event atomically.
  ///
  /// Returns the number of rows purged. Analytics context refs are invalidated.
  Future<int> disableAndPurge();

  /// Records one screen view when consent is on and the screen ID is allowed.
  Future<UsageEventRecordResult> recordScreenView(ScreenViewDraft draft);

  /// Watches local usage events inside an inclusive local-date range.
  ///
  /// Returns an empty list when consent is off.
  Stream<List<UsageEvent>> watchEvents({required LocalDateRange range});

  /// Purges events older than [UsageEventPolicy.retentionDays] local days.
  ///
  /// [today] comes from the shared D-07 date service; the exact inclusive
  /// cutoff follows the approved 30-local-day policy. Returns purged rows.
  Future<int> purgeExpired({required LocalDate today});
}
