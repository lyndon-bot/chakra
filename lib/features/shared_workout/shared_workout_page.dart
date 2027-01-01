/// Live two-phone shared workout room over Bluetooth Classic.
///
/// Each phone keeps its own local workout log. After a protocol-v2 hello/version
/// exchange, both phones must explicitly consent before the host-owned exercise
/// queue, live presence with the active item's completed-set count and latest
/// set values, and short cheers are shared. Consent, queue, and partner data
/// live only in memory for the room; nothing is saved, exported, or sent over
/// the internet.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/repositories/exercise_library_repository.dart';
import '../../data/repositories/exercise_taxonomy_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/workout_plan_repository.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../data/services/shared_workout_transport.dart';
import '../../domain/avatar/avatar_domain_service.dart';
import '../../domain/avatar/avatar_types.dart';
import '../../domain/owner_import/owner_journal_importer.dart';
import '../../domain/shared_workout/shared_workout_protocol.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import '../avatar/avatar_stage_info.dart';
import '../visuals/visual_pass_assets.dart';
import '../workout/exercise_library_page.dart';
import '../workout/workout_format.dart';
import '../workout/workout_session_page.dart';
import '../workout/workout_vocabulary.dart';
import '../../theme/zen_buttons.dart';

enum _RoomPhase { handshake, consent, room }

/// Shared workout room page.
class SharedWorkoutPage extends StatefulWidget {
  /// Creates a shared workout page.
  const SharedWorkoutPage({
    super.key,
    required this.sessionRepository,
    required this.planRepository,
    required this.library,
    required this.catalog,
    required this.localDayService,
    required this.vocabulary,
    required this.locale,
    this.avatarService,
    this.ownerImporter,
    this.transport,
  });

  /// Local workout session repository.
  final WorkoutSessionRepository sessionRepository;

  /// Local workout plan repository (for starting a local workout).
  final WorkoutPlanRepository planRepository;

  /// Approved exercise library.
  final ExerciseLibraryRepository library;

  /// Canonical taxonomy catalog.
  final TaxonomyCatalog catalog;

  /// Shared D-07 local-day service.
  final LocalDayService localDayService;

  /// Workout UI vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Optional avatar service for the local monkey stage.
  final AvatarDomainService? avatarService;

  /// Optional owner-import service passed through to local sessions.
  final OwnerJournalImporter? ownerImporter;

  /// Optional transport override for tests/embedding.
  final SharedWorkoutTransport? transport;

  @override
  State<SharedWorkoutPage> createState() => _SharedWorkoutPageState();
}

class _SharedWorkoutPageState extends State<SharedWorkoutPage> {
  static const _cheers = ['Keep going', 'Strong set', 'Breathe easy'];
  static const _handshakeTimeout = Duration(seconds: 12);
  static const _controlWriteTimeout = Duration(milliseconds: 750);

  late final SharedWorkoutTransport _transport;
  late final LocalDate _today;
  late final StreamSubscription<SharedWorkoutLinkState> _linkSub;
  late final StreamSubscription<SharedWorkoutPresence> _presenceSub;
  late final StreamSubscription<SharedWorkoutCheer> _cheerSub;
  late final StreamSubscription<SharedWorkoutControlMessage> _controlSub;
  late final StreamSubscription<SharedWorkoutProtocolProblem> _problemSub;
  late final StreamSubscription<List<WorkoutSession>> _sessionsSub;
  late final StreamSubscription<AvatarDerivedState?>? _avatarSub;
  StreamSubscription<WorkoutSessionDetail?>? _detailSub;
  Timer? _handshakeTimer;

  SharedWorkoutLinkState _link = SharedWorkoutLinkState.idle;
  SharedWorkoutRole? _role;
  _RoomPhase? _phase;
  bool _localHelloSent = false;
  bool _remoteHelloReceived = false;
  bool _localConsent = false;
  bool _remoteConsent = false;
  bool _hadConnection = false;
  bool _stopping = false;
  bool _ignoreDisconnectNotice = false;
  SharedWorkoutPresence? _remote;
  SharedWorkoutSessionSummary? _localSession;
  WorkoutSessionDetail? _localDetail;
  int? _localSessionId;
  int _monkeyStage = 1;
  String? _error;
  String? _adapterName;
  List<SharedWorkoutDevice> _devices = const [];
  bool _joinMode = false;
  bool _loadingDevices = false;
  String? _partnerCheer;
  int _cheerNonce = 0;

  // Host-owned queue. It exists only in memory for this room.
  final List<SharedWorkoutQueueItem> _hostQueue = [];
  String? _hostActiveQueueItemId;
  int _hostQueueRevision = 0;
  int _nextQueueItemNumber = 1;

  // Guest's copy of the host-owned queue.
  SharedWorkoutQueue? _remoteQueue;

  // Locally resolved exercise names; never received as free text.
  final Map<String, String> _exerciseNames = {};

