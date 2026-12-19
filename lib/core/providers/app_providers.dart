import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/core/providers/auth_providers.dart';
import 'package:hobby_hub/presentation/auth/login_screen.dart';
import 'package:hobby_hub/presentation/auth/register_screen.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:hobby_hub/presentation/user/create_profile_screen.dart';
import 'package:hobby_hub/presentation/user/view_profile_screen.dart';
import 'package:hobby_hub/presentation/user/edit_profile_screen.dart';
import 'package:hobby_hub/core/providers/user_providers.dart';

part 'app_providers.g.dart';

@riverpod
GoRouter appRouter(Ref ref) {
  final refreshStream = GoRouterRefreshStream(ref);
  ref.onDispose(() => refreshStream.dispose());

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: refreshStream,
    redirect: (context, state) async {
      final authAsync = ref.read(authStateProvider);
      final isLoggedIn = authAsync.valueOrNull != null;
      final currentPath = state.matchedLocation;

      // Define route categories
      final isAuthRoute = currentPath == '/login' || currentPath == '/register';
      final isProfileCreationRoute = currentPath == '/create-profile';
      final isProtectedRoute = !isAuthRoute && !isProfileCreationRoute;

      // 1. Unauthenticated users → login (unless already on auth route)
      if (!isLoggedIn) {
        return isAuthRoute ? null : '/login';
      }

      // 2. Authenticated users on auth routes → redirect based on profile status
      if (isAuthRoute) {
        final hasProfile = await ref.read(hasProfileProvider.future);
        return hasProfile ? '/view-profile' : '/create-profile';
      }

      // 3. Authenticated users on profile creation route
      if (isProfileCreationRoute) {
        // If they already have a profile, redirect away from creation
        final hasProfile = await ref.read(hasProfileProvider.future);
        return hasProfile ? '/view-profile' : null;
      }

      // 4. All other protected routes are accessible to authenticated users
      // (Future modules will add skill/session/dashboard routes here)
      return null;
    },
    routes: [
      // Authentication routes
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // Profile routes
      GoRoute(
        path: '/create-profile',
        builder: (context, state) => const CreateProfileScreen(),
      ),
      GoRoute(
        path: '/view-profile',
        builder: (context, state) => const ViewProfileScreen(),
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (context, state) => const EditProfileScreen(),
      ),
    ],
  );
}
