import 'local_day.dart';

/// Production D-07 local-day service using the device clock and timezone.
///
/// The profile timezone token is `'local'` (device timezone) or `'UTC'`. Those
/// are the two choices exposed by the P2.0 settings UI because v1.0 ships no
/// timezone database and must not add a network-backed timezone package. Any
/// other stored non-empty identifier falls back to the device timezone for
/// local-day projection.
class DeviceLocalDayService implements LocalDayService {
  /// Creates the service with an optional [timeZone] token and [clock].
  DeviceLocalDayService({String timeZone = 'local', DateTime Function()? clock})
    : _timeZone = timeZone.trim().isEmpty ? 'local' : timeZone.trim(),
      _clock = clock ?? DateTime.now;

  String _timeZone;
  final DateTime Function() _clock;

  /// Active profile timezone token.
  String get timeZone => _timeZone;

  /// Updates the timezone token after onboarding or settings saves it.
  set timeZone(String value) {
    _timeZone = value.trim().isEmpty ? 'local' : value.trim();
  }

  @override
  DateTime nowUtc() => _clock().toUtc();

  @override
  LocalDate localDateAt(DateTime utcInstant) {
    final utc = utcInstant.toUtc();
    final projected = _timeZone == 'UTC' ? utc : utc.toLocal();
    return LocalDate(projected.year, projected.month, projected.day);
  }
}
