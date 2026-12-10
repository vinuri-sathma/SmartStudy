import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/academic_task_controller.dart';
import '../../controllers/study_session_controller.dart';
import '../../controllers/subject_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../models/study_session.dart';
import '../dialogs/study_session_details_sheet.dart';
import '../dialogs/study_session_form_sheet.dart';
import '../widgets/study_session_card.dart';
import '../widgets/study_session_sync_status.dart';

class StudyScheduleScreen extends StatelessWidget {
  const StudyScheduleScreen({super.key});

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

  bool _isToday(DateTime date) {
    final now = clock.now();

    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  bool _canModify(StudySessionController controller) {
    return !controller.isLoading &&
        (!controller.isBackendConnected ||
            (controller.hasReceivedSnapshot && !controller.hasError));
  }

  bool _canAccessSubjects(SubjectController controller) {
    return !controller.isBackendConnected ||
        (!controller.isLoading &&
            controller.hasReceivedSnapshot &&
            !controller.hasError);
  }

  bool _canOpenForm(
    StudySessionController sessionController,
    SubjectController subjectController,
  ) {
    return sessionController.canModifySessions &&
        _canAccessSubjects(subjectController);
  }

  void _showMessage(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.of(context);

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _selectDate(BuildContext context) async {
    final controller = context.read<StudySessionController>();
    final now = clock.now();

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: controller.selectedDate,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 10, 12, 31),
    );

    if (!context.mounted || selectedDate == null) {
      return;
    }

    controller.setSelectedDate(selectedDate);
  }

