import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hobby_hub/domain/skill/skill_category.dart';
import 'package:hobby_hub/domain/skill/skill_model.dart';
import 'package:flutter/foundation.dart';

/// Represents a discoverable skill with its owner's public profile info.
class DiscoveredSkill {
  final SkillModel skill;
  final String ownerDisplayName;
  final String? ownerPhotoUrl;
  final String? ownerLocation;

  const DiscoveredSkill({
    required this.skill,
    required this.ownerDisplayName,
    this.ownerPhotoUrl,
    this.ownerLocation,
  });
}

/// Data layer repository for discovering skills across all users.
/// Uses collection group queries on users/{uid}/skills subcollections.
class DiscoveryRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  DiscoveryRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  /// Current user's UID. Returns null if not authenticated.
  String? get _currentUid => _auth.currentUser?.uid;

  /// Discover skills with optional category filter.
  Future<List<DiscoveredSkill>> discoverSkills({
    SkillCategory? category,
    String? searchQuery,
    String? locationFilter,
    int limit = 20,
  }) async {
    try {
      // Build base query: only discoverable skills
      Query<Map<String, dynamic>> query = _firestore
          .collectionGroup('skills')
          .where('isDiscoverable', isEqualTo: true);

      // Apply server-side category filter if provided
      if (category != null) {
        query = query.where('category', isEqualTo: category.name);
      }

      // Limit results to prevent excessive reads
      query = query.limit(limit);

      final snapshot = await query.get();
      debugPrint('DISCOVERY: got ${snapshot.docs.length} docs from query');
      final currentUid = _currentUid;
      debugPrint('DISCOVERY: currentUid=$currentUid');

      // Process each skill document
      final results = <DiscoveredSkill>[];
      for (final doc in snapshot.docs) {
        final data = doc.data();

        // Skip current user's own skills
        final skillUserId = data['userId'] as String?;
        debugPrint(
          'DISCOVERY: skill doc ${doc.id} userId=$skillUserId isDiscoverable=${data['isDiscoverable']}',
        );
        if (skillUserId == null || skillUserId == currentUid) continue;

        // Deserialize skill (treat missing isDiscoverable as false for safety)
        final isDiscoverable = data['isDiscoverable'] as bool? ?? false;
        if (!isDiscoverable) continue;

        // Convert timestamps
        data['createdAt'] = (data['createdAt'] as Timestamp?)
            ?.toDate()
            .toIso8601String();
        data['updatedAt'] = (data['updatedAt'] as Timestamp?)
            ?.toDate()
            .toIso8601String();

        final skill = SkillModel.fromJson(data, doc.id);

        // Client-side name search (case-insensitive substring)
        if (searchQuery != null && searchQuery.trim().isNotEmpty) {
          final normalizedQuery = searchQuery.trim().toLowerCase();
          if (!skill.name.toLowerCase().contains(normalizedQuery)) {
            continue;
          }
        }

        // Fetch owner's public profile info
        final ownerProfile = await _getPublicProfile(skillUserId);
        if (ownerProfile == null) continue; // Skip if profile doesn't exist

        // Client-side location filter
        if (locationFilter != null && locationFilter.trim().isNotEmpty) {
          final normalizedLocation = locationFilter.trim().toLowerCase();
          final ownerLoc = ownerProfile['location'] as String?;
          if (ownerLoc == null ||
              !ownerLoc.toLowerCase().contains(normalizedLocation)) {
            continue;
          }
        }

        results.add(
          DiscoveredSkill(
            skill: skill,
            ownerDisplayName:
                ownerProfile['displayName'] as String? ?? 'Unknown',
            ownerPhotoUrl: ownerProfile['photoUrl'] as String?,
            ownerLocation: ownerProfile['location'] as String?,
          ),
        );
      }

      return results;
    } on FirebaseException catch (e) {
      debugPrint('═══════════════════════════════════════════════════════');
      debugPrint('DISCOVERY FIRESTORE ERROR');
      debugPrint('code: ${e.code}');
      debugPrint('message: ${e.message}');
      debugPrint('toString: ${e.toString()}');
      debugPrint('═══════════════════════════════════════════════════════');
      rethrow; // Let provider handle error mapping
    }
  }

  /// Get a single discovered skill with owner info by skill ID and owner UID.
  Future<DiscoveredSkill?> getDiscoveredSkill(
    String userId,
    String skillId,
  ) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('skills')
          .doc(skillId)
          .get();

      if (!doc.exists) return null;

      final data = doc.data()!;
      final isDiscoverable = data['isDiscoverable'] as bool? ?? false;
      if (!isDiscoverable) return null; // Private skill

      // Convert timestamps
      data['createdAt'] = (data['createdAt'] as Timestamp?)
          ?.toDate()
          .toIso8601String();
      data['updatedAt'] = (data['updatedAt'] as Timestamp?)
          ?.toDate()
          .toIso8601String();

      final skill = SkillModel.fromJson(data, doc.id);

      debugPrint(
        'DISCOVERY: profile read ok for $userId → displayName=${data['displayName']}',
      );

      // Fetch owner's public profile
      final ownerProfile = await _getPublicProfile(userId);
      if (ownerProfile == null) return null;

      return DiscoveredSkill(
        skill: skill,
        ownerDisplayName: ownerProfile['displayName'] as String? ?? 'Unknown',
        ownerPhotoUrl: ownerProfile['photoUrl'] as String?,
        ownerLocation: ownerProfile['location'] as String?,
      );
    } on FirebaseException catch (_) {
      return null; // Gracefully handle missing/deleted skills
    }
  }

  /// Fetch only public-safe profile fields for display in discovery.
  Future<Map<String, dynamic>?> _getPublicProfile(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();

      if (!doc.exists) return null;

      final data = doc.data()!;
      return {
        'displayName': data['displayName'],
        'photoUrl': data['photoUrl'], // May be null; that's fine
        'location': data['location'], // May be null; filtered client-side
      };
    } catch (_) {
      return null;
    }
  }
}
