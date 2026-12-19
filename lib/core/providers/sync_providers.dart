import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hobby_hub/data/connectivity/connectivity_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sync_providers.g.dart';

/// Exposes live connection status as a reactive stream.
/// Automatically subscribes when watched and unsubscribes when disposed.
@riverpod
Stream<ConnectionStatus> syncStatus(Ref ref) {
  final service = ConnectivityService();
  return service.statusStream;
}

/// Convenience boolean for quick offline checks in UI conditionals.
/// Returns true when device has no network OR backend is unreachable.
@riverpod
bool isOffline(Ref ref) {
  final statusAsync = ref.watch(syncStatusProvider);
  return statusAsync.valueOrNull != ConnectionStatus.online;
}

/// Manages manual sync retry operations.
@riverpod
class SyncRetryNotifier extends _$SyncRetryNotifier {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Triggers an immediate connectivity recheck.
  /// Useful for retry buttons when automatic detection hasn't caught recovery.
  Future<void> retry() async {
    state = const AsyncLoading();
    try {
      await ConnectivityService().forceRecheck();
      state = const AsyncData(null);
    } catch (e) {
      state = AsyncError(e, StackTrace.current);
    }
  }
}
