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

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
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

    _showMessage(context, 'Study session added successfully.');
  }

  Future<void> _showEditSessionSheet(
    BuildContext context,
    StudySession session,
  ) async {
    final sessionController = context.read<StudySessionController>();
    final taskController = context.read<AcademicTaskController>();
    final subjectController = context.read<SubjectController>();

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
          selectedDate: session.studyDate,
          session: session,
        );
      },
    );

    if (!context.mounted || success != true) {
      return;
    }

    _showMessage(context, 'Study session updated successfully.');
  }

  void _showSessionDetails(BuildContext context, StudySession session) {
    final taskController = context.read<AcademicTaskController>();
    final subjectController = context.read<SubjectController>();

    final task = taskController.getTaskById(session.taskId);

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
          session: session,
          taskTitle: task?.title ?? 'Unknown Task',
          subjectName: subject?.name ?? 'Unknown Subject',
        );
      },
    );
  }

  void _toggleSessionCompletion(BuildContext context, StudySession session) {
    final controller = context.read<StudySessionController>();

    final success = controller.toggleSessionCompletion(session.id);

    if (success) {
      _showMessage(
        context,
        session.isCompleted
            ? 'Session marked as pending.'
            : 'Session marked as completed.',
      );
    }
  }

  Future<void> _confirmDeleteSession(
    BuildContext context,
    StudySession session,
  ) async {
    final controller = context.read<StudySessionController>();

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

    final success = controller.deleteSession(session.id);

    _showMessage(
      context,
      success
          ? 'Study session deleted successfully.'
          : 'Unable to delete study session.',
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

  Widget _buildEmptyState(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
            'No Study Sessions',
            style: textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'You have no study sessions scheduled for this date.',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => _showAddSessionSheet(context),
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
    AcademicTaskController taskController,
    SubjectController subjectController,
  ) {
    final task = taskController.getTaskById(session.taskId);

    final subject = task == null
        ? null
        : subjectController.getSubjectById(task.subjectId);

    return StudySessionCard(
      taskTitle: task?.title ?? 'Unknown Task',
      subjectName: subject?.name ?? 'Unknown Subject',
      startTime: DateFormat('hh:mm a').format(session.startTime),
      endTime: DateFormat('hh:mm a').format(session.endTime),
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Schedule'),
        actions: [
          IconButton(
            tooltip: 'Add Session',
            onPressed: () => _showAddSessionSheet(context),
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
                ),
              ),
            ),
            if (sessions.isEmpty)
              SliverToBoxAdapter(child: _buildEmptyState(context))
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
