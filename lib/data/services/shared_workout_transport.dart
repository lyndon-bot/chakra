/// Bluetooth Classic transport abstraction for the shared workout room.
///
/// The production implementation wraps `flutter_classic_bluetooth`; tests can
/// inject a fake transport without Bluetooth hardware. Only paired phones are
/// used. Hosting and the paired list need connect; opening the guest RFCOMM
/// socket also needs the scan grant because the plugin cancels discovery before
/// connecting (never-for-location on Android 12+; Android 30 and below maps
/// that grant to the plugin's capped legacy location declarations).
library;

import 'dart:async';

import 'package:flutter_classic_bluetooth/flutter_classic_bluetooth.dart';

import '../../domain/shared_workout/shared_workout_protocol.dart';

/// A paired Bluetooth phone that can be invited.
final class SharedWorkoutDevice {
  /// Creates a paired device descriptor.
  const SharedWorkoutDevice({required this.address, required this.name});

  /// Bluetooth MAC address.
  final String address;

  /// Friendly display name.
  final String name;
}

/// Lifecycle state of the local shared-workout link.
enum SharedWorkoutLinkState {
  idle,
  waiting,
  connecting,
  connected,
  disconnected,
}

/// Transport contract for a two-phone shared workout room.
abstract interface class SharedWorkoutTransport {
  /// Link state updates.
  Stream<SharedWorkoutLinkState> get linkStates;

  /// Remote presence updates.
  Stream<SharedWorkoutPresence> get presence;

  /// Remote cheers.
  Stream<SharedWorkoutCheer> get cheers;

  /// Local adapter name, when the platform exposes it.
  Future<String?> localAdapterName();

  /// Lists already-paired phones. Phones must be paired in Android settings
  /// first; this app does not scan for nearby unpaired devices.
  Future<List<SharedWorkoutDevice>> pairedDevices();

  /// Starts listening as the room host.
  Future<void> startHost();

  /// Connects to a paired host phone.
  Future<void> join(SharedWorkoutDevice device);

  /// Sends a presence update.
  Future<void> sendPresence(SharedWorkoutPresence presence);

  /// Sends a cheer to the partner.
  Future<void> sendCheer(SharedWorkoutCheer cheer);

  /// Closes the active room connection.
  Future<void> disconnect();

  /// Releases transport resources.
  Future<void> dispose();
}

/// Production Bluetooth Classic transport.
final class BluetoothSharedWorkoutTransport implements SharedWorkoutTransport {
  BluetoothSharedWorkoutTransport();

  final FlutterClassicBluetooth _bluetooth = FlutterClassicBluetooth();
  final _links = StreamController<SharedWorkoutLinkState>.broadcast();
  final _presence = StreamController<SharedWorkoutPresence>.broadcast();
  final _cheers = StreamController<SharedWorkoutCheer>.broadcast();

  BtcServerSocket? _server;
  BtcConnection? _connection;
  StreamSubscription<BtcConnection>? _serverSubscription;
  StreamSubscription<String>? _inputSubscription;
  StreamSubscription<BtcConnectionState>? _connectionStateSubscription;
  SharedWorkoutLinkState _state = SharedWorkoutLinkState.idle;
  bool _disposed = false;

  @override
  Stream<SharedWorkoutLinkState> get linkStates => _links.stream;

  @override
  Stream<SharedWorkoutPresence> get presence => _presence.stream;

  @override
  Stream<SharedWorkoutCheer> get cheers => _cheers.stream;

  void _emitState(SharedWorkoutLinkState state) {
    _state = state;
    if (!_links.isClosed) _links.add(state);
  }

  Future<void> _prepare({bool needsScan = false}) async {
    final capabilities = await _bluetooth.getPlatformCapabilities();
    if (!capabilities.canCreateServer || !capabilities.canGetPairedDevices) {
      throw StateError(
        'Bluetooth Classic shared workouts are not supported on this device.',
      );
    }
    // RFCOMM service resolution on the client side calls Android's
    // cancelDiscovery() before opening the socket. On API 31+ that requires
    // the Bluetooth-scan grant; on API 30 and below Android maps it to the
    // legacy scan/location grant. Hosting and pairing-list reads only need
    // connect.
    final needed = <BtcPermission>{
      BtcPermission.connect,
      if (needsScan) BtcPermission.scan,
    };
    var status = await _bluetooth.checkPermissions(permissions: needed);
    if (status != BtcPermissionStatus.granted &&
        status != BtcPermissionStatus.notRequired) {
      status = await _bluetooth.requestPermissions(permissions: needed);
    }
    if (status != BtcPermissionStatus.granted &&
        status != BtcPermissionStatus.notRequired) {
      throw StateError(
        needsScan
            ? 'Bluetooth nearby-device permission is needed to connect to a '
                  'paired phone.'
            : 'Bluetooth permission is needed to connect to a paired phone.',
      );
    }
    if (!await _bluetooth.isEnabled()) {
      final enabled = await _bluetooth.enableBluetooth();
      if (!enabled) {
        throw StateError('Turn on Bluetooth to start a shared workout.');
      }
    }
  }

