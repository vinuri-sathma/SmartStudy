import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../controllers/academic_task_controller.dart';
import '../../controllers/subject_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../models/academic_task.dart';
import '../widgets/task_sync_status.dart';

class TaskFormSheet extends StatefulWidget {
  final AcademicTaskController taskController;
  final SubjectController subjectController;
  final AcademicTask? task;

  const TaskFormSheet({
    super.key,
    required this.taskController,
    required this.subjectController,
    this.task,
  });

  @override
  State<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends State<TaskFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _durationController;
  late final Listenable _dataListenable;

  String? _selectedSubjectId;

  TaskType _selectedType = TaskType.assignment;
  TaskImportance _selectedImportance = TaskImportance.medium;
  TaskDifficulty _selectedDifficulty = TaskDifficulty.medium;

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  String? _errorMessage;
  bool _isSubmitting = false;

  bool get isEditing => widget.task != null;

  bool get _isTaskDataReady {
    final controller = widget.taskController;

    return !controller.isBackendConnected ||
        (!controller.isLoading &&
            controller.hasReceivedSnapshot &&
            !controller.hasError);
  }

  bool get _isSubjectDataReady {
    final controller = widget.subjectController;

    return !controller.isBackendConnected ||
        (!controller.isLoading &&
            controller.hasReceivedSnapshot &&
            !controller.hasError);
  }

  bool get _canSubmit {
    return !_isSubmitting &&
        _isTaskDataReady &&
        _isSubjectDataReady &&
        widget.subjectController.subjects.isNotEmpty;
  }

  @override
  void initState() {
    super.initState();

    _dataListenable = Listenable.merge([
      widget.taskController,
      widget.subjectController,
    ]);

    final task = widget.task;

    _titleController = TextEditingController(text: task?.title ?? '');

    _descriptionController = TextEditingController(
      text: task?.description ?? '',
    );

    _durationController = TextEditingController(
      text: task?.estimatedDuration.toString() ?? '',
    );

    if (task != null) {
      _selectedSubjectId = task.subjectId;
      _selectedType = task.type;
      _selectedImportance = task.importance;
      _selectedDifficulty = task.difficulty;
      _selectedDate = task.deadline.toLocal();
      _selectedTime = TimeOfDay.fromDateTime(task.deadline.toLocal());
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  String _formatLabel(String value) {
    return value[0].toUpperCase() + value.substring(1);
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final initialDate = _selectedDate != null && !_selectedDate!.isBefore(today)
        ? _selectedDate!
        : today;

    final lastDate = DateTime(now.year + 10, 12, 31);

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate.isAfter(lastDate) ? lastDate : initialDate,
      firstDate: today,
      lastDate: lastDate,
    );

    if (!mounted || pickedDate == null) {
      return;
    }

    setState(() {
      _selectedDate = pickedDate;
      _errorMessage = null;
    });
  }

  Future<void> _selectTime() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );

    if (!mounted || pickedTime == null) {
      return;
    }

