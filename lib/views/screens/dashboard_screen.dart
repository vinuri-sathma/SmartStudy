import 'package:flutter/material.dart';

import '../widgets/dashboard_summary_card.dart';
import '../../core/constants/app_colors.dart';
import '../widgets/quick_action_card.dart';
import '../widgets/smart_task_card.dart';
import '../widgets/upcoming_deadline_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      // Dashboard header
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
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Settings screen is not available yet.'),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),

      // Dashboard content
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome section
              Text('Hello, Student!', style: textTheme.headlineLarge),

              const SizedBox(height: 6),

              Text(
                "Let's make today productive.",
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),

              const SizedBox(height: 24),

              // Study progress section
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

                    const Text(
                      '60%',
                      style: TextStyle(
                        color: AppColors.surface,
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 12),

                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: const LinearProgressIndicator(
                        value: 0.6,
                        minHeight: 8,
                        backgroundColor: Color(0xFF8178E3),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.surface,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      '6 of 10 tasks completed',
                      style: TextStyle(
                        color: AppColors.primaryLight,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Summary section
              Text('Overview', style: textTheme.titleLarge),

              const SizedBox(height: 12),

              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: DashboardSummaryCard(
                      title: 'Subjects',
                      value: '4',
                      icon: Icons.menu_book_rounded,
                      iconColor: AppColors.primaryDark,
                      iconBackgroundColor: AppColors.primaryLight,
                    ),
                  ),

                  SizedBox(width: 12),

                  Expanded(
                    child: DashboardSummaryCard(
                      title: 'Total Tasks',
                      value: '10',
                      icon: Icons.assignment_outlined,
                      iconColor: AppColors.info,
                      iconBackgroundColor: Color(0xFFDBEAFE),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: DashboardSummaryCard(
                      title: 'Completed',
                      value: '6',
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: AppColors.success,
                      iconBackgroundColor: Color(0xFFDCFCE7),
                    ),
                  ),

                  SizedBox(width: 12),

                  Expanded(
                    child: DashboardSummaryCard(
                      title: 'Pending Tasks',
                      value: '4',
                      icon: Icons.schedule_rounded,
                      iconColor: AppColors.warning,
                      iconBackgroundColor: Color(0xFFFEF3C7),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Quick actions section
              Text('Quick Actions', style: textTheme.titleLarge),

              const SizedBox(height: 12),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: QuickActionCard(
                      title: 'Add Task',
                      icon: Icons.add_circle_outline_rounded,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Add Task form is not available yet.',
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: QuickActionCard(
                      title: 'Schedule',
                      icon: Icons.calendar_month_outlined,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Study Schedule is not available yet.',
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: QuickActionCard(
                      title: 'Smart Plan',
                      icon: Icons.auto_awesome_rounded,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Smart Study Planner is not available yet.',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // High priority tasks section
              Text('High Priority Tasks', style: textTheme.titleLarge),

              const SizedBox(height: 12),
              SmartTaskCard(
                title: 'Complete Assignment',
                subjectName: 'Mobile Application Development',
                deadline: 'Dec 05, 2026',
                estimatedDuration: '2 hours',
                priorityScore: 92,
                isCompleted: false,
                onToggleComplete: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Task status update is not available yet.'),
                    ),
                  );
                },
                onEdit: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Edit Task form is not available yet.'),
                    ),
                  );
                },
                onDelete: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Task deletion is not available yet.'),
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),

              // Upcoming deadlines section
              Text('Upcoming Deadlines', style: textTheme.titleLarge),

              const SizedBox(height: 12),

              UpcomingDeadlineCard(
                month: 'DEC',
                day: '02',
                title: 'Database Assignment',
                subjectName: 'Database Management',
                remainingDays: '3 days left',
                deadlineColor: AppColors.highPriority,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Task details are not available yet.'),
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              UpcomingDeadlineCard(
                month: 'DEC',
                day: '05',
                title: 'Complete Assignment',
                subjectName: 'Mobile Application Development',
                remainingDays: '6 days left',
                deadlineColor: AppColors.mediumPriority,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Task details are not available yet.'),
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              UpcomingDeadlineCard(
                month: 'DEC',
                day: '08',
                title: 'Prepare Presentation',
                subjectName: 'Software Engineering',
                remainingDays: '9 days left',
                deadlineColor: AppColors.lowPriority,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Task details are not available yet.'),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
