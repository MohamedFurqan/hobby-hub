import 'package:flutter/material.dart';
import 'package:hobby_hub/domain/skill/skill_model.dart';

/// Custom Skill Proficiency Visualizer — Module 09's primary custom component.
///
/// Displays each skill with a CustomPainter-drawn horizontal segmented bar
/// showing the 5-level proficiency scale, plus the skill name, level label,
/// and numeric badge. Supports empty state, long names, and accessibility.
///
/// Reusable: receives skills via [skills] parameter (real data from caller);
/// not tied to the dashboard.
class SkillProficiencyVisualizer extends StatelessWidget {
  final List<SkillModel> skills;
  final int maxItems;
  final VoidCallback? onViewAll;
  final VoidCallback? onAddSkill;

  const SkillProficiencyVisualizer({
    super.key,
    required this.skills,
    this.maxItems = 5,
    this.onViewAll,
    this.onAddSkill,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (skills.isEmpty) {
      return _buildEmptyState(context, theme);
    }

    final visible = skills.take(maxItems).toList();
    final hasMore = skills.length > maxItems;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < visible.length; i++) ...[
          _SkillProficiencyRow(skill: visible[i]),
          if (i < visible.length - 1) const SizedBox(height: 16),
        ],
        if (hasMore && onViewAll != null) ...[
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: onViewAll,
              child: Text('View all ${skills.length} skills'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.psychology_outlined,
            size: 48,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            'No skills yet',
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Add your first hobby to see your proficiency at a glance.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
          if (onAddSkill != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAddSkill,
              icon: const Icon(Icons.add),
              label: const Text('Add Skill'),
            ),
          ],
        ],
      ),
    );
  }
}

/// One row: skill name, level badge, level label, custom-painted bar.
class _SkillProficiencyRow extends StatelessWidget {
  final SkillModel skill;

  const _SkillProficiencyRow({required this.skill});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final level = skill.proficiencyLevel.clamp(1, 5);
    final label = _levelLabel(level);
    final labelColor = _levelColor(theme, level);

    return Semantics(
      label: '${skill.name}: $label ($level of 5)',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Line 1: skill name + numeric badge
            Row(
              children: [
                Expanded(
                  child: Tooltip(
                    message: skill.name,
                    child: Text(
                      skill.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _LevelBadge(level: level, color: labelColor),
              ],
            ),
            const SizedBox(height: 4),
            // Line 2: level label
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: labelColor,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            // Line 3: custom-painted proficiency bar
            SizedBox(
              height: 12,
              width: double.infinity,
              child: CustomPaint(
                painter: _ProficiencyBarPainter(
                  level: level,
                  trackColor: theme.colorScheme.surfaceContainerHighest,
                  fillStart: theme.colorScheme.primary,
                  fillEnd: theme.colorScheme.primaryContainer,
                  tickColor: theme.colorScheme.surface.withValues(alpha: 0.6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _levelLabel(int level) {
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

  static Color _levelColor(ThemeData theme, int level) {
    switch (level) {
      case 1:
        return Colors.grey.shade600;
      case 2:
        return Colors.brown.shade400;
      case 3:
        return Colors.blue.shade600;
      case 4:
        return theme.colorScheme.primary;
      case 5:
        return theme.colorScheme.primary;
      default:
        return Colors.grey.shade600;
    }
  }
}

/// Small numeric badge showing "4/5".
class _LevelBadge extends StatelessWidget {
  final int level;
  final Color color;

  const _LevelBadge({required this.level, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$level/5',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// CustomPainter that draws the 5-segment proficiency bar.
///
/// - Track: full-width rounded rectangle in a muted colour.
/// - Fill: rounded rectangle from the left to `level/5 * width`,
///   painted with a linear gradient.
/// - Ticks: four thin vertical lines at 20/40/60/80% to visually
///   segment the 5 levels.
class _ProficiencyBarPainter extends CustomPainter {
  final int level;
  final Color trackColor;
  final Color fillStart;
  final Color fillEnd;
  final Color tickColor;

  const _ProficiencyBarPainter({
    required this.level,
    required this.trackColor,
    required this.fillStart,
    required this.fillEnd,
    required this.tickColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final fullRect = Offset.zero & size;

    // 1. Track (full width, rounded)
    canvas.drawRRect(
      RRect.fromRectAndRadius(fullRect, radius),
      Paint()..color = trackColor,
    );

    // 2. Fill (left portion up to level/5)
    final fillWidth = size.width * (level / 5);
    if (fillWidth > 0) {
      final fillRect = Rect.fromLTWH(0, 0, fillWidth, size.height);
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [fillStart, fillEnd],
        ).createShader(fillRect);
      canvas.drawRRect(RRect.fromRectAndRadius(fillRect, radius), fillPaint);
    }

    // 3. Tick marks at 20/40/60/80% to show the 5 levels
    final tickPaint = Paint()
      ..color = tickColor
      ..strokeWidth = 1;
    for (var i = 1; i < 5; i++) {
      final x = size.width * (i / 5);
      canvas.drawLine(Offset(x, 2), Offset(x, size.height - 2), tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ProficiencyBarPainter old) {
    return old.level != level ||
        old.trackColor != trackColor ||
        old.fillStart != fillStart ||
        old.fillEnd != fillEnd ||
        old.tickColor != tickColor;
  }
}
