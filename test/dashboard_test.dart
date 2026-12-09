import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/controllers/smart_planner_controller.dart';
import 'package:smartstudy/controllers/study_preferences_controller.dart';
import 'package:smartstudy/controllers/study_session_controller.dart';
import 'package:smartstudy/controllers/subject_controller.dart';
import 'package:smartstudy/core/constants/app_colors.dart';
import 'package:smartstudy/core/theme/app_theme.dart';
import 'package:smartstudy/views/screens/dashboard_screen.dart';
import 'package:smartstudy/views/screens/main_navigation_screen.dart';
import 'package:smartstudy/views/screens/smart_planner_screen.dart';
import 'package:smartstudy/views/widgets/dashboard_summary_card.dart';
import 'package:smartstudy/views/widgets/quick_action_card.dart';
import 'package:smartstudy/views/widgets/smart_task_card.dart';
import 'package:smartstudy/views/widgets/upcoming_deadline_card.dart';

Widget buildTestApp(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => SubjectController()),
      ChangeNotifierProvider(create: (_) => AcademicTaskController()),
      ChangeNotifierProvider(
        create: (context) =>
            StudySessionController(context.read<AcademicTaskController>()),
      ),
      ChangeNotifierProvider(create: (_) => StudyPreferencesController()),
      ChangeNotifierProvider(
        create: (context) => SmartPlannerController(
          context.read<AcademicTaskController>(),
          context.read<StudySessionController>(),
          context.read<StudyPreferencesController>(),
        ),
      ),
    ],
    child: MaterialApp(theme: AppTheme.lightTheme, home: child),
  );
}

Widget buildTaskCard({
  int priorityScore = 92,
  bool isCompleted = false,
  VoidCallback? onToggleComplete,
  VoidCallback? onEdit,
  VoidCallback? onDelete,
}) {
  return buildTestApp(
    Scaffold(
      body: SmartTaskCard(
        title: 'Complete Assignment',
        subjectName: 'Mobile Application Development',
        deadline: 'Dec 05, 2026',
        estimatedDuration: '2 hours',
        priorityScore: priorityScore,
        isCompleted: isCompleted,
        onToggleComplete: onToggleComplete ?? () {},
        onEdit: onEdit ?? () {},
        onDelete: onDelete ?? () {},
      ),
    ),
  );
}

void main() {
  group('Dashboard Widget Tests', () {
    testWidgets('TC28 - Dashboard renders correctly', (tester) async {
      await tester.pumpWidget(buildTestApp(const DashboardScreen()));

      expect(find.text('SmartStudy'), findsOneWidget);
      expect(find.text('Hello, Student!'), findsOneWidget);
      expect(find.byTooltip('Settings'), findsOneWidget);
    });

    testWidgets('TC29 - Study progress displays correctly', (tester) async {
      await tester.pumpWidget(buildTestApp(const DashboardScreen()));

      expect(find.text('Your Study Progress'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('6 of 10 tasks completed'), findsOneWidget);
    });

    testWidgets('TC30 - Summary cards display correctly', (tester) async {
      await tester.pumpWidget(buildTestApp(const DashboardScreen()));

      expect(find.byType(DashboardSummaryCard), findsNWidgets(4));

      expect(find.text('Subjects'), findsOneWidget);
      expect(find.text('Total Tasks'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('Pending Tasks'), findsOneWidget);

      final cards = tester
          .widgetList<DashboardSummaryCard>(find.byType(DashboardSummaryCard))
          .toList();

      expect(cards.map((card) => card.value).toList(), ['4', '10', '6', '4']);
    });

    testWidgets('TC31 - Quick Action button interaction', (tester) async {
      await tester.pumpWidget(buildTestApp(const DashboardScreen()));

      expect(find.byType(QuickActionCard), findsNWidgets(3));

      final addTask = find.text('Add Task');

      await tester.ensureVisible(addTask);
      await tester.tap(addTask);
      await tester.pumpAndSettle();

      expect(find.text('Add Task form is not available yet.'), findsOneWidget);
    });

    testWidgets('TC32 - Smart Task Card priority levels', (tester) async {
      final testCases = {
        0: 'Low',
        44: 'Low',
        45: 'Medium',
        74: 'Medium',
        75: 'High',
        100: 'High',
      };

      for (final entry in testCases.entries) {
        await tester.pumpWidget(buildTaskCard(priorityScore: entry.key));

        expect(find.text(entry.value), findsOneWidget);

        expect(find.text('${entry.key}/100'), findsOneWidget);

        final indicator = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        );

        expect(indicator.value, entry.key / 100);
      }
    });

    testWidgets('TC33 - Smart Task Card completion status', (tester) async {
      await tester.pumpWidget(buildTaskCard(isCompleted: false));

      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Mark Complete'), findsOneWidget);

      await tester.pumpWidget(buildTaskCard(isCompleted: true));

      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('Mark Pending'), findsOneWidget);
    });

    testWidgets('TC34 - Smart Task Card action callbacks', (tester) async {
      bool completionPressed = false;
      bool editPressed = false;
      bool deletePressed = false;

      await tester.pumpWidget(
        buildTaskCard(
          onToggleComplete: () {
            completionPressed = true;
          },
          onEdit: () {
            editPressed = true;
          },
          onDelete: () {
            deletePressed = true;
          },
        ),
      );

      await tester.tap(find.text('Mark Complete'));
      await tester.pump();

      expect(completionPressed, isTrue);

      await tester.tap(find.byTooltip('Edit task'));
      await tester.pump();

      expect(editPressed, isTrue);

      await tester.tap(find.byTooltip('Delete task'));
      await tester.pump();

      expect(deletePressed, isTrue);
    });

    testWidgets('TC35 - Upcoming Deadline Card interaction', (tester) async {
      bool cardPressed = false;

      await tester.pumpWidget(
        buildTestApp(
          Scaffold(
            body: UpcomingDeadlineCard(
              month: 'DEC',
              day: '02',
              title: 'Database Assignment',
              subjectName: 'Database Management',
              remainingDays: '3 days left',
              deadlineColor: AppColors.highPriority,
              onTap: () {
                cardPressed = true;
              },
            ),
          ),
        ),
      );

      expect(find.text('DEC'), findsOneWidget);
      expect(find.text('02'), findsOneWidget);
      expect(find.text('Database Assignment'), findsOneWidget);
      expect(find.text('Database Management'), findsOneWidget);
      expect(find.text('3 days left'), findsOneWidget);

      await tester.tap(find.text('Database Assignment'));

      await tester.pump();

      expect(cardPressed, isTrue);
    });

    testWidgets('TC36 - Bottom Navigation screen switching', (tester) async {
      await tester.pumpWidget(buildTestApp(const MainNavigationScreen()));

      final destinations = {
        'Subjects': 'My Subjects',
        'Tasks': 'Academic Tasks',
        'Schedule': 'Study Schedule',
        'Planner': 'Smart Study Planner',
      };

      expect(find.byType(NavigationBar), findsOneWidget);

      for (final entry in destinations.entries) {
        final destination = find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(entry.key),
        );

        await tester.tap(destination);
        await tester.pumpAndSettle();

        expect(find.text(entry.value), findsWidgets);
      }

      expect(find.byType(SmartPlannerScreen), findsOneWidget);

      expect(find.text('Planning Overview'), findsOneWidget);

      expect(find.text('This screen is under development.'), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Home'),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Hello, Student!'), findsOneWidget);
    });
  });
}
