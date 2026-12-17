import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hobby_hub/core/providers/user_providers.dart';
import 'package:hobby_hub/domain/user/profile_result.dart';
import 'package:hobby_hub/presentation/shared/widgets/app_button.dart';
import 'package:hobby_hub/presentation/shared/widgets/app_text_field.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _displayNameController = TextEditingController();
  final _bioController = TextEditingController();
  final _locationController = TextEditingController();

  String? _displayNameError;
  String? _currentPhotoBase64; // Existing photo from profile
  String? _newPhotoBase64; // Newly selected photo (not yet saved)
  bool _removePhoto = false; // Flag to delete existing photo

  @override
  void initState() {
    super.initState();
    // Pre-fill controllers after first frame when profile data is available
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProfileData());
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _bioController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _loadProfileData() {
    final profileAsync = ref.read(userProfileProvider);
    if (profileAsync.hasValue && profileAsync.value is ProfileSuccess) {
      final user = (profileAsync.value as ProfileSuccess).user;
      if (user != null) {
        setState(() {
          _displayNameController.text = user.displayName;
          _bioController.text = user.bio ?? '';
          _locationController.text = user.location ?? '';
          _currentPhotoBase64 = user.photoUrl;
        });
      }
    }
  }

  bool _validate() {
    setState(() => _displayNameError = null);

    final displayName = _displayNameController.text.trim();
    if (displayName.isEmpty) {
      setState(() => _displayNameError = 'Display name is required');
      return false;
    }
    if (displayName.length < 2 || displayName.length > 50) {
      setState(
        () => _displayNameError = 'Display name must be 2-50 characters',
      );
      return false;
    }
    return true;
  }

  Future<void> _handlePickImage() async {
    await ref.read(imagePickerNotifierProvider.notifier).pickImage();
  }

  void _handleRemovePhoto() {
    setState(() {
      _newPhotoBase64 = null;
      _removePhoto = true;
    });
    ref.read(imagePickerNotifierProvider.notifier).clear();
  }

  Future<void> _handleSave() async {
    if (!_validate()) return;

    await ref
        .read(updateProfileNotifierProvider.notifier)
        .update(
          displayName: _displayNameController.text.trim(),
          bio: _bioController.text.trim().isEmpty
              ? null
              : _bioController.text.trim(),
          location: _locationController.text.trim().isEmpty
              ? null
              : _locationController.text.trim(),
          photoBase64: _newPhotoBase64,
          removePhoto: _removePhoto,
        );
  }

  @override
  Widget build(BuildContext context) {
    // Sync new image from provider to local state
    final imageState = ref.watch(imagePickerNotifierProvider);
    if (imageState.hasValue &&
        imageState.value != null &&
        _newPhotoBase64 != imageState.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() {
          _newPhotoBase64 = imageState.value;
          _removePhoto = false; // New selection cancels removal
        });
      });
    }

    final updateState = ref.watch(updateProfileNotifierProvider);
    final isLoading = updateState.isLoading;

    // Determine which photo to display in preview
    String? displayPhoto;
    if (_removePhoto) {
      displayPhoto = null; // Show default avatar
    } else if (_newPhotoBase64 != null) {
      displayPhoto = _newPhotoBase64; // Show newly selected
    } else {
      displayPhoto = _currentPhotoBase64; // Show existing
    }

    // Listen for failures
    ref.listen<AsyncValue<ProfileResult>>(updateProfileNotifierProvider, (
      _,
      state,
    ) {
      if (state.hasValue && state.value is ProfileFailure) {
        final failure = state.value as ProfileFailure;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failure.message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });

    // Listen for image picker errors
    ref.listen<AsyncValue<String?>>(imagePickerNotifierProvider, (_, state) {
      if (state.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to process image: ${state.error}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),

              // Profile picture section
              Center(
                child: GestureDetector(
                  onTap: isLoading ? null : _handlePickImage,
                  child: CircleAvatar(
                    radius: 60,
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.primaryContainer,
                    backgroundImage: displayPhoto != null
                        ? MemoryImage(
                            base64Decode(displayPhoto.split(',').last),
                          )
                        : null,
                    child: displayPhoto == null
                        ? Icon(
                            Icons.camera_alt,
                            size: 40,
                            color: Theme.of(
                              context,
                            ).colorScheme.onPrimaryContainer,
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Photo action buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: isLoading ? null : _handlePickImage,
                    child: const Text('Change Photo'),
                  ),
                  if (displayPhoto != null) ...[
                    const SizedBox(width: 16),
                    TextButton(
                      onPressed: isLoading ? null : _handleRemovePhoto,
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                      child: const Text('Remove'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 24),

              // Display name (required)
              AppTextField(
                controller: _displayNameController,
                label: 'Display Name *',
                errorText: _displayNameError,
                onChanged: (_) => setState(() => _displayNameError = null),
              ),
              const SizedBox(height: 16),

              // Bio (optional)
              AppTextField(
                controller: _bioController,
                label: 'Bio',
                hint: 'Tell us about your hobbies...',
              ),
              const SizedBox(height: 16),

              // Location (optional)
              AppTextField(
                controller: _locationController,
                label: 'Location',
                hint: 'City or region (optional)',
              ),
              const SizedBox(height: 32),

              // Save button
              AppButton(
                text: 'Save Changes',
                isLoading: isLoading,
                onPressed: isLoading ? null : _handleSave,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
