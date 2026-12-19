import 'package:hobby_hub/domain/session/session_model.dart';
import 'package:hobby_hub/domain/skill/skill_model.dart';

/// Derived, in-memory statistics for the dashboard.
///
/// All values are calculated from actual user data (skills, sessions)
/// supplied to [DashboardStats.fromData]. Nothing is hardcoded and no
/// Firestore queries are issued by this class.
class DashboardStats {
  /// Total number of skills the user has saved.
  final int skillCount;

  /// Total number of sessions the user has recorded.
  final int sessionCount;

  /// Sum of `durationMinutes` across all sessions.
  final int totalMinutes;

  /// Sum of `durationMinutes` for sessions within the last 7 days
  /// (rolling window from [now]).
  final int thisWeekMinutes;

  /// Count of sessions within the last 7 days.
  final int thisWeekSessionCount;

  /// The skill name of the most recently recorded session, or null
  /// if there are no sessions.
  final String? mostRecentSkillName;

  /// Up to 5 most recently added skills (list already sorted by
  /// createdAt descending in the repository).
  final List<SkillModel> recentSkills;

  /// Up to 3 most recent sessions (list already sorted by sessionDate
  /// descending in the repository).
  final List<SessionModel> recentSessions;

  /// Mean proficiency level across all skills (0.0 when there are none).
  final double averageProficiency;

  /// Total number of resources the user has saved.
  final int resourceCount;

  const DashboardStats({
    required this.skillCount,
    required this.sessionCount,
    required this.totalMinutes,
    required this.thisWeekMinutes,
    required this.thisWeekSessionCount,
    required this.mostRecentSkillName,
    required this.recentSkills,
    required this.recentSessions,
    required this.averageProficiency,
    required this.resourceCount,
  });

  /// Empty stats — used as a fallback before data loads or when
  /// there is no data at all.
  static const DashboardStats empty = DashboardStats(
    skillCount: 0,
    sessionCount: 0,
    totalMinutes: 0,
    thisWeekMinutes: 0,
    thisWeekSessionCount: 0,
    mostRecentSkillName: null,
    recentSkills: [],
    recentSessions: [],
    averageProficiency: 0.0,
    resourceCount: 0,
  );

  /// Calculates stats from the supplied lists.
  ///
  /// [now] is injectable for testing; defaults to the current time.
  factory DashboardStats.fromData({
    required List<SkillModel> skills,
    required List<SessionModel> sessions,
    required int resourceCount,
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final weekStart = reference.subtract(const Duration(days: 7));

    // Sessions within the last 7 days (rolling window).
    // Sessions with future dates are excluded — they should not exist
    // (AddSession validates), but excluding them is defensive.
    final weekSessions = sessions.where((s) {
      return s.sessionDate.isAfter(weekStart) &&
          !s.sessionDate.isAfter(reference);
    }).toList();

    final thisWeekMinutes = weekSessions.fold<int>(
      0,
      (sum, s) => sum + s.durationMinutes,
    );
    final totalMinutes = sessions.fold<int>(
      0,
      (sum, s) => sum + s.durationMinutes,
    );

    final averageProficiency = skills.isEmpty
        ? 0.0
        : skills.map((s) => s.proficiencyLevel).reduce((a, b) => a + b) /
              skills.length;

    return DashboardStats(
      skillCount: skills.length,
      sessionCount: sessions.length,
      totalMinutes: totalMinutes,
      thisWeekMinutes: thisWeekMinutes,
      thisWeekSessionCount: weekSessions.length,
      mostRecentSkillName: sessions.isEmpty ? null : sessions.first.skillName,
      recentSkills: skills.take(5).toList(),
      recentSessions: sessions.take(3).toList(),
      averageProficiency: averageProficiency,
      resourceCount: resourceCount,
    );
  }

  /// Human-readable total duration: "2h 15m", "45m", "0m".
  String get totalDurationLabel => _formatMinutes(totalMinutes);

  /// Human-readable this-week duration.
  String get thisWeekDurationLabel => _formatMinutes(thisWeekMinutes);

  /// Average proficiency formatted to one decimal, e.g. "3.2".
  String get averageProficiencyLabel => averageProficiency.toStringAsFixed(1);

  static String _formatMinutes(int minutes) {
    if (minutes <= 0) return '0m';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours == 0) return '${mins}m';
    if (mins == 0) return '${hours}h';
    return '${hours}h ${mins}m';
  }
}
