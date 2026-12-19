import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/core/providers/user_providers.dart';
import 'package:hobby_hub/domain/user/profile_result.dart';
import 'package:intl/intl.dart';

/// Dashboard header with personalised greeting, avatar, name, and date.
/// Handles missing profile information gracefully.
class DashboardHeader extends ConsumerWidget {
  const DashboardHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final theme = Theme.of(context);

    final displayName = profileAsync.when(
      loading: () => null,
      error: (_, __) => null,
      data: (result) {
        if (result is ProfileSuccess && result.user != null) {
          return result.user!.displayName;
        }
        return null;
      },
    );

    final photoBase64 = profileAsync.when(
      loading: () => null,
      error: (_, __) => null,
      data: (result) {
        if (result is ProfileSuccess && result.user != null) {
          return result.user!.photoUrl;
        }
        return null;
      },
    );

    final greeting = _greetingFor(DateTime.now());
    final firstName = _firstNameOf(displayName);
    final dateLabel = DateFormat('EEEE, d MMMM y').format(DateTime.now());

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildAvatar(context, photoBase64, displayName),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting, $firstName',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                dateLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => context.go('/view-profile'),
          icon: const Icon(Icons.person_outline),
          tooltip: 'View profile',
        ),
      ],
    );
  }

  Widget _buildAvatar(
    BuildContext context,
    String? photoBase64,
    String? displayName,
  ) {
    if (photoBase64 != null && photoBase64.isNotEmpty) {
      try {
        final bytes = base64Decode(photoBase64.split(',').last);
        return CircleAvatar(radius: 26, backgroundImage: MemoryImage(bytes));
      } catch (_) {
        // fall through to initials
      }
    }
    final initials = _initialsOf(displayName);
    return CircleAvatar(
      radius: 26,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }

  String _greetingFor(DateTime now) {
    final h = now.hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _firstNameOf(String? displayName) {
    final name = displayName?.trim();
    if (name == null || name.isEmpty) return 'there';
    return name.split(RegExp(r'\s+')).first;
  }

  String _initialsOf(String? displayName) {
    final name = displayName?.trim();
    if (name == null || name.isEmpty) return '?';
    final parts = name.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