    setState(() {
      _selectedTime = pickedTime;
      _errorMessage = null;
    });
  }

  void _showError(String message) {
    setState(() {
      _errorMessage = message;
    });
  }

  void _submitForm() {
    if (_isSubmitting) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (!_isTaskDataReady || !_isSubjectDataReady) {
      _showError('Academic data is not available. Please try again.');
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (isEditing &&
        widget.taskController.getTaskById(widget.task!.id) == null) {
      _showError('The selected task no longer exists.');
      return;
    }

    if (_selectedSubjectId == null ||
        widget.subjectController.getSubjectById(_selectedSubjectId!) == null) {
      _showError('Please select a valid subject.');
      return;
    }

    if (_selectedDate == null || _selectedTime == null) {
      _showError('Please select a deadline date and time.');
      return;
    }

    final selectedDeadline = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    final originalDeadline = widget.task?.deadline.toLocal();

    final deadlineUnchanged =
        originalDeadline != null &&
        originalDeadline.year == selectedDeadline.year &&
        originalDeadline.month == selectedDeadline.month &&
        originalDeadline.day == selectedDeadline.day &&
        originalDeadline.hour == selectedDeadline.hour &&
        originalDeadline.minute == selectedDeadline.minute;

    final deadline = deadlineUnchanged
        ? widget.task!.deadline
        : selectedDeadline;

    if (!deadlineUnchanged && !deadline.isAfter(DateTime.now())) {
      _showError('The deadline must be in the future.');
      return;
    }

    final duration = int.tryParse(_durationController.text.trim());

    if (duration == null || duration <= 0) {
      _showError('Please enter a valid estimated duration.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    bool success;

    if (isEditing) {
      success = widget.taskController.updateTask(
        id: widget.task!.id,
        title: _titleController.text,
        subjectId: _selectedSubjectId!,
        type: _selectedType,
        description: _descriptionController.text,
        deadline: deadline,
        estimatedDuration: duration,
        importance: _selectedImportance,
        difficulty: _selectedDifficulty,
      );
    } else {
      success = widget.taskController.addTask(
        title: _titleController.text,
        subjectId: _selectedSubjectId!,
        type: _selectedType,
        description: _descriptionController.text,
        deadline: deadline,
        estimatedDuration: duration,
        importance: _selectedImportance,
        difficulty: _selectedDifficulty,
      );
    }

    if (!success) {
      setState(() {
        _isSubmitting = false;
        _errorMessage =
            widget.taskController.errorMessage ??
            (isEditing
                ? 'Unable to update task. Please check your details.'
                : 'Unable to add task. Please check your details.');
      });

      return;
    }

    Navigator.pop(context, true);
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: Theme.of(context).textTheme.titleMedium),
    );
  }

  Widget _buildPickerButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(double.infinity, 54),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primaryDark),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }

  Widget _buildDatabaseNotice() {
    final textTheme = Theme.of(context).textTheme;

    if (!widget.taskController.isBackendConnected &&
        !widget.subjectController.isBackendConnected) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.taskController.isBackendConnected)
          TaskSyncStatus(controller: widget.taskController),
        if (!_isSubjectDataReady) ...[
          const SizedBox(height: 8),
          Text(
            widget.subjectController.errorMessage ??
                'Subject data is not available yet.',
            style: textTheme.bodySmall?.copyWith(color: AppColors.error),
          ),
        ],
        if (_isTaskDataReady &&
            _isSubjectDataReady &&
            widget.taskController.isBackendConnected) ...[
          const SizedBox(height: 8),
          Text(
            'Changes will be submitted for synchronization.',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 20),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _dataListenable,
      builder: (context, child) {
        return _buildForm(context);
      },
    );
  }

  Widget _buildForm(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subjects = widget.subjectController.subjects;

    final validSubjectId =
        subjects.any((subject) => subject.id == _selectedSubjectId)
        ? _selectedSubjectId
        : null;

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEditing ? 'Edit Task' : 'Add Task',
                      style: textTheme.headlineMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: _isSubmitting
                        ? null
                        : () {
                            Navigator.pop(context, false);
                          },
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                isEditing
                    ? 'Update your academic task details.'
                    : 'Enter your academic task details.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              _buildDatabaseNotice(),
              _buildFieldLabel('Task Title *'),
              TextFormField(
                controller: _titleController,
                maxLength: 150,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  hintText: 'Enter task title',
                  prefixIcon: Icon(Icons.assignment_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a task title.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              _buildFieldLabel('Subject *'),
              DropdownButtonFormField<String>(
                key: ValueKey('task-subject-$validSubjectId'),
                initialValue: validSubjectId,
                isExpanded: true,
                decoration: const InputDecoration(
                  hintText: 'Select subject',
                  prefixIcon: Icon(Icons.menu_book_outlined),
                ),
                items: subjects.map((subject) {
                  return DropdownMenuItem<String>(
                    value: subject.id,
                    child: Text(subject.name, overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: subjects.isEmpty || !_isSubjectDataReady
                    ? null
                    : (value) {
                        setState(() {
                          _selectedSubjectId = value;
                          _errorMessage = null;
                        });
                      },
                validator: (value) {
                  if (value == null) {
                    return 'Please select a subject.';
                  }

                  if (widget.subjectController.getSubjectById(value) == null) {
                    return 'Please select a valid subject.';
                  }

                  return null;
                },
              ),
              if (subjects.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _isSubjectDataReady
                        ? 'Please add a subject before creating a task.'
                        : 'Waiting for subject data.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              _buildFieldLabel('Task Type *'),
              DropdownButtonFormField<TaskType>(
                initialValue: _selectedType,
                isExpanded: true,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: TaskType.values.map((type) {
                  return DropdownMenuItem<TaskType>(
                    value: type,
                    child: Text(_formatLabel(type.name)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedType = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 20),
              _buildFieldLabel('Description'),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                maxLength: 1000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Enter task description (optional)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              _buildFieldLabel('Deadline Date *'),
              _buildPickerButton(
                label: _selectedDate == null
                    ? 'Select date'
                    : DateFormat('dd MMM yyyy').format(_selectedDate!),
                icon: Icons.calendar_today_outlined,
                onPressed: _selectDate,
              ),
              const SizedBox(height: 20),
              _buildFieldLabel('Deadline Time *'),
              _buildPickerButton(
                label: _selectedTime == null
                    ? 'Select time'
                    : _selectedTime!.format(context),
                icon: Icons.access_time_rounded,
                onPressed: _selectTime,
              ),
              const SizedBox(height: 20),
              _buildFieldLabel('Estimated Duration (minutes) *'),
              TextFormField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  hintText: 'e.g. 120',
                  prefixIcon: Icon(Icons.timer_outlined),
                  suffixText: 'min',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter an estimated duration.';
                  }

                  final duration = int.tryParse(value.trim());

                  if (duration == null || duration <= 0) {
                    return 'Duration must be greater than zero.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 20),
              _buildFieldLabel('Importance *'),
              DropdownButtonFormField<TaskImportance>(
                initialValue: _selectedImportance,
                isExpanded: true,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.flag_outlined),
                ),
                items: TaskImportance.values.map((importance) {
                  return DropdownMenuItem<TaskImportance>(
                    value: importance,
                    child: Text(_formatLabel(importance.name)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedImportance = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 20),
              _buildFieldLabel('Difficulty *'),
              DropdownButtonFormField<TaskDifficulty>(
                initialValue: _selectedDifficulty,
                isExpanded: true,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.bar_chart_rounded),
                ),
                items: TaskDifficulty.values.map((difficulty) {
                  return DropdownMenuItem<TaskDifficulty>(
                    value: difficulty,
                    child: Text(_formatLabel(difficulty.name)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedDifficulty = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.primaryDark,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Task priority is calculated automatically based on your deadline, importance and difficulty.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _canSubmit ? _submitForm : null,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          isEditing ? Icons.save_outlined : Icons.add_rounded,
                        ),
                  label: Text(
                    _isSubmitting
                        ? 'Submitting...'
                        : isEditing
                        ? 'Save Changes'
                        : 'Add Task',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () {
                          Navigator.pop(context, false);
                        },
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
