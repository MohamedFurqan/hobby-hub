import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/core/providers/skill_providers.dart';
import 'package:hobby_hub/domain/skill/skill_category.dart';
import 'package:hobby_hub/domain/skill/skill_model.dart';
import 'package:hobby_hub/domain/skill/skill_result.dart';
import 'package:hobby_hub/presentation/shared/widgets/app_button.dart';
import 'package:hobby_hub/presentation/shared/widgets/app_text_field.dart';

class EditSkillScreen extends ConsumerStatefulWidget {
  final String skillId;

  const EditSkillScreen({super.key, required this.skillId});

  @override
  ConsumerState<EditSkillScreen> createState() => _EditSkillScreenState();
}

class _EditSkillScreenState extends ConsumerState<EditSkillScreen> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _isDiscoverable = false;

  SkillCategory? _selectedCategory;
  int _selectedProficiency = 3;
  String? _nameError;
  bool _dataLoaded = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// Pre-fill form fields after first frame when skill data is available.
  void _loadSkillData(SkillModel skill) {
    if (_dataLoaded) return; // Prevent re-loading on rebuilds
    setState(() {
      _nameController.text = skill.name;
      _descriptionController.text = skill.description ?? '';
      _selectedCategory = skill.category;
      _selectedProficiency = skill.proficiencyLevel;
      _dataLoaded = true;
      _isDiscoverable = skill.isDiscoverable; // ← ADD THIS LINE inside setState
    });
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

    final skillAsync = ref.read(skillDetailProvider(widget.skillId));
    if (!skillAsync.hasValue || skillAsync.value is! SkillSuccess) return;

    final existingSkill = (skillAsync.value as SkillSuccess).skill;
    if (existingSkill == null) return;

    final updatedSkill = existingSkill.copyWith(
      name: _nameController.text.trim(),
      category: _selectedCategory!,
      proficiencyLevel: _selectedProficiency,
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      clearDescription:
          _descriptionController.text.trim().isEmpty &&
          existingSkill.description != null,
      isDiscoverable: _isDiscoverable,
    );

    await ref
        .read(updateSkillNotifierProvider.notifier)
        .update(widget.skillId, updatedSkill);
  }

  @override
  Widget build(BuildContext context) {
    // Watch skill detail for pre-fill
    final skillAsync = ref.watch(skillDetailProvider(widget.skillId));
    if (skillAsync.hasValue && skillAsync.value is SkillSuccess) {
      final skill = (skillAsync.value as SkillSuccess).skill;
      if (skill != null) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _loadSkillData(skill),
        );
      }
    }

    final updateState = ref.watch(updateSkillNotifierProvider);
    final isLoading = updateState.isLoading;

    // Listen for success/failure
    ref.listen<AsyncValue<SkillResult>>(updateSkillNotifierProvider, (
      _,
      state,
    ) {
      if (state.hasValue) {
        final result = state.value!;
        if (result is SkillSuccess) {
          context.go(
            '/skills/${widget.skillId}',
          ); // Back to detail after success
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
      appBar: AppBar(title: const Text('Edit Skill')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Show loading if skill hasn't loaded yet
              if (!_dataLoaded && skillAsync.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (!_dataLoaded && skillAsync.hasError)
                Center(
                  child: Text(
                    'Failed to load skill data',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: Colors.red),
                  ),
                )
              else ...[
                // Skill name (required)
                AppTextField(
                  controller: _nameController,
                  label: 'Skill Name *',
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
                  text: 'Save Changes',
                  isLoading: isLoading,
                  onPressed: isLoading ? null : _handleSave,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
