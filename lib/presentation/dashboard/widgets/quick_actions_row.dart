import 'package:flutter/material.dart';

/// A single quick-action button: icon in a tinted circle + label below.
/// Reusable — receive icon, label, colour, and onTap via parameters.
class QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final bool showAddBadge;

  const QuickActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
    this.showAddBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final buttonColor = color ?? theme.colorScheme.primary;

    return Semantics(
      button: true,
      label: label,
      child: SizedBox(
        width: 76,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: buttonColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: buttonColor, size: 24),
                    ),
                    if (showAddBadge)
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: buttonColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.colorScheme.surface,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            Icons.add,
                            size: 10,
                            color: theme.colorScheme.onPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Row of quick actions for the dashboard.
/// Passes route navigation via callbacks — not tied to GoRouter.
class QuickActionsRow extends StatelessWidget {
  final VoidCallback onAddSkill;
  final VoidCallback onLogSession;
  final VoidCallback onDiscover;
  final VoidCallback onResources;

  const QuickActionsRow({
    super.key,
    required this.onAddSkill,
    required this.onLogSession,
    required this.onDiscover,
    required this.onResources,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          QuickActionButton(
            icon: Icons.psychology_outlined,
            label: 'Add Skill',
            onTap: onAddSkill,
            showAddBadge: true,
          ),
          QuickActionButton(
            icon: Icons.event_note_outlined,
            label: 'Log Session',
            onTap: onLogSession,
            showAddBadge: true,
          ),
          QuickActionButton(
            icon: Icons.explore_outlined,
            label: 'Discover',
            onTap: onDiscover,
          ),
          QuickActionButton(
            icon: Icons.library_books_outlined,
            label: 'Resources',
            onTap: onResources,
          ),
        ],
      ),
    );
  }
}
