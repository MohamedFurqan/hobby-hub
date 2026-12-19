import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/core/providers/resource_providers.dart';
import 'package:hobby_hub/domain/resource/resource_model.dart';
import 'package:hobby_hub/domain/resource/resource_result.dart';
import 'package:url_launcher/url_launcher.dart';

class ResourceDetailScreen extends ConsumerWidget {
  final String resourceId;

  const ResourceDetailScreen({super.key, required this.resourceId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(resourceDetailProvider(resourceId));
    final deleteState = ref.watch(deleteResourceNotifierProvider);

    // Listen for delete result
    ref.listen<AsyncValue<ResourceResult>>(deleteResourceNotifierProvider, (
      _,
      state,
    ) {
      if (state.hasValue) {
        final result = state.value!;
        if (result is ResourceSuccess) {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/resources');
          }
        } else if (result is ResourceFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.message),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    });

    return SafeArea(
      child: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _buildErrorState(context, ref, error),
        data: (result) {
          if (result is ResourceFailure) {
            return _buildErrorState(context, ref, result.message);
          }
          final resource = (result as ResourceSuccess).resource;
          if (resource == null) {
            return _buildErrorState(context, ref, 'Resource not found.');
          }
          final isDeleting = deleteState.isLoading;
          return _buildDetailContent(context, ref, resource, isDeleting);
        },
      ),
    );
  }

  Widget _buildDetailContent(
    BuildContext context,
    WidgetRef ref,
    ResourceModel resource,
    bool isDeleting,
  ) {
    final theme = Theme.of(context);
    final type = resource.resourceType;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: icon + title + type
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  type.icon,
                  size: 32,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      resource.title,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      type.displayName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Description
          if (resource.description != null &&
              resource.description!.isNotEmpty) ...[
            _buildSectionTitle(context, 'Description'),
            const SizedBox(height: 8),
            Text(resource.description!, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 24),
          ],

          // Skill
          _buildSectionTitle(context, 'Skill'),
          const SizedBox(height: 8),
          _buildInfoRow(
            context,
            icon: Icons.psychology_outlined,
            label: resource.skillName.isEmpty
                ? 'Unknown skill'
                : resource.skillName,
          ),
          const SizedBox(height: 24),

          // Session (if present)
          if (resource.sessionId != null) ...[
            _buildSectionTitle(context, 'Session'),
            const SizedBox(height: 8),
            _buildInfoRow(
              context,
              icon: Icons.event_note_outlined,
              label: resource.sessionTitle ?? 'Unknown session',
            ),
            const SizedBox(height: 24),
          ],

          // URL
          _buildSectionTitle(context, 'Link'),
          const SizedBox(height: 8),
          SelectableText(
            resource.url,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.primary,
              decoration: TextDecoration.underline,
            ),
          ),
          const SizedBox(height: 24),

          // Created date
          if (resource.createdAt != null) ...[
            _buildSectionTitle(context, 'Saved'),
            const SizedBox(height: 8),
            _buildInfoRow(
              context,
              icon: Icons.calendar_today_outlined,
              label: _formatDate(resource.createdAt!),
            ),
            const SizedBox(height: 24),
          ],

          const Divider(),
          const SizedBox(height: 16),

          // Action buttons
          FilledButton.icon(
            onPressed: isDeleting
                ? null
                : () => _openUrl(context, ref, resource.url),
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open Link'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: isDeleting
                ? null
                : () => context.push('/resources/${resource.resourceId}/edit'),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: isDeleting
                ? null
                : () => _confirmDelete(context, ref, resource),
            icon: isDeleting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline),
            label: Text(isDeleting ? 'Deleting…' : 'Delete'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context, {
    required IconData icon,
    required String label,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ],
    );
  }

  Future<void> _openUrl(BuildContext context, WidgetRef ref, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This URL cannot be opened.')),
      );
      return;
    }
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the link. No app available.'),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the link.')),
        );
      }
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    ResourceModel resource,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Resource'),
        content: Text('Delete "${resource.title}"? This cannot be undone.'),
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
      await ref
          .read(deleteResourceNotifierProvider.notifier)
          .delete(resource.resourceId!);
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
              'Failed to load resource',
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
              onPressed: () =>
                  ref.invalidate(resourceDetailProvider(resourceId)),
              child: const Text('Retry'),
            ),
          ],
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
