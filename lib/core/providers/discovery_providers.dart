import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hobby_hub/data/discovery/discovery_repository.dart';
import 'package:hobby_hub/domain/skill/skill_category.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'discovery_providers.g.dart';

/// Immutable discovery filter state.
class DiscoveryFilters {
  final String searchQuery;
  final SkillCategory? category;
  final String? location;

  const DiscoveryFilters({this.searchQuery = '', this.category, this.location});

  DiscoveryFilters copyWith({
    String? searchQuery,
    SkillCategory? category,
    bool clearCategory = false,
    String? location,
    bool clearLocation = false,
  }) {
    return DiscoveryFilters(
      searchQuery: searchQuery ?? this.searchQuery,
      category: clearCategory ? null : (category ?? this.category),
      location: clearLocation ? null : (location ?? this.location),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiscoveryFilters &&
          searchQuery == other.searchQuery &&
          category == other.category &&
          location == other.location;

  @override
  int get hashCode => Object.hash(searchQuery, category, location);
}

/// Provides the DiscoveryRepository instance.
@riverpod
DiscoveryRepository discoveryRepository(Ref ref) => DiscoveryRepository();

/// Manages discovery filter state (search, category, location).
@riverpod
class DiscoveryFilterNotifier extends _$DiscoveryFilterNotifier {
  Timer? _debounceTimer;

  @override
  DiscoveryFilters build() {
    ref.onDispose(() => _debounceTimer?.cancel());
    return const DiscoveryFilters();
  }

  /// Update search query with 300ms debounce to prevent excessive queries.
  void setSearchQuery(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      state = state.copyWith(searchQuery: query);
    });
  }

  /// Set category filter (immediate, no debounce).
  void setCategory(SkillCategory? category) {
    state = state.copyWith(category: category, clearCategory: category == null);
  }

  /// Set location filter (immediate, no debounce).
  void setLocation(String? location) {
    state = state.copyWith(
      location: location,
      clearLocation: location == null || location.trim().isEmpty,
    );
  }

  /// Clear all filters at once.
  void clearAll() {
    _debounceTimer?.cancel();
    state = const DiscoveryFilters();
  }
}

/// Fetches discovery results based on current filters.
@riverpod
Future<List<DiscoveredSkill>> discoveryResults(Ref ref) async {
  final filters = ref.watch(discoveryFilterNotifierProvider);
  final repository = ref.watch(discoveryRepositoryProvider);

  try {
    return await repository.discoverSkills(
      category: filters.category,
      searchQuery: filters.searchQuery.trim().isEmpty
          ? null
          : filters.searchQuery.trim(),
      locationFilter: filters.location,
    );
  } on FirebaseException catch (e) {
    throw _mapFirestoreError(e);
  }
}

/// Fetches a single discovered skill with owner info.
@riverpod
Future<DiscoveredSkill?> discoveredSkillDetail(
  Ref ref,
  String userId,
  String skillId,
) async {
  final repository = ref.watch(discoveryRepositoryProvider);
  return await repository.getDiscoveredSkill(userId, skillId);
}

/// Maps Firestore error codes to user-friendly messages.
String _mapFirestoreError(FirebaseException e) {
  switch (e.code) {
    case 'permission-denied':
      return 'You do not have permission to browse skills.';
    case 'unavailable':
      return 'Network error. Please check your connection.';
    case 'deadline-exceeded':
      return 'Request timed out. Please try again.';
    case 'failed-precondition':
      return 'Search index is being built. Please try again in a few minutes.';
    default:
      return 'An error occurred. Please try again later.';
  }
}
