import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/priority_calculator.dart';
import '../../models/academic_task.dart';

class TaskDetailsSheet extends StatelessWidget {
  final AcademicTask task;
  final String subjectName;

  const TaskDetailsSheet({
    super.key,
    required this.task,
    required this.subjectName,
  });

  String _formatDateTime(DateTime dateTime) {
    return DateFormat('dd MMM yyyy, hh:mm a').format(dateTime.toLocal());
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

  Color _getPriorityColor(TaskPriority priority) {
    return switch (priority) {
      TaskPriority.high => AppColors.highPriority,
      TaskPriority.medium => AppColors.mediumPriority,
      TaskPriority.low => AppColors.lowPriority,
    };
  }

  Color get _statusColor {
    if (task.isCompleted) {
      return AppColors.success;
    }

    if (task.isOverdue) {
      return AppColors.overdue;
    }

    return AppColors.warning;
  }

  IconData get _statusIcon {
    if (task.isCompleted) {
      return Icons.check_circle_outline_rounded;
    }

    if (task.isOverdue) {
      return Icons.warning_amber_rounded;
    }

    return Icons.schedule_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final priorityScore = PriorityCalculator.calculatePriorityScore(task);

    final priority = PriorityCalculator.getPriorityLevel(priorityScore);

    final priorityLabel = PriorityCalculator.getPriorityLabel(priority);

    final priorityColor = _getPriorityColor(priority);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Task Details', style: textTheme.headlineMedium),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),

            const SizedBox(height: 20),

            Center(
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.assignment_outlined,
                      color: AppColors.primaryDark,
                      size: 40,
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    task.title,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium,
                  ),

                  const SizedBox(height: 6),

                  Text(
                    subjectName,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 16),

                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _buildBadge(
                        label: '$priorityLabel Priority',
                        color: priorityColor,
                        icon: Icons.flag_outlined,
                      ),
                      _buildBadge(
                        label: task.statusLabel,
                        color: _statusColor,
                        icon: _statusIcon,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: priorityColor.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: priorityColor.withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Priority Score',
                          style: textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        '$priorityScore/100',
                        style: textTheme.titleMedium?.copyWith(
                          color: priorityColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: priorityScore / 100,
                      minHeight: 8,
                      backgroundColor: priorityColor.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(priorityColor),
                      semanticsLabel: 'Task priority score',
                      semanticsValue: '$priorityScore',
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Calculated based on the deadline, importance and difficulty.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Text('Task Information', style: textTheme.titleLarge),

            const SizedBox(height: 12),

            _buildDetailRow(
              context,
              icon: Icons.menu_book_outlined,
              label: 'Subject',
              value: subjectName,
            ),

            _buildDetailRow(
              context,
              icon: Icons.category_outlined,
              label: 'Task Type',
              value: task.typeLabel,
            ),

            _buildDetailRow(
              context,
              icon: Icons.calendar_today_outlined,
              label: 'Deadline',
              value: _formatDateTime(task.deadline),
            ),

            _buildDetailRow(
              context,
              icon: Icons.timer_outlined,
              label: 'Estimated Duration',
              value: _formatDuration(task.estimatedDuration),
            ),

            _buildDetailRow(
              context,
              icon: Icons.flag_outlined,
              label: 'Importance',
              value: task.importanceLabel,
            ),

            _buildDetailRow(
              context,
              icon: Icons.bar_chart_rounded,
              label: 'Difficulty',
              value: task.difficultyLabel,
            ),

            _buildDetailRow(
              context,
              icon: _statusIcon,
              label: 'Status',
              value: task.statusLabel,
              valueColor: _statusColor,
            ),

            const SizedBox(height: 16),

            Text('Description', style: textTheme.titleMedium),

            const SizedBox(height: 10),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                task.description.trim().isEmpty
                    ? 'No description provided.'
                    : task.description,
                style: textTheme.bodyMedium,
              ),
            ),

            const SizedBox(height: 24),

            const Divider(color: AppColors.border),

            const SizedBox(height: 12),

            _buildDetailRow(
              context,
              icon: Icons.event_available_outlined,
              label: 'Created At',
              value: _formatDateTime(task.createdAt),
            ),

            _buildDetailRow(
              context,
              icon: Icons.update_rounded,
              label: 'Last Updated',
              value: _formatDateTime(task.updatedAt),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge({
    required String label,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),

          const SizedBox(width: 6),

          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primaryDark, size: 19),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  value,
                  style: textTheme.bodyMedium?.copyWith(
                    color: valueColor ?? AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
