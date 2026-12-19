import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents the current connection state.
enum ConnectionStatus {
  /// Device has network AND Firebase is reachable.
  online,

  /// Device has network but Firebase is unreachable.
  syncing,

  /// Device has no network connectivity.
  offline,
}

/// Monitors network connectivity and Firebase backend reachability.
/// Provides a unified reactive stream for UI consumption.
class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamController<ConnectionStatus>? _controller;
  Timer? _probeTimer;
  ConnectionStatus _currentStatus = ConnectionStatus.offline;

  /// Reactive stream of connection status changes.
  Stream<ConnectionStatus> get statusStream {
    _controller ??= StreamController<ConnectionStatus>.broadcast(
      onListen: _startMonitoring,
      onCancel: _stopMonitoring,
    );
    return _controller!.stream;
  }

  /// Current connection status snapshot.
  ConnectionStatus get currentStatus => _currentStatus;

  void _startMonitoring() {
    // Initial check
    _checkConnectivity();

    // Periodic probe every 30 seconds
    _probeTimer?.cancel();
    _probeTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkConnectivity();
    });
  }

  void _stopMonitoring() {
    _probeTimer?.cancel();
    _probeTimer = null;
  }

  Future<void> _checkConnectivity() async {
    try {
      // Step 1: Check basic network connectivity via DNS lookup
      final result = await InternetAddress.lookup(
        'google.com',
      ).timeout(const Duration(seconds: 5));

      if (result.isEmpty || result.first.rawAddress.isEmpty) {
        _updateStatus(ConnectionStatus.offline);
        return;
      }

      // Step 2: Network available — probe Firebase reachability
      await _firestore
          .collection('_connectivity_probe')
          .doc('ping')
          .get()
          .timeout(const Duration(seconds: 5));

      _updateStatus(ConnectionStatus.online);
    } on SocketException catch (_) {
      _updateStatus(ConnectionStatus.offline);
    } on TimeoutException catch (_) {
      // Network exists but Firebase/probe timed out
      _updateStatus(ConnectionStatus.syncing);
    } on FirebaseException catch (_) {
      // Firebase responded (even if permission denied) = reachable
      _updateStatus(ConnectionStatus.online);
    } catch (_) {
      // Unknown error — treat as syncing rather than offline
      _updateStatus(ConnectionStatus.syncing);
    }
  }

  void _updateStatus(ConnectionStatus newStatus) {
    if (_currentStatus != newStatus) {
      _currentStatus = newStatus;
      _controller?.add(newStatus);
    }
  }

  /// Manual trigger for immediate recheck (e.g., retry button).
  Future<void> forceRecheck() async {
    await _checkConnectivity();
  }

  /// Cleanup resources. Call on app disposal if needed.
  void dispose() {
    _stopMonitoring();
    _controller?.close();
    _controller = null;
  }
}
