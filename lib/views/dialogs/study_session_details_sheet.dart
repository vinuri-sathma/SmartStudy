import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_colors.dart';
import '../../models/study_session.dart';

class StudySessionDetailsSheet extends StatelessWidget {
  final StudySession session;
  final String taskTitle;
  final String subjectName;

  const StudySessionDetailsSheet({
    super.key,
    required this.session,
    required this.taskTitle,
    required this.subjectName,
  });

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

  Widget _buildStatusBadge(BuildContext context) {
    final statusColor = session.isCompleted
        ? AppColors.success
        : AppColors.warning;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            session.isCompleted
                ? Icons.check_circle_outline_rounded
                : Icons.schedule_rounded,
            size: 16,
            color: statusColor,
          ),
          const SizedBox(width: 6),
          Text(
            session.statusLabel,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: statusColor, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionHeader(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.event_note_outlined,
            color: AppColors.primaryDark,
            size: 36,
          ),
          const SizedBox(height: 12),
          Text(taskTitle, style: textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            subjectName,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          _buildStatusBadge(context),
        ],
      ),
    );
  }

  Widget _buildDetailItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String value,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primaryDark, size: 22),
          ),
          const SizedBox(width: 14),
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

  Widget _buildNotesSection(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Notes', style: textTheme.titleMedium),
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
            session.notes.trim().isEmpty
                ? 'No additional notes.'
                : session.notes,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimestampSection(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Created At', style: textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(
          dateFormat.format(session.createdAt.toLocal()),
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 14),
        Text('Last Updated', style: textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(
          dateFormat.format(session.updatedAt.toLocal()),
          style: textTheme.bodyMedium,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final timeFormat = DateFormat('hh:mm a');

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
                  child: Text(
                    'Study Session Details',
                    style: textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildSessionHeader(context),
            const SizedBox(height: 16),
            _buildDetailItem(
              context: context,
              icon: Icons.calendar_month_outlined,
              label: 'Study Date',
              value: DateFormat('dd MMMM yyyy').format(session.studyDate),
            ),
            _buildDetailItem(
              context: context,
              icon: Icons.schedule_rounded,
              label: 'Start Time',
              value: timeFormat.format(session.startTime),
            ),
            _buildDetailItem(
              context: context,
              icon: Icons.schedule_rounded,
              label: 'End Time',
              value: timeFormat.format(session.endTime),
            ),
            _buildDetailItem(
              context: context,
              icon: Icons.timer_outlined,
              label: 'Study Duration',
              value: _formatDuration(session.durationInMinutes),
            ),
            const SizedBox(height: 8),
            const Divider(color: AppColors.border),
            const SizedBox(height: 16),
            _buildNotesSection(context),
            const SizedBox(height: 16),
            const Divider(color: AppColors.border),
            const SizedBox(height: 16),
            _buildTimestampSection(context),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
