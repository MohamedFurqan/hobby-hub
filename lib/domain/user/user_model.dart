/// Immutable user profile entity for Firestore.
class UserModel {
  final String uid;
  final String displayName;
  final String? bio;
  final String? location;
  final String? photoUrl;
  final String? createdAt;
  final String? updatedAt;

  const UserModel({
    required this.uid,
    required this.displayName,
    this.bio,
    this.location,
    this.photoUrl,
    this.createdAt,
    this.updatedAt,
  });

  /// Factory for creating new profiles (no timestamps yet).
  factory UserModel.create({
    required String uid,
    required String displayName,
    String? bio,
    String? location,
    String? photoUrl,
  }) => UserModel(
    uid: uid,
    displayName: displayName,
    bio: bio,
    location: location,
    photoUrl: photoUrl,
  );

  /// Deserializes from Firestore document data.
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: json['uid'] as String,
      displayName: json['displayName'] as String,
      bio: json['bio'] as String?,
      location: json['location'] as String?,
      photoUrl: json['photoUrl'] as String?,
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
    );
  }

  /// Serializes to Map for Firestore writes.
  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'displayName': displayName,
      if (bio != null) 'bio': bio,
      if (location != null) 'location': location,
      if (photoUrl != null) 'photoUrl': photoUrl,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
    };
  }

  /// Creates a copy with specified fields replaced.
  UserModel copyWith({
    String? uid,
    String? displayName,
    String? bio,
    String? location,
    String? photoUrl,
    String? createdAt,
    String? updatedAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
      location: location ?? this.location,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserModel &&
          runtimeType == other.runtimeType &&
          uid == other.uid &&
          displayName == other.displayName &&
          bio == other.bio &&
          location == other.location &&
          photoUrl == other.photoUrl &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    uid,
    displayName,
    bio,
    location,
    photoUrl,
    createdAt,
    updatedAt,
  );

  @override
  String toString() =>
      'UserModel(uid: $uid, displayName: $displayName, bio: $bio, '
      'location: $location, photoUrl: ${photoUrl != null ? "[Base64]" : null}, '
      'createdAt: $createdAt, updatedAt: $updatedAt)';
}
