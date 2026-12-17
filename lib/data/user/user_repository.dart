import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:hobby_hub/domain/user/user_model.dart';
import 'package:hobby_hub/domain/user/profile_result.dart';

/// Data layer repository for user profile CRUD and image management.
class UserRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final ImagePicker _imagePicker;
  final ImageCropper _imageCropper;

  UserRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    ImagePicker? imagePicker,
    ImageCropper? imageCropper,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _imagePicker = imagePicker ?? ImagePicker(),
       _imageCropper = imageCropper ?? ImageCropper();

  /// Reference to current user's profile document.
  DocumentReference<Map<String, dynamic>> get _userDoc {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('No authenticated user');
    return _firestore.collection('users').doc(uid);
  }

  /// Check if current user has a profile document.
  Future<bool> hasProfile() async {
    try {
      final doc = await _userDoc.get();
      return doc.exists;
    } catch (_) {
      return false;
    }
  }

  /// Get current user's profile.
  Future<ProfileResult> getProfile() async {
    try {
      final doc = await _userDoc.get();
      if (!doc.exists) {
        return const ProfileFailure(
          'Profile not found. Please create your profile.',
        );
      }
      final data = doc.data()!;
      // Convert Firestore Timestamps to ISO8601 strings
      data['createdAt'] = (data['createdAt'] as Timestamp?)
          ?.toDate()
          .toIso8601String();
      data['updatedAt'] = (data['updatedAt'] as Timestamp?)
          ?.toDate()
          .toIso8601String();
      // Ensure UID is present (may be missing if doc was created externally)
      data['uid'] ??= _auth.currentUser!.uid;
      return ProfileSuccess(user: UserModel.fromJson(data));
    } on FirebaseException catch (e) {
      return ProfileFailure(_mapFirestoreError(e));
    } catch (_) {
      return const ProfileFailure('Failed to load profile. Please try again.');
    }
  }

  /// Create new profile for authenticated user.
  Future<ProfileResult> createProfile({
    required String displayName,
    String? bio,
    String? location,
    String? photoBase64,
  }) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        return const ProfileFailure(
          'You must be logged in to create a profile.',
        );
      }

      final user = UserModel.create(
        uid: uid,
        displayName: displayName.trim(),
        bio: bio?.trim().isEmpty == true ? null : bio?.trim(),
        location: location?.trim().isEmpty == true ? null : location?.trim(),
        photoUrl: photoBase64,
      );

      // Merge ensures we don't overwrite if doc somehow exists
      await _userDoc.set({
        ...user.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: false));

      return ProfileSuccess(user: user);
    } on FirebaseException catch (e) {
      return ProfileFailure(_mapFirestoreError(e));
    } catch (_) {
      return const ProfileFailure(
        'Failed to create profile. Please try again.',
      );
    }
  }

  Future<ProfileResult> updateProfile({
    String? displayName,
    String? bio,
    String? location,
    String? photoBase64,
    bool removePhoto = false,
  }) async {
    try {
      final updates = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (displayName != null) {
        updates['displayName'] = displayName.trim();
      }
      if (bio != null) {
        if (bio.trim().isEmpty) {
          updates['bio'] = null;
        } else {
          updates['bio'] = bio.trim();
        }
      }
      if (location != null) {
        if (location.trim().isEmpty) {
          updates['location'] = null;
        } else {
          updates['location'] = location.trim();
        }
      }
      if (removePhoto) {
        updates['photoUrl'] = null;
      } else if (photoBase64 != null) {
        updates['photoUrl'] = photoBase64;
      }

      await _userDoc.update(updates);

      // Fetch updated profile to return fresh data
      return await getProfile();
    } on FirebaseException catch (e) {
      return ProfileFailure(_mapFirestoreError(e));
    } catch (_) {
      return const ProfileFailure(
        'Failed to update profile. Please try again.',
      );
    }
  }

  /// Pick and compress image, returning Base64 string or null if cancelled.
  Future<String?> pickAndCompressImage() async {
    // Pick image from gallery
    final pickedFile = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512, // Pre-limit to reduce processing
      maxHeight: 512,
    );

    if (pickedFile == null) {
      return null;
    }

    // Validate file size before compression (reject >500KB raw)
    final bytes = await pickedFile.readAsBytes();
    if (bytes.length > 500 * 1024) {
      throw Exception(
        'Selected image is too large. Please choose a smaller image.',
      );
    }

    // Crop to square and compress
    final croppedFile = await _imageCropper.cropImage(
      sourcePath: pickedFile.path,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      maxWidth: 256,
      maxHeight: 256,
      compressQuality: 70,
      compressFormat: ImageCompressFormat.jpg,
    );

    if (croppedFile == null) return null; // Crop cancelled

    // Read compressed bytes and encode to Base64
    final compressedBytes = await File(croppedFile.path).readAsBytes();

    // Final size check after compression
    if (compressedBytes.length > 100 * 1024) {
      throw Exception(
        'Compressed image still too large. Please try a different image.',
      );
    }

    return 'data:image/jpeg;base64,${base64Encode(compressedBytes)}';
  }

  /// Maps Firestore error codes to user-friendly messages.
  String _mapFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'You do not have permission to access this profile.';
      case 'not-found':
        return 'Profile not found.';
      case 'unavailable':
        return 'Network error. Please check your connection.';
      case 'deadline-exceeded':
        return 'Request timed out. Please try again.';
      default:
        return 'An error occurred. Please try again later.';
    }
  }
}
