import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hobby_hub/core/providers/resource_providers.dart';
import 'package:hobby_hub/core/providers/session_providers.dart';
import 'package:hobby_hub/core/providers/skill_providers.dart';
import 'package:hobby_hub/domain/dashboard/dashboard_stats.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dashboard_providers.g.dart';

/// Derived dashboard statistics built from the existing skill, session, and
/// resource streams. No new Firestore queries — reuses cached streams.
///
/// Combines all four underlying AsyncValues into one coherent snapshot:
/// - loading if any stream is loading
/// - error if any stream errored
/// - data once all streams have data
@riverpod
AsyncValue<DashboardStats> dashboardStats(Ref ref) {
  final skillsAsync = ref.watch(skillListProvider);
  final sessionsAsync = ref.watch(sessionListProvider);
  final resourcesAsync = ref.watch(resourceListProvider);

  // If any is loading, propagate loading
  if (skillsAsync.isLoading ||
      sessionsAsync.isLoading ||
      resourcesAsync.isLoading) {
    return const AsyncLoading();
  }

  // If any errored, surface the first error
  if (skillsAsync.hasError) {
    return AsyncError(
      skillsAsync.error!,
      skillsAsync.stackTrace ?? StackTrace.empty,
    );
  }
  if (sessionsAsync.hasError) {
    return AsyncError(
      sessionsAsync.error!,
      sessionsAsync.stackTrace ?? StackTrace.empty,
    );
  }
  if (resourcesAsync.hasError) {
    return AsyncError(
      resourcesAsync.error!,
      resourcesAsync.stackTrace ?? StackTrace.empty,
    );
  }

  final skills = skillsAsync.valueOrNull ?? const [];
  final sessions = sessionsAsync.valueOrNull ?? const [];
  final resources = resourcesAsync.valueOrNull ?? const [];

  return AsyncData(
    DashboardStats.fromData(
      skills: skills,
      sessions: sessions,
      resourceCount: resources.length,
    ),
  );
}
