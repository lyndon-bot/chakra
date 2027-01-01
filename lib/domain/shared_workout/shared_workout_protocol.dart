/// Wire protocol for the local two-phone shared workout room.
///
/// Messages are newline-delimited JSON over an authenticated Bluetooth Classic
/// RFCOMM link. No account, server, or internet connection is involved. Both
/// phones must speak protocol v2: a hello/version exchange comes first, then
/// both phones must explicitly consent before any workout data is sent.
///
/// The room shares only a host-owned queue of canonical exercise/equipment
/// IDs, the local monkey stage, a minimal live workout summary, the active
/// queue item's completed-set count and latest set values (reps/load/RPE), and
/// short cheers. It never shares notes, full set history, profile details,
/// body/injury data, or raw logs.
library;

import 'dart:convert';

import '../../data/repositories/repository_types.dart';
import '../../data/repositories/workout_types.dart';

/// Protocol version accepted by both phones.
const int sharedWorkoutProtocolVersion = 2;

/// Maximum number of items the host-owned shared queue may contain.
const int sharedWorkoutMaxQueueItems = 20;

/// Custom RFCOMM service UUID used by Zen Monkey.
const String sharedWorkoutServiceUuid = '7f3d2f4e-6f6f-4f2a-9d2c-5a8b9c0d1e2f';

const int _maxIdLength = 128;
final RegExp _whitespace = RegExp(r'\s');

bool _isCanonicalId(Object? value) {
  if (value is! String) return false;
  if (value.isEmpty || value.length > _maxIdLength) return false;
  return !_whitespace.hasMatch(value);
}

bool _isNonNegativeWhole(Object? value) {
  if (value is! num || !value.isFinite || value < 0) return false;
  return value == value.roundToDouble();
}

double? _rpeValue(Object? value) {
  if (value == null) return null;
  if (value is! num || !value.isFinite) return null;
  final rpe = value.toDouble();
  if (rpe < 1 || rpe > 10) return null;
  final halves = rpe * 2;
  if ((halves - halves.roundToDouble()).abs() > 1e-9) return null;
  return rpe;
}

Map<String, Object?> _loadToJson(WorkoutLoad load) => {
  'mode': load.mode.name,
  if (load.value != null) 'value': load.value,
  if (load.unit != null) 'unit': load.unit!.name,
};

WorkoutLoad? _loadFromJson(Object? raw) {
  if (raw is! Map) return null;
  final modeName = raw['mode'];
  if (modeName is! String) return null;
  LoadMode? mode;
  for (final value in LoadMode.values) {
    if (value.name == modeName) mode = value;
  }
  if (mode == null) return null;
  final rawValue = raw['value'];
  final rawUnit = raw['unit'];
  final numeric =
      mode == LoadMode.external ||
      mode == LoadMode.addedBodyweight ||
      mode == LoadMode.assisted;
  if (!numeric) {
    if (rawValue != null || rawUnit != null) return null;
    return switch (mode) {
      LoadMode.bodyweight => const WorkoutLoad.bodyweight(),
      LoadMode.band => const WorkoutLoad.band(),
      LoadMode.none => const WorkoutLoad.none(),
      _ => null,
    };
  }
  if (rawValue is! num || !rawValue.isFinite || rawValue < 0) return null;
  if (rawUnit is! String) return null;
  WeightUnit? unit;
  for (final value in WeightUnit.values) {
    if (value.name == rawUnit) unit = value;
  }
  if (unit == null) return null;
  final value = rawValue.toDouble();
  return switch (mode) {
    LoadMode.external => WorkoutLoad.external(value: value, unit: unit),
    LoadMode.addedBodyweight => WorkoutLoad.addedBodyweight(
      value: value,
      unit: unit,
    ),
    LoadMode.assisted => WorkoutLoad.assisted(value: value, unit: unit),
    _ => null,
  };
}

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
    if (!_isNonNegativeWhole(completed) || !_isNonNegativeWhole(total)) {
      return null;
    }
    if (duration != null && !_isNonNegativeWhole(duration)) return null;
    if (completed > total) return null;
    return SharedWorkoutSessionSummary(
      kind: kind,
      durationMin: duration == null ? null : (duration as num).toInt(),
      completedSets: (completed as num).toInt(),
      totalSets: (total as num).toInt(),
    );
  }
}

/// Latest completed set values for the active shared queue item.
///
/// Only reps, load (mode/value/unit), and RPE are carried; notes, duration,
/// set history, and exercise names never travel on the wire.
final class SharedWorkoutLatestSet {
  /// Creates a latest-set summary.
  const SharedWorkoutLatestSet({this.reps, this.load, this.rpe});

  /// Repetitions when recorded.
  final int? reps;

  /// Load mode/value/unit when recorded.
  final WorkoutLoad? load;

