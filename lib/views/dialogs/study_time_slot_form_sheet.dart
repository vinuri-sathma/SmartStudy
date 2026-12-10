import 'package:flutter/material.dart';

import '../../controllers/study_preferences_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../models/study_time_slot.dart';

class StudyTimeSlotFormSheet extends StatefulWidget {
  final StudyPreferencesController controller;
  final StudyTimeSlot? timeSlot;

  const StudyTimeSlotFormSheet({
    super.key,
    required this.controller,
    this.timeSlot,
  });

  @override
  State<StudyTimeSlotFormSheet> createState() => _StudyTimeSlotFormSheetState();
}

class _StudyTimeSlotFormSheetState extends State<StudyTimeSlotFormSheet> {
  final _formKey = GlobalKey<FormState>();

  int? _selectedWeekday;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  String? _errorMessage;

  bool get _isEditing => widget.timeSlot != null;

  static const Map<int, String> _weekdays = {
    DateTime.monday: 'Monday',
    DateTime.tuesday: 'Tuesday',
    DateTime.wednesday: 'Wednesday',
    DateTime.thursday: 'Thursday',
    DateTime.friday: 'Friday',
    DateTime.saturday: 'Saturday',
    DateTime.sunday: 'Sunday',
  };

  @override
  void initState() {
    super.initState();

    final slot = widget.timeSlot;

    if (slot != null) {
      _selectedWeekday = slot.weekday;

      _startTime = TimeOfDay(
        hour: slot.startMinutes ~/ 60,
        minute: slot.startMinutes % 60,
      );

      _endTime = TimeOfDay(
        hour: slot.endMinutes ~/ 60,
        minute: slot.endMinutes % 60,
      );
    }
  }

  int _toMinutes(TimeOfDay time) {
    return time.hour * 60 + time.minute;
  }

  int get _durationInMinutes {
    if (_startTime == null || _endTime == null) {
      return 0;
    }

    final duration = _toMinutes(_endTime!) - _toMinutes(_startTime!);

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

  Future<void> _selectStartTime() async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: _startTime ?? const TimeOfDay(hour: 9, minute: 0),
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
          _endTime ?? _startTime ?? const TimeOfDay(hour: 10, minute: 0),
    );

    if (!mounted || selectedTime == null) {
      return;
    }

    setState(() {
      _endTime = selectedTime;
      _errorMessage = null;
    });
  }

  void _submitForm() {
    final original = widget.timeSlot;
    final current = original == null
        ? null
        : widget.controller.getTimeSlotById(original.id);
    if (original != null &&
        (current == null ||
            current.weekday != original.weekday ||
            current.startMinutes != original.startMinutes ||
            current.endMinutes != original.endMinutes)) {
      setState(
        () => _errorMessage =
            'This time slot has changed. Close and reopen the form.',
      );
      return;
    }
    if (!widget.controller.canModifyPreferences ||
        (_selectedWeekday != null &&
            !widget.controller.availableDays.contains(_selectedWeekday))) {
      setState(
        () => _errorMessage = 'Study day or preferences are not available.',
      );
      return;
    }
    setState(() {
      _errorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_startTime == null) {
      setState(() {
        _errorMessage = 'Please select a start time.';
      });
      return;
    }

    if (_endTime == null) {
      setState(() {
        _errorMessage = 'Please select an end time.';
      });
      return;
    }

    final weekday = _selectedWeekday!;
    final startMinutes = _toMinutes(_startTime!);
    final endMinutes = _toMinutes(_endTime!);

    final validationError = widget.controller.validateTimeSlot(
      weekday: weekday,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      excludedSlotId: widget.timeSlot?.id,
    );

    if (validationError != null) {
      setState(() {
        _errorMessage = validationError;
      });
      return;
    }

    final bool success;

    if (_isEditing) {
      success = widget.controller.updateTimeSlot(
        id: widget.timeSlot!.id,
        weekday: weekday,
        startMinutes: startMinutes,
        endMinutes: endMinutes,
      );
    } else {
      success = widget.controller.addTimeSlot(
        weekday: weekday,
        startMinutes: startMinutes,
        endMinutes: endMinutes,
      );
    }

    if (!success) {
      setState(() {
        _errorMessage = 'Unable to save the time slot.';
      });
      return;
    }

    Navigator.of(context).pop(true);
  }

  Widget _buildTimeField({
    required String label,
    required TimeOfDay? time,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.schedule_outlined),
        ),
        child: Text(
          time == null ? 'Select time' : time.format(context),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: time == null
                ? AppColors.textSecondary
                : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildDurationCard() {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.timer_outlined,
            color: AppColors.primaryDark,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Study Duration',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDuration(_durationInMinutes),
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final availableDays = widget.controller.availableDays;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Edit Time Slot' : 'Add Time Slot',
                      style: textTheme.headlineMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Configure your available study time.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              DropdownButtonFormField<int>(
                initialValue: availableDays.contains(_selectedWeekday)
                    ? _selectedWeekday
                    : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Study Day',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                ),
                items: availableDays.map((weekday) {
                  return DropdownMenuItem<int>(
                    value: weekday,
                    child: Text(_weekdays[weekday]!),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedWeekday = value;
                    _errorMessage = null;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Please select a study day.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final startField = _buildTimeField(
                    label: 'Start Time',
                    time: _startTime,
                    onTap: _selectStartTime,
                  );

                  final endField = _buildTimeField(
                    label: 'End Time',
                    time: _endTime,
                    onTap: _selectEndTime,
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
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: availableDays.isEmpty ? null : _submitForm,
                  child: Text(_isEditing ? 'Save Changes' : 'Add Time Slot'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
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
