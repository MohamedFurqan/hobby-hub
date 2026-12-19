import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/core/providers/resource_providers.dart';
import 'package:hobby_hub/core/providers/session_providers.dart';
import 'package:hobby_hub/core/providers/skill_providers.dart';
import 'package:hobby_hub/domain/resource/resource_model.dart';
import 'package:hobby_hub/domain/resource/resource_result.dart';
import 'package:hobby_hub/domain/session/session_model.dart';
import 'package:hobby_hub/presentation/shared/widgets/app_button.dart';

class AddResourceScreen extends ConsumerStatefulWidget {
  const AddResourceScreen({super.key});

  @override
  ConsumerState<AddResourceScreen> createState() => _AddResourceScreenState();
}

class _AddResourceScreenState extends ConsumerState<AddResourceScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _urlController = TextEditingController();

  ResourceType _selectedType = ResourceType.website;
  String? _selectedSkillId;
  String? _selectedSkillName;
  String? _selectedSessionId;
  String? _selectedSessionTitle;

  String? _titleError;
  String? _urlError;
  String? _descriptionError;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  /// Validates that [value] is a well-formed http/https URL with a host.
  bool _isValidUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null) return false;
    if (uri.scheme != 'http' && uri.scheme != 'https') return false;
    if (uri.host.isEmpty) return false;
    return true;
  }

  bool _validate() {
    setState(() {
      _titleError = null;
      _urlError = null;
      _descriptionError = null;
    });

    var valid = true;

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Title is required');
      valid = false;
    } else if (title.length < 2 || title.length > 120) {
      setState(() => _titleError = 'Title must be 2–120 characters');
      valid = false;
    }

    final description = _descriptionController.text.trim();
    if (description.length > 1000) {
      setState(
        () =>
            _descriptionError = 'Description must be 1000 characters or fewer',
      );
      valid = false;
    }

    final url = _urlController.text.trim();
    if (url.isEmpty) {
      setState(() => _urlError = 'URL is required');
      valid = false;
    } else if (!_isValidUrl(url)) {
      setState(
        () => _urlError = 'Enter a valid URL starting with http:// or https://',
      );
      valid = false;
    }

    if (_selectedSkillId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a skill')));
      valid = false;
    }

    return valid;
  }

  Future<void> _handleSave() async {
    if (!_validate()) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final resource = ResourceModel.create(
      userId: uid,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      resourceType: _selectedType,
      url: _urlController.text.trim(),
      skillId: _selectedSkillId!,
      skillName: _selectedSkillName!,
      sessionId: _selectedSessionId,
      sessionTitle: _selectedSessionTitle,
    );

    await ref.read(createResourceNotifierProvider.notifier).create(resource);
  }

  /// Sessions filtered to those belonging to the currently selected skill.
  List<SessionModel> _sessionsForSelectedSkill(List<SessionModel> allSessions) {
    if (_selectedSkillId == null) return const [];
    return allSessions.where((s) => s.skillId == _selectedSkillId).toList();
  }

  @override
  Widget build(BuildContext context) {
    final skillsAsync = ref.watch(skillListProvider);
    final sessionsAsync = ref.watch(sessionListProvider);
    final createState = ref.watch(createResourceNotifierProvider);
    final isLoading = createState.isLoading;

    // Listen for create success/failure
    ref.listen<AsyncValue<ResourceResult>>(createResourceNotifierProvider, (
      _,
      state,
    ) {
      if (state.hasValue) {
        final result = state.value!;
        if (result is ResourceSuccess) {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/resources');
          }
        } else if (result is ResourceFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.message),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    });

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Resource type
            DropdownButtonFormField<ResourceType>(
              initialValue: _selectedType,
              decoration: const InputDecoration(labelText: 'Resource Type *'),
              items: ResourceType.values.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Row(
                    children: [
                      Icon(type.icon, size: 18),
                      const SizedBox(width: 8),
                      Text(type.displayName),
                    ],
                  ),
                );
              }).toList(),
              onChanged: isLoading
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _selectedType = value);
                      }
                    },
            ),
            const SizedBox(height: 16),

            // Title
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Title *',
                hintText: 'e.g., Beginner Photography Guide',
                errorText: _titleError,
              ),
              onChanged: (_) => setState(() => _titleError = null),
              enabled: !isLoading,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),

            // URL
            TextField(
              controller: _urlController,
              decoration: InputDecoration(
                labelText: 'URL *',
                hintText: 'https://example.com/guide',
                errorText: _urlError,
                prefixIcon: const Icon(Icons.link),
              ),
              keyboardType: TextInputType.url,
              autocorrect: false,
              onChanged: (_) => setState(() => _urlError = null),
              enabled: !isLoading,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),

            // Description (optional)
            TextField(
              controller: _descriptionController,
              decoration: InputDecoration(
                labelText: 'Description',
                hintText: 'Why is this resource useful? (optional)',
                errorText: _descriptionError,
                alignLabelWithHint: true,
              ),
              maxLines: 3,
              minLines: 2,
              onChanged: (_) => setState(() => _descriptionError = null),
              enabled: !isLoading,
            ),
            const SizedBox(height: 16),

            // Skill dropdown (required)
            skillsAsync.when(
              loading: () => const SizedBox(
                height: 56,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, __) => const Text('Failed to load skills'),
              data: (skills) {
                if (skills.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'You need to add a skill before saving resources.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  );
                }
                return DropdownButtonFormField<String>(
                  initialValue: _selectedSkillId,
                  decoration: const InputDecoration(labelText: 'Skill *'),
                  items: skills.map((skill) {
                    return DropdownMenuItem(
                      value: skill.skillId,
                      child: Text(skill.name, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: isLoading
                      ? null
                      : (value) {
                          final selectedSkill = skills.firstWhere(
                            (s) => s.skillId == value,
                          );
                          setState(() {
                            _selectedSkillId = value;
                            _selectedSkillName = selectedSkill.name;
                            // Clear session selection if it no longer
                            // matches the newly selected skill
                            _selectedSessionId = null;
                            _selectedSessionTitle = null;
                          });
                        },
                );
              },
            ),
            const SizedBox(height: 16),

            // Session dropdown (optional, filtered by selected skill)
            sessionsAsync.when(
              loading: () => const SizedBox(
                height: 56,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, __) => const Text('Failed to load sessions'),
              data: (sessions) {
                final relevantSessions = _sessionsForSelectedSkill(sessions);
                if (_selectedSkillId == null) {
                  return const InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Session (optional)',
                      helperText: 'Select a skill first',
                    ),
                    child: Text(
                      'Select a skill to see its sessions',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }
                if (relevantSessions.isEmpty) {
                  return const InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Session (optional)',
                      helperText: 'No sessions for this skill yet',
                    ),
                    child: Text(
                      'None available',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }
                return DropdownButtonFormField<String?>(
                  initialValue: _selectedSessionId,
                  decoration: const InputDecoration(
                    labelText: 'Session (optional)',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('None'),
                    ),
                    ...relevantSessions.map((session) {
                      return DropdownMenuItem<String?>(
                        value: session.sessionId,
                        child: Text(
                          session.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }),
                  ],
                  onChanged: isLoading
                      ? null
                      : (value) {
                          final selectedSession = relevantSessions
                              .where((s) => s.sessionId == value)
                              .firstOrNull;
                          setState(() {
                            _selectedSessionId = value;
                            _selectedSessionTitle = selectedSession?.title;
                          });
                        },
                );
              },
            ),
            const SizedBox(height: 32),

            // Save button
            AppButton(
              text: 'Save Resource',
              isLoading: isLoading,
              onPressed: isLoading ? null : _handleSave,
            ),
          ],
        ),
      ),
    );
  }
}
