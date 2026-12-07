import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_colors.dart';
import '../../models/subject.dart';

class SubjectDetailsSheet extends StatelessWidget {
  final Subject subject;

  const SubjectDetailsSheet({super.key, required this.subject});

  Color get difficultyColor {
    return switch (subject.difficulty) {
      SubjectDifficulty.easy => AppColors.lowPriority,
      SubjectDifficulty.medium => AppColors.mediumPriority,
      SubjectDifficulty.hard => AppColors.highPriority,
    };
  }

  String get colorName {
    return switch (subject.colorValue) {
      0xFF6C63FF => 'Purple',
      0xFF2563EB => 'Blue',
      0xFF15803D => 'Green',
      0xFFB45309 => 'Orange',
      0xFFDC2626 => 'Red',
      0xFFDB2777 => 'Pink',
      _ => 'Custom',
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subjectColor = Color(subject.colorValue);
    final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Subject Details',
                    style: textTheme.headlineMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Close details',
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Center(
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: subjectColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  Icons.menu_book_rounded,
                  color: subjectColor,
                  size: 42,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              subject.name,
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 12),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: difficultyColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${subject.difficultyLabel} difficulty',
                  style: TextStyle(
                    color: difficultyColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Divider(color: AppColors.border),
            const SizedBox(height: 16),
            _buildDetailRow(
              context,
              icon: Icons.menu_book_outlined,
              label: 'Subject Name',
              value: subject.name,
            ),
            const SizedBox(height: 16),
            const SizedBox(height: 16),
            _buildDetailRow(
              context,
              icon: Icons.bar_chart_rounded,
              label: 'Difficulty Level',
              value: subject.difficultyLabel,
            ),
            const SizedBox(height: 16),
            _buildDetailRow(
              context,
              icon: Icons.palette_outlined,
              label: 'Subject Colour',
              value: colorName,
              trailing: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: subjectColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildDetailRow(
              context,
              icon: Icons.calendar_today_outlined,
              label: 'Created Date',
              value: dateFormat.format(subject.createdAt.toLocal()),
            ),
            const SizedBox(height: 16),
            _buildDetailRow(
              context,
              icon: Icons.access_time_rounded,
              label: 'Last Updated',
              value: dateFormat.format(subject.updatedAt.toLocal()),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    Widget? trailing,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primaryDark, size: 22),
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
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing],
      ],
    );
  }
}
