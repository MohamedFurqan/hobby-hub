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

class EditResourceScreen extends ConsumerStatefulWidget {
  final String resourceId;

  const EditResourceScreen({super.key, required this.resourceId});

  @override
  ConsumerState<EditResourceScreen> createState() => _EditResourceScreenState();
}

class _EditResourceScreenState extends ConsumerState<EditResourceScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _urlController = TextEditingController();

  ResourceType _selectedType = ResourceType.website;
  String? _selectedSkillId;
  String? _selectedSessionId;

  String? _titleError;
  String? _urlError;
  String? _descriptionError;

  /// Guards against overwriting user edits if the provider rebuilds.
  bool _loadedFromResource = false;

  /// Whether the resource's skill was deleted (dangling reference).
  bool _skillMissing = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  bool _isValidUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null) return false;
    if (uri.scheme != 'http' && uri.scheme != 'https') return false;
    if (uri.host.isEmpty) return false;
    return true;
  }

  /// Populate form once when the resource first loads.
  void _populateFrom(ResourceModel resource) {
    if (_loadedFromResource) return;
    _loadedFromResource = true;
    _titleController.text = resource.title;
    _descriptionController.text = resource.description ?? '';
    _urlController.text = resource.url;
    _selectedType = resource.resourceType;
    _selectedSkillId = resource.skillId;
    _selectedSessionId = resource.sessionId;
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

  Future<void> _handleSave(ResourceModel original) async {
    if (!_validate()) return;

    final updated = original.copyWith(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      clearDescription: _descriptionController.text.trim().isEmpty,
      resourceType: _selectedType,
      url: _urlController.text.trim(),
      skillId: _selectedSkillId,
      // If session is null, explicitly clear it
      sessionId: _selectedSessionId,
      clearSession: _selectedSessionId == null,
      clearSessionTitle: _selectedSessionId == null,
    );

    await ref
        .read(updateResourceNotifierProvider.notifier)
        .update(widget.resourceId, updated);
  }

  List<SessionModel> _sessionsForSelectedSkill(List<SessionModel> allSessions) {
    if (_selectedSkillId == null) return const [];
    return allSessions.where((s) => s.skillId == _selectedSkillId).toList();
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(resourceDetailProvider(widget.resourceId));
    final skillsAsync = ref.watch(skillListProvider);
    final sessionsAsync = ref.watch(sessionListProvider);
    final updateState = ref.watch(updateResourceNotifierProvider);
    final isLoading = updateState.isLoading;

    // Listen for update success/failure
    ref.listen<AsyncValue<ResourceResult>>(updateResourceNotifierProvider, (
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
      child: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _buildErrorState(context, error),
        data: (result) {
          if (result is ResourceFailure) {
            return _buildErrorState(context, result.message);
          }
          final resource = (result as ResourceSuccess).resource;
          if (resource == null) {
            return _buildErrorState(context, 'Resource not found.');
          }

          _populateFrom(resource);
          _skillMissing = resource.skillId.isNotEmpty && skillsAsync.hasValue
              ? skillsAsync.value!.every((s) => s.skillId != resource.skillId)
              : false;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Dangling skill warning
                if (_skillMissing)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'The previously selected skill no longer exists. '
                      'Please choose a new skill.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),

                // Resource type
                DropdownButtonFormField<ResourceType>(
                  initialValue: _selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Resource Type *',
                  ),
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

                // Description
                TextField(
                  controller: _descriptionController,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    errorText: _descriptionError,
                    alignLabelWithHint: true,
                  ),
                  maxLines: 3,
                  minLines: 2,
                  onChanged: (_) => setState(() => _descriptionError = null),
                  enabled: !isLoading,
                ),
                const SizedBox(height: 16),

                // Skill dropdown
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
                          'You have no skills. Add one before editing resources.',
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onErrorContainer,
                          ),
                        ),
                      );
                    }
                    // If the resource's skill was deleted, clear selection
                    // so the user must pick a valid one.
                    if (_selectedSkillId != null &&
                        skills.every((s) => s.skillId != _selectedSkillId)) {
                      // Do not mutate state in build; use a post-frame callback.
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && _selectedSkillId != null) {
                          setState(() {
                            _selectedSkillId = null;
                            _selectedSessionId = null;
                          });
                        }
                      });
                    }
                    return DropdownButtonFormField<String>(
                      initialValue: _selectedSkillId,
                      decoration: const InputDecoration(labelText: 'Skill *'),
                      items: skills.map((skill) {
                        return DropdownMenuItem(
                          value: skill.skillId,
                          child: Text(
                            skill.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: isLoading
                          ? null
                          : (value) {
                              setState(() {
                                _selectedSkillId = value;
                                // Clear session if it no longer matches
                                _selectedSessionId = null;
                              });
                            },
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Session dropdown (filtered by selected skill)
                sessionsAsync.when(
                  loading: () => const SizedBox(
                    height: 56,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, __) => const Text('Failed to load sessions'),
                  data: (sessions) {
                    final relevant = _sessionsForSelectedSkill(sessions);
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
                    if (relevant.isEmpty) {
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
                        ...relevant.map((session) {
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
                              setState(() => _selectedSessionId = value);
                            },
                    );
                  },
                ),
                const SizedBox(height: 32),

                // Save button
                AppButton(
                  text: 'Save Changes',
                  isLoading: isLoading,
                  onPressed: isLoading ? null : () => _handleSave(resource),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load resource',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () =>
                  ref.invalidate(resourceDetailProvider(widget.resourceId)),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
