/// Immutable session entity for Firestore subcollection.
class SessionModel {
  final String? sessionId;
  final String userId;
  final String skillId;
  final String skillName;
  final String title;
  final DateTime sessionDate;
  final int durationMinutes;
  final String? notes;
  final String? imageBase64;
  final String? createdAt;
  final String? updatedAt;

  const SessionModel({
    this.sessionId,
    required this.userId,
    required this.skillId,
    required this.skillName,
    required this.title,
    required this.sessionDate,
    required this.durationMinutes,
    this.notes,
    this.imageBase64,
    this.createdAt,
    this.updatedAt,
  });

  /// Factory for creating new sessions (no ID or timestamps yet).
  factory SessionModel.create({
    required String userId,
    required String skillId,
    required String skillName,
    required String title,
    required DateTime sessionDate,
    required int durationMinutes,
    String? notes,
    String? imageBase64,
  }) => SessionModel(
    userId: userId,
    skillId: skillId,
    skillName: skillName,
    title: title.trim(),
    sessionDate: sessionDate,
    durationMinutes: durationMinutes,
    notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
    imageBase64: imageBase64,
  );

  /// Deserializes from Firestore document data.
  factory SessionModel.fromJson(Map<String, dynamic> json, String id) {
    return SessionModel(
      sessionId: id,
      userId: json['userId'] as String,
      skillId: json['skillId'] as String,
      skillName: json['skillName'] as String,
      title: json['title'] as String,
      sessionDate: DateTime.parse(json['sessionDate'] as String),
      durationMinutes: json['durationMinutes'] as int,
      notes: json['notes'] as String?,
      imageBase64: json['imageBase64'] as String?,
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
    );
  }

  /// Serializes to Map for Firestore writes.
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'skillId': skillId,
      'skillName': skillName,
      'title': title,
      'sessionDate': sessionDate.toIso8601String(),
      'durationMinutes': durationMinutes,
      if (notes != null) 'notes': notes,
      if (imageBase64 != null) 'imageBase64': imageBase64,
    };
  }

  /// Creates a copy with specified fields replaced.
  SessionModel copyWith({
    String? sessionId,
    String? userId,
    String? skillId,
    String? skillName,
    String? title,
    DateTime? sessionDate,
    int? durationMinutes,
    String? notes,
    bool clearNotes = false,
    String? imageBase64,
    bool clearImage = false,
    String? createdAt,
    String? updatedAt,
  }) {
    return SessionModel(
      sessionId: sessionId ?? this.sessionId,
      userId: userId ?? this.userId,
      skillId: skillId ?? this.skillId,
      skillName: skillName ?? this.skillName,
      title: title ?? this.title,
      sessionDate: sessionDate ?? this.sessionDate,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      notes: clearNotes ? null : (notes ?? this.notes),
      imageBase64: clearImage ? null : (imageBase64 ?? this.imageBase64),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionModel &&
          runtimeType == other.runtimeType &&
          sessionId == other.sessionId &&
          userId == other.userId &&
          skillId == other.skillId &&
          skillName == other.skillName &&
          title == other.title &&
          sessionDate == other.sessionDate &&
          durationMinutes == other.durationMinutes &&
          notes == other.notes &&
          imageBase64 == other.imageBase64 &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    sessionId,
    userId,
    skillId,
    skillName,
    title,
    sessionDate,
    durationMinutes,
    notes,
    imageBase64,
    createdAt,
    updatedAt,
  );

  @override
  String toString() =>
      'SessionModel(id: $sessionId, title: $title, skill: $skillName, '
      'date: $sessionDate, duration: ${durationMinutes}min, userId: $userId)';
}