  @override
  void initState() {
    super.initState();
    _transport = widget.transport ?? BluetoothSharedWorkoutTransport();
    _today = widget.localDayService.localDateAt(
      widget.localDayService.nowUtc(),
    );
    _linkSub = _transport.linkStates.listen(_handleLinkState);
    _presenceSub = _transport.presence.listen((presence) {
      if (!mounted || !_roomReady) return;
      setState(() => _remote = presence);
    });
    _cheerSub = _transport.cheers.listen((cheer) {
      if (!mounted || !_roomReady) return;
      setState(() {
        _partnerCheer = cheer.message;
        _cheerNonce++;
      });
    });
    _controlSub = _transport.controlMessages.listen(_handleControl);
    _problemSub = _transport.protocolProblems.listen(_handleProtocolProblem);
    _avatarSub = widget.avatarService?.watchState().listen((state) {
      final next = state?.displayStageNumber ?? 1;
      if (next == _monkeyStage) return;
      _monkeyStage = next;
      if (mounted) setState(() {});
      _sendLocalPresence();
    });
    _sessionsSub = widget.sessionRepository
        .watchSessions(
          dateRange: LocalDateRange(start: _today, end: _today),
        )
        .listen(_handleSessions, onError: (_) {});
  }

  @override
  void dispose() {
    _linkSub.cancel();
    _presenceSub.cancel();
    _cheerSub.cancel();
    _controlSub.cancel();
    _problemSub.cancel();
    _sessionsSub.cancel();
    _avatarSub?.cancel();
    _detailSub?.cancel();
    _handshakeTimer?.cancel();
    unawaited(_disposeTransport());
    super.dispose();
  }

  void _handleLinkState(SharedWorkoutLinkState state) {
    if (!mounted) return;
    if (state == SharedWorkoutLinkState.connected) {
      if (_link == SharedWorkoutLinkState.connected && _phase != null) return;
      setState(() {
        _link = state;
        _hadConnection = true;
        _error = null;
        _remote = null;
        _partnerCheer = null;
        _remoteQueue = null;
        _phase = _RoomPhase.handshake;
        _localHelloSent = false;
        _remoteHelloReceived = false;
        _localConsent = false;
        _remoteConsent = false;
        _joinMode = false;
        _devices = const [];
      });
      _beginHandshake();
      return;
    }
    if (state == SharedWorkoutLinkState.disconnected) {
      _handshakeTimer?.cancel();
      _handshakeTimer = null;
      final hadConnection = _hadConnection;
      final phase = _phase;
      final ignore = _ignoreDisconnectNotice;
      final message = ignore || !hadConnection
          ? _error
          : _disconnectErrorFor(phase);
      _ignoreDisconnectNotice = false;
      setState(() {
        _link = state;
        _error = message;
        _resetRoomState();
      });
      return;
    }
    setState(() => _link = state);
  }

  String _disconnectErrorFor(_RoomPhase? phase) {
    return switch (phase) {
      _RoomPhase.handshake =>
        'The connection ended before the version check completed. Both phones '
            'need the current Zen Monkey build.',
      _RoomPhase.consent =>
        'The connection ended before both phones agreed to share. No workout '
            'data was shared.',
      _RoomPhase.room => 'The shared workout connection ended.',
      null => 'The shared workout connection ended.',
    };
  }

  void _beginHandshake() {
    _handshakeTimer?.cancel();
    _handshakeTimer = Timer(_handshakeTimeout, () {
      if (!mounted) return;
      if (_link == SharedWorkoutLinkState.connected &&
          _phase == _RoomPhase.handshake) {
        unawaited(
          _stopSharing(
            notice:
                'Your partner did not complete the version check. Both phones '
                'need the current Zen Monkey build.',
          ),
        );
      }
    });
    unawaited(_sendHello());
  }

  Future<void> _sendHello() async {
    final role = _role;
    if (role == null || _phase != _RoomPhase.handshake) return;
    try {
      await _transport.sendHello(SharedWorkoutHello(role: role));
    } catch (_) {
      if (mounted) {
        await _stopSharing(
          notice: 'Could not start the version check over Bluetooth.',
        );
      }
      return;
    }
    if (!mounted || _phase != _RoomPhase.handshake) return;
    setState(() => _localHelloSent = true);
    _maybeEnterConsent();
  }

  void _maybeEnterConsent() {
    if (_phase != _RoomPhase.handshake ||
        !_localHelloSent ||
        !_remoteHelloReceived) {
      return;
    }
    _handshakeTimer?.cancel();
    _handshakeTimer = null;
    if (!mounted) return;
    setState(() => _phase = _RoomPhase.consent);
  }

  void _handleControl(SharedWorkoutControlMessage message) {
    switch (message) {
      case SharedWorkoutHelloMessage():
        _handleHello(message.hello);
      case SharedWorkoutConsentMessage():
        _handleConsent(message.consent);
      case SharedWorkoutQueueMessage():
        _handleQueueMessage(message.queue);
      case SharedWorkoutRevokeMessage():
        _handleRevoke();
    }
  }

  void _handleHello(SharedWorkoutHello hello) {
    final role = _role;
    if (_phase != _RoomPhase.handshake || role == null) return;
    final expected = role == SharedWorkoutRole.host
        ? SharedWorkoutRole.guest
        : SharedWorkoutRole.host;
    if (hello.role != expected || _remoteHelloReceived) {
      unawaited(
        _stopSharing(
          notice:
              'The version check failed because the partner role did not '
              'match. No workout data was shared.',
        ),
      );
      return;
    }
    _remoteHelloReceived = true;
    _maybeEnterConsent();
  }

  void _handleConsent(SharedWorkoutConsent consent) {
    if (_phase != _RoomPhase.consent || !_remoteHelloReceived) return;
    if (!consent.accepted) {
      unawaited(
        _stopSharing(
          notice:
              'Your partner declined to share workout data. Nothing was '
              'shared.',
          sendRevoke: false,
        ),
      );
      return;
    }
    if (_remoteConsent) return;
    setState(() => _remoteConsent = true);
    _maybeEnterRoom();
  }

