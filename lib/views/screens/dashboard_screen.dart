import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/academic_task_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/study_session_controller.dart';
import '../../controllers/subject_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/priority_calculator.dart';
import '../../models/academic_task.dart';
import '../dialogs/task_details_sheet.dart';
import '../dialogs/task_form_sheet.dart';
import '../widgets/dashboard_summary_card.dart';
import '../widgets/quick_action_card.dart';
import '../widgets/smart_task_card.dart';
import '../widgets/task_sync_status.dart';
import '../widgets/study_session_sync_status.dart';
import '../widgets/upcoming_deadline_card.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatelessWidget {
  final ValueChanged<int>? onNavigate;

  const DashboardScreen({super.key, this.onNavigate});

  bool _canModifyTasks(AcademicTaskController controller) {
    return !controller.isBackendConnected ||
        (!controller.isLoading &&
            controller.hasReceivedSnapshot &&
            !controller.hasError);
  }

  bool _canAccessSubjects(SubjectController controller) {
    return !controller.isBackendConnected ||
        (!controller.isLoading &&
            controller.hasReceivedSnapshot &&
            !controller.hasError);
  }

  String _subjectName(SubjectController controller, String subjectId) {
    return controller.getSubjectById(subjectId)?.name ?? 'Unknown Subject';
  }

  String _formatDuration(int minutes) {
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    if (hours == 0) {
      return '$remainingMinutes min';
    }

    if (remainingMinutes == 0) {
      return '$hours h';
    }

    return '$hours h $remainingMinutes min';
  }

  String _remainingDays(DateTime deadline, DateTime now) {
    final localDeadline = deadline.toLocal();
    final localNow = now.toLocal();

    final today = DateTime(localNow.year, localNow.month, localNow.day);

    final deadlineDate = DateTime(
      localDeadline.year,
      localDeadline.month,
      localDeadline.day,
    );

    final days = deadlineDate.difference(today).inDays;

    if (deadline.isBefore(now)) {
      return 'Overdue';
    }

    if (days == 0) {
      return 'Due today';
    }

    if (days == 1) {
      return '1 day left';
    }

    return '$days days left';
  }

  Color _deadlineColor(DateTime deadline, DateTime now) {
    final remaining = deadline.difference(now);

    if (remaining <= const Duration(days: 1)) {
      return AppColors.highPriority;
    }

    if (remaining <= const Duration(days: 3)) {
      return AppColors.mediumPriority;
    }

    return AppColors.lowPriority;
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showTaskForm(BuildContext context, {AcademicTask? task}) async {
    final taskController = context.read<AcademicTaskController>();
    final subjectController = context.read<SubjectController>();

    if (!_canModifyTasks(taskController) ||
        !_canAccessSubjects(subjectController)) {
      _showMessage(context, 'Academic data is not available yet.');
      return;
    }

    final currentTask = task == null
        ? null
        : taskController.getTaskById(task.id);

    if (task != null && currentTask == null) {
      _showMessage(context, 'The selected task no longer exists.');
      return;
    }

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => TaskFormSheet(
        taskController: taskController,
        subjectController: subjectController,
        task: currentTask,
      ),
    );

    if (!context.mounted || result != true) {
      return;
    }

    final String message;

    if (taskController.isBackendConnected) {
      message = task == null
          ? 'Task creation submitted for synchronization.'
          : 'Task update submitted for synchronization.';
    } else {
      message = task == null
          ? 'Task added successfully.'
          : 'Task updated successfully.';
    }

    _showMessage(context, message);
  }

  Future<void> _showTaskDetails(BuildContext context, AcademicTask task) async {
    final subjectController = context.read<SubjectController>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => TaskDetailsSheet(
        task: task,
        subjectName: _subjectName(subjectController, task.subjectId),
      ),
    );
  }

  void _toggleTaskCompletion(BuildContext context, AcademicTask task) {
    final controller = context.read<AcademicTaskController>();

    if (!_canModifyTasks(controller)) {
      _showMessage(context, 'Academic task data is not available yet.');
      return;
    }

    final currentTask = controller.getTaskById(task.id);

    if (currentTask == null) {
      _showMessage(context, 'The selected task no longer exists.');
      return;
    }

    final updated = controller.toggleTaskCompletion(task.id);

    if (!updated) {
      _showMessage(
        context,
        controller.errorMessage ?? 'Unable to update task status.',
      );
      return;
    }

    _showMessage(
      context,
      controller.isBackendConnected
          ? 'Task status update submitted for synchronization.'
          : currentTask.isCompleted
          ? 'Task marked as pending.'
          : 'Task marked as completed.',
    );
  }

  Future<void> _confirmDeleteTask(
    BuildContext context,
    AcademicTask task,
  ) async {
    final taskController = context.read<AcademicTaskController>();
    final sessionController = context.read<StudySessionController>();

    if (sessionController.isBackendConnected &&
        (sessionController.isLoading ||
            !sessionController.hasReceivedSnapshot ||
            sessionController.hasError)) {
      _showMessage(context, 'Study session data is not available yet.');
      return;
    }

    if (!_canModifyTasks(taskController)) {
      _showMessage(context, 'Academic task data is not available yet.');
      return;
    }

    if (sessionController.hasSessionsForTask(task.id)) {
      _showMessage(
        context,
        'Delete the linked study sessions before deleting this task.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Task?'),
        content: Text('Are you sure you want to delete "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(false);
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(true);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (!context.mounted || confirmed != true) {
      return;
    }

    if (sessionController.isBackendConnected &&
        (sessionController.isLoading ||
            !sessionController.hasReceivedSnapshot ||
            sessionController.hasError)) {
      _showMessage(context, 'Study session data is not available yet.');
      return;
    }

    if (!_canModifyTasks(taskController)) {
      _showMessage(context, 'Academic task data is not available yet.');
      return;
    }

    final deleted = taskController.deleteTask(
      task.id,
      hasLinkedSessions: sessionController.hasSessionsForTask,
    );

    final String message;

    if (deleted) {
      message = taskController.isBackendConnected
          ? 'Task deletion submitted for synchronization.'
          : 'Task deleted successfully.';
    } else {
      message =
          taskController.errorMessage ??
          'Unable to delete this task. Check linked study sessions.';
    }

    _showMessage(context, message);
  }

  Widget _emptyState(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.primaryDark, size: 26),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildTaskDataState(
    BuildContext context,
    AcademicTaskController controller,
  ) {
    if (controller.hasError) {
      return _emptyState(
        context,
        icon: Icons.cloud_off_outlined,
        title: 'Academic task data unavailable',
        description:
            controller.errorMessage ?? 'Unable to retrieve academic task data.',
      );
    }

    return _emptyState(
      context,
      icon: Icons.sync_rounded,
      title: 'Loading academic tasks',
      description: 'Please wait while your task data is retrieved.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final userName = context.select<AuthController, String>(
      (controller) => controller.userName,
    );

    final subjectController = context.watch<SubjectController>();
    final taskController = context.watch<AcademicTaskController>();
    final sessionController = context.watch<StudySessionController>();

    final now = clock.now();

    final taskDataAvailable =
        !taskController.isBackendConnected ||
        taskController.hasReceivedSnapshot;

    final subjectDataAvailable =
        !subjectController.isBackendConnected ||
        subjectController.hasReceivedSnapshot;

    final sessionDataAvailable =
        !sessionController.isBackendConnected ||
        sessionController.hasReceivedSnapshot;

    final totalSubjects = subjectController.totalSubjects;
    final totalTasks = taskController.totalTasks;
    final completedTasks = taskController.completedTasks;
    final pendingTasks = taskController.pendingTasks;

    final progress = totalTasks == 0 ? 0.0 : completedTasks / totalTasks;

    final percentage = (progress * 100).round();

    final pendingTaskList = taskController.tasks
        .where((task) => !task.isCompleted)
        .toList();

    final highPriorityTasks = pendingTaskList.where((task) {
      final score = PriorityCalculator.calculatePriorityScore(task, now: now);

      return PriorityCalculator.getPriorityLevel(score) == TaskPriority.high;
    }).toList();

    highPriorityTasks.sort((a, b) {
      final scoreA = PriorityCalculator.calculatePriorityScore(a, now: now);

      final scoreB = PriorityCalculator.calculatePriorityScore(b, now: now);

      final scoreComparison = scoreB.compareTo(scoreA);

      if (scoreComparison != 0) {
        return scoreComparison;
      }

      final deadlineComparison = a.deadline.compareTo(b.deadline);

      if (deadlineComparison != 0) {
        return deadlineComparison;
      }

      return a.id.compareTo(b.id);
    });

    final upcomingTasks = pendingTaskList
        .where((task) => task.deadline.isAfter(now))
        .toList();

    upcomingTasks.sort((a, b) {
      final comparison = a.deadline.compareTo(b.deadline);

      if (comparison != 0) {
        return comparison;
      }

      return a.id.compareTo(b.id);
    });

    final visibleHighPriorityTasks = highPriorityTasks.take(3).toList();

    final visibleUpcomingTasks = upcomingTasks.take(3).toList();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                color: AppColors.surface,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'SmartStudy',
              style: TextStyle(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hello, $userName!', style: textTheme.headlineLarge),
              const SizedBox(height: 6),
              Text(
                "Let's make today productive.",
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (taskController.isBackendConnected) ...[
                const SizedBox(height: 16),
                TaskSyncStatus(controller: taskController),
              ],
              if (!_canAccessSubjects(subjectController)) ...[
                const SizedBox(height: 12),
                Text(
                  'Subject data is not available yet. Check the Subjects screen.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.warning,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primaryDark,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Your Study Progress',
                            style: TextStyle(
                              color: AppColors.surface,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.trending_up_rounded,
                          color: AppColors.surface,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      taskDataAvailable ? '$percentage%' : '--',
                      style: const TextStyle(
                        color: AppColors.surface,
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: taskDataAvailable ? progress : 0.0,
                        minHeight: 8,
                        backgroundColor: const Color(0xFF8178E3),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.surface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      taskDataAvailable
                          ? '$completedTasks of $totalTasks tasks completed'
                          : 'Academic task data unavailable',
                      style: const TextStyle(
                        color: AppColors.primaryLight,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Overview', style: textTheme.titleLarge),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: DashboardSummaryCard(
                      title: 'Subjects',
                      value: subjectDataAvailable ? '$totalSubjects' : '--',
                      icon: Icons.menu_book_rounded,
                      iconColor: AppColors.primaryDark,
                      iconBackgroundColor: AppColors.primaryLight,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DashboardSummaryCard(
                      title: 'Total Tasks',
                      value: taskDataAvailable ? '$totalTasks' : '--',
                      icon: Icons.assignment_outlined,
                      iconColor: AppColors.info,
                      iconBackgroundColor: const Color(0xFFDBEAFE),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: DashboardSummaryCard(
                      title: 'Completed',
                      value: taskDataAvailable ? '$completedTasks' : '--',
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: AppColors.success,
                      iconBackgroundColor: const Color(0xFFDCFCE7),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DashboardSummaryCard(
                      title: 'Pending Tasks',
                      value: taskDataAvailable ? '$pendingTasks' : '--',
                      icon: Icons.schedule_rounded,
                      iconColor: AppColors.warning,
                      iconBackgroundColor: const Color(0xFFFEF3C7),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Study Sessions', style: textTheme.titleLarge),
              if (sessionController.isBackendConnected) ...[
                const SizedBox(height: 12),
                StudySessionSyncStatus(controller: sessionController),
              ],
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _sessionSummary(
                        context,
                        'Total',
                        sessionDataAvailable
                            ? sessionController.totalSessions
                            : null,
                        AppColors.primaryDark,
                      ),
                    ),
                    Expanded(
                      child: _sessionSummary(
                        context,
                        'Completed',
                        sessionDataAvailable
                            ? sessionController.completedSessions
                            : null,
                        AppColors.success,
                      ),
                    ),
                    Expanded(
                      child: _sessionSummary(
                        context,
                        'Pending',
                        sessionDataAvailable
                            ? sessionController.pendingSessions
                            : null,
                        AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Quick Actions', style: textTheme.titleLarge),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: QuickActionCard(
                      title: 'Add Task',
                      icon: Icons.add_circle_outline_rounded,
                      onTap: () => _showTaskForm(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: QuickActionCard(
                      title: 'Schedule',
                      icon: Icons.calendar_month_outlined,
                      onTap: () => onNavigate?.call(3),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: QuickActionCard(
                      title: 'Smart Plan',
                      icon: Icons.auto_awesome_rounded,
                      onTap: () => onNavigate?.call(4),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('High Priority Tasks', style: textTheme.titleLarge),
              const SizedBox(height: 12),
              if (!taskDataAvailable)
                _buildTaskDataState(context, taskController)
              else if (visibleHighPriorityTasks.isEmpty)
                _emptyState(
                  context,
                  icon: Icons.task_alt_rounded,
                  title: 'No high priority tasks',
                  description: 'Your high priority tasks will appear here.',
                )
              else
                ...visibleHighPriorityTasks.map(
                  (task) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SmartTaskCard(
                      key: ValueKey('dashboard_${task.id}'),
                      title: task.title,
                      subjectName: _subjectName(
                        subjectController,
                        task.subjectId,
                      ),
                      deadline: DateFormat('dd MMM yyyy, hh:mm a')
                          .format(task.deadline.toLocal()),
                      estimatedDuration: _formatDuration(
                        task.estimatedDuration,
                      ),
                      priorityScore: PriorityCalculator.calculatePriorityScore(
                        task,
                        now: now,
                      ),
                      isCompleted: task.isCompleted,
                      isOverdue: task.deadline.isBefore(now),
                      onView: () => _showTaskDetails(context, task),
                      onToggleComplete: () =>
                          _toggleTaskCompletion(context, task),
                      onEdit: () => _showTaskForm(context, task: task),
                      onDelete: () => _confirmDeleteTask(context, task),
                    ),
                  ),
                ),
              if (highPriorityTasks.length > 3)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => onNavigate?.call(2),
                    child: const Text('View all tasks'),
                  ),
                ),
              const SizedBox(height: 24),
              Text('Upcoming Deadlines', style: textTheme.titleLarge),
              const SizedBox(height: 12),
              if (!taskDataAvailable)
                _buildTaskDataState(context, taskController)
              else if (visibleUpcomingTasks.isEmpty)
                _emptyState(
                  context,
                  icon: Icons.event_available_outlined,
                  title: 'No upcoming deadlines',
                  description:
                      'Your upcoming academic deadlines will appear here.',
                )
              else
                ...visibleUpcomingTasks.map(
                  (task) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: UpcomingDeadlineCard(
                      key: ValueKey('deadline_${task.id}'),
                      month: DateFormat('MMM')
                          .format(task.deadline.toLocal())
                          .toUpperCase(),
                      day: DateFormat('dd').format(task.deadline.toLocal()),
                      title: task.title,
                      subjectName: _subjectName(
                        subjectController,
                        task.subjectId,
                      ),
                      remainingDays: _remainingDays(task.deadline, now),
                      deadlineColor: _deadlineColor(task.deadline, now),
                      onTap: () => _showTaskDetails(context, task),
                    ),
                  ),
                ),
              if (upcomingTasks.length > 3)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => onNavigate?.call(2),
                    child: const Text('View all deadlines'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sessionSummary(
    BuildContext context,
    String label,
    int? value,
    Color color,
  ) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Text(
          value?.toString() ?? '--',
          style: textTheme.titleLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, textAlign: TextAlign.center, style: textTheme.bodySmall),
      ],
    );
  }
}