  /// RPE (1–10 in 0.5 increments) when recorded.
  final double? rpe;

  /// Whether any shareable field is present.
  bool get hasValues => reps != null || load != null || rpe != null;

  /// Wire representation.
  Map<String, Object?> toJson() => {
    if (reps != null) 'reps': reps,
    if (load != null) 'load': _loadToJson(load!),
    if (rpe != null) 'rpe': rpe,
  };

  /// Parses latest-set values; returns `null` for malformed input.
  static SharedWorkoutLatestSet? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final rawReps = raw['reps'];
    if (rawReps != null && !_isNonNegativeWhole(rawReps)) return null;
    final rawRpe = raw['rpe'];
    double? rpe;
    if (rawRpe != null) {
      rpe = _rpeValue(rawRpe);
      if (rpe == null) return null;
    }
    WorkoutLoad? load;
    if (raw['load'] != null) {
      load = _loadFromJson(raw['load']);
      if (load == null) return null;
    }
    return SharedWorkoutLatestSet(
      reps: rawReps == null ? null : (rawReps as num).toInt(),
      load: load,
      rpe: rpe,
    );
  }
}

/// Live per-person summary for the active shared queue item.
final class SharedWorkoutActiveItemSummary {
  /// Creates an active-item summary.
  const SharedWorkoutActiveItemSummary({
    required this.queueItemId,
    required this.completedSets,
    this.latestSet,
  });

  /// Queue item these values describe.
  final String queueItemId;

  /// Completed sets for the active exercise in the local session.
  final int completedSets;

  /// Latest completed set values, when at least one set is completed.
  final SharedWorkoutLatestSet? latestSet;

  /// Wire representation.
  Map<String, Object?> toJson() => {
    'queueItemId': queueItemId,
    'completedSets': completedSets,
    'latestSet': latestSet?.toJson(),
  };

  /// Parses an active-item summary; returns `null` for malformed input.
  static SharedWorkoutActiveItemSummary? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final queueItemId = raw['queueItemId'];
    if (!_isCanonicalId(queueItemId)) return null;
    final completed = raw['completedSets'];
    if (!_isNonNegativeWhole(completed)) return null;
    SharedWorkoutLatestSet? latestSet;
    if (raw['latestSet'] != null) {
      latestSet = SharedWorkoutLatestSet.fromJson(raw['latestSet']);
      if (latestSet == null) return null;
    }
    return SharedWorkoutActiveItemSummary(
      queueItemId: queueItemId as String,
      completedSets: (completed as num).toInt(),
      latestSet: latestSet,
    );
  }
}

/// Presence update shared between the two phones after both consent.
final class SharedWorkoutPresence {
  /// Creates a presence update.
  const SharedWorkoutPresence({
    required this.monkeyStage,
    required this.session,
    required this.sentAtUtc,
    this.activeItem,
  });

  /// Approved avatar stage number (1-5).
  final int monkeyStage;

  /// Current workout summary, or `null` when no local session is active.
  final SharedWorkoutSessionSummary? session;

  /// Active queue item's per-person completed-set and latest-set summary.
  final SharedWorkoutActiveItemSummary? activeItem;

  /// UTC time this presence snapshot was created.
  final DateTime sentAtUtc;

  /// Wire representation.
  Map<String, Object?> toJson() => {
    'protocol': sharedWorkoutProtocolVersion,
    'type': 'presence',
    'monkeyStage': monkeyStage.clamp(1, 5),
    'session': session?.toJson(),
    'activeItem': activeItem?.toJson(),
    'sentAtUtc': sentAtUtc.toUtc().toIso8601String(),
  };

