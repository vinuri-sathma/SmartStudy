import 'package:flutter/material.dart';

import '../../controllers/subject_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../models/subject.dart';

class SubjectFormSheet extends StatefulWidget {
  final SubjectController controller;
  final Subject? subject;

  const SubjectFormSheet({super.key, required this.controller, this.subject});

  @override
  State<SubjectFormSheet> createState() => _SubjectFormSheetState();
}

class _SubjectFormSheetState extends State<SubjectFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late SubjectDifficulty _selectedDifficulty;
  late int _selectedColor;

  String? _formError;
  bool _isSubmitting = false;

  bool get _isEditing => widget.subject != null;

  bool get _canSubmit {
    final controller = widget.controller;

    return !_isSubmitting &&
        (!controller.isBackendConnected ||
            (!controller.isLoading &&
                controller.hasReceivedSnapshot &&
                !controller.hasError));
  }

  static const Map<int, String> _availableColors = {
    0xFF6C63FF: 'Purple',
    0xFF2563EB: 'Blue',
    0xFF15803D: 'Green',
    0xFFB45309: 'Orange',
    0xFFDC2626: 'Red',
    0xFFDB2777: 'Pink',
  };

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(text: widget.subject?.name ?? '');

    _selectedDifficulty =
        widget.subject?.difficulty ?? SubjectDifficulty.medium;

    _selectedColor = widget.subject?.colorValue ?? 0xFF6C63FF;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submitForm() {
    if (_isSubmitting) {
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final controller = widget.controller;

    if (!_canSubmit) {
      setState(() {
        _formError =
            controller.errorMessage ?? 'Subject data is not available yet.';
      });

      return;
    }

    final name = _nameController.text.trim();

    if (_isEditing && controller.getSubjectById(widget.subject!.id) == null) {
      setState(() {
        _formError = 'The selected subject no longer exists.';
      });

      return;
    }

    setState(() {
      _isSubmitting = true;
      _formError = null;
    });

    final bool success;

    if (_isEditing) {
      success = controller.updateSubject(
        id: widget.subject!.id,
        name: name,
        difficulty: _selectedDifficulty,
        colorValue: _selectedColor,
      );
    } else {
      success = controller.addSubject(
        name: name,
        difficulty: _selectedDifficulty,
        colorValue: _selectedColor,
      );
    }

    if (!success) {
      setState(() {
        _isSubmitting = false;
        _formError =
            controller.errorMessage ??
            'Unable to save subject. Check for duplicate names.';
      });

      return;
    }

    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, child) {
        return _buildForm(context);
      },
    );
  }

  Widget _buildForm(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final controller = widget.controller;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          8,
          24,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Edit Subject' : 'Add Subject',
                      style: textTheme.headlineMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close form',
                    onPressed: () {
                      Navigator.of(context).pop(false);
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _isEditing
                    ? 'Update your subject details below.'
                    : 'Enter your subject details below.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (controller.isBackendConnected) ...[
                const SizedBox(height: 16),
                _buildDatabaseNotice(context),
              ],
              const SizedBox(height: 24),
              Text('Subject Name *', style: textTheme.titleMedium),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                maxLength: 100,
                decoration: const InputDecoration(
                  hintText: 'e.g. Database Management',
                  prefixIcon: Icon(Icons.menu_book_outlined),
                  counterText: '',
                ),
                onChanged: (_) {
                  if (_formError != null) {
                    setState(() {
                      _formError = null;
                    });
                  }
                },
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a subject name.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 20),
              Text('Difficulty Level *', style: textTheme.titleMedium),
              const SizedBox(height: 8),
              DropdownButtonFormField<SubjectDifficulty>(
                initialValue: _selectedDifficulty,
                isExpanded: true,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.bar_chart_rounded),
                ),
                items: const [
                  DropdownMenuItem(
                    value: SubjectDifficulty.easy,
                    child: Text('Easy'),
                  ),
                  DropdownMenuItem(
                    value: SubjectDifficulty.medium,
                    child: Text('Medium'),
                  ),
                  DropdownMenuItem(
                    value: SubjectDifficulty.hard,
                    child: Text('Hard'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedDifficulty = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 20),
              Text('Subject Colour *', style: textTheme.titleMedium),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _availableColors.entries.map((entry) {
                  final isSelected = _selectedColor == entry.key;

                  return Semantics(
                    button: true,
                    selected: isSelected,
                    child: Tooltip(
                      message: entry.value,
                      child: Material(
                        color: Color(entry.key),
                        shape: CircleBorder(
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.textPrimary
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            setState(() {
                              _selectedColor = entry.key;
                            });
                          },
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: isSelected
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Text(
                'Selected: ${_availableColors[_selectedColor] ?? 'Custom'}',
                style: textTheme.bodySmall,
              ),
              if (_formError != null) ...[
                const SizedBox(height: 16),
                Text(
                  _formError!,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.error),
                ),
              ],
              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: _canSubmit ? _submitForm : null,
                child: Text(_isEditing ? 'Save Changes' : 'Add Subject'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop(false);
                },
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDatabaseNotice(BuildContext context) {
    final controller = widget.controller;

    final IconData icon;
    final Color color;
    final String message;

    if (controller.hasError) {
      icon = Icons.error_outline_rounded;
      color = AppColors.error;
      message =
          controller.errorMessage ?? 'Subject data is currently unavailable.';
    } else if (controller.isLoading || !controller.hasReceivedSnapshot) {
      icon = Icons.sync_rounded;
      color = AppColors.primaryDark;
      message = 'Waiting for subject data to load.';
    } else if (controller.isFromCache || controller.hasPendingWrites) {
      icon = Icons.cloud_upload_outlined;
      color = AppColors.warning;
      message =
          'Changes may remain pending until synchronization is completed.';
    } else {
      icon = Icons.info_outline_rounded;
      color = AppColors.primaryDark;
      message = 'Your changes will be submitted for database synchronization.';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
