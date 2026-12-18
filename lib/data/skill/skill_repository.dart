import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hobby_hub/domain/skill/skill_model.dart';
import 'package:hobby_hub/domain/skill/skill_result.dart';

/// Data layer repository for skill CRUD on users/{uid}/skills subcollection.
class SkillRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  SkillRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  /// Reference to current user's skills subcollection.
  CollectionReference<Map<String, dynamic>> get _skillsCollection {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('No authenticated user');
    return _firestore.collection('users').doc(uid).collection('skills');
  }

  /// Stream of current user's skills, ordered by creation date descending.
  Stream<List<SkillModel>> watchSkills() {
    return _skillsCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            // Convert Firestore Timestamps to ISO8601 strings
            data['createdAt'] = (data['createdAt'] as Timestamp?)
                ?.toDate()
                .toIso8601String();
            data['updatedAt'] = (data['updatedAt'] as Timestamp?)
                ?.toDate()
                .toIso8601String();
            return SkillModel.fromJson(data, doc.id);
          }).toList(),
        );
  }

  /// Get a single skill by ID.
  Future<SkillResult> getSkill(String skillId) async {
    try {
      final doc = await _skillsCollection.doc(skillId).get();
      if (!doc.exists) {
        return const SkillFailure('Skill not found.');
      }
      final data = doc.data()!;
      data['createdAt'] = (data['createdAt'] as Timestamp?)
          ?.toDate()
          .toIso8601String();
      data['updatedAt'] = (data['updatedAt'] as Timestamp?)
          ?.toDate()
          .toIso8601String();
      return SkillSuccess(skill: SkillModel.fromJson(data, doc.id));
    } on FirebaseException catch (e) {
      return SkillFailure(_mapFirestoreError(e));
    } catch (_) {
      return const SkillFailure('Failed to load skill. Please try again.');
    }
  }

  /// Check if a skill with the given name already exists for current user.
  /// Excludes [excludeSkillId] to allow same-name check during edits.
  Future<bool> hasDuplicateName(String name, {String? excludeSkillId}) async {
    try {
      var query = _skillsCollection
          .where('name', isEqualTo: name.trim())
          .limit(1);
      final snapshot = await query.get();
      if (snapshot.docs.isEmpty) return false;
      // If editing, exclude the current skill from duplicate check
      if (excludeSkillId != null && snapshot.docs.first.id == excludeSkillId) {
        return false;
      }
      return true;
    } catch (_) {
      return false; // Fail open: allow operation, let server enforce uniqueness if needed
    }
  }

  /// Create a new skill. Returns created skill with populated ID.
  Future<SkillResult> createSkill(SkillModel skill) async {
    try {
      // Check for duplicate name
      final isDuplicate = await hasDuplicateName(skill.name);
      if (isDuplicate) {
        return const SkillFailure('You already have a skill with this name.');
      }

      final docRef = await _skillsCollection.add({
        ...skill.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Return model with populated ID
      final createdSkill = skill.copyWith(skillId: docRef.id);
      return SkillSuccess(skill: createdSkill);
    } on FirebaseException catch (e) {
      return SkillFailure(_mapFirestoreError(e));
    } catch (_) {
      return const SkillFailure('Failed to create skill. Please try again.');
    }
  }

  /// Update an existing skill. Preserves createdAt, updates updatedAt.
  Future<SkillResult> updateSkill(String skillId, SkillModel skill) async {
    try {
      // Check for duplicate name (excluding current skill)
      final isDuplicate = await hasDuplicateName(
        skill.name,
        excludeSkillId: skillId,
      );
      if (isDuplicate) {
        return const SkillFailure(
          'You already have another skill with this name.',
        );
      }

      await _skillsCollection.doc(skillId).update({
        ...skill.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Fetch updated skill to return fresh data with server timestamp
      return await getSkill(skillId);
    } on FirebaseException catch (e) {
      return SkillFailure(_mapFirestoreError(e));
    } catch (_) {
      return const SkillFailure('Failed to update skill. Please try again.');
    }
  }

  /// Delete a skill by ID.
  Future<SkillResult> deleteSkill(String skillId) async {
    try {
      await _skillsCollection.doc(skillId).delete();
      return const SkillSuccess();
    } on FirebaseException catch (e) {
      return SkillFailure(_mapFirestoreError(e));
    } catch (_) {
      return const SkillFailure('Failed to delete skill. Please try again.');
    }
  }

  /// Maps Firestore error codes to user-friendly messages.
  String _mapFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'You do not have permission to perform this action.';
      case 'not-found':
        return 'Skill not found. It may have been deleted.';
      case 'unavailable':
        return 'Network error. Please check your connection.';
      case 'deadline-exceeded':
        return 'Request timed out. Please try again.';
      default:
        return 'An error occurred. Please try again later.';
    }
  }
}
