import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/data/auth/auth_repository.dart';
import 'package:hobby_hub/domain/auth/auth_result.dart';
import 'package:hobby_hub/presentation/auth/login_screen.dart';
import 'package:hobby_hub/presentation/auth/register_screen.dart';
import 'package:hobby_hub/presentation/discovery/discovery_detail_screen.dart';
import 'package:hobby_hub/presentation/discovery/discovery_screen.dart';
import 'package:hobby_hub/presentation/session/add_session_screen.dart';
import 'package:hobby_hub/presentation/session/edit_session_screen.dart';
import 'package:hobby_hub/presentation/session/session_detail_screen.dart';
import 'package:hobby_hub/presentation/session/session_history_screen.dart';
import 'package:hobby_hub/presentation/user/create_profile_screen.dart';
import 'package:hobby_hub/presentation/user/view_profile_screen.dart';
import 'package:hobby_hub/presentation/user/edit_profile_screen.dart';
import 'package:hobby_hub/core/providers/user_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:hobby_hub/presentation/skill/skill_list_screen.dart';
import 'package:hobby_hub/presentation/skill/add_skill_screen.dart';
import 'package:hobby_hub/presentation/skill/skill_detail_screen.dart';
import 'package:hobby_hub/presentation/skill/edit_skill_screen.dart';

part 'auth_providers.g.dart';

/// Adapter to convert Riverpod StreamProvider into GoRouter-compatible Listenable.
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

@riverpod
AuthRepository authRepository(Ref ref) => AuthRepository();

@riverpod
Stream<User?> authState(Ref ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.authStateChanges;
}

@riverpod
class LoginNotifier extends _$LoginNotifier {
  @override
  AsyncValue<AuthResult> build() => const AsyncData(AuthSuccess());

  Future<void> login({required String email, required String password}) async {
    state = const AsyncLoading();
    final result = await ref
        .read(authRepositoryProvider)
        .login(email: email, password: password);
    state = AsyncData(result);
  }
}

@riverpod
class RegisterNotifier extends _$RegisterNotifier {
  @override
  AsyncValue<AuthResult> build() => const AsyncData(AuthSuccess());

  Future<void> register({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    final result = await ref
        .read(authRepositoryProvider)
        .register(email: email, password: password);
    state = AsyncData(result);
  }
}

@riverpod
class LogoutNotifier extends _$LogoutNotifier {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> logout() async {
    state = const AsyncLoading();
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
  }
}

/// Application router with auth-aware and profile-aware redirects.
@riverpod
GoRouter appRouter(Ref ref) {
  final refreshStream = GoRouterRefreshStream(ref);
  ref.onDispose(() => refreshStream.dispose());

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: refreshStream,
    redirect: (context, state) async {
      final isLoggedIn = ref.read(authStateProvider).valueOrNull != null;
      final path = state.matchedLocation;
      final isAuthRoute = path == '/login' || path == '/register';

      if (!isLoggedIn) return isAuthRoute ? null : '/login';

      if (isAuthRoute) {
        final hasProfile = await ref.read(hasProfileProvider.future);
        return hasProfile ? '/view-profile' : '/create-profile';
      }

      if (path == '/create-profile') {
        final hasProfile = await ref.read(hasProfileProvider.future);
        return hasProfile ? '/view-profile' : null;
      }

      return null; // All other routes accessible to authenticated users
    },
    routes: [
      // Authentication routes
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),

      // Profile routes
      GoRoute(
        path: '/create-profile',
        builder: (_, __) => const CreateProfileScreen(),
      ),
      GoRoute(
        path: '/view-profile',
        builder: (_, __) => const ViewProfileScreen(),
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (_, __) => const EditProfileScreen(),
      ),

      GoRoute(path: '/discovery', builder: (_, __) => const DiscoveryScreen()),

      // Skill routes
      GoRoute(path: '/skills', builder: (_, __) => const SkillListScreen()),
      GoRoute(path: '/skills/add', builder: (_, __) => const AddSkillScreen()),
      GoRoute(
        path: '/skills/:id',
        builder: (_, state) =>
            SkillDetailScreen(skillId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/skills/:id/edit',
        builder: (_, state) =>
            EditSkillScreen(skillId: state.pathParameters['id']!),
      ),

      // Session routes
      GoRoute(
        path: '/sessions',
        builder: (_, __) => const SessionHistoryScreen(),
      ),
      GoRoute(
        path: '/sessions/add',
        builder: (_, __) => const AddSessionScreen(),
      ),
      GoRoute(
        path: '/sessions/:id',
        builder: (_, state) =>
            SessionDetailScreen(sessionId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/sessions/:id/edit',
        builder: (_, state) =>
            EditSessionScreen(sessionId: state.pathParameters['id']!),
      ),

      GoRoute(
        path: '/discovery/:userId/:skillId',
        builder: (_, state) => DiscoveryDetailScreen(
          userId: state.pathParameters['userId']!,
          skillId: state.pathParameters['skillId']!,
        ),
      ),
      GoRoute(
        path: '/sessions',
        builder: (_, __) => const SessionHistoryScreen(),
      ),
    ],
  );
}
