import 'package:flutter/material.dart';
import 'package:hobby_hub/domain/session/session_model.dart';
import 'package:intl/intl.dart';

/// Custom Session Activity Timeline — Module 09's secondary custom component.
///
/// Displays recent sessions in chronological order (newest first), each with a
/// CustomPainter-drawn connecting line, a dot indicator (filled for the newest,
/// outlined for the rest), and a card showing title, skill, date, and duration.
///
/// Reusable: receives sessions via [sessions] parameter (real data from caller);
/// not tied to the dashboard.
class SessionActivityTimeline extends StatelessWidget {
  final List<SessionModel> sessions;
  final int maxItems;
  final VoidCallback? onViewAll;
  final VoidCallback? onLogSession;
  final void Function(SessionModel session)? onTapSession;

  const SessionActivityTimeline({
    super.key,
    required this.sessions,
    this.maxItems = 3,
    this.onViewAll,
    this.onLogSession,
    this.onTapSession,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (sessions.isEmpty) {
      return _buildEmptyState(context, theme);
    }

    final visible = sessions.take(maxItems).toList();
    final hasMore = sessions.length > maxItems;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < visible.length; i++)
          _TimelineRow(
            session: visible[i],
            isFirst: i == 0,
            isLast: i == visible.length - 1,
            onTap: onTapSession != null
                ? () => onTapSession!(visible[i])
                : null,
          ),
        if (hasMore && onViewAll != null) ...[
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: onViewAll,
              child: Text('View all ${sessions.length} sessions'),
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
            Icons.event_note_outlined,
            size: 48,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            'No sessions yet',
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Record your first hobby session to start tracking your progress.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
          if (onLogSession != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onLogSession,
              icon: const Icon(Icons.add),
              label: const Text('Log Session'),
            ),
          ],
        ],
      ),
    );
  }
}

/// One timeline entry: dot + connecting line on the left, card on the right.
class _TimelineRow extends StatelessWidget {
  final SessionModel session;
  final bool isFirst;
  final bool isLast;
  final VoidCallback? onTap;

  const _TimelineRow({
    required this.session,
    required this.isFirst,
    required this.isLast,
    this.onTap,
  });

  static const double _dotColumnWidth = 28;
  static const double _dotSize = 12;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left column: custom-painted connecting line + dot
          SizedBox(
            width: _dotColumnWidth,
            child: CustomPaint(
              painter: _TimelineLinePainter(
                color: theme.colorScheme.outlineVariant,
                dotColumnWidth: _dotColumnWidth,
                isFirst: isFirst,
                isLast: isLast,
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: _TimelineDot(
                    size: _dotSize,
                    isFilled: isFirst,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          // Right column: session card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _SessionTimelineCard(session: session, onTap: onTap),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dot indicator for the timeline: filled for the newest entry, outlined otherwise.
class _TimelineDot extends StatelessWidget {
  final double size;
  final bool isFilled;
  final Color color;

  const _TimelineDot({
    required this.size,
    required this.isFilled,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    if (isFilled) {
      // Newest: filled dot with a soft outer ring
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.3),
              blurRadius: 6,
              spreadRadius: 2,
            ),
          ],
        ),
      );
    }
    // Older: outlined dot
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
          width: 2,
        ),
      ),
    );
  }
}

/// Session card shown inside a timeline row.
class _SessionTimelineCard extends StatelessWidget {
  final SessionModel session;
  final VoidCallback? onTap;

  const _SessionTimelineCard({required this.session, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('MMM d, yyyy');
    final formattedDate = dateFormat.format(session.sessionDate);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title
              Text(
                session.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              // Skill chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  session.skillName,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 8),
              // Date + duration
              Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    size: 14,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    formattedDate,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    Icons.timer_outlined,
                    size: 14,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${session.durationMinutes} min',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// the timeline's ends.
class _TimelineLinePainter extends CustomPainter {
  final Color color;
  final double dotColumnWidth;
  final bool isFirst;
  final bool isLast;

  const _TimelineLinePainter({
    required this.color,
    required this.dotColumnWidth,
    required this.isFirst,
    required this.isLast,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final x = dotColumnWidth / 2;
    final top = isFirst ? 16.0 + 6 : 0.0; // dot top padding + half dot
    final bottom = isLast ? size.height - 12.0 : size.height;

    if (bottom <= top) return;

    canvas.drawLine(
      Offset(x, top),
      Offset(x, bottom),
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _TimelineLinePainter old) {
    return old.color != color ||
        old.dotColumnWidth != dotColumnWidth ||
        old.isFirst != isFirst ||
        old.isLast != isLast;
  }
}
