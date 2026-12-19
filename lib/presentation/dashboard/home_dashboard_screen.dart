import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/core/providers/dashboard_providers.dart';
import 'package:hobby_hub/core/providers/resource_providers.dart';
import 'package:hobby_hub/core/providers/session_providers.dart';
import 'package:hobby_hub/core/providers/skill_providers.dart';
import 'package:hobby_hub/core/providers/sync_providers.dart';
import 'package:hobby_hub/data/connectivity/connectivity_service.dart';
import 'package:hobby_hub/domain/dashboard/dashboard_stats.dart';
import 'package:hobby_hub/presentation/dashboard/widgets/dashboard_header.dart';
import 'package:hobby_hub/presentation/dashboard/widgets/dashboard_summary_card.dart';
import 'package:hobby_hub/presentation/dashboard/widgets/quick_actions_row.dart';
import 'package:hobby_hub/presentation/dashboard/widgets/session_activity_timeline.dart';
import 'package:hobby_hub/presentation/dashboard/widgets/skill_proficiency_visualizer.dart';

/// Main dashboard / home screen.
/// No Scaffold/AppBar here — provided by _AuthenticatedScaffold in router.
class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);

    return SafeArea(
      child: statsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _buildErrorState(context, ref, error),
        data: (stats) => _buildContent(context, stats),
      ),
    );
  }

  Widget _buildContent(BuildContext context, DashboardStats stats) {
    final isCompletelyEmpty =
        stats.skillCount == 0 &&
        stats.sessionCount == 0 &&
        stats.resourceCount == 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DashboardHeader(),
          const SizedBox(height: 24),

          if (isCompletelyEmpty)
            _buildWelcomeState(context)
          else ...[
            _buildSummaryGrid(context, stats),
            const SizedBox(height: 24),
            _buildQuickActionsSection(context),
            _buildSyncBanner(),
            const SizedBox(height: 8),
            _buildHobbyOverviewSection(context, stats),
            const SizedBox(height: 24),
            _buildRecentSessionsSection(context, stats),
            const SizedBox(height: 24),
          ],
        ],
      ),
    );
  }

  Widget _buildSyncBanner() => const _SyncBanner();

  Widget _buildQuickActionsSection(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Quick Actions',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        QuickActionsRow(
          onAddSkill: () => context.push('/skills/add'),
          onLogSession: () => context.push('/sessions/add'),
          onDiscover: () => context.go('/discovery'),
          onResources: () => context.push('/resources'),
        ),
      ],
    );
  }

  Widget _buildWelcomeState(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(
            Icons.waving_hand_outlined,
            size: 56,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'Welcome to HobbyHub!',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Track your hobbies, log sessions, and save learning resources — '
            'all in one place.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey.shade700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => context.push('/skills/add'),
            icon: const Icon(Icons.add),
            label: const Text('Add Your First Skill'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => context.go('/discovery'),
            icon: const Icon(Icons.explore_outlined),
            label: const Text('Discover Skills'),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentSessionsSection(
    BuildContext context,
    DashboardStats stats,
  ) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Recent Sessions',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (stats.recentSessions.isNotEmpty)
              TextButton(
                onPressed: () => context.go('/sessions'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('View all'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        SessionActivityTimeline(
          sessions: stats.recentSessions,
          maxItems: 3,
          onViewAll: () => context.go('/sessions'),
          onLogSession: () => context.push('/sessions/add'),
          onTapSession: (session) {
            if (session.sessionId != null) {
              context.push('/sessions/${session.sessionId}');
            }
          },
        ),
      ],
    );
  }

  Widget _buildSummaryGrid(BuildContext context, DashboardStats stats) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: DashboardSummaryCard(
                icon: Icons.psychology_outlined,
                label: 'Skills',
                value: '${stats.skillCount}',
                subtitle: 'Saved',
                onTap: () => context.go('/skills'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DashboardSummaryCard(
                icon: Icons.event_note_outlined,
                label: 'Sessions',
                value: '${stats.sessionCount}',
                subtitle: 'Logged',
                onTap: () => context.go('/sessions'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DashboardSummaryCard(
                icon: Icons.timer_outlined,
                label: 'Practice Time',
                value: stats.totalDurationLabel,
                subtitle: 'All time',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DashboardSummaryCard(
                icon: Icons.calendar_today_outlined,
                label: 'This Week',
                value: stats.thisWeekDurationLabel,
                subtitle: stats.thisWeekSessionCount == 1
                    ? '1 session'
                    : '${stats.thisWeekSessionCount} sessions',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHobbyOverviewSection(
    BuildContext context,
    DashboardStats stats,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Hobby Overview',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            if (stats.recentSkills.isNotEmpty)
              TextButton(
                onPressed: () => context.go('/skills'),
                child: const Text('View all'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        SkillProficiencyVisualizer(
          skills: stats.recentSkills,
          maxItems: 5,
          onViewAll: () => context.go('/skills'),
          onAddSkill: () => context.push('/skills/add'),
        ),
      ],
    );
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
              'Failed to load dashboard',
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
              onPressed: () {
                ref.invalidate(skillListProvider);
                ref.invalidate(sessionListProvider);
                ref.invalidate(resourceListProvider);
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Contextual sync status banner — only shown when offline or syncing.
class _SyncBanner extends ConsumerWidget {
  const _SyncBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(syncStatusProvider);
    final status = statusAsync.valueOrNull;

    if (status == null || status == ConnectionStatus.online) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final isOffline = status == ConnectionStatus.offline;
    final color = isOffline ? theme.colorScheme.error : Colors.amber.shade700;

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            if (isOffline)
              Icon(Icons.cloud_off, size: 20, color: color)
            else
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isOffline
                    ? "You're offline. Changes will sync when you reconnect."
                    : 'Syncing changes…',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (isOffline)
              TextButton(
                onPressed: () =>
                    ref.read(syncRetryNotifierProvider.notifier).retry(),
                style: TextButton.styleFrom(
                  foregroundColor: color,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Retry'),
              ),
          ],
        ),
      ),
    );
  }
}
