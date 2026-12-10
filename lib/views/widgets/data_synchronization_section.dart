import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/academic_task_controller.dart';
import '../../controllers/study_preferences_controller.dart';
import '../../controllers/study_session_controller.dart';
import '../../controllers/subject_controller.dart';
import '../../controllers/sync_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../models/sync_conflict.dart';

class DataSynchronizationSection extends StatefulWidget {
  const DataSynchronizationSection({super.key});

  @override
  State<DataSynchronizationSection> createState() =>
      _DataSynchronizationSectionState();
}

class _DataSynchronizationSectionState
    extends State<DataSynchronizationSection> {
  bool _isRefreshing = false;

  IconData _getStatusIcon(SyncStatus status) {
    return switch (status) {
      SyncStatus.initializing => Icons.hourglass_empty,
      SyncStatus.localOnly => Icons.storage_outlined,
      SyncStatus.offline => Icons.cloud_off_outlined,
      SyncStatus.pending => Icons.cloud_upload_outlined,
      SyncStatus.synchronizing => Icons.sync_rounded,
      SyncStatus.synchronized => Icons.cloud_done_outlined,
      SyncStatus.error => Icons.error_outline,
    };
  }

  Color _getStatusColor(SyncStatus status) {
    return switch (status) {
      SyncStatus.initializing => AppColors.textSecondary,
      SyncStatus.localOnly => AppColors.textSecondary,
      SyncStatus.offline => AppColors.textSecondary,
      SyncStatus.pending => AppColors.warning,
      SyncStatus.synchronizing => AppColors.primaryDark,
      SyncStatus.synchronized => AppColors.success,
      SyncStatus.error => AppColors.error,
    };
  }

  String _getResolutionInstruction(SyncConflictType type) {
    return switch (type) {
      SyncConflictType.duplicateSubjectName =>
        'Open My Subjects and rename one of the duplicate subjects.',
      SyncConflictType.missingSubject => 'Open Academic Tasks and assign the affected task to an available subject.',
      SyncConflictType.missingTask => 'Open Study Schedule and reassign or delete the affected study session.',
      SyncConflictType.overlappingStudySessions => 'Open Study Schedule and change the time of one of the overlapping sessions.',
      SyncConflictType.sessionExceedsDeadline =>
        'Review the study session and adjust its time if necessary.',
    };
  }

  String _formatSyncTime(BuildContext context, DateTime dateTime) {
    final localizations = MaterialLocalizations.of(context);
    final localTime = dateTime.toLocal();

    final date = localizations.formatMediumDate(localTime);
    final time = TimeOfDay.fromDateTime(localTime).format(context);

    return '$date, $time';
  }

  Future<void> _refreshData() async {
    if (_isRefreshing) {
      return;
    }

    final syncController = context.read<SyncController>();
    final subjectController = context.read<SubjectController>();
    final taskController = context.read<AcademicTaskController>();
    final sessionController = context.read<StudySessionController>();
    final preferencesController = context.read<StudyPreferencesController>();

    setState(() {
      _isRefreshing = true;
    });

    try {
      await syncController.refreshConnectivity();

      if (!mounted) {
        return;
      }

      if (syncController.isOffline) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'You are offline. Pending changes will synchronize '
              'when the connection is restored.',
            ),
          ),
        );

        return;
      }

      await Future.wait<void>([
        if (subjectController.hasError) subjectController.retryLoading(),
        if (taskController.hasError) taskController.retryLoading(),
        if (sessionController.hasError) sessionController.retryLoading(),
        if (preferencesController.hasError)
          preferencesController.retryLoading(),
      ]);

      if (!mounted) {
        return;
      }

      final checked = syncController.refreshConflicts();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            checked
                ? 'Data status and conflicts refreshed.'
                : 'Refresh requested. Waiting for database updates.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to refresh data. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  Widget _buildConflictCard(BuildContext context, SyncConflict conflict) {
    final textTheme = Theme.of(context).textTheme;

    final isWarning = conflict.type == SyncConflictType.sessionExceedsDeadline;

    final color = isWarning ? AppColors.warning : AppColors.error;

    return Container(
      key: ValueKey(conflict.id),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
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
              Icon(Icons.warning_amber_rounded, color: color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  conflict.typeLabel,
                  style: textTheme.titleMedium?.copyWith(color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(conflict.message, style: textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text('How to resolve', style: textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(
            _getResolutionInstruction(conflict.type),
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SyncController>();
    final textTheme = Theme.of(context).textTheme;
    final statusColor = _getStatusColor(controller.status);
    final lastSync = controller.lastSuccessfulSync;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                _getStatusIcon(controller.status),
                color: statusColor,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sync Status', style: textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      controller.statusLabel,
                      style: textTheme.bodyMedium?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      controller.statusDescription,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Network Connection', style: textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(
            !controller.isBackendEnabled
                ? 'Local session'
                : controller.isConnected
                ? 'Network available'
                : controller.isOffline
                ? 'Offline'
                : 'Unknown',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          Text('Last Successful Sync', style: textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(
            lastSync == null
                ? 'Not recorded in this session'
                : _formatSyncTime(context, lastSync),
            style: textTheme.bodySmall,
          ),
          if (controller.isUsingCachedData) ...[
            const SizedBox(height: 12),
            Text(
              'Some academic data is currently loaded from the local cache.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.warning),
            ),
          ],
          if (controller.pendingModules.isNotEmpty) ...[
            const Divider(height: 28),
            Text('Pending Synchronization', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            ...controller.pendingModules.map(
              (module) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.schedule_outlined,
                      color: AppColors.warning,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(module)),
                  ],
                ),
              ),
            ),
          ],
          if (controller.errorMessages.isNotEmpty) ...[
            const Divider(height: 28),
            Text(
              'Synchronization Errors',
              style: textTheme.titleMedium?.copyWith(color: AppColors.error),
            ),
            const SizedBox(height: 8),
            ...controller.errorMessages.map(
              (message) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  message,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.error),
                ),
              ),
            ),
          ],
          const Divider(height: 28),
          Text('Data Conflicts', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            controller.conflictStatusLabel,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: !controller.areConflictResultsCurrent
                  ? AppColors.textSecondary
                  : controller.hasBlockingConflicts
                  ? AppColors.error
                  : controller.hasWarningConflicts
                  ? AppColors.warning
                  : AppColors.success,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            controller.conflictStatusDescription,
            style: textTheme.bodySmall,
          ),
          if (controller.areConflictResultsCurrent) ...[
            const SizedBox(height: 12),
            Text(
              'Conflicts: ${controller.blockingConflictCount}',
              style: textTheme.bodyMedium,
            ),
            Text(
              'Warnings: ${controller.warningConflictCount}',
              style: textTheme.bodyMedium,
            ),
            ...controller.conflicts.map(
              (conflict) => _buildConflictCard(context, conflict),
            ),
          ] else if (controller.hasConflicts) ...[
            const SizedBox(height: 8),
            Text(
              'Previously detected conflicts are waiting for verification.',
              style: textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isRefreshing || !controller.isBackendEnabled
                  ? null
                  : _refreshData,
              icon: _isRefreshing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
              label: Text(
                _isRefreshing ? 'Refreshing...' : 'Refresh Data Status',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