  Future<void> _showAddSessionSheet(BuildContext context) async {
    final sessionController = context.read<StudySessionController>();
    final taskController = context.read<AcademicTaskController>();
    final subjectController = context.read<SubjectController>();

    if (!_canOpenForm(sessionController, subjectController)) {
      _showMessage(
        context,
        'Study session or academic data is not available yet.',
      );
      return;
    }

    final success = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StudySessionFormSheet(
          sessionController: sessionController,
          taskController: taskController,
          subjectController: subjectController,
          selectedDate: sessionController.selectedDate,
        );
      },
    );

    if (!context.mounted || success != true) {
      return;
    }

    _showMessage(
      context,
      sessionController.isBackendConnected
          ? 'Study session creation submitted for synchronization.'
          : 'Study session added successfully.',
    );
  }

  Future<void> _showEditSessionSheet(
    BuildContext context,
    StudySession session,
  ) async {
    final sessionController = context.read<StudySessionController>();
    final taskController = context.read<AcademicTaskController>();
    final subjectController = context.read<SubjectController>();

    if (!_canOpenForm(sessionController, subjectController)) {
      _showMessage(
        context,
        'Study session or academic data is not available yet.',
      );
      return;
    }

    final currentSession = sessionController.getSessionById(session.id);

    if (currentSession == null) {
      _showMessage(context, 'The selected study session no longer exists.');
      return;
    }

    final success = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StudySessionFormSheet(
          sessionController: sessionController,
          taskController: taskController,
          subjectController: subjectController,
          selectedDate: currentSession.studyDate,
          session: currentSession,
        );
      },
    );

    if (!context.mounted || success != true) {
      return;
    }

    _showMessage(
      context,
      sessionController.isBackendConnected
          ? 'Study session update submitted for synchronization.'
          : 'Study session updated successfully.',
    );
  }

  void _showSessionDetails(BuildContext context, StudySession session) {
    final sessionController = context.read<StudySessionController>();
    final taskController = context.read<AcademicTaskController>();
    final subjectController = context.read<SubjectController>();

    final currentSession = sessionController.getSessionById(session.id);

    if (currentSession == null) {
      _showMessage(context, 'The selected study session no longer exists.');
      return;
    }

    final task = taskController.getTaskById(currentSession.taskId);

    final subject = task == null
        ? null
        : subjectController.getSubjectById(task.subjectId);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StudySessionDetailsSheet(
          session: currentSession,
          taskTitle:
              task?.title ??
              (sessionController.isTaskDataReady
                  ? 'Unknown Task'
                  : 'Task data unavailable'),
          subjectName:
              subject?.name ??
              (_canAccessSubjects(subjectController)
                  ? 'Unknown Subject'
                  : 'Subject data unavailable'),
        );
      },
    );
  }

  void _toggleSessionCompletion(BuildContext context, StudySession session) {
    final controller = context.read<StudySessionController>();

    if (!_canModify(controller)) {
      _showMessage(context, 'Study session data is not available yet.');
      return;
    }

    final currentSession = controller.getSessionById(session.id);

    if (currentSession == null) {
      _showMessage(context, 'The selected study session no longer exists.');
      return;
    }

    final success = controller.toggleSessionCompletion(currentSession.id);

    if (!success) {
      _showMessage(
        context,
        controller.errorMessage ?? 'Unable to update study session status.',
      );
      return;
    }

    _showMessage(
      context,
      controller.isBackendConnected
          ? 'Study session status update submitted for synchronization.'
          : currentSession.isCompleted
          ? 'Session marked as pending.'
          : 'Session marked as completed.',
    );
  }

  Future<void> _confirmDeleteSession(
    BuildContext context,
    StudySession session,
  ) async {
    final controller = context.read<StudySessionController>();

    if (!_canModify(controller)) {
      _showMessage(context, 'Study session data is not available yet.');
      return;
    }

    if (controller.getSessionById(session.id) == null) {
      _showMessage(context, 'The selected study session no longer exists.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.delete_outline_rounded,
            color: AppColors.error,
            size: 36,
          ),
          title: const Text('Delete Study Session?'),
          content: const Text(
            'Are you sure you want to delete this study session? '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!context.mounted || confirmed != true) {
      return;
    }

    if (!_canModify(controller)) {
      _showMessage(context, 'Study session data is not available yet.');
      return;
    }

    if (controller.getSessionById(session.id) == null) {
      _showMessage(context, 'The selected study session no longer exists.');
      return;
    }

    final success = controller.deleteSession(session.id);

    if (!success) {
      _showMessage(
        context,
        controller.errorMessage ?? 'Unable to delete study session.',
      );
      return;
    }

    _showMessage(
      context,
      controller.isBackendConnected
          ? 'Study session deletion submitted for synchronization.'
          : 'Study session deleted successfully.',
    );
  }

  Widget _buildSummaryCard({
    required BuildContext context,
    required String label,
    required int value,
    required Color color,
  }) {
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
              '$value',
              style: textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateSelector(
    BuildContext context,
    StudySessionController controller,
  ) {
    final textTheme = Theme.of(context).textTheme;

    final date = controller.selectedDate;
    final now = clock.now();
    final firstDate = DateTime(now.year - 10);
    final lastDate = DateTime(now.year + 10, 12, 31);

    final normalizedDate = DateTime(date.year, date.month, date.day);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous date',
                onPressed: normalizedDate.isAfter(firstDate)
                    ? controller.selectPreviousDate
                    : null,
                icon: const Icon(
                  Icons.chevron_left_rounded,
                  color: AppColors.primaryDark,
                ),
              ),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _selectDate(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        Text(
                          DateFormat('dd MMMM yyyy').format(date),
                          style: textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('EEEE').format(date),
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next date',
                onPressed: normalizedDate.isBefore(lastDate)
                    ? controller.selectNextDate
                    : null,
                icon: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
          const Divider(color: AppColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () => _selectDate(context),
                icon: const Icon(Icons.calendar_month_outlined, size: 18),
                label: const Text('Select Date'),
              ),
              TextButton(
                onPressed: _isToday(date) ? null : controller.selectToday,
                child: const Text('Today'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDurationCard(
    BuildContext context,
    StudySessionController controller,
  ) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.schedule_rounded,
            color: AppColors.primaryDark,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Study Duration',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDuration(controller.selectedDateTotalDuration),
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${controller.selectedDateCompletedSessions}/'
            '${controller.selectedDateTotalSessions} completed',
            style: textTheme.bodySmall?.copyWith(color: AppColors.primaryDark),
          ),
        ],
      ),
    );
  }

  Widget _buildDependencyNotice(BuildContext context, String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.warning,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.warning),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(36),
      child: Column(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Retrieving your study schedule...',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(
    BuildContext context,
    StudySessionController controller,
  ) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 48,
            color: AppColors.error,
          ),
          const SizedBox(height: 16),
          Text(
            'Unable to Load Study Sessions',
            style: textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            controller.errorMessage ??
                'Unable to retrieve your study schedule.',
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              controller.retryLoading();
            },
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    StudySessionController controller,
    bool canAdd,
  ) {
    final textTheme = Theme.of(context).textTheme;

    final isCached = controller.isBackendConnected && controller.isFromCache;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_note_outlined,
              size: 42,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            isCached ? 'No Cached Study Sessions' : 'No Study Sessions',
            style: textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            isCached
                ? 'No study sessions are available in the local cache for this date.'
                : 'You have no study sessions scheduled for this date.',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: canAdd ? () => _showAddSessionSheet(context) : null,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Session'),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionItem(
    BuildContext context,
    StudySession session,
    StudySessionController sessionController,
    AcademicTaskController taskController,
    SubjectController subjectController,
  ) {
    final task = taskController.getTaskById(session.taskId);

    final subject = task == null
        ? null
        : subjectController.getSubjectById(task.subjectId);

    return StudySessionCard(
      taskTitle:
          task?.title ??
          (sessionController.isTaskDataReady
              ? 'Unknown Task'
              : 'Task data unavailable'),
      subjectName:
          subject?.name ??
          (_canAccessSubjects(subjectController)
              ? 'Unknown Subject'
              : 'Subject data unavailable'),
      startTime: DateFormat('hh:mm a').format(session.startTime.toLocal()),
      endTime: DateFormat('hh:mm a').format(session.endTime.toLocal()),
      duration: _formatDuration(session.durationInMinutes),
      isCompleted: session.isCompleted,
      onView: () => _showSessionDetails(context, session),
      onToggleComplete: () {
        _toggleSessionCompletion(context, session);
      },
      onEdit: () {
        _showEditSessionSheet(context, session);
      },
      onDelete: () {
        _confirmDeleteSession(context, session);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<StudySessionController>();
    final taskController = context.watch<AcademicTaskController>();
    final subjectController = context.watch<SubjectController>();

    final textTheme = Theme.of(context).textTheme;

    final sessions = controller.selectedDateSessions;

    final canAdd = _canOpenForm(controller, subjectController);

    final isInitialLoading =
        controller.isBackendConnected &&
        !controller.hasReceivedSnapshot &&
        !controller.hasError;

    final hasInitialError =
        controller.isBackendConnected &&
        controller.hasError &&
        !controller.hasReceivedSnapshot;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Schedule'),
        actions: [
          IconButton(
            tooltip: 'Add Session',
            onPressed: canAdd ? () => _showAddSessionSheet(context) : null,
            icon: const Icon(Icons.add_rounded, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Plan and manage your study sessions.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (controller.isBackendConnected) ...[
                      const SizedBox(height: 16),
                      StudySessionSyncStatus(controller: controller),
                    ],
                    if (!controller.isTaskDataReady) ...[
                      const SizedBox(height: 12),
                      _buildDependencyNotice(
                        context,
                        'Academic task data is not available yet. '
                        'Session creation and editing are temporarily unavailable.',
                      ),
                    ],
                    if (!_canAccessSubjects(subjectController)) ...[
                      const SizedBox(height: 12),
                      _buildDependencyNotice(
                        context,
                        'Subject data is not available yet. '
                        'Please wait for synchronization.',
                      ),
                    ],
                    if (!isInitialLoading && !hasInitialError) ...[
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          _buildSummaryCard(
                            context: context,
                            label: 'Total Sessions',
                            value: controller.totalSessions,
                            color: AppColors.primaryDark,
                          ),
                          const SizedBox(width: 8),
                          _buildSummaryCard(
                            context: context,
                            label: 'Pending',
                            value: controller.pendingSessions,
                            color: AppColors.mediumPriority,
                          ),
                          const SizedBox(width: 8),
                          _buildSummaryCard(
                            context: context,
                            label: 'Completed',
                            value: controller.completedSessions,
                            color: AppColors.success,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildDateSelector(context, controller),
                      const SizedBox(height: 16),
                      _buildDurationCard(context, controller),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _isToday(controller.selectedDate)
                                  ? "Today's Sessions"
                                  : 'Scheduled Sessions',
                              style: textTheme.titleMedium,
                            ),
                          ),
                          Text(
                            '${sessions.length} '
                            '${sessions.length == 1 ? 'session' : 'sessions'}',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (isInitialLoading)
              SliverToBoxAdapter(child: _buildLoadingState(context))
            else if (hasInitialError)
              SliverToBoxAdapter(child: _buildErrorState(context, controller))
            else if (sessions.isEmpty)
              SliverToBoxAdapter(
                child: _buildEmptyState(context, controller, canAdd),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final session = sessions[index];

                    return Padding(
                      key: ValueKey(session.id),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildSessionItem(
                        context,
                        session,
                        controller,
                        taskController,
                        subjectController,
                      ),
                    );
                  }, childCount: sessions.length),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
