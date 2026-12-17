import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hobby_hub/core/providers/user_providers.dart';
import 'package:hobby_hub/domain/user/profile_result.dart';
import 'package:hobby_hub/presentation/shared/widgets/app_button.dart';
import 'package:hobby_hub/presentation/shared/widgets/app_text_field.dart';

class CreateProfileScreen extends ConsumerStatefulWidget {
  const CreateProfileScreen({super.key});

  @override
  ConsumerState<CreateProfileScreen> createState() =>
      _CreateProfileScreenState();
}

class _CreateProfileScreenState extends ConsumerState<CreateProfileScreen> {
  final _displayNameController = TextEditingController();
  final _bioController = TextEditingController();
  final _locationController = TextEditingController();

  String? _displayNameError;
  String? _selectedImageBase64;

  @override
  void dispose() {
    _displayNameController.dispose();
    _bioController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  /// Validates required fields locally before calling provider.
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

  Future<void> _handleSave() async {
    if (!_validate()) return;

    await ref
        .read(createProfileNotifierProvider.notifier)
        .create(
          displayName: _displayNameController.text.trim(),
          bio: _bioController.text.trim().isEmpty
              ? null
              : _bioController.text.trim(),
          location: _locationController.text.trim().isEmpty
              ? null
              : _locationController.text.trim(),
          photoBase64: _selectedImageBase64,
        );
  }

  @override
  Widget build(BuildContext context) {
    // Watch image picker state for preview
    final imageState = ref.watch(imagePickerNotifierProvider);
    // Sync selected image from provider to local state for preview
    if (imageState.hasValue &&
        imageState.value != null &&
        _selectedImageBase64 != imageState.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() => _selectedImageBase64 = imageState.value);
      });
    }
    // Clear local preview if provider was cleared
    if (imageState.hasValue &&
        imageState.value == null &&
        _selectedImageBase64 != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() => _selectedImageBase64 = null);
      });
    }

    final createState = ref.watch(createProfileNotifierProvider);
    final isLoading = createState.isLoading;

    // Listen for failures
    ref.listen<AsyncValue<ProfileResult>>(createProfileNotifierProvider, (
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
      appBar: AppBar(title: const Text('Create Your Profile')),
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
                    backgroundImage: _selectedImageBase64 != null
                        ? MemoryImage(
                            base64Decode(_selectedImageBase64!.split(',').last),
                          )
                        : null,
                    child: _selectedImageBase64 == null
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
              Center(
                child: TextButton(
                  onPressed: isLoading ? null : _handlePickImage,
                  child: Text(
                    _selectedImageBase64 != null
                        ? 'Change Photo'
                        : 'Add Profile Photo',
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Display name (required)
              AppTextField(
                controller: _displayNameController,
                label: 'Display Name *',
                hint: 'How should others see you?',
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
                text: 'Create Profile',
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
