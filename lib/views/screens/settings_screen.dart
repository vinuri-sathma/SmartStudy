import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/study_preferences_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../models/study_time_slot.dart';
import '../dialogs/study_time_slot_form_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const Map<int, String> _weekdays = {
    DateTime.monday: 'Mon',
    DateTime.tuesday: 'Tue',
    DateTime.wednesday: 'Wed',
    DateTime.thursday: 'Thu',
    DateTime.friday: 'Fri',
    DateTime.saturday: 'Sat',
    DateTime.sunday: 'Sun',
  };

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

  String _formatTime(BuildContext context, int minutes) {
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60).format(context);
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showAddTimeSlotSheet(BuildContext context) async {
    final controller = context.read<StudyPreferencesController>();

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StudyTimeSlotFormSheet(controller: controller);
      },
    );

    if (!context.mounted || result != true) {
      return;
    }

    _showMessage(context, 'Time slot added. Save preferences to confirm.');
  }

  Future<void> _showEditTimeSlotSheet(
    BuildContext context,
    StudyTimeSlot slot,
  ) async {
    final controller = context.read<StudyPreferencesController>();

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StudyTimeSlotFormSheet(controller: controller, timeSlot: slot);
      },
    );

    if (!context.mounted || result != true) {
      return;
    }

    _showMessage(context, 'Time slot updated. Save preferences to confirm.');
  }

  Future<void> _confirmDeleteTimeSlot(
    BuildContext context,
    StudyTimeSlot slot,
  ) async {
    final controller = context.read<StudyPreferencesController>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Time Slot?'),
          content: Text(
            'Are you sure you want to delete this '
            '${slot.dayName} study time slot?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!context.mounted || confirmed != true) {
      return;
    }

    if (controller.deleteTimeSlot(slot.id)) {
      _showMessage(context, 'Time slot removed.');
    }
  }

  Future<void> _confirmDiscardChanges(BuildContext context) async {
    final controller = context.read<StudyPreferencesController>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Discard Changes?'),
          content: const Text('Your unsaved study preferences will be lost.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Discard'),
            ),
          ],
        );
      },
    );

    if (!context.mounted || confirmed != true) {
      return;
    }

    controller.discardChanges();

    _showMessage(context, 'Changes discarded.');
  }

  void _savePreferences(BuildContext context) {
    final controller = context.read<StudyPreferencesController>();

    if (controller.savePreferences()) {
      _showMessage(context, 'Study preferences saved for this app session.');
    }
  }

  Future<void> _handleBackNavigation(BuildContext context, bool didPop) async {
    if (didPop) {
      return;
    }

    final controller = context.read<StudyPreferencesController>();

    if (!controller.hasUnsavedChanges) {
      return;
    }

    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Unsaved Changes'),
          content: const Text(
            'You have unsaved study preferences. '
            'Do you want to discard them and leave?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Stay'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Discard and Leave'),
            ),
          ],
        );
      },
    );

    if (!context.mounted || shouldLeave != true) {
      return;
    }

    controller.discardChanges();
    Navigator.of(context).pop();
  }

  Widget _buildSectionContainer({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Widget _buildProfileSection(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return _buildSectionContainer(
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: AppColors.primaryDark,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Student', style: textTheme.titleMedium),
                const SizedBox(height: 4),
                Text('Profile not connected', style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, String label, String value) {
    final textTheme = Theme.of(context).textTheme;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvailableDays(
    BuildContext context,
    StudyPreferencesController controller,
  ) {
    final textTheme = Theme.of(context).textTheme;

    return _buildSectionContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Available Study Days', style: textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            'Select the days you are available to study.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _weekdays.entries.map((entry) {
              final selected = controller.isDayAvailable(entry.key);

              return FilterChip(
                label: Text(entry.value),
                selected: selected,
                selectedColor: AppColors.primaryLight,
                checkmarkColor: AppColors.primaryDark,
                labelStyle: TextStyle(
                  color: selected
                      ? AppColors.primaryDark
                      : AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
                onSelected: (value) {
                  controller.setDayAvailability(entry.key, value);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeSlotCard(
    BuildContext context,
    StudyPreferencesController controller,
    StudyTimeSlot slot,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final isActive = controller.isDayAvailable(slot.weekday);

    return Container(
      key: ValueKey(slot.id),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(slot.dayName, style: textTheme.titleMedium)),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isActive ? const Color(0xFFDCFCE7) : AppColors.border,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isActive ? 'Active' : 'Inactive',
                  style: textTheme.bodySmall?.copyWith(
                    color: isActive
                        ? AppColors.success
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.schedule_outlined,
                size: 18,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_formatTime(context, slot.startMinutes)}'
                  ' – '
                  '${_formatTime(context, slot.endMinutes)}',
                  style: textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Duration: '
            '${_formatDuration(slot.durationInMinutes)}',
            style: textTheme.bodySmall,
          ),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                tooltip: 'Edit time slot',
                onPressed: isActive
                    ? () => _showEditTimeSlotSheet(context, slot)
                    : null,
                icon: const Icon(Icons.edit_outlined),
                color: AppColors.primaryDark,
              ),
              IconButton(
                tooltip: 'Delete time slot',
                onPressed: () => _confirmDeleteTimeSlot(context, slot),
                icon: const Icon(Icons.delete_outline),
                color: AppColors.error,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvailableTimeSlots(
    BuildContext context,
    StudyPreferencesController controller,
  ) {
    final textTheme = Theme.of(context).textTheme;

    final slots = controller.timeSlots.toList()
      ..sort((first, second) {
        final dayComparison = first.weekday.compareTo(second.weekday);

        if (dayComparison != 0) {
          return dayComparison;
        }

        return first.startMinutes.compareTo(second.startMinutes);
      });

    return _buildSectionContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Available Time Slots',
                  style: textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Add time slot',
                onPressed: controller.availableDays.isEmpty
                    ? null
                    : () => _showAddTimeSlotSheet(context),
                icon: const Icon(Icons.add_circle_outline_rounded),
                color: AppColors.primaryDark,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (slots.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Column(
                  children: [
                    const Icon(
                      Icons.schedule_outlined,
                      size: 48,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No time slots configured',
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Select your available days and '
                      'add study time slots.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            )
          else
            ...slots.map(
              (slot) => _buildTimeSlotCard(context, controller, slot),
            ),
          if (controller.availableDays.isEmpty)
            Text(
              'Enable at least one study day to add '
              'a time slot.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.warning),
            ),
        ],
      ),
    );
  }

  Widget _buildSynchronizationSection(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return _buildSectionContainer(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.sync_rounded,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sync Status', style: textTheme.titleMedium),
                const SizedBox(height: 4),
                Text('Backend not connected', style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<StudyPreferencesController>();

    final textTheme = Theme.of(context).textTheme;

    return PopScope<Object?>(
      canPop: !controller.hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, result) {
        _handleBackNavigation(context, didPop);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Manage your profile and study preferences.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                _buildProfileSection(context),
                const SizedBox(height: 24),
                Text('Study Preferences', style: textTheme.titleLarge),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSummaryCard(
                      context,
                      'Available Days',
                      '${controller.totalAvailableDays}',
                    ),
                    const SizedBox(width: 10),
                    _buildSummaryCard(
                      context,
                      'Weekly Study Time',
                      _formatDuration(controller.totalWeeklyStudyMinutes),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildAvailableDays(context, controller),
                const SizedBox(height: 16),
                _buildAvailableTimeSlots(context, controller),
                const SizedBox(height: 16),
                if (controller.hasUnsavedChanges) ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        size: 18,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'You have unsaved changes.',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: controller.hasUnsavedChanges
                        ? () => _savePreferences(context)
                        : null,
                    child: const Text('Save Preferences'),
                  ),
                ),
                if (controller.hasUnsavedChanges)
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () => _confirmDiscardChanges(context),
                      child: const Text('Discard Changes'),
                    ),
                  ),
                const SizedBox(height: 24),
                Text('Data & Synchronization', style: textTheme.titleLarge),
                const SizedBox(height: 12),
                _buildSynchronizationSection(context),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      _showMessage(
                        context,
                        'Authentication is not connected yet.',
                      );
                    },
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Logout'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
