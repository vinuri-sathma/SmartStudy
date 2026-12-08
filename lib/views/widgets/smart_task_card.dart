import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

class SmartTaskCard extends StatelessWidget {
  final String title;
  final String subjectName;
  final String deadline;
  final String estimatedDuration;
  final int priorityScore;
  final bool isCompleted;
  final bool isOverdue;
  final VoidCallback? onView;
  final VoidCallback onToggleComplete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const SmartTaskCard({
    super.key,
    required this.title,
    required this.subjectName,
    required this.deadline,
    required this.estimatedDuration,
    required this.priorityScore,
    required this.isCompleted,
    this.isOverdue = false,
    this.onView,
    required this.onToggleComplete,
    required this.onEdit,
    required this.onDelete,
  });

  int get safeScore => priorityScore.clamp(0, 100).toInt();

  String get priorityLevel {
    if (safeScore >= 75) {
      return 'High';
    }

    if (safeScore >= 45) {
      return 'Medium';
    }

    return 'Low';
  }

  Color get priorityColor {
    if (safeScore >= 75) {
      return AppColors.highPriority;
    }

    if (safeScore >= 45) {
      return AppColors.mediumPriority;
    }

    return AppColors.lowPriority;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final statusColor = isCompleted
        ? AppColors.success
        : isOverdue
        ? AppColors.overdue
        : AppColors.warning;

    final statusLabel = isCompleted
        ? 'Completed'
        : isOverdue
        ? 'Overdue'
        : 'Pending';

    final statusIcon = isCompleted
        ? Icons.check_circle_outline_rounded
        : isOverdue
        ? Icons.warning_amber_rounded
        : Icons.schedule_rounded;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onView,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: textTheme.titleMedium?.copyWith(
                            decoration: isCompleted
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(subjectName, style: textTheme.bodySmall),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: priorityColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      priorityLevel,
                      style: TextStyle(
                        color: priorityColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Wrap(
                spacing: 20,
                runSpacing: 10,
                children: [
                  _buildDetail(Icons.calendar_today_outlined, deadline),
                  _buildDetail(Icons.schedule_rounded, estimatedDuration),
                ],
              ),

              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: Text('Priority Score', style: textTheme.bodySmall),
                  ),
                  Text(
                    '$safeScore/100',
                    style: TextStyle(
                      color: priorityColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: safeScore / 100,
                  minHeight: 7,
                  backgroundColor: priorityColor.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation<Color>(priorityColor),
                  semanticsLabel: 'Task priority score',
                  semanticsValue: '$safeScore',
                ),
              ),

              const SizedBox(height: 16),

              Row(
                children: [
                  Icon(statusIcon, color: statusColor, size: 17),

                  const SizedBox(width: 6),

                  Text(
                    statusLabel,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              const Divider(color: AppColors.border),

              const SizedBox(height: 4),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: onToggleComplete,
                    icon: Icon(
                      isCompleted
                          ? Icons.undo_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 18,
                    ),
                    label: Text(isCompleted ? 'Mark Pending' : 'Mark Complete'),
                    style: TextButton.styleFrom(
                      backgroundColor: AppColors.primaryLight,
                      foregroundColor: AppColors.primaryDark,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),

                  IconButton(
                    tooltip: 'Edit task',
                    onPressed: onEdit,
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AppColors.primaryDark,
                    ),
                  ),

                  IconButton(
                    tooltip: 'Delete task',
                    onPressed: onDelete,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.error,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetail(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),

        const SizedBox(width: 6),

        Flexible(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
