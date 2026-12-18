import 'package:hobby_hub/domain/skill/skill_category.dart';

/// Immutable skill entity for Firestore subcollection.
class SkillModel {
  final String? skillId; // Null until saved to Firestore
  final String userId;
  final String name;
  final SkillCategory category;
  final int proficiencyLevel; // 1-5
  final String? description;
  final bool isDiscoverable;
  final String? createdAt; // ISO8601, server-set
  final String? updatedAt; // ISO8601, server-set

  const SkillModel({
    this.skillId,
    required this.userId,
    required this.name,
    required this.category,
    required this.proficiencyLevel,
    this.description,
    this.isDiscoverable = false,
    this.createdAt,
    this.updatedAt,
  });

  /// Factory for creating new skills (no ID or timestamps yet).
  factory SkillModel.create({
    required String userId,
    required String name,
    required SkillCategory category,
    required int proficiencyLevel,
    String? description,
    bool isDiscoverable = false,
  }) => SkillModel(
    userId: userId,
    name: name.trim(),
    category: category,
    proficiencyLevel: proficiencyLevel,
    description: description?.trim().isEmpty == true
        ? null
        : description?.trim(),
    isDiscoverable: isDiscoverable,
  );

  /// Deserializes from Firestore document data.
  factory SkillModel.fromJson(Map<String, dynamic> json, String id) {
    return SkillModel(
      skillId: id,
      userId: json['userId'] as String,
      name: json['name'] as String,
      category: SkillCategory.fromString(json['category'] as String),
      proficiencyLevel: json['proficiencyLevel'] as int,
      description: json['description'] as String?,
      isDiscoverable: json['isDiscoverable'] as bool? ?? false,
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
    );
  }

  /// Serializes to Map for Firestore writes.
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'name': name,
      'category': category.name,
      'proficiencyLevel': proficiencyLevel,
      if (description != null) 'description': description,
      'isDiscoverable': isDiscoverable,
    };
  }

  /// Creates a copy with specified fields replaced.
  SkillModel copyWith({
    String? skillId,
    String? userId,
    String? name,
    SkillCategory? category,
    int? proficiencyLevel,
    String? description,
    bool? isDiscoverable,
    bool clearDescription = false,
    String? createdAt,
    String? updatedAt,
  }) {
    return SkillModel(
      skillId: skillId ?? this.skillId,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      category: category ?? this.category,
      proficiencyLevel: proficiencyLevel ?? this.proficiencyLevel,
      description: clearDescription ? null : (description ?? this.description),
      isDiscoverable: isDiscoverable ?? this.isDiscoverable,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SkillModel &&
          runtimeType == other.runtimeType &&
          skillId == other.skillId &&
          userId == other.userId &&
          name == other.name &&
          category == other.category &&
          proficiencyLevel == other.proficiencyLevel &&
          description == other.description &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    skillId,
    userId,
    name,
    category,
    proficiencyLevel,
    description,
    createdAt,
    updatedAt,
  );

  @override
  String toString() =>
      'SkillModel(id: $skillId, name: $name, category: ${category.displayName}, '
      'proficiency: $proficiencyLevel, userId: $userId)';
}
