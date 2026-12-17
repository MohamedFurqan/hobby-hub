import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hobby_hub/data/user/user_repository.dart';
import 'package:hobby_hub/domain/user/profile_result.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'user_providers.g.dart';

/// Provides the UserRepository instance.
@riverpod
UserRepository userRepository(Ref ref) {
  return UserRepository();
}

/// Checks if current authenticated user has a profile document.
@riverpod
Future<bool> hasProfile(Ref ref) async {
  final repository = ref.watch(userRepositoryProvider);
  return await repository.hasProfile();
}

/// Reactive stream of current user's profile data.
@riverpod
Stream<ProfileResult> userProfile(Ref ref) async* {
  final repository = ref.watch(userRepositoryProvider);
  yield await repository.getProfile();
}

/// Manages profile creation operation state and execution.
@riverpod
class CreateProfileNotifier extends _$CreateProfileNotifier {
  @override
  AsyncValue<ProfileResult> build() => const AsyncData(ProfileSuccess());

  Future<void> create({
    required String displayName,
    String? bio,
    String? location,
    String? photoBase64,
  }) async {
    state = const AsyncLoading();
    final repository = ref.read(userRepositoryProvider);
    final result = await repository.createProfile(
      displayName: displayName,
      bio: bio,
      location: location,
      photoBase64: photoBase64,
    );
    state = AsyncData(result);

    // Invalidate profile stream to trigger refresh after creation
    if (result is ProfileSuccess) {
      ref.invalidate(userProfileProvider);
      ref.invalidate(hasProfileProvider);
    }
  }
}

/// Manages profile update operation state and execution.
@riverpod
class UpdateProfileNotifier extends _$UpdateProfileNotifier {
  @override
  AsyncValue<ProfileResult> build() => const AsyncData(ProfileSuccess());

  Future<void> update({
    String? displayName,
    String? bio,
    String? location,
    String? photoBase64,
    bool removePhoto = false,
  }) async {
    state = const AsyncLoading();
    final repository = ref.read(userRepositoryProvider);
    final result = await repository.updateProfile(
      displayName: displayName,
      bio: bio,
      location: location,
      photoBase64: photoBase64,
      removePhoto: removePhoto,
    );
    state = AsyncData(result);

    // Invalidate profile stream to trigger refresh after update
    if (result is ProfileSuccess) {
      ref.invalidate(userProfileProvider);
    }
  }
}

/// Manages image picking and compression operation.
@riverpod
class ImagePickerNotifier extends _$ImagePickerNotifier {
  @override
  AsyncValue<String?> build() => const AsyncData(null);

  Future<void> pickImage() async {
    state = const AsyncLoading();
    try {
      final repository = ref.read(userRepositoryProvider);
      final base64 = await repository.pickAndCompressImage();
      state = AsyncData(base64);
    } catch (e) {
      state = AsyncError(e, StackTrace.current);
    }
  }

  void clear() {
    state = const AsyncData(null);
  }
}
