import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hobby_hub/data/user/user_repository.dart';
import 'package:hobby_hub/domain/session/session_model.dart';
import 'package:hobby_hub/domain/session/session_result.dart';

/// Data layer repository for session CRUD on users/{uid}/sessions subcollection.
class SessionRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final UserRepository _userRepository;

  SessionRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    UserRepository? userRepository,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _userRepository = userRepository ?? UserRepository();

  /// Reference to current user's sessions subcollection.
  CollectionReference<Map<String, dynamic>> get _sessionsCollection {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('No authenticated user');
    return _firestore.collection('users').doc(uid).collection('sessions');
  }

  /// Current user's UID. Throws if not authenticated.
  String get _currentUid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('No authenticated user');
    return uid;
  }

  /// Stream of current user's sessions, ordered by session date descending.
  Stream<List<SessionModel>> watchSessions() {
    return _sessionsCollection
        .orderBy('sessionDate', descending: true)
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
            return SessionModel.fromJson(data, doc.id);
          }).toList(),
        );
  }

  /// Get a single session by ID.
  Future<SessionResult> getSession(String sessionId) async {
    try {
      DocumentSnapshot<Map<String, dynamic>>? doc;
      try {
        doc = await _sessionsCollection
            .doc(sessionId)
            .get(const GetOptions(source: Source.cache));
      } catch (_) {
        doc = null;
      }

      if (doc == null || !doc.exists) {
        try {
          doc = await _sessionsCollection
              .doc(sessionId)
              .get()
              .timeout(const Duration(seconds: 5));
        } catch (_) {
          if (doc == null || !doc.exists) {
            return const SessionFailure('Session not found.');
          }
        }
      }

      if (!doc.exists) {
        return const SessionFailure('Session not found.');
      }
      final data = doc.data()!;
      data['createdAt'] = (data['createdAt'] as Timestamp?)
          ?.toDate()
          .toIso8601String();
      data['updatedAt'] = (data['updatedAt'] as Timestamp?)
          ?.toDate()
          .toIso8601String();
      return SessionSuccess(session: SessionModel.fromJson(data, doc.id));
    } on FirebaseException catch (e) {
      return SessionFailure(_mapFirestoreError(e));
    } catch (_) {
      return const SessionFailure('Failed to load session. Please try again.');
    }
  }

  /// Validate that a skill belongs to the current user.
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

  /// Create a new session. Validates skill ownership before writing.
  Future<SessionResult> createSession(SessionModel session) async {
    try {
      // Validate skill belongs to current user
      final skillName = await _validateSkillOwnership(session.skillId);
      if (skillName == null) {
        return const SessionFailure(
          'Selected skill does not belong to you or has been deleted.',
        );
      }

      // Use validated skill name (ensures consistency)
      final validatedSession = session.copyWith(skillName: skillName);

      // Generate the document ID client-side so the write can be queued
      final docRef = _sessionsCollection.doc();
      await docRef.set({
        ...validatedSession.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Return model with populated ID
      final createdSession = validatedSession.copyWith(sessionId: docRef.id);
      return SessionSuccess(session: createdSession);
    } on FirebaseException catch (e) {
      return SessionFailure(_mapFirestoreError(e));
    } catch (_) {
      return const SessionFailure(
        'Failed to create session. Please try again.',
      );
    }
  }

  /// Update an existing session. Validates skill ownership if skill changed.
  Future<SessionResult> updateSession(
    String sessionId,
    SessionModel session,
  ) async {
    try {
      // If skill changed, validate new skill ownership
      if (session.skillId != session.skillId) {}

      final skillName = await _validateSkillOwnership(session.skillId);
      if (skillName == null) {
        return const SessionFailure(
          'Selected skill does not belong to you or has been deleted.',
        );
      }

      final validatedSession = session.copyWith(skillName: skillName);

      await _sessionsCollection.doc(sessionId).update({
        ...validatedSession.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Return the validated model directly — avoid a get() that could hang offline.
      final updated = validatedSession.copyWith(sessionId: sessionId);
      return SessionSuccess(session: updated);
    } on FirebaseException catch (e) {
      return SessionFailure(_mapFirestoreError(e));
    } catch (_) {
      return const SessionFailure(
        'Failed to update session. Please try again.',
      );
    }
  }

  /// Delete a session by ID.
  Future<SessionResult> deleteSession(String sessionId) async {
    try {
      await _sessionsCollection.doc(sessionId).delete();
      return const SessionSuccess();
    } on FirebaseException catch (e) {
      return SessionFailure(_mapFirestoreError(e));
    } catch (_) {
      return const SessionFailure(
        'Failed to delete session. Please try again.',
      );
    }
  }

  /// Pick and compress image using existing UserRepository pipeline.
  /// Returns Base64 string or null if cancelled.
  Future<String?> pickSessionImage() async {
    return await _userRepository.pickAndCompressImage();
  }

  /// Maps Firestore error codes to user-friendly messages.
  String _mapFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'You do not have permission to perform this action.';
      case 'not-found':
        return 'Session not found. It may have been deleted.';
      case 'unavailable':
        return 'Network error. Please check your connection.';
      case 'deadline-exceeded':
        return 'Request timed out. Please try again.';
      default:
        return 'An error occurred. Please try again later.';
    }
  }
}
