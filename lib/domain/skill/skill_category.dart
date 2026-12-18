/// Predefined hobby/skill categories.
/// Stored as string in Firestore; displayed via displayName in UI.
enum SkillCategory {
  artsAndCrafts('Arts and Crafts'),
  music('Music'),
  sportsFitness('Sports and Fitness'),
  photography('Photography'),
  technology('Technology'),
  cookingBaking('Cooking and Baking'),
  gardening('Gardening'),
  outdoorActivities('Outdoor Activities'),
  gaming('Gaming'),
  other('Other');

  final String displayName;
  const SkillCategory(this.displayName);

  /// Parse from Firestore string value.
  /// Returns [SkillCategory.other] if value is unrecognized.
  static SkillCategory fromString(String value) {
    return SkillCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SkillCategory.other,
    );
  }
}