  /// Parses a presence update; returns `null` for malformed input.
  static SharedWorkoutPresence? fromJson(Map<dynamic, dynamic> raw) {
    final stage = raw['monkeyStage'];
    if (!_isNonNegativeWhole(stage) || stage < 1 || stage > 5) return null;
    final rawTime = raw['sentAtUtc'];
    final sentAt = rawTime is String
        ? DateTime.tryParse(rawTime)?.toUtc()
        : null;
    if (sentAt == null) return null;
    SharedWorkoutSessionSummary? session;
    if (raw['session'] != null) {
      session = SharedWorkoutSessionSummary.fromJson(raw['session']);
      if (session == null) return null;
    }
    SharedWorkoutActiveItemSummary? activeItem;
    if (raw['activeItem'] != null) {
      activeItem = SharedWorkoutActiveItemSummary.fromJson(raw['activeItem']);
      if (activeItem == null) return null;
    }
    return SharedWorkoutPresence(
      monkeyStage: (stage as num).toInt(),
      session: session,
      activeItem: activeItem,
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

/// Which side of the room a phone is on.
enum SharedWorkoutRole { host, guest }

/// First message exchanged after connecting; carries no workout data.
final class SharedWorkoutHello {
  /// Creates a hello message.
  const SharedWorkoutHello({required this.role});

  /// This phone's room role.
  final SharedWorkoutRole role;

  /// Wire representation.
  Map<String, Object?> toJson() => {
    'protocol': sharedWorkoutProtocolVersion,
    'type': 'hello',
    'role': role.name,
  };

  /// Parses a hello message; returns `null` for malformed input.
  static SharedWorkoutHello? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final roleName = raw['role'];
    if (roleName is! String) return null;
    SharedWorkoutRole? role;
    for (final value in SharedWorkoutRole.values) {
      if (value.name == roleName) role = value;
    }
    if (role == null) return null;
    return SharedWorkoutHello(role: role);
  }
}

/// Affirmative or declining answer to the per-room consent screen.
final class SharedWorkoutConsent {
  /// Creates a consent message.
  const SharedWorkoutConsent({required this.accepted});

  /// Whether this phone accepts sharing the listed workout fields.
  final bool accepted;

  /// Wire representation.
  Map<String, Object?> toJson() => {
    'protocol': sharedWorkoutProtocolVersion,
    'type': 'consent',
    'accepted': accepted,
  };

  /// Parses a consent message; returns `null` for malformed input.
  static SharedWorkoutConsent? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final accepted = raw['accepted'];
    if (accepted is! bool) return null;
    return SharedWorkoutConsent(accepted: accepted);
  }
}

/// One host-owned item in the shared exercise queue.
final class SharedWorkoutQueueItem {
  /// Creates a queue item from canonical IDs only.
  const SharedWorkoutQueueItem({
    required this.queueItemId,
    required this.exerciseId,
    this.equipmentSubtypeId,
  });

  /// Host-generated unique item ID within the room.
  final String queueItemId;

  /// Canonical exercise ID; names are resolved locally.
  final String exerciseId;

  /// Optional canonical equipment-subtype ID.
  final String? equipmentSubtypeId;

  /// Wire representation.
  Map<String, Object?> toJson() => {
    'queueItemId': queueItemId,
    'exerciseId': exerciseId,
    'equipmentSubtypeId': equipmentSubtypeId,
  };

  /// Parses a queue item; returns `null` for malformed IDs.
  static SharedWorkoutQueueItem? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final queueItemId = raw['queueItemId'];
    final exerciseId = raw['exerciseId'];
    if (!_isCanonicalId(queueItemId) || !_isCanonicalId(exerciseId)) {
      return null;
    }
    final equipment = raw['equipmentSubtypeId'];
    if (equipment != null && !_isCanonicalId(equipment)) return null;
    return SharedWorkoutQueueItem(
      queueItemId: queueItemId as String,
      exerciseId: exerciseId as String,
      equipmentSubtypeId: equipment as String?,
    );
  }
}

/// Host-owned ordered exercise queue for the room.
final class SharedWorkoutQueue {
  /// Creates a queue snapshot.
  const SharedWorkoutQueue({
    required this.queueRevision,
    required this.activeQueueItemId,
    required this.items,
  });

  /// Monotonic host revision for this queue.
  final int queueRevision;

  /// Active queue item ID, or `null` when no item is active.
  final String? activeQueueItemId;

  /// Ordered queue items (at most [sharedWorkoutMaxQueueItems]).
  final List<SharedWorkoutQueueItem> items;

  /// Active queue item resolved from [items], or `null`.
  SharedWorkoutQueueItem? get activeItem {
    final id = activeQueueItemId;
    if (id == null) return null;
    for (final item in items) {
      if (item.queueItemId == id) return item;
    }
    return null;
  }

  /// Wire representation.
  Map<String, Object?> toJson() => {
    'protocol': sharedWorkoutProtocolVersion,
    'type': 'queue',
    'queueRevision': queueRevision,
    'activeQueueItemId': activeQueueItemId,
    'items': [for (final item in items) item.toJson()],
  };

  /// Parses a queue snapshot; returns `null` when malformed or unsafe.
  static SharedWorkoutQueue? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final revision = raw['queueRevision'];
    if (!_isNonNegativeWhole(revision)) return null;
    final rawItems = raw['items'];
    if (rawItems is! List || rawItems.length > sharedWorkoutMaxQueueItems) {
      return null;
    }
    final items = <SharedWorkoutQueueItem>[];
    final ids = <String>{};
    for (final rawItem in rawItems) {
      final item = SharedWorkoutQueueItem.fromJson(rawItem);
      if (item == null || !ids.add(item.queueItemId)) return null;
      items.add(item);
    }
    final rawActive = raw['activeQueueItemId'];
    String? active;
    if (rawActive != null) {
      if (!_isCanonicalId(rawActive) || !ids.contains(rawActive)) return null;
      active = rawActive as String;
    }
    return SharedWorkoutQueue(
      queueRevision: (revision as num).toInt(),
      activeQueueItemId: active,
      items: List<SharedWorkoutQueueItem>.unmodifiable(items),
    );
  }
}

