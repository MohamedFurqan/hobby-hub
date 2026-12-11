import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/data/auth/auth_repository.dart';
import 'package:hobby_hub/domain/auth/auth_result.dart';
import 'package:hobby_hub/presentation/auth/login_screen.dart';
import 'package:hobby_hub/presentation/auth/register_screen.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_providers.g.dart';

/// Adapter to convert Riverpod StreamProvider into GoRouter-compatible Listenable.
/// GoRouter requires a Listenable for refreshListenable; this bridges the gap.
class GoRouterRefreshStream extends ChangeNotifier {
  late final ProviderSubscription _sub;

  GoRouterRefreshStream(Ref ref) {
    _sub = ref.listen(authStateProvider, (_, __) => notifyListeners());
  }

  @override
  void dispose() {
    _sub.close();
    super.dispose();
  }
}

/// Provides the AuthRepository instance.
@riverpod
AuthRepository authRepository(Ref ref) {
  return AuthRepository();
}

/// Reactive stream of authentication state.
@riverpod
Stream<User?> authState(Ref ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.authStateChanges;
}

/// Manages login operation state and execution.
@riverpod
class LoginNotifier extends _$LoginNotifier {
  @override
  AsyncValue<AuthResult> build() => const AsyncData(AuthSuccess());

  Future<void> login({required String email, required String password}) async {
    state = const AsyncLoading();
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.login(email: email, password: password);
    state = AsyncData(result);
  }
}

/// Manages registration operation state and execution.
@riverpod
class RegisterNotifier extends _$RegisterNotifier {
  @override
  AsyncValue<AuthResult> build() => const AsyncData(AuthSuccess());

  Future<void> register({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.register(email: email, password: password);
    state = AsyncData(result);
  }
}

/// Manages logout operation.
@riverpod
class LogoutNotifier extends _$LogoutNotifier {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> logout() async {
    state = const AsyncLoading();
    final repository = ref.read(authRepositoryProvider);
    await repository.logout();
    state = const AsyncData(null);
  }
}

/// Provides the application router with auth-aware redirects.
@riverpod
GoRouter appRouter(Ref ref) {
  // Create refresh listenable that triggers redirect re-evaluation on auth change
  final refreshStream = GoRouterRefreshStream(ref);

  // Keep reference alive for router lifetime
  ref.onDispose(() => refreshStream.dispose());

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: refreshStream,
    redirect: (context, state) {
      final authAsync = ref.read(authStateProvider);
      final isLoggedIn = authAsync.valueOrNull != null;
      final isAuthRoute =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      if (!isLoggedIn && !isAuthRoute) return '/login';
      if (isLoggedIn && isAuthRoute) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const _TemporaryHomeScreen(),
      ),
    ],
  );
}

/// Temporary authenticated placeholder until Module 09 dashboard.
class _TemporaryHomeScreen extends ConsumerWidget {
  const _TemporaryHomeScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HobbyHub'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: () async {
              await ref.read(logoutNotifierProvider.notifier).logout();
            },
          ),
        ],
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 80, color: Colors.green),
            SizedBox(height: 16),
            Text('Authenticated Successfully', style: TextStyle(fontSize: 20)),
            SizedBox(height: 8),
            Text(
              'Dashboard coming in Module 09',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
