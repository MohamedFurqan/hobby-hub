import 'package:hobby_hub/domain/skill/skill_model.dart';

/// Represents the outcome of a skill operation.
sealed class SkillResult {
  const SkillResult();
}

/// Successful skill operation with optional skill data.
class SkillSuccess extends SkillResult {
  final SkillModel? skill;
  final List<SkillModel>? skills; // For list operations
  const SkillSuccess({this.skill, this.skills});
}

/// Failed skill operation with user-friendly message.
class SkillFailure extends SkillResult {
  final String message;
  const SkillFailure(this.message);
}