  Future<void> _acceptConsent() async {
    if (_phase != _RoomPhase.consent || _localConsent) return;
    setState(() => _localConsent = true);
    try {
      await _transport.sendConsent(const SharedWorkoutConsent(accepted: true));
    } catch (_) {
      if (mounted) {
        await _stopSharing(
          notice: 'Could not share your consent over Bluetooth.',
          sendRevoke: false,
        );
      }
      return;
    }
    if (!mounted) return;
    _maybeEnterRoom();
  }

  Future<void> _declineConsent() async {
    if (_phase != _RoomPhase.consent) return;
    await _stopSharing(
      notice: 'You declined to share workout data. Nothing was shared.',
      sendConsentDecline: true,
      sendRevoke: false,
    );
  }

  void _maybeEnterRoom() {
    if (_phase != _RoomPhase.consent || !_localConsent || !_remoteConsent) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _phase = _RoomPhase.room;
      _error = null;
    });
    if (_role == SharedWorkoutRole.host) {
      unawaited(_sendQueue());
    }
    _sendLocalPresence();
  }

  void _handleQueueMessage(SharedWorkoutQueue queue) {
    if (_role != SharedWorkoutRole.guest || _phase != _RoomPhase.room) return;
    unawaited(_applyRemoteQueue(queue));
  }

  Future<void> _applyRemoteQueue(SharedWorkoutQueue queue) async {
    // Revalidate through the protocol so direct/malformed objects are rejected.
    final decoded = decodeSharedWorkoutMessage(encodeSharedWorkoutQueue(queue));
    if (decoded is! SharedWorkoutQueueMessage) {
      _rejectQueue();
      return;
    }
    final normalized = decoded.queue;
    final currentRevision = _remoteQueue?.queueRevision;
    if (currentRevision != null && normalized.queueRevision < currentRevision) {
      return;
    }
    final valid = await _validateQueueItems(normalized);
    if (!mounted ||
        _role != SharedWorkoutRole.guest ||
        _phase != _RoomPhase.room) {
      return;
    }
    if (!valid) {
      _rejectQueue();
      return;
    }
    final latestRevision = _remoteQueue?.queueRevision;
    if (latestRevision != null && normalized.queueRevision < latestRevision) {
      return;
    }
    setState(() {
      _remoteQueue = normalized;
      _error = null;
    });
    _sendLocalPresence();
  }

  Future<bool> _validateQueueItems(SharedWorkoutQueue queue) async {
    final equipmentIds = <String>{
      for (final subtype in widget.catalog.equipmentSubtypes) subtype.id,
    };
    for (final item in queue.items) {
      final equipment = item.equipmentSubtypeId;
      if (equipment != null && !equipmentIds.contains(equipment)) return false;
      if (_exerciseNames.containsKey(item.exerciseId)) continue;
      try {
        final detail = await widget.library.readExercise(
          item.exerciseId,
          locale: widget.locale,
        );
        final name = detail?.summary.name.text.trim();
        if (name == null || name.isEmpty) return false;
        _exerciseNames[item.exerciseId] = name;
      } catch (_) {
        return false;
      }
    }
    return true;
  }

  void _rejectQueue() {
    if (!mounted) return;
    setState(() {
      _error =
          'The shared queue was rejected because it did not match the '
          'approved exercise library or was not valid.';
    });
  }

  void _handleRevoke() {
    if (_role == null) return;
    unawaited(
      _stopSharing(
        notice: _phase == _RoomPhase.room
            ? 'Your partner stopped sharing. The shared room is closed.'
            : 'Your partner stopped sharing before the room started. No '
                  'workout data was shared.',
        sendRevoke: false,
      ),
    );
  }

  void _handleProtocolProblem(SharedWorkoutProtocolProblem problem) {
    if (!mounted || _role == null) return;
    if (problem == SharedWorkoutProtocolProblem.incompatibleVersion) {
      unawaited(
        _stopSharing(
          notice:
              'Your partner is using an incompatible app version. Both '
              'phones need the current Zen Monkey build.',
        ),
      );
    }
  }

  Future<void> _stopSharing({
    String? notice,
    bool sendConsentDecline = false,
    bool sendRevoke = true,
  }) async {
    if (_stopping) return;
    _stopping = true;
    _handshakeTimer?.cancel();
    _handshakeTimer = null;
    final wasConnected =
        _link == SharedWorkoutLinkState.connected || _hadConnection;
    if (wasConnected) {
      if (sendConsentDecline) {
        try {
          await _transport
              .sendConsent(const SharedWorkoutConsent(accepted: false))
              .timeout(_controlWriteTimeout);
        } catch (_) {
          // The connection is closing; the local state still clears below.
        }
      }
      if (sendRevoke) {
        try {
          await _transport.sendRevoke().timeout(_controlWriteTimeout);
        } catch (_) {
          // The connection is closing; the local state still clears below.
        }
      }
    }
    _ignoreDisconnectNotice = true;
    try {
      await _transport.disconnect();
    } catch (_) {
      // Returning to the lobby is still safe when the socket is already gone.
    }
    if (mounted) {
      setState(() {
        _link = SharedWorkoutLinkState.idle;
        _error = notice;
        _resetRoomState();
      });
    }
    _ignoreDisconnectNotice = false;
    _stopping = false;
  }

  Future<void> _disposeTransport() async {
    final shouldSignal =
        _link == SharedWorkoutLinkState.connected ||
        _hadConnection ||
        _phase != null;
    if (shouldSignal) {
      try {
        await _transport.sendRevoke().timeout(_controlWriteTimeout);
      } catch (_) {
        // The page is going away; dispose below still closes the link.
      }
    }
    try {
      await _transport.dispose();
    } catch (_) {
      // Nothing else to release from a disposed page.
    }
  }

  void _resetRoomState() {
    _phase = null;
    _role = null;
    _remote = null;
    _partnerCheer = null;
    _remoteQueue = null;
    _localConsent = false;
    _remoteConsent = false;
    _localHelloSent = false;
    _remoteHelloReceived = false;
    _hadConnection = false;
    _joinMode = false;
    _devices = const [];
    _hostQueue.clear();
    _hostActiveQueueItemId = null;
    _hostQueueRevision = 0;
    _nextQueueItemNumber = 1;
    _exerciseNames.clear();
    _handshakeTimer?.cancel();
    _handshakeTimer = null;
  }

  void _handleSessions(List<WorkoutSession> sessions) {
    final manual =
        sessions
            .where((session) => session.origin == RecordOrigin.manual)
            .toList()
          ..sort((a, b) {
            final byUpdated = b.updatedAtUtc.compareTo(a.updatedAtUtc);
            if (byUpdated != 0) return byUpdated;
            return b.id.compareTo(a.id);
          });
    final latest = manual.isEmpty ? null : manual.first;
    if (latest?.id == _localSessionId) return;
    _localSessionId = latest?.id;
    _detailSub?.cancel();
    _detailSub = null;
    if (latest == null) {
      _localSession = null;
      _localDetail = null;
      _sendLocalPresence();
      if (mounted) setState(() {});
      return;
    }
    _detailSub = widget.sessionRepository
        .watchSession(latest.id)
        .listen(_handleDetail, onError: (_) {});
    if (mounted) setState(() {});
  }

  void _handleDetail(WorkoutSessionDetail? detail) {
    if (!mounted) return;
    final next = detail == null
        ? null
        : SharedWorkoutSessionSummary(
            kind: detail.session.kind,
            durationMin: detail.session.durationMin,
            completedSets: detail.sets.where((set) => set.isCompleted).length,
            totalSets: detail.sets.length,
          );
    _localDetail = detail;
    _localSession = next;
    setState(() {});
    _sendLocalPresence();
  }

  SharedWorkoutActiveItemSummary? _localActiveSummary() {
    final item = _activeQueueItem;
    if (item == null) return null;
    final completed = <WorkoutSet>[];
    final detail = _localDetail;
    if (detail != null) {
      for (final set in detail.sets) {
        if (set.isCompleted && set.exerciseId == item.exerciseId) {
          completed.add(set);
        }
      }
    }
    SharedWorkoutLatestSet? latest;
    if (completed.isNotEmpty) {
      completed.sort((a, b) {
        final byTime = b.completedAtUtc!.compareTo(a.completedAtUtc!);
        if (byTime != 0) return byTime;
        return b.id.compareTo(a.id);
      });
      final set = completed.first;
      latest = SharedWorkoutLatestSet(
        reps: set.reps,
        load: set.load,
        rpe: set.rpe,
      );
    }
    return SharedWorkoutActiveItemSummary(
      queueItemId: item.queueItemId,
      completedSets: completed.length,
      latestSet: latest,
    );
  }

  bool get _roomReady =>
      _link == SharedWorkoutLinkState.connected &&
      _phase == _RoomPhase.room &&
      _localConsent &&
      _remoteConsent;

  void _sendLocalPresence() {
    if (!_roomReady) return;
    final presence = SharedWorkoutPresence(
      monkeyStage: _monkeyStage,
      session: _localSession,
      activeItem: _localActiveSummary(),
      sentAtUtc: widget.localDayService.nowUtc().toUtc(),
    );
    unawaited(_transport.sendPresence(presence).catchError((_) {}));
  }

  Future<void> _sendQueue() async {
    if (_role != SharedWorkoutRole.host || !_roomReady) return;
    final queue = SharedWorkoutQueue(
      queueRevision: _hostQueueRevision,
      activeQueueItemId: _hostActiveQueueItemId,
      items: List<SharedWorkoutQueueItem>.unmodifiable(_hostQueue),
    );
    try {
      await _transport.sendQueue(queue);
    } catch (_) {
      // Presence and the rest of the room keep working if one queue write
      // fails; the next host change sends the full snapshot again.
    }
  }

  List<SharedWorkoutQueueItem> get _visibleQueueItems {
    if (_role == SharedWorkoutRole.host) {
      return List<SharedWorkoutQueueItem>.unmodifiable(_hostQueue);
    }
    return _remoteQueue?.items ?? const <SharedWorkoutQueueItem>[];
  }

  SharedWorkoutQueueItem? get _activeQueueItem {
    if (_role == SharedWorkoutRole.host) {
      final id = _hostActiveQueueItemId;
      if (id == null) return null;
      for (final item in _hostQueue) {
        if (item.queueItemId == id) return item;
      }
      return null;
    }
    return _remoteQueue?.activeItem;
  }

  String _exerciseNameFor(SharedWorkoutQueueItem item) =>
      _exerciseNames[item.exerciseId] ?? item.exerciseId;

  String? _equipmentLabelFor(String? equipmentSubtypeId) {
    if (equipmentSubtypeId == null) return null;
    for (final subtype in widget.catalog.equipmentSubtypes) {
      if (subtype.id == equipmentSubtypeId) return subtype.displayName.text;
    }
    final label = widget.vocabulary.equipmentSubtypeLabel(
      equipmentSubtypeId,
      widget.locale,
    );
    if (label == 'term.equipment.$equipmentSubtypeId') return null;
    return label;
  }

  Future<void> _startHost() async {
    if (_stopping) return;
    setState(() {
      _error = null;
      _joinMode = false;
    });
    _resetRoomState();
    _role = SharedWorkoutRole.host;
    try {
      await _transport.startHost();
      if (!mounted) return;
      try {
        final name = await _transport.localAdapterName();
        if (mounted) setState(() => _adapterName = name);
      } catch (_) {
        // The room still works when the adapter name is unavailable.
      }
    } catch (error) {
      _role = null;
      if (mounted) setState(() => _error = _errorMessage(error));
    }
  }

  Future<void> _loadDevices() async {
    setState(() {
      _error = null;
      _joinMode = true;
      _loadingDevices = true;
    });
    try {
      final devices = await _transport.pairedDevices();
      if (!mounted) return;
      setState(() {
        _devices = devices;
        _loadingDevices = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingDevices = false;
        _error = _errorMessage(error);
      });
    }
  }

  Future<void> _joinDevice(SharedWorkoutDevice device) async {
    if (_stopping) return;
    setState(() => _error = null);
    _resetRoomState();
    _role = SharedWorkoutRole.guest;
    try {
      await _transport.join(device);
    } catch (error) {
      _role = null;
      if (mounted) setState(() => _error = _errorMessage(error));
    }
  }

  Future<void> _leaveRoom() => _stopSharing();

  Future<void> _sendCheer(String message) async {
    if (!_roomReady) return;
    try {
      await _transport.sendCheer(SharedWorkoutCheer(message: message));
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Cheer sent: $message')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not send that cheer.')),
      );
    }
  }

  Future<void> _openWorkout({required bool newSession}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => WorkoutSessionPage(
          sessionRepository: widget.sessionRepository,
          planRepository: widget.planRepository,
          library: widget.library,
          catalog: widget.catalog,
          localDayService: widget.localDayService,
          vocabulary: widget.vocabulary,
          locale: widget.locale,
          sessionId: newSession ? null : _localSessionId,
          ownerImporter: widget.ownerImporter,
        ),
      ),
    );
  }

  Future<void> _addExercise() async {
    if (_role != SharedWorkoutRole.host ||
        _phase != _RoomPhase.room ||
        _hostQueue.length >= sharedWorkoutMaxQueueItems) {
      return;
    }
    final summary = await Navigator.of(context).push<ExerciseSummary>(
      MaterialPageRoute<ExerciseSummary>(
        builder: (_) => ExercisePickerPage(
          library: widget.library,
          catalog: widget.catalog,
          vocabulary: widget.vocabulary,
          locale: widget.locale,
        ),
      ),
    );
    if (summary == null || !mounted) return;
    if (_role != SharedWorkoutRole.host || _phase != _RoomPhase.room) return;
    if (_hostQueue.length >= sharedWorkoutMaxQueueItems) return;
    _exerciseNames[summary.id] = summary.name.text;
    final equipmentId = summary.primaryEquipmentSubtypeId;
    final knownEquipment = widget.catalog.equipmentSubtypes.any(
      (subtype) => subtype.id == equipmentId,
    );
    final item = SharedWorkoutQueueItem(
      queueItemId: 'item-${_nextQueueItemNumber++}',
      exerciseId: summary.id,
      equipmentSubtypeId: knownEquipment ? equipmentId : null,
    );
    setState(() {
      _hostQueue.add(item);
      _hostActiveQueueItemId ??= item.queueItemId;
      _hostQueueRevision++;
    });
    await _sendQueue();
    _sendLocalPresence();
  }

  Future<void> _removeQueueItem(String queueItemId) async {
    if (_role != SharedWorkoutRole.host || _phase != _RoomPhase.room) return;
    final index = _hostQueue.indexWhere(
      (item) => item.queueItemId == queueItemId,
    );
    if (index < 0) return;
    setState(() {
      _hostQueue.removeAt(index);
      if (_hostActiveQueueItemId == queueItemId) {
        if (_hostQueue.isEmpty) {
          _hostActiveQueueItemId = null;
        } else {
          _hostActiveQueueItemId =
              _hostQueue[index < _hostQueue.length
                      ? index
                      : _hostQueue.length - 1]
                  .queueItemId;
        }
      }
      _hostQueueRevision++;
    });
    await _sendQueue();
    _sendLocalPresence();
  }

  Future<void> _selectActiveQueueItem(String queueItemId) async {
    if (_role != SharedWorkoutRole.host || _phase != _RoomPhase.room) return;
    final exists = _hostQueue.any((item) => item.queueItemId == queueItemId);
    if (!exists || _hostActiveQueueItemId == queueItemId) return;
    setState(() {
      _hostActiveQueueItemId = queueItemId;
      _hostQueueRevision++;
    });
    await _sendQueue();
    _sendLocalPresence();
  }

  String _errorMessage(Object error) {
    if (error is StateError) return error.message;
    return 'Bluetooth sharing could not start. Check that Bluetooth is on and the phones are paired.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('shared.page'),
      appBar: AppBar(title: const Text('Shared workout')),
      body: _link == SharedWorkoutLinkState.connected
          ? _buildConnected(context)
          : _link == SharedWorkoutLinkState.waiting
          ? _buildWaiting(context)
          : _link == SharedWorkoutLinkState.connecting
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Connecting over Bluetooth…'),
                ],
              ),
            )
          : _buildLobby(context),
    );
  }

  Widget _buildConnected(BuildContext context) {
    return switch (_phase) {
      _RoomPhase.consent => _buildConsent(context),
      _RoomPhase.room => _buildRoom(context),
      _RoomPhase.handshake || null => _buildHandshake(context),
    };
  }

  Widget _buildLobby(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        ZenCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ZenSectionTitle('Work out together'),
              const SizedBox(height: 6),
              Text(
                'Pair both phones in Android Bluetooth settings first. Then '
                'one phone starts a room and the other joins from its paired '
                'phones. Bluetooth is used only while this room is open; '
                'there is no account or internet connection.',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'After both phones agree, the room shares a host-owned '
                'exercise queue, each person\'s active-item summary and latest '
                'set, and short cheers. Each phone keeps its own local workout '
                'log.',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: ZenColors.error)),
              ],
              const SizedBox(height: 14),
              ZenFilledButton.icon(
                key: const ValueKey('shared.host'),
                onPressed: _startHost,
                icon: const Icon(Icons.wifi_tethering),
                label: const Text('Start a room'),
              ),
              const SizedBox(height: 8),
              ZenOutlinedButton.icon(
                key: const ValueKey('shared.join'),
                onPressed: _joinMode ? null : _loadDevices,
                icon: const Icon(Icons.link),
                label: const Text('Join a paired phone'),
              ),
            ],
          ),
        ),
        if (_joinMode) ...[
          const SizedBox(height: 12),
          if (_loadingDevices)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            )
          else
            ZenCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ZenSectionTitle('Paired phones'),
                  const SizedBox(height: 4),
                  if (_devices.isEmpty)
                    Text(
                      'No paired phones found. Pair both phones in Android '
                      'Bluetooth settings, then return here.',
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                      ),
                    )
                  else
                    for (final device in _devices)
                      ListTile(
                        key: ValueKey('shared.device.${device.address}'),
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.phone_android),
                        title: Text(device.name),
                        subtitle: Text(device.address),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _joinDevice(device),
                      ),
                  ZenTextButton(
                    key: const ValueKey('shared.cancel'),
                    onPressed: _leaveRoom,
                    child: const Text('Back to start'),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildWaiting(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
      children: [
        ZenCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ZenSectionTitle('Room open'),
              const SizedBox(height: 10),
              const Center(
                child: Icon(
                  Icons.wifi_tethering,
                  size: 48,
                  color: ZenColors.brand,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Waiting for your partner…',
                textAlign: TextAlign.center,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _adapterName == null
                    ? 'On the other phone, open Shared workout and choose '
                          'Join a paired phone. Select this phone from the '
                          'paired list.'
                    : 'On the other phone, open Shared workout and choose '
                          'Join a paired phone. Select "$_adapterName" from '
                          'the paired list.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Both phones will check the app version and agree before any '
                'workout data is shared.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              ZenTextButton(
                key: const ValueKey('shared.cancel'),
                onPressed: _leaveRoom,
                child: const Text('Cancel room'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHandshake(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
      children: [
        ZenCard(
          key: const ValueKey('shared.handshake'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ZenSectionTitle('Checking app version'),
              const SizedBox(height: 16),
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 16),
              Text(
                'Both phones must have the current Zen Monkey build. No '
                'workout data is sent during this check.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              ZenTextButton(
                key: const ValueKey('shared.stop_sharing'),
                onPressed: _stopSharing,
                child: const Text('Stop sharing'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildConsent(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(
      color: ZenColors.muted,
      height: 1.4,
    );
    return ListView(
      key: const ValueKey('shared.consent'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        ZenCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ZenSectionTitle('Share workout data with your partner?'),
              const SizedBox(height: 6),
              Text(
                'Nothing below is sent until both phones agree.',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '• The shared exercise queue: the exercise identity and '
                'equipment chosen by the host.\n'
                '• Each phone\'s completed-set count for the active queue '
                'item.\n'
                '• The latest completed set for that item: reps, load, and RPE '
                'when recorded.\n'
                '• The existing room summary: monkey stage, workout kind, '
                'completed/total sets, and duration.\n'
                '• Short cheers.',
                style: textTheme.bodySmall?.copyWith(height: 1.45),
              ),
              const SizedBox(height: 10),
              Text(
                'Not shared: workout notes, your full set history, your '
                'profile, and body or injury data.',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Each phone keeps its own local workout log and rewards. There '
                'are no accounts, cloud, or internet connection. The queue '
                'and partner information stay in memory for this room and are '
                'not saved.',
                style: muted,
              ),
              const SizedBox(height: 6),
              Text(
                'Stop sharing disconnects immediately.',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              if (_localConsent) ...[
                const Center(
                  child: Text(
                    'Waiting for your partner to agree…',
                    key: ValueKey('shared.consent.waiting'),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 10),
                ZenOutlinedButton(
                  key: const ValueKey('shared.stop_sharing'),
                  onPressed: _stopSharing,
                  child: const Text('Stop sharing'),
                ),
              ] else ...[
                ZenFilledButton.icon(
                  key: const ValueKey('shared.consent.accept'),
                  onPressed: _acceptConsent,
                  icon: const Icon(Icons.verified_user_outlined),
                  label: const Text('Share workout data'),
                ),
                const SizedBox(height: 8),
                ZenOutlinedButton.icon(
                  key: const ValueKey('shared.consent.decline'),
                  onPressed: _declineConsent,
                  icon: const Icon(Icons.block),
                  label: const Text("Don't share"),
                ),
                const SizedBox(height: 4),
                ZenTextButton(
                  key: const ValueKey('shared.stop_sharing'),
                  onPressed: _stopSharing,
                  child: const Text('Stop sharing'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRoom(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final remote = _remote;
    final active = _activeQueueItem;
    final activeName = active == null ? null : _exerciseNameFor(active);
    final activeEquipment = active == null
        ? null
        : _equipmentLabelFor(active.equipmentSubtypeId);
    final remoteActive = remote?.activeItem;
    final remoteActiveMatches =
        active != null && remoteActive?.queueItemId == active.queueItemId;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      children: [
        Row(
          children: [
            const Icon(Icons.link, color: ZenColors.brand, size: 20),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Connected over Bluetooth',
                style: textTheme.labelLarge?.copyWith(
                  color: ZenColors.brandDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ZenTextButton(
              key: const ValueKey('shared.disconnect'),
              onPressed: _stopSharing,
              child: const Text('Stop sharing'),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 4),
          Text(_error!, style: const TextStyle(color: ZenColors.error)),
        ],
        const SizedBox(height: 6),
        ZenCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _RoomParticipant(
                  label: 'You',
                  stage: _monkeyStage,
                  session: _localSession,
                  vocabulary: widget.vocabulary,
                  locale: widget.locale,
                  activeItemName: activeName,
                  activeEquipmentLabel: activeEquipment,
                  activeSummary: _localActiveSummary(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _RoomParticipant(
                  label: 'Partner',
                  stage: remote?.monkeyStage ?? 1,
                  session: remote?.session,
                  vocabulary: widget.vocabulary,
                  locale: widget.locale,
                  activeItemName: activeName,
                  activeEquipmentLabel: activeEquipment,
                  activeSummary: remoteActiveMatches ? remoteActive : null,
                  waiting: remote == null,
                ),
              ),
            ],
          ),
        ),
        if (_activeQueueItem != null) ...[
          const SizedBox(height: 12),
          _buildActiveItemCard(context, activeName, activeEquipment),
        ],
        const SizedBox(height: 12),
        _buildQueueCard(context),
        if (_partnerCheer != null) ...[
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: ZenCard(
              key: ValueKey('shared.cheer.partner.$_cheerNonce'),
              color: ZenColors.surfaceWarm,
              child: Row(
                children: [
                  const Icon(Icons.favorite, color: ZenColors.clay),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Partner: $_partnerCheer',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        ZenCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ZenSectionTitle('Encourage your partner'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _cheers.length; i++)
                    ActionChip(
                      key: ValueKey('shared.cheer.$i'),
                      label: Text(_cheers[i]),
                      onPressed: () => _sendCheer(_cheers[i]),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              ZenFilledButton.icon(
                key: const ValueKey('shared.workout'),
                onPressed: () =>
                    _openWorkout(newSession: _localSessionId == null),
                icon: const Icon(Icons.fitness_center_rounded),
                label: Text(
                  _localSessionId == null
                      ? 'Start local workout'
                      : 'Continue local workout',
                ),
              ),
              if (_localSessionId != null)
                ZenTextButton(
                  key: const ValueKey('shared.workout.new'),
                  onPressed: () => _openWorkout(newSession: true),
                  child: const Text('Start a new local workout'),
                ),
              const SizedBox(height: 4),
              Text(
                'Your partner sees only the shared queue, each person\'s '
                'active-item set count and latest set, the room summary, and '
                'cheers. Notes, full history, profile, and body or injury data '
                'stay on this phone.',
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActiveItemCard(
    BuildContext context,
    String? activeName,
    String? activeEquipment,
  ) {
    if (activeName == null) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      key: const ValueKey('shared.active'),
      color: ZenColors.surfaceWarm,
      child: Row(
        children: [
          const Icon(Icons.fitness_center_rounded, color: ZenColors.brand),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Active shared exercise',
                  style: textTheme.labelMedium?.copyWith(
                    color: ZenColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  activeEquipment == null
                      ? activeName
                      : '$activeName · $activeEquipment',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQueueCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isHost = _role == SharedWorkoutRole.host;
    final items = _visibleQueueItems;
    final atLimit = _hostQueue.length >= sharedWorkoutMaxQueueItems;
    final muted = textTheme.bodySmall?.copyWith(
      color: ZenColors.muted,
      height: 1.35,
    );
    return ZenCard(
      key: const ValueKey('shared.queue'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: ZenSectionTitle('Shared queue')),
              if (isHost)
                ZenTextButton.icon(
                  key: const ValueKey('shared.queue.add'),
                  onPressed: atLimit ? null : _addExercise,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add exercise'),
                ),
            ],
          ),
          if (items.isEmpty)
            Text(
              isHost
                  ? 'Add an exercise from the approved library.'
                  : 'The host has not added an exercise yet.',
              style: muted,
            )
          else
            for (final item in items) _buildQueueItem(context, item, isHost),
          if (isHost && atLimit) ...[
            const SizedBox(height: 4),
            Text('The shared queue is full (20 exercises).', style: muted),
          ],
          const SizedBox(height: 6),
          Text(
            isHost
                ? 'Only this phone can change the queue. The queue stays in '
                      'memory for this room and is never saved.'
                : 'Only the host can change the shared queue. This list is '
                      'read-only.',
            style: muted,
          ),
        ],
      ),
    );
  }

  Widget _buildQueueItem(
    BuildContext context,
    SharedWorkoutQueueItem item,
    bool isHost,
  ) {
    final active = _activeQueueItem?.queueItemId == item.queueItemId;
    final name = _exerciseNameFor(item);
    final equipment = _equipmentLabelFor(item.equipmentSubtypeId);
    return ListTile(
      key: ValueKey('shared.queue.item.${item.queueItemId}'),
      contentPadding: EdgeInsets.zero,
      dense: true,
      selected: active,
      leading: Icon(
        active ? Icons.radio_button_checked : Icons.radio_button_unchecked,
      ),
      title: Text(name),
      subtitle: equipment == null ? null : Text(equipment),
      onTap: isHost
          ? () {
              unawaited(_selectActiveQueueItem(item.queueItemId));
            }
          : null,
      trailing: isHost
          ? IconButton(
              key: ValueKey('shared.queue.remove.${item.queueItemId}'),
              tooltip: 'Remove exercise',
              icon: const Icon(Icons.close),
              onPressed: () {
                unawaited(_removeQueueItem(item.queueItemId));
              },
            )
          : null,
    );
  }
}

String _latestSetText(
  SharedWorkoutLatestSet set,
  WorkoutVocabulary vocabulary,
  String locale,
) {
  final parts = <String>[];
  if (set.reps != null) {
    parts.add(
      '${set.reps} ${vocabulary.text('workout.session.reps_short', locale)}',
    );
  }
  final load = set.load;
  if (load != null) parts.add(formatWorkoutLoad(load, vocabulary, locale));
  if (set.rpe != null) {
    parts.add('RPE ${formatWorkoutNumber(set.rpe!)}');
  }
  return parts.isEmpty ? '—' : parts.join(' · ');
}

class _RoomParticipant extends StatelessWidget {
  const _RoomParticipant({
    required this.label,
    required this.stage,
    required this.session,
    required this.vocabulary,
    required this.locale,
    this.activeItemName,
    this.activeEquipmentLabel,
    this.activeSummary,
    this.waiting = false,
  });

  final String label;
  final int stage;
  final SharedWorkoutSessionSummary? session;
  final WorkoutVocabulary vocabulary;
  final String locale;
  final String? activeItemName;
  final String? activeEquipmentLabel;
  final SharedWorkoutActiveItemSummary? activeSummary;
  final bool waiting;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final stageInfo = avatarStageInfoFor(stage);
    final summary = _sessionText();
    final active = activeItemName;
    return Column(
      children: [
        Text(
          label,
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1).animate(animation),
              child: child,
            ),
          ),
          child: AvatarStageArt(
            stageNumber: stageInfo.number,
            key: ValueKey('shared.monkey.$label.$stage'),
            width: 128,
            height: 162,
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          stageInfo.name,
          textAlign: TextAlign.center,
          style: textTheme.labelMedium?.copyWith(color: ZenColors.muted),
        ),
        const SizedBox(height: 4),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: Text(
            summary,
            key: ValueKey(summary),
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              color: ZenColors.muted,
              height: 1.3,
            ),
          ),
        ),
        if (!waiting && active != null) ...[
          const SizedBox(height: 4),
          Text(
            activeEquipmentLabel == null
                ? 'Active: $active'
                : 'Active: $active · $activeEquipmentLabel',
            key: ValueKey('shared.active.$label'),
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              color: ZenColors.brandDeep,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          if (activeSummary != null) ...[
            const SizedBox(height: 2),
            Text(
              'Completed sets: ${activeSummary!.completedSets}',
              key: ValueKey('shared.sets.$label'),
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(
                color: ZenColors.muted,
                height: 1.3,
              ),
            ),
            if (activeSummary!.latestSet != null &&
                activeSummary!.latestSet!.hasValues) ...[
              const SizedBox(height: 2),
              Text(
                'Latest set: '
                '${_latestSetText(activeSummary!.latestSet!, vocabulary, locale)}',
                key: ValueKey('shared.latest.$label'),
                textAlign: TextAlign.center,
                style: textTheme.labelSmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.3,
                ),
              ),
            ],
          ],
        ],
      ],
    );
  }

  String _sessionText() {
    if (waiting) return 'Waiting for partner…';
    final value = session;
    if (value == null) return 'No workout open';
    final parts = <String>[vocabulary.sessionKindLabel(value.kind, locale)];
    if (value.totalSets > 0) {
      parts.add('${value.completedSets}/${value.totalSets} sets');
    }
    if (value.durationMin != null) {
      parts.add('${value.durationMin} min');
    }
    return parts.join(' · ');
  }
}
