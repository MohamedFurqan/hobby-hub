import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hobby_hub/domain/resource/resource_model.dart';
import 'package:hobby_hub/domain/resource/resource_result.dart';

/// Data layer repository for resource CRUD on users/{uid}/resources subcollection.
class ResourceRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  ResourceRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  /// Reference to current user's resources subcollection.
  CollectionReference<Map<String, dynamic>> get _resourcesCollection {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('No authenticated user');
    return _firestore.collection('users').doc(uid).collection('resources');
  }

  /// Current user's UID. Throws if not authenticated.
  String get _currentUid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('No authenticated user');
    return uid;
  }

  /// Stream of current user's resources, ordered by creation date descending.
  Stream<List<ResourceModel>> watchResources() {
    return _resourcesCollection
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
            return ResourceModel.fromJson(data, doc.id);
          }).toList(),
        );
  }

  /// Get a single resource by ID.
  ///
  /// Uses [Source.cache] so this never blocks on the network — offline it
  /// returns the cached document if available. Falls back to a server fetch
  /// when the cache has no copy (online only).
  Future<ResourceResult> getResource(String resourceId) async {
    try {
      // Try cache first (offline-safe)
      DocumentSnapshot<Map<String, dynamic>>? doc;
      try {
        doc = await _resourcesCollection
            .doc(resourceId)
            .get(const GetOptions(source: Source.cache));
      } catch (_) {
        doc = null;
      }

      // If cache missed (or threw), try server (will fail fast if offline)
      if (doc == null || !doc.exists) {
        try {
          doc = await _resourcesCollection
              .doc(resourceId)
              .get()
              .timeout(const Duration(seconds: 5));
        } catch (_) {
          // Server fetch failed too — if we had a cached doc use it, else fail
          if (doc == null || !doc.exists) {
            return const ResourceFailure('Resource not found.');
          }
        }
      }

      if (!doc.exists) {
        return const ResourceFailure('Resource not found.');
      }
      final data = doc.data()!;
      data['createdAt'] = (data['createdAt'] as Timestamp?)
          ?.toDate()
          .toIso8601String();
      data['updatedAt'] = (data['updatedAt'] as Timestamp?)
          ?.toDate()
          .toIso8601String();
      return ResourceSuccess(resource: ResourceModel.fromJson(data, doc.id));
    } on FirebaseException catch (e) {
      return ResourceFailure(_mapFirestoreError(e));
    } catch (_) {
      return const ResourceFailure(
        'Failed to load resource. Please try again.',
      );
    }
  }

  /// Validate that a skill belongs to the current user.
  /// Returns the skill name if valid, or null if invalid/deleted.
  ///
  /// Uses [Source.cache] so the check never blocks on the network.
  Future<String?> _validateSkillOwnership(String skillId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(_currentUid)
          .collection('skills')
          .doc(skillId)
          .get(const GetOptions(source: Source.cache))
          .timeout(const Duration(seconds: 2));
      if (!doc.exists) return null;
      return doc.data()?['name'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// Validate that a session belongs to the current user AND matches the skill.
  /// Returns the session title if valid, or null if invalid/deleted/mismatched.
  ///
  /// Uses [Source.cache] so the check never blocks on the network.
  Future<String?> _validateSessionOwnership(
    String sessionId,
    String expectedSkillId,
  ) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(_currentUid)
          .collection('sessions')
          .doc(sessionId)
          .get(const GetOptions(source: Source.cache))
          .timeout(const Duration(seconds: 2));
      if (!doc.exists) return null;
      final data = doc.data();
      if (data == null) return null;
      // Session must belong to the same skill as the resource
      if (data['skillId'] != expectedSkillId) return null;
      return data['title'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// Create a new resource. Validates skill (and optional session) ownership.
  Future<ResourceResult> createResource(ResourceModel resource) async {
    try {
      final skillName = await _validateSkillOwnership(resource.skillId);
      if (skillName == null) {
        return const ResourceFailure(
          'Selected skill does not belong to you or has been deleted.',
        );
      }

      String? sessionTitle;
      if (resource.sessionId != null) {
        sessionTitle = await _validateSessionOwnership(
          resource.sessionId!,
          resource.skillId,
        );
        if (sessionTitle == null) {
          return const ResourceFailure(
            'Selected session does not belong to you or does not match the skill.',
          );
        }
      }

      // Use validated names (ensures consistency)
      final validated = resource.copyWith(
        skillName: skillName,
        sessionTitle: sessionTitle,
      );

      // Generate the document ID client-side so the write can be queued
      // immediately when offline (collection.add() waits for the server).
      final docRef = _resourcesCollection.doc();
      await docRef.set({
        ...validated.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final created = validated.copyWith(resourceId: docRef.id);
      return ResourceSuccess(resource: created);
    } on FirebaseException catch (e) {
      return ResourceFailure(_mapFirestoreError(e));
    } catch (_) {
      return const ResourceFailure(
        'Failed to create resource. Please try again.',
      );
    }
  }

  /// Update an existing resource. Validates skill (and optional session) ownership.
  Future<ResourceResult> updateResource(
    String resourceId,
    ResourceModel resource,
  ) async {
    try {
      final skillName = await _validateSkillOwnership(resource.skillId);
      if (skillName == null) {
        return const ResourceFailure(
          'Selected skill does not belong to you or has been deleted.',
        );
      }

      String? sessionTitle;
      if (resource.sessionId != null) {
        sessionTitle = await _validateSessionOwnership(
          resource.sessionId!,
          resource.skillId,
        );
        if (sessionTitle == null) {
          return const ResourceFailure(
            'Selected session does not belong to you or does not match the skill.',
          );
        }
      }

      final validated = resource.copyWith(
        skillName: skillName,
        sessionTitle: sessionTitle,
      );

      await _resourcesCollection.doc(resourceId).update({
        ...validated.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Return the updated model directly — avoid a get() that could block
      // offline. The caller has the latest values in `validated`.
      final updated = validated.copyWith(resourceId: resourceId);
      return ResourceSuccess(resource: updated);
    } on FirebaseException catch (e) {
      return ResourceFailure(_mapFirestoreError(e));
    } catch (_) {
      return const ResourceFailure(
        'Failed to update resource. Please try again.',
      );
    }
  }

  /// Delete a resource by ID.
  Future<ResourceResult> deleteResource(String resourceId) async {
    try {
      await _resourcesCollection.doc(resourceId).delete();
      return const ResourceSuccess();
    } on FirebaseException catch (e) {
      return ResourceFailure(_mapFirestoreError(e));
    } catch (_) {
      return const ResourceFailure(
        'Failed to delete resource. Please try again.',
      );
    }
  }

  /// Maps Firestore error codes to user-friendly messages.
  String _mapFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'You do not have permission to perform this action.';
      case 'not-found':
        return 'Resource not found. It may have been deleted.';
      case 'unavailable':
        return 'Network error. Please check your connection.';
      case 'deadline-exceeded':
        return 'Request timed out. Please try again.';
      default:
        return 'An error occurred. Please try again later.';
    }
  }
}
