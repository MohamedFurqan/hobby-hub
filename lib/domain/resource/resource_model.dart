import 'package:flutter/material.dart';

/// Type of a saved resource. URL-only for Module 08.
enum ResourceType {
  website,
  article,
  videoTutorial;

  String get displayName {
    switch (this) {
      case ResourceType.website:
        return 'Website';
      case ResourceType.article:
        return 'Article';
      case ResourceType.videoTutorial:
        return 'Video Tutorial';
    }
  }

  IconData get icon {
    switch (this) {
      case ResourceType.website:
        return Icons.language;
      case ResourceType.article:
        return Icons.article_outlined;
      case ResourceType.videoTutorial:
        return Icons.play_circle_outline;
    }
  }

  static ResourceType fromString(String value) {
    return ResourceType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => ResourceType.website,
    );
  }
}

/// Immutable resource entity for Firestore subcollection users/{uid}/resources.
class ResourceModel {
  final String? resourceId;
  final String userId;
  final String title;
  final String? description;
  final ResourceType resourceType;
  final String url;
  final String skillId;
  final String
  skillName; // Denormalized, matches SessionModel.skillName pattern
  final String? sessionId;
  final String? sessionTitle; // Denormalized, optional
  final String? createdAt;
  final String? updatedAt;

  const ResourceModel({
    this.resourceId,
    required this.userId,
    required this.title,
    this.description,
    required this.resourceType,
    required this.url,
    required this.skillId,
    required this.skillName,
    this.sessionId,
    this.sessionTitle,
    this.createdAt,
    this.updatedAt,
  });

  /// Factory for creating new resources (no ID or timestamps yet).
  factory ResourceModel.create({
    required String userId,
    required String title,
    String? description,
    required ResourceType resourceType,
    required String url,
    required String skillId,
    required String skillName,
    String? sessionId,
    String? sessionTitle,
  }) => ResourceModel(
    userId: userId,
    title: title.trim(),
    description: description?.trim().isEmpty == true
        ? null
        : description?.trim(),
    resourceType: resourceType,
    url: url.trim(),
    skillId: skillId,
    skillName: skillName,
    sessionId: sessionId,
    sessionTitle: sessionTitle,
  );

  /// Deserializes from Firestore document data.
  factory ResourceModel.fromJson(Map<String, dynamic> json, String id) {
    return ResourceModel(
      resourceId: id,
      userId: json['userId'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      resourceType: ResourceType.fromString(
        json['resourceType'] as String? ?? 'website',
      ),
      url: json['url'] as String,
      skillId: json['skillId'] as String,
      skillName: json['skillName'] as String? ?? '',
      sessionId: json['sessionId'] as String?,
      sessionTitle: json['sessionTitle'] as String?,
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
    );
  }

  /// Serializes to Map for Firestore writes.
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'title': title,
      'resourceType': resourceType.name,
      'url': url,
      'skillId': skillId,
      'skillName': skillName,
      if (description != null) 'description': description,
      if (sessionId != null) 'sessionId': sessionId,
      if (sessionTitle != null) 'sessionTitle': sessionTitle,
    };
  }

  /// Creates a copy with specified fields replaced.
  ResourceModel copyWith({
    String? resourceId,
    String? userId,
    String? title,
    String? description,
    bool clearDescription = false,
    ResourceType? resourceType,
    String? url,
    String? skillId,
    String? skillName,
    String? sessionId,
    bool clearSession = false,
    String? sessionTitle,
    bool clearSessionTitle = false,
    String? createdAt,
    String? updatedAt,
  }) {
    return ResourceModel(
      resourceId: resourceId ?? this.resourceId,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: clearDescription ? null : (description ?? this.description),
      resourceType: resourceType ?? this.resourceType,
      url: url ?? this.url,
      skillId: skillId ?? this.skillId,
      skillName: skillName ?? this.skillName,
      sessionId: clearSession ? null : (sessionId ?? this.sessionId),
      sessionTitle: clearSessionTitle
          ? null
          : (sessionTitle ?? this.sessionTitle),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResourceModel &&
          runtimeType == other.runtimeType &&
          resourceId == other.resourceId &&
          userId == other.userId &&
          title == other.title &&
          description == other.description &&
          resourceType == other.resourceType &&
          url == other.url &&
          skillId == other.skillId &&
          skillName == other.skillName &&
          sessionId == other.sessionId &&
          sessionTitle == other.sessionTitle &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    resourceId,
    userId,
    title,
    description,
    resourceType,
    url,
    skillId,
    skillName,
    sessionId,
    sessionTitle,
    createdAt,
    updatedAt,
  );

  @override
  String toString() =>
      'ResourceModel(id: $resourceId, title: $title, type: ${resourceType.name}, '
      'skill: $skillName, userId: $userId)';
}
