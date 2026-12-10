import 'package:flutter/material.dart';

import '../../controllers/academic_task_controller.dart';
import '../../core/constants/app_colors.dart';

class TaskSyncStatus extends StatelessWidget {
  final AcademicTaskController controller;

  const TaskSyncStatus({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, child) {
        if (!controller.isBackendConnected) {
          return const SizedBox.shrink();
        }

        final String message;
        final IconData icon;
        final Color color;

        if (controller.hasError) {
          message =
              controller.errorMessage ??
              'Unable to synchronize academic tasks.';
          icon = Icons.error_outline_rounded;
          color = AppColors.error;
        } else if (controller.isLoading) {
          message = 'Loading academic tasks...';
          icon = Icons.sync_rounded;
          color = AppColors.info;
        } else if (controller.hasPendingWrites) {
          message = 'Task changes pending synchronization';
          icon = Icons.cloud_upload_outlined;
          color = AppColors.warning;
        } else if (!controller.hasReceivedSnapshot) {
          message = 'Waiting for academic task data';
          icon = Icons.hourglass_empty_rounded;
          color = AppColors.textSecondary;
        } else if (controller.isFromCache) {
          message = 'Showing cached task data';
          icon = Icons.cloud_off_outlined;
          color = AppColors.offline;
        } else {
          message = 'Tasks synchronized';
          icon = Icons.cloud_done_outlined;
          color = AppColors.success;
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.20)),
          ),
          child: Row(
            children: [
              if (controller.isLoading && !controller.hasError)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: color,
                  ),
                )
              else
                Icon(icon, color: color, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: color),
                ),
              ),
              if (controller.hasError)
                IconButton(
                  tooltip: 'Retry synchronization',
                  onPressed: controller.isLoading
                      ? null
                      : () {
                          controller.retryLoading();
                        },
                  icon: Icon(Icons.refresh_rounded, color: color),
                ),
            ],
          ),
        );
      },
    );
  }
}
