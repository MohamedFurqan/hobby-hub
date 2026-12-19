import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/core/providers/auth_providers.dart';
import 'package:hobby_hub/core/providers/user_providers.dart';
import 'package:hobby_hub/domain/user/profile_result.dart';

class ViewProfileScreen extends ConsumerStatefulWidget {
  const ViewProfileScreen({super.key});

  @override
  ConsumerState<ViewProfileScreen> createState() => _ViewProfileScreenState();
}

class _ViewProfileScreenState extends ConsumerState<ViewProfileScreen> {
  Future<void> _handleLogout() async {
    // Trigger logout (will attempt flush first)
    await ref.read(logoutNotifierProvider.notifier).logout();

    // Check result
    final logoutState = ref.read(logoutNotifierProvider);

    if (logoutState.hasError) {
      // Show confirmation dialog for force logout
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Unsaved Changes'),
          content: Text(logoutState.error.toString()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(ctx).colorScheme.error,
              ),
              child: const Text('Log Out Anyway'),
            ),
          ],
        ),
      );

      if (confirmed == true && mounted) {
        await ref.read(logoutNotifierProvider.notifier).forceLogout();
      } else {
        // User cancelled - reset error state
        ref.invalidate(logoutNotifierProvider);
      }
    }
    // On success, router redirect handles navigation to /login automatically
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(userProfileProvider);
    final email = FirebaseAuth.instance.currentUser?.email ?? '';

    return SafeArea(
      child: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'Failed to load profile',
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => ref.invalidate(userProfileProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (result) {
          if (result is ProfileFailure) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.person_off_outlined,
                      size: 64,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 16),
                    Text(result.message, textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }

          final user = (result as ProfileSuccess).user;
          if (user == null) {
            return const Center(child: Text('No profile data available'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildAvatar(context, user.photoUrl, user.displayName),
                const SizedBox(height: 16),
                Text(
                  user.displayName,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                if (user.bio != null && user.bio!.isNotEmpty) ...[
                  _buildSectionTitle(context, 'About'),
                  const SizedBox(height: 8),
                  Text(
                    user.bio!,
                    style: Theme.of(context).textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                ],
                if (user.location != null && user.location!.isNotEmpty) ...[
                  _buildSectionTitle(context, 'Location'),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        user.location!,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
                if (user.createdAt != null) ...[
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    'Member since ${_formatDate(user.createdAt!)}',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                  ),
                ],
                // Discovery entry point
                const SizedBox(height: 32),
                OutlinedButton.icon(
                  onPressed: () => context.go('/discovery'),
                  icon: const Icon(Icons.explore_outlined),
                  label: const Text('Discover Skills'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                // Resources entry point
                OutlinedButton.icon(
                  onPressed: () => context.go('/resources'),
                  icon: const Icon(Icons.library_books_outlined),
                  label: const Text('My Resources'),
                ),

                // In ViewProfileScreen build, after the "My Resources" button:
                const SizedBox(height: 16),
                // Skills entry point (interim until Module 09 navigation shell)
                OutlinedButton.icon(
                  onPressed: () => context.go('/skills'),
                  icon: const Icon(Icons.psychology_outlined),
                  label: const Text('My Skills'),
                ),
                const SizedBox(height: 16),
                // Sessions entry point (interim until Module 09 navigation shell)
                OutlinedButton.icon(
                  onPressed: () => context.go('/sessions'),
                  icon: const Icon(Icons.event_note_outlined),
                  label: const Text('Session History'),
                ),

                const SizedBox(height: 16),
                // Edit Profile button
                OutlinedButton.icon(
                  onPressed: () => context.go('/edit-profile'),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit Profile'),
                ),
                const SizedBox(height: 16),
                // Logout button
                OutlinedButton.icon(
                  onPressed: _handleLogout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Log Out'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAvatar(
    BuildContext context,
    String? photoBase64,
    String displayName,
  ) {
    if (photoBase64 != null && photoBase64.isNotEmpty) {
      try {
        final bytes = base64Decode(photoBase64.split(',').last);
        return CircleAvatar(radius: 60, backgroundImage: MemoryImage(bytes));
      } catch (_) {
        // Fall through to default avatar on decode failure
      }
    }

    final initials = displayName.length >= 2
        ? '${displayName[0]}${displayName.split(' ').length > 1 ? displayName.split(' ').last[0] : ''}'
        : displayName.isNotEmpty
        ? displayName[0]
        : '?';

    return CircleAvatar(
      radius: 60,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      child: Text(
        initials.toUpperCase(),
        style: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }

  String _formatDate(String iso8601) {
    try {
      final date = DateTime.parse(iso8601);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return iso8601;
    }
  }
}
