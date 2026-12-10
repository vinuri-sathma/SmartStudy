import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../controllers/academic_task_controller.dart';
import '../../controllers/study_session_controller.dart';
import '../../controllers/subject_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../models/study_session.dart';
import '../widgets/study_session_sync_status.dart';

class StudySessionFormSheet extends StatefulWidget {
  final StudySessionController sessionController;
  final AcademicTaskController taskController;
  final SubjectController subjectController;
  final DateTime selectedDate;
  final StudySession? session;

  const StudySessionFormSheet({
    super.key,
    required this.sessionController,
    required this.taskController,
    required this.subjectController,
    required this.selectedDate,
    this.session,
  });

  @override
  State<StudySessionFormSheet> createState() => _StudySessionFormSheetState();
}

class _StudySessionFormSheetState extends State<StudySessionFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _notesController;
  late final Listenable _formListenable;

  String? _selectedTaskId;
  late DateTime _studyDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  String? _errorMessage;

  bool _isSubmitting = false;

  bool get _isEditing => widget.session != null;

  bool get _isSubjectDataReady {
    final controller = widget.subjectController;

    return !controller.isBackendConnected ||
        (!controller.isLoading &&
            controller.hasReceivedSnapshot &&
            !controller.hasError);
  }

  bool get _isDataReady {
    return widget.sessionController.canModifySessions && _isSubjectDataReady;
  }

  bool get _sessionStillExists {
    if (!_isEditing) {
      return true;
    }

    return widget.sessionController.getSessionById(widget.session!.id) != null;
  }

  bool get _sessionHasChanged {
    if (!_isEditing || !widget.sessionController.isBackendConnected) {
      return false;
    }

    final originalSession = widget.session!;

    final currentSession = widget.sessionController.getSessionById(
      originalSession.id,
    );

    if (currentSession == null) {
      return false;
    }

    return currentSession.taskId != originalSession.taskId ||
        !_isSameDate(currentSession.studyDate, originalSession.studyDate) ||
        !currentSession.startTime.isAtSameMomentAs(originalSession.startTime) ||
        !currentSession.endTime.isAtSameMomentAs(originalSession.endTime) ||
        currentSession.notes != originalSession.notes;
  }

  @override
  void initState() {
    super.initState();

    _formListenable = Listenable.merge([
      widget.sessionController,
      widget.taskController,
      widget.subjectController,
    ]);

    final session = widget.session;
    final now = clock.now();
    final today = DateTime(now.year, now.month, now.day);

    final selectedDate = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
      widget.selectedDate.day,
    );

    _notesController = TextEditingController(text: session?.notes ?? '');

    _selectedTaskId = session?.taskId;

    _studyDate =
        session?.studyDate.toLocal() ??
        (selectedDate.isBefore(today) ? today : selectedDate);

    if (session != null) {
      _startTime = TimeOfDay.fromDateTime(session.startTime.toLocal());

      _endTime = TimeOfDay.fromDateTime(session.endTime.toLocal());
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  bool _isSameDate(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  bool _isSameTime(TimeOfDay first, TimeOfDay second) {
    return first.hour == second.hour && first.minute == second.minute;
  }

  DateTime _combineDateAndTime(DateTime date, TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  DateTime _resolveDateTime(TimeOfDay time, DateTime? originalDateTime) {
    final localOriginal = originalDateTime?.toLocal();

    if (localOriginal != null &&
        _isSameDate(_studyDate, localOriginal) &&
        _isSameTime(time, TimeOfDay.fromDateTime(localOriginal))) {
      return localOriginal;
    }

    return _combineDateAndTime(_studyDate, time);
  }

  int get _durationInMinutes {
    if (_startTime == null || _endTime == null) {
      return 0;
    }

    final start = _resolveDateTime(_startTime!, widget.session?.startTime);

    final end = _resolveDateTime(_endTime!, widget.session?.endTime);

    final duration = end.difference(start).inMinutes;

    return duration > 0 ? duration : 0;
  }

  String _formatDuration(int minutes) {
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    if (hours == 0) {
      return '$remainingMinutes min';
    }

    if (remainingMinutes == 0) {
      return '$hours hr';
    }

    return '$hours hr $remainingMinutes min';
  }

  Future<void> _selectStudyDate() async {
    final now = clock.now();
    final today = DateTime(now.year, now.month, now.day);

    final originalDate = widget.session?.studyDate.toLocal();

    final firstDate = originalDate != null && originalDate.isBefore(today)
        ? DateTime(originalDate.year, originalDate.month, originalDate.day)
        : today;

    final defaultLastDate = DateTime(now.year + 10, 12, 31);

    final lastDate = _studyDate.isAfter(defaultLastDate)
        ? _studyDate
        : defaultLastDate;

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _studyDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (!mounted || selectedDate == null) {
      return;
    }

    setState(() {
      _studyDate = selectedDate;
      _errorMessage = null;
    });
  }

  Future<void> _selectStartTime() async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.fromDateTime(clock.now()),
    );

    if (!mounted || selectedTime == null) {
      return;
    }

    setState(() {
      _startTime = selectedTime;
      _errorMessage = null;
    });
  }

  Future<void> _selectEndTime() async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime:
          _endTime ?? _startTime ?? TimeOfDay.fromDateTime(clock.now()),
    );

    if (!mounted || selectedTime == null) {
      return;
    }

    setState(() {
      _endTime = selectedTime;
      _errorMessage = null;
    });
  }

  void _setError(String message) {
    setState(() {
      _errorMessage = message;
      _isSubmitting = false;
    });
  }

  void _submitForm() {
    if (_isSubmitting) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _errorMessage = null;
    });

    if (!_isDataReady) {
      _setError('Study session or academic data is not available yet.');
      return;
    }

    if (!_sessionStillExists) {
      _setError('The selected study session no longer exists.');
      return;
    }

    if (_sessionHasChanged) {
      _setError(
        'This study session has changed. '
        'Close the form and reopen the latest session.',
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedTaskId == null) {
      _setError('Please select an academic task.');
      return;
    }

    final selectedTask = widget.taskController.getTaskById(_selectedTaskId!);

    if (selectedTask == null) {
      _setError('Please select a valid academic task.');
      return;
    }

    if (selectedTask.isCompleted && selectedTask.id != widget.session?.taskId) {
      _setError('Cannot schedule a session for a completed task.');
      return;
    }

    if (_startTime == null) {
      _setError('Please select a start time.');
      return;
    }

    if (_endTime == null) {
      _setError('Please select an end time.');
      return;
    }

    final startDateTime = _resolveDateTime(
      _startTime!,
      widget.session?.startTime,
    );

    final endDateTime = _resolveDateTime(_endTime!, widget.session?.endTime);

    final validationError = widget.sessionController.validateSession(
      taskId: _selectedTaskId!,
      studyDate: _studyDate,
      startTime: startDateTime,
      endTime: endDateTime,
      excludedSessionId: widget.session?.id,
    );

    if (validationError != null) {
      _setError(validationError);
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final bool success;

    if (_isEditing) {
      success = widget.sessionController.updateSession(
        id: widget.session!.id,
        taskId: _selectedTaskId!,
        studyDate: _studyDate,
        startTime: startDateTime,
        endTime: endDateTime,
        notes: _notesController.text.trim(),
      );
    } else {
      success = widget.sessionController.addSession(
        taskId: _selectedTaskId!,
        studyDate: _studyDate,
        startTime: startDateTime,
        endTime: endDateTime,
        notes: _notesController.text.trim(),
      );
    }

    if (!success) {
      _setError(
        widget.sessionController.errorMessage ??
            (_isEditing
                ? 'Unable to update the study session.'
                : 'Unable to add the study session.'),
      );
      return;
    }

    widget.sessionController.setSelectedDate(_studyDate);

    Navigator.pop(context, true);
  }

  Widget _buildPickerField({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
    bool hasValue = true,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
        ),
        child: Text(
          value,
          style: textTheme.bodyMedium?.copyWith(
            color: hasValue ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildDurationCard() {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, color: AppColors.primaryDark),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Study Duration',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.primaryDark,
              ),
            ),
          ),
          Text(
            _formatDuration(_durationInMinutes),
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDatabaseNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.cloud_upload_outlined,
            color: AppColors.primaryDark,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Changes will be submitted for synchronization. '
              'If the device is offline, changes can remain '
              'pending until the connection is restored.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.primaryDark),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _formListenable,
      builder: (context, child) {
        return _buildForm(context);
      },
    );
  }

  Widget _buildForm(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final availableTasks = widget.taskController.tasks
        .where((task) => !task.isCompleted || task.id == widget.session?.taskId)
        .toList();

    final selectedTask = _selectedTaskId == null
        ? null
        : widget.taskController.getTaskById(_selectedTaskId!);

    final selectedSubject = selectedTask == null
        ? null
        : widget.subjectController.getSubjectById(selectedTask.subjectId);

    final validSelectedTaskId =
        availableTasks.any((task) => task.id == _selectedTaskId)
        ? _selectedTaskId
        : null;

    final canSubmit =
        _isDataReady &&
        _sessionStillExists &&
        !_sessionHasChanged &&
        !_isSubmitting &&
        availableTasks.isNotEmpty;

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
                      _isEditing ? 'Edit Study Session' : 'Add Study Session',
                      style: textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _isEditing
                    ? 'Update your study session details.'
                    : 'Schedule time for your academic tasks.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (widget.sessionController.isBackendConnected) ...[
                const SizedBox(height: 16),
                StudySessionSyncStatus(controller: widget.sessionController),
              ],
              if (!_isDataReady) ...[
                const SizedBox(height: 12),
                _buildErrorMessage(
                  'Study session or academic data is not '
                  'available yet. Please wait for synchronization.',
                ),
              ] else if (!_sessionStillExists) ...[
                const SizedBox(height: 12),
                _buildErrorMessage(
                  'The selected study session no longer exists.',
                ),
              ] else if (_sessionHasChanged) ...[
                const SizedBox(height: 12),
                _buildErrorMessage(
                  'This study session has changed. '
                  'Close the form and reopen the latest session.',
                ),
              ],
              const SizedBox(height: 24),
              if (availableTasks.isEmpty)
                _buildErrorMessage(
                  _isDataReady
                      ? 'No available academic tasks. '
                            'Please create a pending academic task first.'
                      : 'Academic task data is not available yet.',
                )
              else
                DropdownButtonFormField<String>(
                  key: ValueKey(validSelectedTaskId),
                  initialValue: validSelectedTaskId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Academic Task *',
                    prefixIcon: Icon(Icons.assignment_outlined),
                  ),
                  hint: const Text('Select an academic task'),
                  items: availableTasks.map((task) {
                    return DropdownMenuItem<String>(
                      value: task.id,
                      child: Text(task.title, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: !_isDataReady || _isSubmitting
                      ? null
                      : (value) {
                          setState(() {
                            _selectedTaskId = value;
                            _errorMessage = null;
                          });
                        },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please select an academic task.';
                    }

                    return null;
                  },
                ),
              if (selectedSubject != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Subject: ${selectedSubject.name}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              _buildPickerField(
                label: 'Study Date *',
                value: DateFormat('dd MMMM yyyy').format(_studyDate),
                icon: Icons.calendar_month_outlined,
                onTap: _selectStudyDate,
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  final startField = _buildPickerField(
                    label: 'Start Time *',
                    value: _startTime == null
                        ? 'Select time'
                        : _startTime!.format(context),
                    icon: Icons.schedule_rounded,
                    onTap: _selectStartTime,
                    hasValue: _startTime != null,
                  );

                  final endField = _buildPickerField(
                    label: 'End Time *',
                    value: _endTime == null
                        ? 'Select time'
                        : _endTime!.format(context),
                    icon: Icons.schedule_rounded,
                    onTap: _selectEndTime,
                    hasValue: _endTime != null,
                  );

                  if (constraints.maxWidth < 360) {
                    return Column(
                      children: [
                        startField,
                        const SizedBox(height: 16),
                        endField,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: startField),
                      const SizedBox(width: 12),
                      Expanded(child: endField),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              _buildDurationCard(),
              const SizedBox(height: 20),
              TextFormField(
                controller: _notesController,
                minLines: 3,
                maxLines: 5,
                maxLength: 1000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                  hintText: 'Enter additional notes...',
                  alignLabelWithHint: true,
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                _buildErrorMessage(_errorMessage!),
              ],
              if (widget.sessionController.isBackendConnected) ...[
                const SizedBox(height: 12),
                _buildDatabaseNotice(),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: canSubmit ? _submitForm : null,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_isEditing ? 'Save Changes' : 'Add Session'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.pop(context),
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
