import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/core/providers/resource_providers.dart';
import 'package:hobby_hub/core/providers/skill_providers.dart';
import 'package:hobby_hub/domain/skill/skill_model.dart';
import 'package:hobby_hub/domain/skill/skill_result.dart';
import 'package:hobby_hub/presentation/resource/resource_list_screen.dart';

class SkillDetailScreen extends ConsumerWidget {
  final String skillId;

  const SkillDetailScreen({super.key, required this.skillId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final skillAsync = ref.watch(skillDetailProvider(skillId));

    return SafeArea(
      child: skillAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _buildErrorState(context, ref, error),
        data: (result) {
          if (result is SkillFailure) {
            return _buildFailureState(context, result.message);
          }
          final skill = (result as SkillSuccess).skill;
          if (skill == null) {
            return _buildFailureState(context, 'Skill not found.');
          }
          return _buildContent(context, ref, skill);
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, SkillModel skill) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Skill name
          Text(
            skill.name,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          // Category chip
          Chip(
            label: Text(skill.category.displayName),
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            labelStyle: TextStyle(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 16),

          // Proficiency section
          Text(
            'Proficiency',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                _proficiencyLabel(skill.proficiencyLevel),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(width: 12),
              _ProficiencyDots(level: skill.proficiencyLevel),
            ],
          ),
          const SizedBox(height: 24),

          // Description section
          if (skill.description != null && skill.description!.isNotEmpty) ...[
            Text(
              'Description',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              skill.description!,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
          ],

          // Resources section (Module 08)
          const Divider(),
          const SizedBox(height: 16),
          _buildResourcesSection(context, ref, skill.skillId ?? skillId),
          const SizedBox(height: 24),

          // Timestamps
          const Divider(),
          const SizedBox(height: 8),
          if (skill.createdAt != null)
            Text(
              'Created: ${_formatDate(skill.createdAt!)}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey),
            ),
          if (skill.updatedAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Last updated: ${_formatDate(skill.updatedAt!)}',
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
                  onPressed: () => context.push('/skills/$skillId/edit'),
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

  /// Resources linked to this skill.
  Widget _buildResourcesSection(
    BuildContext context,
    WidgetRef ref,
    String skillId,
  ) {
    final resources = ref.watch(resourcesForSkillProvider(skillId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Resources',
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
              'No resources for this skill yet.',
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
        title: const Text('Delete Skill'),
        content: const Text(
          'Are you sure you want to delete this skill? This action cannot be undone. '
          'Any resources linked to this skill will remain but become unlinked.',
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
      await ref.read(deleteSkillNotifierProvider.notifier).delete(skillId);
      // Check result after deletion
      final deleteState = ref.read(deleteSkillNotifierProvider);
      if (deleteState.hasValue && deleteState.value is SkillSuccess) {
        if (context.mounted) context.go('/skills');
      } else if (deleteState.hasValue && deleteState.value is SkillFailure) {
        final failure = deleteState.value as SkillFailure;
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
              'Failed to load skill',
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
              onPressed: () => ref.invalidate(skillDetailProvider(skillId)),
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
              onPressed: () => context.go('/skills'),
              child: const Text('Back to Skills'),
            ),
          ],
        ),
      ),
    );
  }

  String _proficiencyLabel(int level) {
    switch (level) {
      case 1:
        return 'Beginner';
      case 2:
        return 'Elementary';
      case 3:
        return 'Intermediate';
      case 4:
        return 'Advanced';
      case 5:
        return 'Expert';
      default:
        return 'Unknown';
    }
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

/// Reusable proficiency dots indicator.
class _ProficiencyDots extends StatelessWidget {
  final int level;
  const _ProficiencyDots({required this.level});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final isFilled = index < level;
        return Container(
          width: 10,
          height: 10,
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isFilled
                ? Theme.of(context).colorScheme.primary
                : Colors.grey.shade300,
          ),
        );
      }),
    );
  }
}
