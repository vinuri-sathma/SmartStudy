import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/smart_planner_controller.dart';
import '../../controllers/study_session_controller.dart';
import '../widgets/study_session_sync_status.dart';
import '../../controllers/subject_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../models/academic_task.dart';
import '../../models/generated_study_session.dart';
import '../../models/study_plan_result.dart';
import '../../models/unscheduled_task.dart';
import 'settings_screen.dart';

class SmartPlannerScreen extends StatelessWidget {
  const SmartPlannerScreen({super.key});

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

  String _formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy').format(date);
  }

  String _formatTime(DateTime time) {
    return DateFormat('hh:mm a').format(time);
  }

  Color _priorityColor(TaskPriority priority) {
    return switch (priority) {
      TaskPriority.high => AppColors.highPriority,
      TaskPriority.medium => AppColors.mediumPriority,
      TaskPriority.low => AppColors.lowPriority,
    };
  }

  Future<void> _selectStartDate(
    BuildContext context,
    SmartPlannerController controller,
  ) async {
    final now = clock.now();
    final today = DateTime(now.year, now.month, now.day);

    final initialDate = controller.startDate.isBefore(today)
        ? today
        : controller.startDate;

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: DateTime(now.year + 10, 12, 31),
    );

    if (!context.mounted || selectedDate == null) {
      return;
    }

    controller.setStartDate(selectedDate);
  }

  Future<void> _selectEndDate(
    BuildContext context,
    SmartPlannerController controller,
  ) async {
    final now = clock.now();
    final today = DateTime(now.year, now.month, now.day);

    if (controller.startDate.isBefore(today)) {
      controller.resetPlanningPeriod();
    }

    final startDate = controller.startDate;

    final maximumDate = DateTime(
      startDate.year,
      startDate.month,
      startDate.day + 29,
    );

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: controller.endDate,
      firstDate: startDate,
      lastDate: maximumDate,
    );

    if (!context.mounted || selectedDate == null) {
      return;
    }

    controller.setEndDate(selectedDate);
  }

  void _openSettings(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
  }

  Future<void> _confirmSavePlan(
    BuildContext context,
    SmartPlannerController controller,
  ) async {
    final plan = controller.generatedPlan;

    if (plan == null || !controller.canSavePlan) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Save Study Plan?'),
          content: Text(
            'Save ${plan.totalGeneratedSessions} generated study '
            'session(s) to your study schedule? '
            'Your existing sessions will not be changed.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Save Plan'),
            ),
          ],
        );
      },
    );

    if (!context.mounted || confirmed != true) {
      return;
    }

    if (!identical(plan, controller.generatedPlan) || !controller.canSavePlan) {
      return;
    }

    final saved = controller.saveGeneratedPlan();

    if (saved && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            controller.successMessage ?? 'Study plan saved successfully.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmClearPlan(
    BuildContext context,
    SmartPlannerController controller,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Clear Generated Plan?'),
          content: const Text(
            'The current preview will be removed. '
            'Your saved study sessions will not be affected.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Clear Plan'),
            ),
          ],
        );
      },
    );

    if (!context.mounted || confirmed != true) {
      return;
    }

    controller.clearGeneratedPlan();
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(title, style: Theme.of(context).textTheme.titleMedium);
  }

  Widget _buildSummaryCard(
    BuildContext context, {
    required String title,
    required String value,
    Color valueColor = AppColors.primaryDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(color: valueColor),
          ),
          const SizedBox(height: 4),
          Text(title, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _buildMessage({
    required BuildContext context,
    required String message,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverview(
    BuildContext context,
    SmartPlannerController controller,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.primaryDark,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.auto_awesome, color: Colors.white, size: 28),
              const SizedBox(height: 12),
              Text(
                'Plan Smart. Study Better.',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 8),
              const Text(
                'Generate a personalized study schedule based on '
                'your academic priorities, deadlines and available time.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _buildSectionTitle(context, 'Planning Overview'),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildSummaryCard(
                context,
                title: 'Pending Tasks',
                value: '${controller.totalPendingTasks}',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                context,
                title: 'Overdue Tasks',
                value: '${controller.totalOverdueTasks}',
                valueColor: AppColors.overdue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildSummaryCard(
                context,
                title: 'Available Days',
                value: '${controller.totalAvailableDays}',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                context,
                title: 'Weekly Study Time',
                value: _formatDuration(controller.totalWeeklyStudyMinutes),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '${controller.totalExistingSessions} existing study session(s)',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildDateField(
    BuildContext context, {
    required String label,
    required DateTime date,
    required VoidCallback? onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _formatDate(date),
                  style: const TextStyle(color: AppColors.textPrimary),
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlanningPeriod(
    BuildContext context,
    SmartPlannerController controller,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(context, 'Planning Period'),
          const SizedBox(height: 6),
          Text(
            'Choose a planning period between 1 and 30 days.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [7, 14, 30].map((days) {
              return ChoiceChip(
                label: Text('$days Days'),
                selected: controller.planningDays == days,
                selectedColor: AppColors.primaryLight,
                onSelected: controller.isBusy
                    ? null
                    : (_) {
                        controller.setPlanningDays(days);
                      },
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          _buildDateField(
            context,
            label: 'Start Date',
            date: controller.startDate,
            onTap: controller.isBusy
                ? null
                : () => _selectStartDate(context, controller),
          ),
          const SizedBox(height: 16),
          _buildDateField(
            context,
            label: 'End Date',
            date: controller.endDate,
            onTap: controller.isBusy
                ? null
                : () => _selectEndDate(context, controller),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${controller.planningDays} day(s) selected',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              TextButton(
                onPressed: controller.isBusy
                    ? null
                    : controller.resetPlanningPeriod,
                child: const Text('Reset'),
              ),
            ],
          ),
          if (!controller.isAcademicDataReady) ...[
            const SizedBox(height: 12),
            _buildMessage(
              context: context,
              message: 'Academic or study session data is not available yet.',
              color: AppColors.warning,
              icon: Icons.sync_rounded,
            ),
          ],
          if (controller.isAcademicDataReady &&
              controller.totalPendingTasks == 0) ...[
            const SizedBox(height: 12),
            _buildMessage(
              context: context,
              message:
                  'Add an incomplete academic task before '
                  'generating a study plan.',
              color: AppColors.info,
              icon: Icons.info_outline,
            ),
          ],
          if (!controller.hasAvailableStudyTime) ...[
            const SizedBox(height: 12),
            _buildMessage(
              context: context,
              message:
                  'Configure and save your available study '
                  'days and time slots in Settings.',
              color: AppColors.warning,
              icon: Icons.warning_amber_outlined,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _openSettings(context),
              icon: const Icon(Icons.settings_outlined),
              label: const Text('Study Preferences'),
            ),
          ],
          if (controller.hasUnsavedPreferences) ...[
            const SizedBox(height: 12),
            _buildMessage(
              context: context,
              message:
                  'You have unsaved study preferences. '
                  'The planner uses your last saved preferences.',
              color: AppColors.warning,
              icon: Icons.info_outline,
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: controller.canGenerate
                  ? () {
                      controller.generatePlan();
                    }
                  : null,
              icon: controller.isGenerating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(
                controller.isGenerating
                    ? 'Generating...'
                    : 'Generate Study Plan',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneratedSessionCard(
    BuildContext context,
    GeneratedStudySession session,
    SubjectController subjectController,
  ) {
    final subject = subjectController.getSubjectById(session.subjectId);

    final priorityColor = _priorityColor(session.priority);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DateFormat('EEEE, dd MMM yyyy').format(session.studyDate),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Text(
            session.taskTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            subject?.name ?? 'Unknown Subject',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.access_time,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_formatTime(session.startTime)} - '
                    '${_formatTime(session.endTime)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              Text(
                _formatDuration(session.durationInMinutes),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: priorityColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${session.priorityLabel} Priority - '
              '${session.priorityScore}/100',
              style: TextStyle(
                color: priorityColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnscheduledTaskCard(
    BuildContext context,
    UnscheduledTask task,
    SubjectController subjectController,
  ) {
    final subject = subjectController.getSubjectById(task.subjectId);

    final color = task.reason == UnscheduledReason.overdue
        ? AppColors.overdue
        : AppColors.warning;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(task.taskTitle, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            subject?.name ?? 'Unknown Subject',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Text(
            task.reasonLabel,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Text('Required: ${_formatDuration(task.requiredMinutes)}'),
          Text('Allocated: ${_formatDuration(task.scheduledMinutes)}'),
          Text('Remaining: ${_formatDuration(task.remainingMinutes)}'),
          if (task.isPartiallyScheduled) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: task.requiredMinutes > 0
                  ? (task.scheduledMinutes / task.requiredMinutes)
                        .clamp(0.0, 1.0)
                        .toDouble()
                  : 0,
              minHeight: 7,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: AppColors.border,
              color: AppColors.warning,
              semanticsLabel: 'Allocated study time',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPlanSummary(BuildContext context, StudyPlanResult plan) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildSummaryCard(
                context,
                title: 'Generated Sessions',
                value: '${plan.totalGeneratedSessions}',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                context,
                title: 'Fully Scheduled Tasks',
                value: '${plan.totalFullyScheduledTasks}',
                valueColor: AppColors.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildSummaryCard(
                context,
                title: 'Scheduled Time',
                value: _formatDuration(plan.totalScheduledMinutes),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                context,
                title: 'Remaining Time',
                value: _formatDuration(plan.totalRemainingMinutes),
                valueColor: AppColors.warning,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPlanPreview(
    BuildContext context,
    SmartPlannerController controller,
    SubjectController subjectController,
  ) {
    final plan = controller.generatedPlan;

    if (plan == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Generated Study Plan'),
        const SizedBox(height: 6),
        Text(
          '${_formatDate(plan.startDate)} - '
          '${_formatDate(plan.endDate)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        _buildPlanSummary(context, plan),
        const SizedBox(height: 16),
        if (controller.isPlanOutdated) ...[
          _buildMessage(
            context: context,
            message:
                'This study plan is outdated. '
                'Generate a new plan before saving.',
            color: AppColors.warning,
            icon: Icons.warning_amber_outlined,
          ),
          const SizedBox(height: 16),
        ],
        if (plan.isEmpty)
          _buildMessage(
            context: context,
            message:
                'No additional study sessions are required '
                'for the current tasks and existing schedule.',
            color: AppColors.info,
            icon: Icons.info_outline,
          ),
        if (plan.hasGeneratedSessions) ...[
          _buildSectionTitle(
            context,
            'Generated Sessions (${plan.totalGeneratedSessions})',
          ),
          const SizedBox(height: 12),
          ...plan.generatedSessions.map(
            (session) =>
                _buildGeneratedSessionCard(context, session, subjectController),
          ),
        ],
        if (plan.hasUnscheduledTasks) ...[
          const SizedBox(height: 16),
          _buildSectionTitle(
            context,
            'Unscheduled Tasks (${plan.totalUnscheduledTasks})',
          ),
          const SizedBox(height: 8),
          Text(
            'These tasks could not be fully allocated within '
            'the selected planning period.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          ...plan.unscheduledTasks.map(
            (task) =>
                _buildUnscheduledTaskCard(context, task, subjectController),
          ),
        ],
        const SizedBox(height: 16),
        if (plan.hasGeneratedSessions) ...[
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: controller.canSavePlan
                  ? () => _confirmSavePlan(context, controller)
                  : null,
              icon: const Icon(Icons.save_outlined),
              label: Text(
                controller.isSaving ? 'Saving...' : 'Save Study Plan',
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: controller.isBusy
                ? null
                : () => _confirmClearPlan(context, controller),
            child: const Text('Clear Plan'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SmartPlannerController>();
    final subjectController = context.watch<SubjectController>();
    final sessionController = context.watch<StudySessionController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Study Planner'),
        actions: [
          IconButton(
            tooltip: 'Study Preferences',
            onPressed: () => _openSettings(context),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (sessionController.isBackendConnected) ...[
                StudySessionSyncStatus(controller: sessionController),
                const SizedBox(height: 12),
              ],
              _buildOverview(context, controller),
              const SizedBox(height: 24),
              _buildPlanningPeriod(context, controller),
              if (controller.hasError) ...[
                const SizedBox(height: 16),
                _buildMessage(
                  context: context,
                  message: controller.errorMessage!,
                  color: AppColors.error,
                  icon: Icons.error_outline,
                ),
              ],
              if (controller.hasSuccessMessage) ...[
                const SizedBox(height: 16),
                _buildMessage(
                  context: context,
                  message: controller.successMessage!,
                  color: AppColors.success,
                  icon: Icons.check_circle_outline,
                ),
              ],
              if (controller.hasGeneratedPlan) ...[
                const SizedBox(height: 24),
                _buildPlanPreview(context, controller, subjectController),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
