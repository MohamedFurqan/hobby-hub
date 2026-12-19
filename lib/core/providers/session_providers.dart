import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hobby_hub/data/session/session_repository.dart';
import 'package:hobby_hub/domain/session/session_model.dart';
import 'package:hobby_hub/domain/session/session_result.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'session_providers.g.dart';

/// Provides the SessionRepository instance.
@riverpod
SessionRepository sessionRepository(Ref ref) => SessionRepository();

/// Real-time stream of current user's sessions.
/// Auto-updates when sessions are created/updated/deleted.
@riverpod
Stream<List<SessionModel>> sessionList(Ref ref) {
  final repository = ref.watch(sessionRepositoryProvider);
  return repository.watchSessions();
}

/// Fetches a single session by ID for detail/edit screens.
@riverpod
Future<SessionResult> sessionDetail(Ref ref, String sessionId) async {
  final repository = ref.watch(sessionRepositoryProvider);
  return await repository.getSession(sessionId);
}

/// Manages session creation operation state and execution.
@riverpod
class CreateSessionNotifier extends _$CreateSessionNotifier {
  @override
  AsyncValue<SessionResult> build() => const AsyncData(SessionSuccess());

  Future<void> create(SessionModel session) async {
    state = const AsyncLoading();
    final repository = ref.read(sessionRepositoryProvider);
    final result = await repository.createSession(session);
    state = AsyncData(result);
    // Stream auto-updates list; no manual invalidation needed
  }
}

/// Manages session update operation state and execution.
@riverpod
class UpdateSessionNotifier extends _$UpdateSessionNotifier {
  @override
  AsyncValue<SessionResult> build() => const AsyncData(SessionSuccess());

  Future<void> update(String sessionId, SessionModel session) async {
    state = const AsyncLoading();
    final repository = ref.read(sessionRepositoryProvider);
    final result = await repository.updateSession(sessionId, session);
    state = AsyncData(result);
    // Invalidate detail cache for this session so edit screen refreshes
    ref.invalidate(sessionDetailProvider(sessionId));
  }
}

/// Manages session deletion operation state and execution.
@riverpod
class DeleteSessionNotifier extends _$DeleteSessionNotifier {
  @override
  AsyncValue<SessionResult> build() => const AsyncData(SessionSuccess());

  Future<SessionResult> delete(String sessionId) async {
    state = const AsyncLoading();
    final repository = ref.read(sessionRepositoryProvider);
    final result = await repository.deleteSession(sessionId);
    state = AsyncData(result);
    // Stream auto-updates list; invalidate detail cache
    ref.invalidate(sessionDetailProvider(sessionId));
    return result;
  }
}

/// Picks and compresses session image using existing repository pipeline.
@riverpod
class SessionImagePickerNotifier extends _$SessionImagePickerNotifier {
  @override
  AsyncValue<String?> build() => const AsyncData(null);

  Future<void> pickImage() async {
    state = const AsyncLoading();
    try {
      final repository = ref.read(sessionRepositoryProvider);
      final base64 = await repository.pickSessionImage();
      state = AsyncData(base64);
    } catch (e) {
      state = AsyncError(e, StackTrace.current);
    }
  }

  void clear() {
    state = const AsyncData(null);
  }
}
