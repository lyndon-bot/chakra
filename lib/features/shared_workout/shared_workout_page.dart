/// Live two-phone shared workout room over Bluetooth Classic.
///
/// Each phone keeps its own local workout log; the room mirrors only the
/// current monkey stage and a minimal live workout summary, plus short cheers.
/// No profile text, raw logs, accounts, or internet connection are involved.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
import '../workout/workout_session_page.dart';
import '../workout/workout_vocabulary.dart';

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

  late final SharedWorkoutTransport _transport;
  late final LocalDate _today;
  late final StreamSubscription<SharedWorkoutLinkState> _linkSub;
  late final StreamSubscription<SharedWorkoutPresence> _presenceSub;
  late final StreamSubscription<SharedWorkoutCheer> _cheerSub;
  late final StreamSubscription<List<WorkoutSession>> _sessionsSub;
  late final StreamSubscription<AvatarDerivedState?>? _avatarSub;
  StreamSubscription<WorkoutSessionDetail?>? _detailSub;

  SharedWorkoutLinkState _link = SharedWorkoutLinkState.idle;
  SharedWorkoutPresence? _remote;
  SharedWorkoutSessionSummary? _localSession;
  int? _localSessionId;
  int _monkeyStage = 1;
  String? _error;
  String? _adapterName;
  List<SharedWorkoutDevice> _devices = const [];
  bool _joinMode = false;
  bool _loadingDevices = false;
  bool _hadConnection = false;
  String? _partnerCheer;
  int _cheerNonce = 0;

  @override
  void initState() {
    super.initState();
    _transport = widget.transport ?? BluetoothSharedWorkoutTransport();
    _today = widget.localDayService.localDateAt(
      widget.localDayService.nowUtc(),
    );
    _linkSub = _transport.linkStates.listen(_handleLinkState);
    _presenceSub = _transport.presence.listen((presence) {
      if (mounted) setState(() => _remote = presence);
    });
    _cheerSub = _transport.cheers.listen((cheer) {
      if (!mounted) return;
      setState(() {
        _partnerCheer = cheer.message;
        _cheerNonce++;
      });
    });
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
    _sessionsSub.cancel();
    _avatarSub?.cancel();
    _detailSub?.cancel();
    unawaited(_transport.dispose());
    super.dispose();
  }

  void _handleLinkState(SharedWorkoutLinkState state) {
    if (!mounted) return;
    setState(() {
      _link = state;
      if (state == SharedWorkoutLinkState.connected) {
        _hadConnection = true;
        _error = null;
      }
      if (state == SharedWorkoutLinkState.disconnected) {
        _remote = null;
        _partnerCheer = null;
        if (_hadConnection) {
          _error = 'The shared workout connection ended.';
        }
        _hadConnection = false;
        _joinMode = false;
        _devices = const [];
      }
    });
    if (state == SharedWorkoutLinkState.connected) {
      _sendLocalPresence();
    }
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
    _localSession = next;
    setState(() {});
    _sendLocalPresence();
  }

  void _sendLocalPresence() {
    if (_link != SharedWorkoutLinkState.connected) return;
    final presence = SharedWorkoutPresence(
      monkeyStage: _monkeyStage,
      session: _localSession,
      sentAtUtc: widget.localDayService.nowUtc().toUtc(),
    );
    unawaited(_transport.sendPresence(presence).catchError((_) {}));
  }

  Future<void> _startHost() async {
    setState(() {
      _error = null;
      _joinMode = false;
    });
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
    setState(() => _error = null);
    try {
      await _transport.join(device);
    } catch (error) {
      if (mounted) setState(() => _error = _errorMessage(error));
    }
  }

  Future<void> _leaveRoom() async {
    await _transport.disconnect();
    if (!mounted) return;
    setState(() {
      _link = SharedWorkoutLinkState.idle;
      _remote = null;
      _partnerCheer = null;
      _error = null;
      _joinMode = false;
      _devices = const [];
      _hadConnection = false;
    });
  }

  Future<void> _sendCheer(String message) async {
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
          ? _buildRoom(context)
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
                'Each phone keeps its own local workout log. The room mirrors '
                'your monkey, your current workout summary, and short cheers.',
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
              FilledButton.icon(
                key: const ValueKey('shared.host'),
                onPressed: _startHost,
                icon: const Icon(Icons.wifi_tethering),
                label: const Text('Start a room'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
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
                  TextButton(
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
              const SizedBox(height: 12),
              TextButton(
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

  Widget _buildRoom(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final remote = _remote;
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
            TextButton(
              key: const ValueKey('shared.disconnect'),
              onPressed: _leaveRoom,
              child: const Text('Disconnect'),
            ),
          ],
        ),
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
                  waiting: remote == null,
                ),
              ),
            ],
          ),
        ),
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
              FilledButton.icon(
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
                TextButton(
                  key: const ValueKey('shared.workout.new'),
                  onPressed: () => _openWorkout(newSession: true),
                  child: const Text('Start a new local workout'),
                ),
              const SizedBox(height: 4),
              Text(
                'Your partner sees only your monkey stage, workout kind, '
                'sets, and duration. Notes and raw logs stay on this phone.',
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
}

class _RoomParticipant extends StatelessWidget {
  const _RoomParticipant({
    required this.label,
    required this.stage,
    required this.session,
    required this.vocabulary,
    required this.locale,
    this.waiting = false,
  });

  final String label;
  final int stage;
  final SharedWorkoutSessionSummary? session;
  final WorkoutVocabulary vocabulary;
  final String locale;
  final bool waiting;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final stageInfo = avatarStageInfoFor(stage);
    final summary = _sessionText();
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
          child: SvgPicture.asset(
            stageInfo.asset,
            key: ValueKey('shared.monkey.$label.$stage'),
            width: 128,
            height: 162,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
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
