import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/core/providers/resource_providers.dart';
import 'package:hobby_hub/core/providers/session_providers.dart';
import 'package:hobby_hub/domain/session/session_model.dart';
import 'package:hobby_hub/domain/session/session_result.dart';
import 'package:hobby_hub/presentation/resource/resource_list_screen.dart';
import 'package:intl/intl.dart';

class SessionDetailScreen extends ConsumerWidget {
  final String sessionId;

  const SessionDetailScreen({super.key, required this.sessionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(sessionDetailProvider(sessionId));

    return SafeArea(
      child: sessionAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _buildErrorState(context, ref, error),
        data: (result) {
          if (result is SessionFailure) {
            return _buildFailureState(context, result.message);
          }
          final session = (result as SessionSuccess).session;
          if (session == null) {
            return _buildFailureState(context, 'Session not found.');
          }
          return _buildContent(context, ref, session);
        },
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    SessionModel session,
  ) {
    final dateFormat = DateFormat('MMM d, yyyy');
    final formattedDate = dateFormat.format(session.sessionDate);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Session title
          Text(
            session.title,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          // Associated skill chip
          Chip(
            label: Text(session.skillName),
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            labelStyle: TextStyle(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 16),

          // Date and duration row
          Row(
            children: [
              Icon(Icons.calendar_today, size: 18, color: Colors.grey.shade600),
              const SizedBox(width: 6),
              Text(formattedDate, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(width: 24),
              Icon(Icons.timer_outlined, size: 18, color: Colors.grey.shade600),
              const SizedBox(width: 6),
              Text(
                '${session.durationMinutes} min',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Notes section
          if (session.notes != null && session.notes!.isNotEmpty) ...[
            Text(
              'Notes',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(session.notes!, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 24),
          ],

          // Image section
          if (session.imageBase64 != null &&
              session.imageBase64!.isNotEmpty) ...[
            Text(
              'Photo',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                base64Decode(session.imageBase64!.split(',').last),
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Resources section (Module 08)
          const Divider(),
          const SizedBox(height: 16),
          _buildResourcesSection(context, ref, session.sessionId ?? sessionId),
          const SizedBox(height: 24),

          // Timestamps
          const Divider(),
          const SizedBox(height: 8),
          if (session.createdAt != null)
            Text(
              'Created: ${_formatTimestamp(session.createdAt!)}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey),
            ),
          if (session.updatedAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Last updated: ${_formatTimestamp(session.updatedAt!)}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey),
            ),
          ],

          // Action buttons
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/sessions/$sessionId/edit'),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _confirmDelete(context, ref),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Resources linked to this session.
  Widget _buildResourcesSection(
    BuildContext context,
    WidgetRef ref,
    String sessionId,
  ) {
    final resources = ref.watch(resourcesForSessionProvider(sessionId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Resources used',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        if (resources.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'No resources linked to this session.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
            ),
          )
        else
          ...resources.map(
            (resource) => ResourceCard(
              resource: resource,
              onTap: () => context.push('/resources/${resource.resourceId}'),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Session'),
        content: const Text(
          'Are you sure you want to delete this session? This action cannot be undone. '
          'Any resources linked to this session will remain but become unlinked.',
        ),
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(deleteSessionNotifierProvider.notifier).delete(sessionId);
      final deleteState = ref.read(deleteSessionNotifierProvider);
      if (deleteState.hasValue && deleteState.value is SessionSuccess) {
        if (context.mounted) context.go('/sessions');
      } else if (deleteState.hasValue && deleteState.value is SessionFailure) {
        final failure = deleteState.value as SessionFailure;
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(failure.message),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    }
  }

  Widget _buildErrorState(BuildContext context, WidgetRef ref, Object error) {
    return Center(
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
              'Failed to load session',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => ref.invalidate(sessionDetailProvider(sessionId)),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFailureState(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_outlined, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              message,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/sessions'),
              child: const Text('Back to Sessions'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(String iso8601) {
    try {
      final date = DateTime.parse(iso8601);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return iso8601;
    }
  }
}
