import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/data/auth/auth_repository.dart';
import 'package:hobby_hub/domain/auth/auth_result.dart';
import 'package:hobby_hub/presentation/auth/login_screen.dart';
import 'package:hobby_hub/presentation/auth/register_screen.dart';
import 'package:hobby_hub/presentation/dashboard/home_dashboard_screen.dart';
import 'package:hobby_hub/presentation/discovery/discovery_detail_screen.dart';
import 'package:hobby_hub/presentation/discovery/discovery_screen.dart';
import 'package:hobby_hub/presentation/resource/add_resource_screen.dart';
import 'package:hobby_hub/presentation/resource/resource_detail_screen.dart';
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
import 'package:hobby_hub/presentation/shared/widgets/sync_status_indicator.dart';
import 'package:hobby_hub/presentation/resource/resource_list_screen.dart';
import 'package:hobby_hub/presentation/resource/edit_resource_screen.dart';
import 'dart:async';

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

  /// Logs out the current user after attempting to flush pending Firestore writes.
  Future<void> logout({bool force = false}) async {
    state = const AsyncLoading();

    try {
      if (!force) {
        // Attempt to flush pending writes with timeout
        final firestore = FirebaseFirestore.instance;
        await firestore.terminate().timeout(
          const Duration(seconds: 5),
          onTimeout: () {
            throw TimeoutException('Pending changes could not be synced.');
          },
        );
      }

      // Sign out after successful flush or forced logout
      await ref.read(authRepositoryProvider).logout();
      state = const AsyncData(null);
    } on TimeoutException catch (_) {
      // Flush timed out - return error state so UI can show warning dialog
      state = const AsyncError(
        'Some changes may not have been saved. Log out anyway?',
        StackTrace.empty,
      );
    } on FirebaseException catch (e) {
      // Firestore error during flush
      state = AsyncError(
        'Sync failed: ${e.message}. Log out anyway?',
        StackTrace.empty,
      );
    } catch (e) {
      // Unexpected error
      state = AsyncError('Logout error: $e', StackTrace.empty);
    }
  }

  /// Force logout without waiting for pending writes.
  Future<void> forceLogout() async {
    await logout(force: true);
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
      final path = state.matchedLocation;
      final isAuthRoute = path == '/login' || path == '/register';

      if (isAuthRoute) {
        final hasProfile = await ref.read(hasProfileProvider.future);
        return hasProfile ? '/home' : '/create-profile';
      }

      if (path == '/create-profile') {
        final hasProfile = await ref.read(hasProfileProvider.future);
        return hasProfile ? '/home' : null;
      }

      return null; // All other routes accessible to authenticated users
    },
    routes: [
      // Auth routes (no shell, no sync indicator)
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),

      // Create-profile (outside shell — onboarding step before tabs exist)
      GoRoute(
        path: '/create-profile',
        builder: (_, __) => const _AuthenticatedScaffold(
          title: 'Create Profile',
          child: CreateProfileScreen(),
        ),
      ),

      // Main tabs wrapped in bottom navigation shell
      ShellRoute(
        builder: (context, state, child) => _MainShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, __) => const _AuthenticatedScaffold(
              title: 'HobbyHub',
              child: HomeDashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/view-profile',
            builder: (_, __) => const _AuthenticatedScaffold(
              title: 'My Profile',
              child: ViewProfileScreen(),
            ),
          ),
          GoRoute(
            path: '/edit-profile',
            builder: (_, __) => const _AuthenticatedScaffold(
              title: 'Edit Profile',
              child: EditProfileScreen(),
            ),
          ),
          GoRoute(
            path: '/discovery',
            builder: (_, __) => const _AuthenticatedScaffold(
              title: 'Discover Skills',
              child: DiscoveryScreen(),
            ),
          ),
          GoRoute(
            path: '/skills',
            builder: (context, state) => _AuthenticatedScaffold(
              title: 'My Skills',
              floatingActionButton: FloatingActionButton.extended(
                onPressed: () => context.push('/skills/add'),
                icon: const Icon(Icons.add),
                label: const Text('Add Skill'),
              ),
              child: const SkillListScreen(),
            ),
          ),
          GoRoute(
            path: '/sessions',
            builder: (context, state) => _AuthenticatedScaffold(
              title: 'Session History',
              floatingActionButton: FloatingActionButton.extended(
                onPressed: () => context.push('/sessions/add'),
                icon: const Icon(Icons.add),
                label: const Text('Log Session'),
              ),
              child: const SessionHistoryScreen(),
            ),
          ),
        ],
      ),

      // Detail / add / edit routes (outside shell — full-screen, no bottom nav)
      GoRoute(
        path:
            '/edit-profile', // ← if you had this inside the shell, remove from shell and keep here
        // NOTE: see warning below
        builder: (_, __) => const _AuthenticatedScaffold(
          title: 'Edit Profile',
          child: EditProfileScreen(),
        ),
      ),
      GoRoute(
        path: '/discovery/:userId/:skillId',
        builder: (_, state) => _AuthenticatedScaffold(
          title: 'Skill Details',
          child: DiscoveryDetailScreen(
            userId: state.pathParameters['userId']!,
            skillId: state.pathParameters['skillId']!,
          ),
        ),
      ),
      GoRoute(
        path: '/skills/add',
        builder: (_, __) => const _AuthenticatedScaffold(
          title: 'Add Skill',
          child: AddSkillScreen(),
        ),
      ),
      GoRoute(
        path: '/skills/:id',
        builder: (_, state) => _AuthenticatedScaffold(
          title: 'Skill Details',
          child: SkillDetailScreen(skillId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/skills/:id/edit',
        builder: (_, state) => _AuthenticatedScaffold(
          title: 'Edit Skill',
          child: EditSkillScreen(skillId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/sessions/add',
        builder: (_, __) => const _AuthenticatedScaffold(
          title: 'Log Session',
          child: AddSessionScreen(),
        ),
      ),
      GoRoute(
        path: '/sessions/:id',
        builder: (_, state) => _AuthenticatedScaffold(
          title: 'Session Details',
          child: SessionDetailScreen(sessionId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/sessions/:id/edit',
        builder: (_, state) => _AuthenticatedScaffold(
          title: 'Edit Session',
          child: EditSessionScreen(sessionId: state.pathParameters['id']!),
        ),
      ),
      // Resource routes (from Module 08 — keep as-is, outside the shell)
      GoRoute(
        path: '/resources',
        builder: (context, state) => _AuthenticatedScaffold(
          title: 'My Resources',
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => context.push('/resources/add'),
            icon: const Icon(Icons.add),
            label: const Text('Add Resource'),
          ),
          child: const ResourceListScreen(),
        ),
      ),
      GoRoute(
        path: '/resources/add',
        builder: (_, __) => const _AuthenticatedScaffold(
          title: 'Add Resource',
          child: AddResourceScreen(),
        ),
      ),
      GoRoute(
        path: '/resources/:id',
        builder: (_, state) => _AuthenticatedScaffold(
          title: 'Resource Details',
          child: ResourceDetailScreen(resourceId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/resources/:id/edit',
        builder: (_, state) => _AuthenticatedScaffold(
          title: 'Edit Resource',
          child: EditResourceScreen(resourceId: state.pathParameters['id']!),
        ),
      ),
    ],
  );
}

/// Wraps authenticated screens with common AppBar containing sync indicator.
class _AuthenticatedScaffold extends StatelessWidget {
  final Widget child;
  final String title;
  final Widget? floatingActionButton;

  const _AuthenticatedScaffold({
    required this.child,
    required this.title,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: const [SyncStatusIndicator()],
      ),
      floatingActionButton: floatingActionButton,
      body: child, // No SafeArea wrapper - screens handle their own
    );
  }
}

/// Bottom navigation shell for the main app tabs.
/// Returns a Scaffold with only a NavigationBar — no AppBar.
/// The AppBar comes from the inner _AuthenticatedScaffold per route,
/// preserving the Module 07 "no double AppBar" fix.
class _MainShell extends StatelessWidget {
  final Widget child;

  const _MainShell({required this.child});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;

    int index;
    if (location.startsWith('/skills')) {
      index = 1;
    } else if (location.startsWith('/sessions')) {
      index = 2;
    } else if (location.startsWith('/discovery')) {
      index = 3;
    } else if (location.startsWith('/view-profile') ||
        location.startsWith('/edit-profile')) {
      index = 4;
    } else {
      index = 0; // /home
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) {
          switch (i) {
            case 0:
              context.go('/home');
              break;
            case 1:
              context.go('/skills');
              break;
            case 2:
              context.go('/sessions');
              break;
            case 3:
              context.go('/discovery');
              break;
            case 4:
              context.go('/view-profile');
              break;
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.psychology_outlined),
            selectedIcon: Icon(Icons.psychology),
            label: 'Skills',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'Sessions',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
