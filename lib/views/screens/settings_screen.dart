import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/sync_controller.dart';
import '../../controllers/study_preferences_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../models/study_time_slot.dart';
import '../dialogs/study_time_slot_form_sheet.dart';
import '../widgets/data_synchronization_section.dart';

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
      _showMessage(
        context,
        controller.isBackendConnected
            ? 'Study preferences submitted for synchronization.'
            : 'Study preferences saved for this app session.',
      );
    } else {
      _showMessage(context, 'Study preferences are not ready to save.');
    }
  }

  Future<void> _handleBackNavigation(BuildContext context, bool didPop) async {
    if (didPop) {
      return;
    }

    final authController = context.read<AuthController>();
    final controller = context.read<StudyPreferencesController>();

    if (authController.isLoading || !controller.hasUnsavedChanges) {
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

  Future<void> _confirmLogout(BuildContext context) async {
    final authController = context.read<AuthController>();
    final preferencesController = context.read<StudyPreferencesController>();

    if (context.read<SyncController?>()?.hasPendingWrites ??
        preferencesController.hasPendingWrites) {
      _showMessage(
        context,
        'Wait for academic data synchronization before logging out.',
      );
      return;
    }
    if (authController.isLoading || !authController.isAuthenticated) {
      return;
    }

    final hasUnsavedChanges = preferencesController.hasUnsavedChanges;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Logout?'),
          content: Text(
            preferencesController.hasPendingWrites
                ? 'Study preferences are pending synchronization. Please wait before logging out.'
                : hasUnsavedChanges
                ? 'You have unsaved study preferences. These changes will be lost if you log out.'
                : 'Are you sure you want to log out of SmartStudy?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: Text(hasUnsavedChanges ? 'Discard and Logout' : 'Logout'),
            ),
          ],
        );
      },
    );

    if (!context.mounted || confirmed != true) {
      return;
    }

    if (context.read<SyncController?>()?.hasPendingWrites ??
        preferencesController.hasPendingWrites) {
      _showMessage(
        context,
        'Wait for academic data synchronization before logging out.',
      );
      return;
    }
    final navigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);

    final success = await authController.logout();

    if (success) {
      if (navigator.mounted) {
        navigator.popUntil((route) => route.isFirst);
      }

      if (messenger.mounted) {
        messenger.hideCurrentSnackBar();

        messenger.showSnackBar(
          const SnackBar(
            content: Text('Logged out successfully.'),
            backgroundColor: AppColors.success,
          ),
        );
      }

      return;
    }

    if (!context.mounted) {
      return;
    }

    messenger.hideCurrentSnackBar();

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          authController.errorMessage ?? 'Logout failed. Please try again.',
        ),
        backgroundColor: AppColors.error,
      ),
    );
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

  Widget _buildProfileSection(
    BuildContext context,
    AuthController authController,
  ) {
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
                Text(authController.userName, style: textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(authController.userEmail, style: textTheme.bodySmall),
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
                onSelected: !controller.canModifyPreferences
                    ? null
                    : (value) {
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
                  ' - '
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
                onPressed: isActive && controller.canModifyPreferences
                    ? () => _showEditTimeSlotSheet(context, slot)
                    : null,
                icon: const Icon(Icons.edit_outlined),
                color: AppColors.primaryDark,
              ),
              IconButton(
                tooltip: 'Delete time slot',
                onPressed: controller.canModifyPreferences
                    ? () => _confirmDeleteTimeSlot(context, slot)
                    : null,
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
                onPressed:
                    !controller.canModifyPreferences ||
                        controller.availableDays.isEmpty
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
    final controller = context.watch<StudyPreferencesController>();
    final String status;
    if (!controller.isBackendConnected) {
      status = 'Data synchronization not connected';
    } else if (controller.hasError) {
      status = controller.errorMessage!;
    } else if (controller.isLoading || !controller.hasReceivedSnapshot) {
      status = 'Loading study preferences...';
    } else if (controller.hasPendingWrites) {
      status = 'Study preferences pending synchronization';
    } else if (controller.isFromCache) {
      status = 'Showing cached study preferences';
    } else {
      status = 'Study preferences synchronized';
    }
    return _buildSectionContainer(
      child: Row(
        children: [
          const Icon(Icons.sync_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sync Status',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(status),
              ],
            ),
          ),
          if (controller.hasError)
            IconButton(
              tooltip: 'Retry synchronization',
              onPressed: () => controller.retryLoading(),
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<StudyPreferencesController>();
    final authController = context.watch<AuthController>();

    final textTheme = Theme.of(context).textTheme;
    final isLoading = authController.isLoading;

    return PopScope<Object?>(
      canPop: !controller.hasUnsavedChanges && !isLoading,
      onPopInvokedWithResult: (didPop, result) {
        _handleBackNavigation(context, didPop);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Settings'),
          automaticallyImplyLeading: !isLoading,
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: isLoading,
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
                  _buildProfileSection(context, authController),
                  const SizedBox(height: 24),
                  Text('Study Preferences', style: textTheme.titleLarge),
                  if (controller.isBackendConnected &&
                      !controller.canModifyPreferences)
                    _buildSynchronizationSection(context),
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
                      onPressed:
                          controller.hasUnsavedChanges &&
                              !isLoading &&
                              controller.canModifyPreferences &&
                              !controller.isAwaitingLocalSnapshot
                          ? () => _savePreferences(context)
                          : null,
                      child: const Text('Save Preferences'),
                    ),
                  ),
                  if (controller.hasUnsavedChanges)
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: isLoading
                            ? null
                            : () => _confirmDiscardChanges(context),
                        child: const Text('Discard Changes'),
                      ),
                    ),
                  const SizedBox(height: 24),
                  Text('Data & Synchronization', style: textTheme.titleLarge),
                  const SizedBox(height: 12),
                  if (context.watch<SyncController?>() != null)
                    const DataSynchronizationSection()
                  else
                    _buildSynchronizationSection(context),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: isLoading || !authController.isAuthenticated
                          ? null
                          : () => _confirmLogout(context),
                      icon: isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.logout_rounded),
                      label: Text(isLoading ? 'Logging Out...' : 'Logout'),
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
      ),
    );
  }
}
