import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/core/providers/discovery_providers.dart';
import 'package:hobby_hub/data/discovery/discovery_repository.dart';
import 'package:hobby_hub/domain/skill/skill_category.dart';

class DiscoveryScreen extends ConsumerStatefulWidget {
  const DiscoveryScreen({super.key});

  @override
  ConsumerState<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends ConsumerState<DiscoveryScreen> {
  final _searchController = TextEditingController();
  final _locationController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(discoveryFilterNotifierProvider);
    final resultsAsync = ref.watch(discoveryResultsProvider);

    return SafeArea(
      child: Column(
        children: [
          // Search and filter section
          _buildFilterSection(context, filters),

          // Results section
          Expanded(
            child: resultsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _buildErrorState(context, error),
              data: (skills) => skills.isEmpty
                  ? _buildEmptyState(context, filters)
                  : _buildSkillList(context, skills),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSection(BuildContext context, DiscoveryFilters filters) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search bar
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search skills...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        ref
                            .read(discoveryFilterNotifierProvider.notifier)
                            .setSearchQuery('');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
            onChanged: (value) {
              ref
                  .read(discoveryFilterNotifierProvider.notifier)
                  .setSearchQuery(value);
            },
          ),
          const SizedBox(height: 12),

          // Category filter chips (horizontal scroll)
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: SkillCategory.values.length + 1, // +1 for "All" chip
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index == 0) {
                  final isSelected = filters.category == null;
                  return FilterChip(
                    label: const Text('All'),
                    selected: isSelected,
                    onSelected: (_) => ref
                        .read(discoveryFilterNotifierProvider.notifier)
                        .setCategory(null),
                    showCheckmark: false,
                  );
                }
                final category = SkillCategory.values[index - 1];
                final isSelected = filters.category == category;
                return FilterChip(
                  label: Text(category.displayName),
                  selected: isSelected,
                  onSelected: (_) => ref
                      .read(discoveryFilterNotifierProvider.notifier)
                      .setCategory(isSelected ? null : category),
                  showCheckmark: false,
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // Location filter
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _locationController,
                  decoration: InputDecoration(
                    hintText: 'Filter by location...',
                    prefixIcon: const Icon(
                      Icons.location_on_outlined,
                      size: 20,
                    ),
                    suffixIcon: _locationController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _locationController.clear();
                              ref
                                  .read(
                                    discoveryFilterNotifierProvider.notifier,
                                  )
                                  .setLocation(null);
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    isDense: true,
                  ),
                  onChanged: (value) {
                    ref
                        .read(discoveryFilterNotifierProvider.notifier)
                        .setLocation(value);
                  },
                ),
              ),
              if (filters.category != null ||
                  filters.location != null ||
                  filters.searchQuery.isNotEmpty) ...[
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () {
                    _searchController.clear();
                    _locationController.clear();
                    ref
                        .read(discoveryFilterNotifierProvider.notifier)
                        .clearAll();
                  },
                  icon: const Icon(Icons.filter_list_off, size: 18),
                  label: const Text('Clear All'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSkillList(BuildContext context, List<DiscoveredSkill> skills) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(discoveryResultsProvider);
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: skills.length,
        itemBuilder: (context, index) => _DiscoverySkillCard(
          discovered: skills[index],
          onTap: () {
            final skill = skills[index].skill;
            // push (not go) so Discovery keeps its search/filter state on back
            context.push('/discovery/${skill.userId}/${skill.skillId}');
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, DiscoveryFilters filters) {
    final hasFilters =
        filters.category != null ||
        filters.location != null ||
        filters.searchQuery.trim().isNotEmpty;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasFilters ? Icons.search_off : Icons.explore_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              hasFilters
                  ? 'No matching skills found'
                  : 'No discoverable skills yet',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              hasFilters
                  ? 'Try adjusting your search or filters'
                  : 'Be the first to share a hobby!',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade500),
              textAlign: TextAlign.center,
            ),
            if (hasFilters) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  _locationController.clear();
                  ref.read(discoveryFilterNotifierProvider.notifier).clearAll();
                },
                icon: const Icon(Icons.filter_list_off),
                label: const Text('Clear Filters'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, Object error) {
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
              'Failed to load skills',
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
              onPressed: () => ref.invalidate(discoveryResultsProvider),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card widget for displaying a discovered skill with owner info.
class _DiscoverySkillCard extends StatelessWidget {
  final DiscoveredSkill discovered;
  final VoidCallback onTap;

  const _DiscoverySkillCard({required this.discovered, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Owner avatar
              _buildOwnerAvatar(context),
              const SizedBox(width: 12),

              // Skill + owner info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Skill name
                    Text(
                      discovered.skill.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),

                    // Category + proficiency
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            discovered.skill.category.displayName,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: Colors.grey.shade600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _ProficiencyDots(
                          level: discovered.skill.proficiencyLevel,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Owner name (line 1)
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline,
                          size: 14,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            discovered.ownerDisplayName,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: Colors.grey.shade600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),

                    // Owner location (line 2, optional)
                    if (discovered.ownerLocation != null &&
                        discovered.ownerLocation!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: Colors.grey.shade500,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              discovered.ownerLocation!,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Colors.grey.shade500),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],

                    // Description preview
                    if (discovered.skill.description != null &&
                        discovered.skill.description!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        discovered.skill.description!,
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),

              Icon(Icons.chevron_right, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOwnerAvatar(BuildContext context) {
    if (discovered.ownerPhotoUrl != null &&
        discovered.ownerPhotoUrl!.isNotEmpty) {
      try {
        final bytes = base64Decode(discovered.ownerPhotoUrl!.split(',').last);
        return CircleAvatar(radius: 24, backgroundImage: MemoryImage(bytes));
      } catch (_) {
        // Fall through to initials
      }
    }
    final initial = discovered.ownerDisplayName.isNotEmpty
        ? discovered.ownerDisplayName[0].toUpperCase()
        : '?';
    return CircleAvatar(
      radius: 24,
      backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
      child: Text(
        initial,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSecondaryContainer,
        ),
      ),
    );
  }
}

/// Compact proficiency dots for discovery cards.
class _ProficiencyDots extends StatelessWidget {
  final int level;
  const _ProficiencyDots({required this.level});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return Container(
          width: 6,
          height: 6,
          margin: const EdgeInsets.only(right: 2),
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