  @override
  Future<String?> localAdapterName() async {
    await _prepare();
    return _bluetooth.getAdapterName();
  }

  @override
  Future<List<SharedWorkoutDevice>> pairedDevices() async {
    await _prepare();
    final devices = await _bluetooth.getPairedDevices();
    final result = <SharedWorkoutDevice>[];
    for (final device in devices) {
      if (device.type == BtcDeviceType.le) continue;
      result.add(
        SharedWorkoutDevice(address: device.address, name: device.displayName),
      );
    }
    result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return result;
  }

  @override
  Future<void> startHost() async {
    await _prepare();
    await disconnect(emitState: false);
    _emitState(SharedWorkoutLinkState.waiting);
    try {
      final server = await _bluetooth.startServer(
        serviceName: 'Zen Monkey Shared Workout',
        uuid: sharedWorkoutServiceUuid,
        secure: true,
      );
      _server = server;
      _serverSubscription = server.connections.listen(
        _attachConnection,
        onError: (_) => _handleConnectionDrop(),
      );
    } catch (_) {
      _emitState(SharedWorkoutLinkState.disconnected);
      rethrow;
    }
  }

  @override
  Future<void> join(SharedWorkoutDevice device) async {
    await _prepare(needsScan: true);
    await disconnect(emitState: false);
    _emitState(SharedWorkoutLinkState.connecting);
    try {
      final connection = await _bluetooth.connect(
        address: device.address,
        uuid: sharedWorkoutServiceUuid,
        secure: true,
      );
      _attachConnection(connection);
    } catch (_) {
      _emitState(SharedWorkoutLinkState.disconnected);
      rethrow;
    }
  }

  void _attachConnection(BtcConnection connection) {
    if (_disposed) return;
    _connection = connection;
    _serverSubscription?.cancel();
    _serverSubscription = null;
    final server = _server;
    _server = null;
    if (server != null) {
      unawaited(server.close().catchError((_) {}));
    }
    _inputSubscription = connection.input
        .lines(maxLineLength: 32768)
        .listen(_onLine, onError: (_) => _handleConnectionDrop());
    _connectionStateSubscription = connection.stateStream.listen((state) {
      if (state == BtcConnectionState.disconnected) {
        _handleConnectionDrop();
      }
    });
    _emitState(SharedWorkoutLinkState.connected);
  }

  void _onLine(String line) {
    final message = decodeSharedWorkoutMessage(line);
    if (message == null) return;
    switch (message) {
      case SharedWorkoutPresenceMessage():
        if (!_presence.isClosed) _presence.add(message.presence);
      case SharedWorkoutCheerMessage():
        if (!_cheers.isClosed) _cheers.add(message.cheer);
    }
  }

  void _handleConnectionDrop() {
    if (_state == SharedWorkoutLinkState.disconnected) return;
    _emitState(SharedWorkoutLinkState.disconnected);
  }

  @override
  Future<void> sendPresence(SharedWorkoutPresence presence) async {
    final connection = _connection;
    if (connection == null || !connection.isConnected) return;
    await connection.output.writeLine(
      encodeSharedWorkoutPresence(presence),
      newline: '\n',
    );
  }

  @override
  Future<void> sendCheer(SharedWorkoutCheer cheer) async {
    final connection = _connection;
    if (connection == null || !connection.isConnected) return;
    await connection.output.writeLine(
      encodeSharedWorkoutCheer(cheer),
      newline: '\n',
    );
  }

  @override
  Future<void> disconnect({bool emitState = true}) async {
    await _inputSubscription?.cancel();
    _inputSubscription = null;
    await _connectionStateSubscription?.cancel();
    _connectionStateSubscription = null;
    await _serverSubscription?.cancel();
    _serverSubscription = null;
    final server = _server;
    _server = null;
    if (server != null) {
      await server.close().catchError((_) {});
    }
    final connection = _connection;
    _connection = null;
    if (connection != null) {
      try {
        await connection.finish();
      } catch (_) {
        connection.dispose();
      }
    }
    if (emitState) _emitState(SharedWorkoutLinkState.disconnected);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await disconnect(emitState: false);
    await _links.close();
    await _presence.close();
    await _cheers.close();
  }
}
