import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hobby_hub/data/resource/resource_repository.dart';
import 'package:hobby_hub/domain/resource/resource_model.dart';
import 'package:hobby_hub/domain/resource/resource_result.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'resource_providers.g.dart';

/// Provides the ResourceRepository instance.
@riverpod
ResourceRepository resourceRepository(Ref ref) => ResourceRepository();

/// Real-time stream of current user's resources.
/// Auto-updates when resources are created/updated/deleted.
/// Cached by Firestore SDK for offline access.
@riverpod
Stream<List<ResourceModel>> resourceList(Ref ref) {
  final repository = ref.watch(resourceRepositoryProvider);
  return repository.watchResources();
}

/// Fetches a single resource by ID for detail/edit screens.
@riverpod
Future<ResourceResult> resourceDetail(Ref ref, String resourceId) async {
  final repository = ref.watch(resourceRepositoryProvider);
  return await repository.getResource(resourceId);
}

/// Manages resource creation operation state and execution.
@riverpod
class CreateResourceNotifier extends _$CreateResourceNotifier {
  @override
  AsyncValue<ResourceResult> build() => const AsyncData(ResourceSuccess());

  Future<void> create(ResourceModel resource) async {
    state = const AsyncLoading();
    final repository = ref.read(resourceRepositoryProvider);
    final result = await repository.createResource(resource);
    state = AsyncData(result);
    // Stream auto-updates list; no manual invalidation needed
  }
}

/// Manages resource update operation state and execution.
@riverpod
class UpdateResourceNotifier extends _$UpdateResourceNotifier {
  @override
  AsyncValue<ResourceResult> build() => const AsyncData(ResourceSuccess());

  Future<void> update(String resourceId, ResourceModel resource) async {
    state = const AsyncLoading();
    final repository = ref.read(resourceRepositoryProvider);
    final result = await repository.updateResource(resourceId, resource);
    state = AsyncData(result);
    // Invalidate detail cache so edit/detail screens refresh
    ref.invalidate(resourceDetailProvider(resourceId));
  }
}

/// Manages resource deletion operation state and execution.
@riverpod
class DeleteResourceNotifier extends _$DeleteResourceNotifier {
  @override
  AsyncValue<ResourceResult> build() => const AsyncData(ResourceSuccess());

  Future<ResourceResult> delete(String resourceId) async {
    state = const AsyncLoading();
    final repository = ref.read(resourceRepositoryProvider);
    final result = await repository.deleteResource(resourceId);
    state = AsyncData(result);
    // Stream auto-updates list; invalidate detail cache
    ref.invalidate(resourceDetailProvider(resourceId));
    return result;
  }
}

/// Derived list of resources for a specific skill.
/// Filters the cached resourceListProvider client-side — no new Firestore
/// query, so it works offline and needs no composite index.
/// Returns an empty list if the underlying list is still loading or errored.
@riverpod
List<ResourceModel> resourcesForSkill(Ref ref, String skillId) {
  final resourcesAsync = ref.watch(resourceListProvider);
  return resourcesAsync.valueOrNull
          ?.where((r) => r.skillId == skillId)
          .toList() ??
      const [];
}

/// Derived list of resources for a specific session.
/// Same client-side filtering approach as resourcesForSkillProvider.
@riverpod
List<ResourceModel> resourcesForSession(Ref ref, String sessionId) {
  final resourcesAsync = ref.watch(resourceListProvider);
  return resourcesAsync.valueOrNull
          ?.where((r) => r.sessionId == sessionId)
          .toList() ??
      const [];
}
