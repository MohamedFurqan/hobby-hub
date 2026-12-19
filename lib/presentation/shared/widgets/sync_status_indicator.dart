import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hobby_hub/core/providers/sync_providers.dart';
import 'package:hobby_hub/data/connectivity/connectivity_service.dart';

/// Compact visual indicator showing current sync/connection status.
/// Designed for use in AppBar, persistent banners, or bottom sheets.
class SyncStatusIndicator extends ConsumerWidget {
  const SyncStatusIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(syncStatusProvider);

    return statusAsync.when(
      loading: () => _buildStatusChip(
        context,
        icon: Icons.wifi_find,
        label: 'Checking...',
        color: Colors.grey,
      ),
      error: (_, __) => _buildStatusChip(
        context,
        icon: Icons.error_outline,
        label: 'Error',
        color: Theme.of(context).colorScheme.error,
      ),
      data: (status) => _mapStatusToChip(context, status),
    );
  }

  Widget _mapStatusToChip(BuildContext context, ConnectionStatus status) {
    switch (status) {
      case ConnectionStatus.online:
        return _buildStatusChip(
          context,
          icon: Icons.cloud_done,
          label: 'Synced',
          color: Colors.green,
        );
      case ConnectionStatus.syncing:
        return _buildStatusChip(
          context,
          icon: Icons.sync,
          label: 'Syncing...',
          color: Colors.amber.shade700,
        );
      case ConnectionStatus.offline:
        return _buildStatusChip(
          context,
          icon: Icons.cloud_off,
          label: 'Offline',
          color: Theme.of(context).colorScheme.error,
        );
    }
  }

  Widget _buildStatusChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
