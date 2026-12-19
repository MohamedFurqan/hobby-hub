import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hobby_hub/data/skill/skill_repository.dart';
import 'package:hobby_hub/domain/skill/skill_model.dart';
import 'package:hobby_hub/domain/skill/skill_result.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'skill_providers.g.dart';

/// Provides the SkillRepository instance.
@riverpod
SkillRepository skillRepository(Ref ref) => SkillRepository();

/// Real-time stream of current user's skills.
@riverpod
Stream<List<SkillModel>> skillList(Ref ref) {
  final repository = ref.watch(skillRepositoryProvider);
  return repository.watchSkills();
}

/// Fetches a single skill by ID for detail/edit screens.
@riverpod
Future<SkillResult> skillDetail(Ref ref, String skillId) async {
  final repository = ref.watch(skillRepositoryProvider);
  return await repository.getSkill(skillId);
}

/// Manages skill creation operation state and execution.
@riverpod
class CreateSkillNotifier extends _$CreateSkillNotifier {
  @override
  AsyncValue<SkillResult> build() => const AsyncData(SkillSuccess());

  Future<void> create(SkillModel skill) async {
    state = const AsyncLoading();
    final repository = ref.read(skillRepositoryProvider);
    final result = await repository.createSkill(skill);
    state = AsyncData(result);
    // Stream auto-updates list; no manual invalidation needed
  }
}

/// Manages skill update operation state and execution.
@riverpod
class UpdateSkillNotifier extends _$UpdateSkillNotifier {
  @override
  AsyncValue<SkillResult> build() => const AsyncData(SkillSuccess());

  Future<void> update(String skillId, SkillModel skill) async {
    state = const AsyncLoading();
    final repository = ref.read(skillRepositoryProvider);
    final result = await repository.updateSkill(skillId, skill);
    state = AsyncData(result);
    // Invalidate detail cache for this skill so edit screen refreshes
    ref.invalidate(skillDetailProvider(skillId));
  }
}

/// Manages skill deletion operation state and execution.
@riverpod
class DeleteSkillNotifier extends _$DeleteSkillNotifier {
  @override
  AsyncValue<SkillResult> build() => const AsyncData(SkillSuccess());

  Future<SkillResult> delete(String skillId) async {
    state = const AsyncLoading();
    final repository = ref.read(skillRepositoryProvider);
    final result = await repository.deleteSkill(skillId);
    state = AsyncData(result);
    // Stream auto-updates list; invalidate detail cache
    ref.invalidate(skillDetailProvider(skillId));
    return result;
  }
}