/// Leave/revoke signal sent when a phone stops sharing.
final class SharedWorkoutRevoke {
  /// Creates a revoke message.
  const SharedWorkoutRevoke();

  /// Wire representation.
  Map<String, Object?> toJson() => {
    'protocol': sharedWorkoutProtocolVersion,
    'type': 'revoke',
  };

  /// Parses a revoke message; returns `null` for malformed input.
  static SharedWorkoutRevoke? fromJson(Object? raw) {
    if (raw is! Map) return null;
    return const SharedWorkoutRevoke();
  }
}

/// Decoded shared-workout message.
sealed class SharedWorkoutMessage {
  const SharedWorkoutMessage();
}

/// Messages that negotiate or control the room.
sealed class SharedWorkoutControlMessage extends SharedWorkoutMessage {
  const SharedWorkoutControlMessage();
}

/// Hello message.
final class SharedWorkoutHelloMessage extends SharedWorkoutControlMessage {
  /// Creates a hello message.
  const SharedWorkoutHelloMessage(this.hello);

  /// Hello payload.
  final SharedWorkoutHello hello;
}

/// Consent message.
final class SharedWorkoutConsentMessage extends SharedWorkoutControlMessage {
  /// Creates a consent message.
  const SharedWorkoutConsentMessage(this.consent);

  /// Consent payload.
  final SharedWorkoutConsent consent;
}

/// Queue message.
final class SharedWorkoutQueueMessage extends SharedWorkoutControlMessage {
  /// Creates a queue message.
  const SharedWorkoutQueueMessage(this.queue);

  /// Queue payload.
  final SharedWorkoutQueue queue;
}

/// Revoke/leave message.
final class SharedWorkoutRevokeMessage extends SharedWorkoutControlMessage {
  /// Creates a revoke message.
  const SharedWorkoutRevokeMessage();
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

/// Encodes a hello as one protocol line.
String encodeSharedWorkoutHello(SharedWorkoutHello hello) =>
    jsonEncode(hello.toJson());

/// Encodes a consent answer as one protocol line.
String encodeSharedWorkoutConsent(SharedWorkoutConsent consent) =>
    jsonEncode(consent.toJson());

/// Encodes a host-owned queue snapshot as one protocol line.
String encodeSharedWorkoutQueue(SharedWorkoutQueue queue) =>
    jsonEncode(queue.toJson());

/// Encodes a revoke/leave signal as one protocol line.
String encodeSharedWorkoutRevoke() =>
    jsonEncode(const SharedWorkoutRevoke().toJson());

/// Reads the protocol envelope version without accepting any payload.
///
/// Returns `null` when [line] is not JSON with a whole numeric `protocol`
/// field. This is used only to report an incompatible partner version; it
/// never decodes workout fields.
int? peekSharedWorkoutProtocolVersion(String line) {
  try {
    final decoded = jsonDecode(line);
    if (decoded is! Map) return null;
    final version = decoded['protocol'];
    if (version is! num || !version.isFinite) return null;
    if (!_isNonNegativeWhole(version)) return null;
    return version.toInt();
  } catch (_) {
    // Wire input is untrusted Bluetooth data. Any malformed/unexpected value
    // must be rejected instead of escaping to the transport listener.
    return null;
  }
}

/// Decodes one protocol line, or returns `null` for unknown/malformed input.
SharedWorkoutMessage? decodeSharedWorkoutMessage(String line) {
  try {
    final decoded = jsonDecode(line);
    if (decoded is! Map ||
        decoded['protocol'] != sharedWorkoutProtocolVersion) {
      return null;
    }
    final type = decoded['type'];
    if (type == 'hello') {
      final hello = SharedWorkoutHello.fromJson(decoded);
      return hello == null ? null : SharedWorkoutHelloMessage(hello);
    }
    if (type == 'consent') {
      final consent = SharedWorkoutConsent.fromJson(decoded);
      return consent == null ? null : SharedWorkoutConsentMessage(consent);
    }
    if (type == 'queue') {
      final queue = SharedWorkoutQueue.fromJson(decoded);
      return queue == null ? null : SharedWorkoutQueueMessage(queue);
    }
    if (type == 'revoke') {
      final revoke = SharedWorkoutRevoke.fromJson(decoded);
      return revoke == null ? null : const SharedWorkoutRevokeMessage();
    }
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
  } catch (_) {
    // Wire input is untrusted Bluetooth data. Any malformed/unexpected value
    // must be rejected instead of escaping to the transport listener.
    return null;
  }
}
