/// Wire protocol for the local two-phone shared workout room.
///
/// Messages are newline-delimited JSON over an authenticated Bluetooth Classic
/// RFCOMM link. No account, server, or internet connection is involved. The
/// protocol shares only the local monkey stage, a minimal live workout summary,
/// and short cheers; it never shares notes, profile details, or raw logs.
library;

import 'dart:convert';

import '../../data/repositories/workout_types.dart';

/// Protocol version accepted by both phones.
const int sharedWorkoutProtocolVersion = 1;

/// Custom RFCOMM service UUID used by Zen Monkey.
const String sharedWorkoutServiceUuid = '7f3d2f4e-6f6f-4f2a-9d2c-5a8b9c0d1e2f';

/// Minimal live summary of the local user's current workout.
final class SharedWorkoutSessionSummary {
  /// Creates a summary.
  const SharedWorkoutSessionSummary({
    required this.kind,
    required this.durationMin,
    required this.completedSets,
    required this.totalSets,
  });

  /// Workout kind.
  final WorkoutKind kind;

  /// Duration in minutes, when known.
  final int? durationMin;

  /// Number of completed set rows.
  final int completedSets;

  /// Total set rows logged so far.
  final int totalSets;

  /// Whether any activity has been logged.
  bool get hasActivity => totalSets > 0 || durationMin != null;

  /// Wire representation.
  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'durationMin': durationMin,
    'completedSets': completedSets,
    'totalSets': totalSets,
  };

  /// Parses a summary; returns `null` for malformed input.
  static SharedWorkoutSessionSummary? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final kindName = raw['kind'];
    if (kindName is! String) return null;
    WorkoutKind? kind;
    for (final value in WorkoutKind.values) {
      if (value.name == kindName) kind = value;
    }
    if (kind == null) return null;
    final duration = raw['durationMin'];
    final completed = raw['completedSets'];
    final total = raw['totalSets'];
    if (completed is! num || total is! num || completed < 0 || total < 0) {
      return null;
    }
    return SharedWorkoutSessionSummary(
      kind: kind,
      durationMin: duration is num && duration >= 0 ? duration.toInt() : null,
      completedSets: completed.toInt(),
      totalSets: total.toInt(),
    );
  }
}

/// Presence update shared between the two phones.
final class SharedWorkoutPresence {
  /// Creates a presence update.
  const SharedWorkoutPresence({
    required this.monkeyStage,
    required this.session,
    required this.sentAtUtc,
  });

  /// Approved avatar stage number (1-5).
  final int monkeyStage;

  /// Current workout summary, or `null` when no local session is active.
  final SharedWorkoutSessionSummary? session;

  /// UTC time this presence snapshot was created.
  final DateTime sentAtUtc;

  /// Wire representation.
  Map<String, Object?> toJson() => {
    'protocol': sharedWorkoutProtocolVersion,
    'type': 'presence',
    'monkeyStage': monkeyStage.clamp(1, 5),
    'session': session?.toJson(),
    'sentAtUtc': sentAtUtc.toUtc().toIso8601String(),
  };

  /// Parses a presence update; returns `null` for malformed input.
  static SharedWorkoutPresence? fromJson(Map<dynamic, dynamic> raw) {
    final stage = raw['monkeyStage'];
    if (stage is! num) return null;
    final rawTime = raw['sentAtUtc'];
    final sentAt = rawTime is String
        ? DateTime.tryParse(rawTime)?.toUtc()
        : null;
    if (sentAt == null) return null;
    return SharedWorkoutPresence(
      monkeyStage: stage.toInt().clamp(1, 5),
      session: SharedWorkoutSessionSummary.fromJson(raw['session']),
      sentAtUtc: sentAt,
    );
  }
}

/// Short encouragement message shared over Bluetooth.
final class SharedWorkoutCheer {
  /// Creates a cheer.
  const SharedWorkoutCheer({required this.message});

  /// Short encouragement text.
  final String message;

  /// Wire representation.
  Map<String, Object?> toJson() => {
    'protocol': sharedWorkoutProtocolVersion,
    'type': 'cheer',
    'message': message,
  };
}

/// Decoded shared-workout message.
sealed class SharedWorkoutMessage {
  const SharedWorkoutMessage();
}

/// Presence message.
final class SharedWorkoutPresenceMessage extends SharedWorkoutMessage {
  /// Creates a presence message.
  const SharedWorkoutPresenceMessage(this.presence);

  /// Presence payload.
  final SharedWorkoutPresence presence;
}

/// Cheer message.
final class SharedWorkoutCheerMessage extends SharedWorkoutMessage {
  /// Creates a cheer message.
  const SharedWorkoutCheerMessage(this.cheer);

  /// Cheer payload.
  final SharedWorkoutCheer cheer;
}

/// Encodes a presence update as one protocol line.
String encodeSharedWorkoutPresence(SharedWorkoutPresence presence) =>
    jsonEncode(presence.toJson());

/// Encodes a cheer as one protocol line.
String encodeSharedWorkoutCheer(SharedWorkoutCheer cheer) =>
    jsonEncode(cheer.toJson());

/// Decodes one protocol line, or returns `null` for unknown/malformed input.
SharedWorkoutMessage? decodeSharedWorkoutMessage(String line) {
  try {
    final decoded = jsonDecode(line);
    if (decoded is! Map ||
        decoded['protocol'] != sharedWorkoutProtocolVersion) {
      return null;
    }
    final type = decoded['type'];
    if (type == 'presence') {
      final presence = SharedWorkoutPresence.fromJson(decoded);
      return presence == null ? null : SharedWorkoutPresenceMessage(presence);
    }
    if (type == 'cheer') {
      final message = decoded['message'];
      if (message is! String) return null;
      final cleaned = message.trim();
      if (cleaned.isEmpty) return null;
      return SharedWorkoutCheerMessage(
        SharedWorkoutCheer(
          message: cleaned.length > 80 ? cleaned.substring(0, 80) : cleaned,
        ),
      );
    }
    return null;
  } on FormatException {
    return null;
  }
}
