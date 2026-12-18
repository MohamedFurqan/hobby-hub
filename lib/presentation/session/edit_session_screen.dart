import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hobby_hub/core/providers/session_providers.dart';
import 'package:hobby_hub/core/providers/skill_providers.dart';
import 'package:hobby_hub/domain/session/session_model.dart';
import 'package:hobby_hub/domain/session/session_result.dart';
import 'package:hobby_hub/presentation/shared/widgets/app_button.dart';

class EditSessionScreen extends ConsumerStatefulWidget {
  final String sessionId;

  const EditSessionScreen({super.key, required this.sessionId});

  @override
  ConsumerState<EditSessionScreen> createState() => _EditSessionScreenState();
}

class _EditSessionScreenState extends ConsumerState<EditSessionScreen> {
  final _titleController = TextEditingController();
  final _durationController = TextEditingController();
  final _notesController = TextEditingController();

  String? _selectedSkillId;
  String? _selectedSkillName;
  DateTime _sessionDate = DateTime.now();
  String? _imageBase64;
  String? _titleError;
  String? _durationError;
  bool _dataLoaded = false;

  @override
  void dispose() {
    _titleController.dispose();
    _durationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// Pre-fill form fields after first frame when session data is available.
  void _loadSessionData(SessionModel session) {
    if (_dataLoaded) return; // Prevent re-loading on rebuilds
    setState(() {
      _titleController.text = session.title;
      _durationController.text = session.durationMinutes.toString();
      _notesController.text = session.notes ?? '';
      _selectedSkillId = session.skillId;
      _selectedSkillName = session.skillName;
      _sessionDate = session.sessionDate;
      _imageBase64 = session.imageBase64;
      _dataLoaded = true;
    });
  }

  bool _validate() {
    setState(() {
      _titleError = null;
      _durationError = null;
    });

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Session title is required');
      return false;
    }
    if (title.length < 2 || title.length > 100) {
      setState(() => _titleError = 'Title must be 2-100 characters');
      return false;
    }

    if (_selectedSkillId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a skill')));
      return false;
    }

    final durationText = _durationController.text.trim();
    if (durationText.isEmpty) {
      setState(() => _durationError = 'Duration is required');
      return false;
    }
    final duration = int.tryParse(durationText);
    if (duration == null || duration <= 0) {
      setState(() => _durationError = 'Enter a valid positive number');
      return false;
    }
    if (duration > 1440) {
      setState(
        () => _durationError = 'Maximum duration is 1440 minutes (24 hours)',
      );
      return false;
    }

    // Prevent future dates
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDay = DateTime(
      _sessionDate.year,
      _sessionDate.month,
      _sessionDate.day,
    );
    if (selectedDay.isAfter(today)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session date cannot be in the future')),
      );
      return false;
    }

    return true;
  }

  Future<void> _handleSave() async {
    if (!_validate()) return;

    final sessionAsync = ref.read(sessionDetailProvider(widget.sessionId));
    if (!sessionAsync.hasValue || sessionAsync.value is! SessionSuccess) return;

    final existingSession = (sessionAsync.value as SessionSuccess).session;
    if (existingSession == null) return;

    final updatedSession = existingSession.copyWith(
      title: _titleController.text.trim(),
      skillId: _selectedSkillId!,
      skillName: _selectedSkillName!,
      sessionDate: _sessionDate,
      durationMinutes: int.parse(_durationController.text.trim()),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      clearNotes:
          _notesController.text.trim().isEmpty && existingSession.notes != null,
      imageBase64: _imageBase64,
      clearImage: _imageBase64 == null && existingSession.imageBase64 != null,
    );

    await ref
        .read(updateSessionNotifierProvider.notifier)
        .update(widget.sessionId, updatedSession);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _sessionDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _sessionDate = picked);
    }
  }

  Future<void> _pickImage() async {
    await ref.read(sessionImagePickerNotifierProvider.notifier).pickImage();
  }

  @override
  Widget build(BuildContext context) {
    // Watch session detail for pre-fill
    final sessionAsync = ref.watch(sessionDetailProvider(widget.sessionId));
    if (sessionAsync.hasValue && sessionAsync.value is SessionSuccess) {
      final session = (sessionAsync.value as SessionSuccess).session;
      if (session != null) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _loadSessionData(session),
        );
      }
    }

    final skillsAsync = ref.watch(skillListProvider);
    final updateState = ref.watch(updateSessionNotifierProvider);
    final imageAsync = ref.watch(sessionImagePickerNotifierProvider);
    final isLoading = updateState.isLoading;

    // Sync picked image to local state
    if (imageAsync.hasValue && imageAsync.value != null) {
      _imageBase64 = imageAsync.value;
    }

    // Listen for success/failure
    ref.listen<AsyncValue<SessionResult>>(updateSessionNotifierProvider, (
      _,
      state,
    ) {
      if (state.hasValue) {
        final result = state.value!;
        if (result is SessionSuccess) {
          context.go(
            '/sessions/${widget.sessionId}',
          ); // Back to detail after success
        } else if (result is SessionFailure) {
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
      appBar: AppBar(title: const Text('Edit Session')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Show loading if session hasn't loaded yet
              if (!_dataLoaded && sessionAsync.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (!_dataLoaded && sessionAsync.hasError)
                Center(
                  child: Text(
                    'Failed to load session data',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: Colors.red),
                  ),
                )
              else ...[
                // Skill picker (required)
                skillsAsync.when(
                  loading: () => const SizedBox(
                    height: 56,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, __) => const Text('Failed to load skills'),
                  data: (skills) => DropdownButtonFormField<String>(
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
                              _selectedSkillName = skills
                                  .firstWhere((s) => s.skillId == value)
                                  .name;
                            });
                          },
                  ),
                ),
                const SizedBox(height: 16),

                // Title (required)
                TextField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'Session Title *',
                    errorText: _titleError,
                  ),
                  onChanged: (_) => setState(() => _titleError = null),
                  enabled: !isLoading,
                ),
                const SizedBox(height: 16),

                // Date picker
                InkWell(
                  onTap: isLoading ? null : _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Date *'),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${_sessionDate.day}/${_sessionDate.month}/${_sessionDate.year}',
                        ),
                        const Icon(Icons.calendar_today, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Duration (required)
                TextField(
                  controller: _durationController,
                  decoration: InputDecoration(
                    labelText: 'Duration (minutes) *',
                    errorText: _durationError,
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() => _durationError = null),
                  enabled: !isLoading,
                ),
                const SizedBox(height: 16),

                // Notes (optional)
                TextField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    hintText: 'How did it go? (optional)',
                    alignLabelWithHint: true,
                  ),
                  maxLines: 3,
                  minLines: 2,
                  enabled: !isLoading,
                ),
                const SizedBox(height: 16),

                // Image attachment (optional)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isLoading ? null : _pickImage,
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: Text(
                          _imageBase64 != null ? 'Change Photo' : 'Add Photo',
                        ),
                      ),
                    ),
                    if (_imageBase64 != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Remove photo',
                        onPressed: isLoading
                            ? null
                            : () {
                                setState(() => _imageBase64 = null);
                                ref
                                    .read(
                                      sessionImagePickerNotifierProvider
                                          .notifier,
                                    )
                                    .clear();
                              },
                      ),
                    ],
                  ],
                ),
                if (_imageBase64 != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      base64Decode(_imageBase64!.split(',').last),
                      height: 120,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                const SizedBox(height: 32),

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
