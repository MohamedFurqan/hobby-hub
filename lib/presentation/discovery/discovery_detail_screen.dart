import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/core/providers/discovery_providers.dart';
import 'package:hobby_hub/data/discovery/discovery_repository.dart';

class DiscoveryDetailScreen extends ConsumerWidget {
  final String userId;
  final String skillId;

  const DiscoveryDetailScreen({
    super.key,
    required this.userId,
    required this.skillId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(
      discoveredSkillDetailProvider(userId, skillId),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Skill Details')),
      body: SafeArea(
        child: detailAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _buildErrorState(context, ref, error),
          data: (discovered) {
            if (discovered == null) {
              return _buildMissingState(context);
            }
            return _buildContent(context, discovered);
          },
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, DiscoveredSkill discovered) {
    final skill = discovered.skill;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Owner section
          Row(
            children: [
              _buildOwnerAvatar(
                context,
                discovered.ownerPhotoUrl,
                discovered.ownerDisplayName,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      discovered.ownerDisplayName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (discovered.ownerLocation != null &&
                        discovered.ownerLocation!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              discovered.ownerLocation!,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Colors.grey.shade600),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 32),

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
        ],
      ),
    );
  }

  Widget _buildOwnerAvatar(
    BuildContext context,
    String? photoBase64,
    String displayName,
  ) {
    if (photoBase64 != null && photoBase64.isNotEmpty) {
      try {
        final bytes = base64Decode(photoBase64.split(',').last);
        return CircleAvatar(radius: 32, backgroundImage: MemoryImage(bytes));
      } catch (_) {
        // Fall through to initials
      }
    }
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : '?';
    return CircleAvatar(
      radius: 32,
      backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: 24,
          color: Theme.of(context).colorScheme.onSecondaryContainer,
        ),
      ),
    );
  }

  Widget _buildMissingState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_outlined, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'This skill is no longer available',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'It may have been deleted or made private.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/discovery'),
              child: const Text('Back to Discovery'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, ref, Object error) {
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
              onPressed: () => ref.invalidate(
                discoveredSkillDetailProvider(userId, skillId),
              ),
              child: const Text('Retry'),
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

/// Compact proficiency dots for detail view.
class _ProficiencyDots extends StatelessWidget {
  final int level;
  const _ProficiencyDots({required this.level});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return Container(
          width: 10,
          height: 10,
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: index < level
                ? Theme.of(context).colorScheme.primary
                : Colors.grey.shade300,
          ),
        );
      }),
    );
  }
}
