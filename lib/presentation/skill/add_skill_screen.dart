import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/core/providers/skill_providers.dart';
import 'package:hobby_hub/domain/skill/skill_category.dart';
import 'package:hobby_hub/domain/skill/skill_model.dart';
import 'package:hobby_hub/domain/skill/skill_result.dart';
import 'package:hobby_hub/presentation/shared/widgets/app_button.dart';
import 'package:hobby_hub/presentation/shared/widgets/app_text_field.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddSkillScreen extends ConsumerStatefulWidget {
  const AddSkillScreen({super.key});

  @override
  ConsumerState<AddSkillScreen> createState() => _AddSkillScreenState();
}

class _AddSkillScreenState extends ConsumerState<AddSkillScreen> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _isDiscoverable = false;

  SkillCategory? _selectedCategory;
  int _selectedProficiency = 3; // Default to Intermediate
  String? _nameError;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  bool _validate() {
    setState(() => _nameError = null);

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Skill name is required');
      return false;
    }
    if (name.length < 2 || name.length > 100) {
      setState(() => _nameError = 'Skill name must be 2-100 characters');
      return false;
    }
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a category')));
      return false;
    }
    return true;
  }

  Future<void> _handleSave() async {
    if (!_validate()) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return; // Should never happen due to route protection

    final skill = SkillModel.create(
      userId: uid,
      name: _nameController.text.trim(),
      category: _selectedCategory!,
      proficiencyLevel: _selectedProficiency,
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      isDiscoverable: _isDiscoverable,
    );

    await ref.read(createSkillNotifierProvider.notifier).create(skill);
  }

  @override
  Widget build(BuildContext context) {
    final createState = ref.watch(createSkillNotifierProvider);
    final isLoading = createState.isLoading;

    // Listen for success/failure
    ref.listen<AsyncValue<SkillResult>>(createSkillNotifierProvider, (
      _,
      state,
    ) {
      if (state.hasValue) {
        final result = state.value!;
        if (result is SkillSuccess) {
          context.go('/skills'); // Navigate back to list after success
        } else if (result is SkillFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.message),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Add Skill')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Skill name (required)
              AppTextField(
                controller: _nameController,
                label: 'Skill Name *',
                hint: 'e.g., Guitar, Photography, Cooking',
                errorText: _nameError,
                onChanged: (_) => setState(() => _nameError = null),
              ),
              const SizedBox(height: 16),

              // Category dropdown (required)
              DropdownButtonFormField<SkillCategory>(
                initialValue: _selectedCategory,
                decoration: const InputDecoration(labelText: 'Category *'),
                items: SkillCategory.values.map((cat) {
                  return DropdownMenuItem(
                    value: cat,
                    child: Text(cat.displayName),
                  );
                }).toList(),
                onChanged: isLoading
                    ? null
                    : (value) => setState(() => _selectedCategory = value),
              ),
              const SizedBox(height: 16),

              // Proficiency dropdown
              DropdownButtonFormField<int>(
                initialValue: _selectedProficiency,
                decoration: const InputDecoration(
                  labelText: 'Proficiency Level',
                ),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('1 - Beginner')),
                  DropdownMenuItem(value: 2, child: Text('2 - Elementary')),
                  DropdownMenuItem(value: 3, child: Text('3 - Intermediate')),
                  DropdownMenuItem(value: 4, child: Text('4 - Advanced')),
                  DropdownMenuItem(value: 5, child: Text('5 - Expert')),
                ],
                onChanged: isLoading
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _selectedProficiency = value);
                        }
                      },
              ),
              const SizedBox(height: 16),

              // Description
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Tell us more about this skill (optional)',
                  alignLabelWithHint: true,
                ),
                maxLines: 3,
                minLines: 2,
                enabled: !isLoading,
              ),
              const SizedBox(height: 32),

              SwitchListTile(
                title: const Text('Make Discoverable'),
                subtitle: const Text('Allow others to find this skill'),
                value: _isDiscoverable,
                onChanged: isLoading
                    ? null
                    : (value) => setState(() => _isDiscoverable = value),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 16),

              // Save button
              AppButton(
                text: 'Add Skill',
                isLoading: isLoading,
                onPressed: isLoading ? null : _handleSave,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
