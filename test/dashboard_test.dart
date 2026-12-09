import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/controllers/auth_controller.dart';
import 'package:smartstudy/controllers/smart_planner_controller.dart';
import 'package:smartstudy/controllers/study_preferences_controller.dart';
import 'package:smartstudy/controllers/study_session_controller.dart';
import 'package:smartstudy/controllers/subject_controller.dart';
import 'package:smartstudy/core/constants/app_colors.dart';
import 'package:smartstudy/core/theme/app_theme.dart';
import 'package:smartstudy/models/academic_task.dart';
import 'package:smartstudy/models/subject.dart';
import 'package:smartstudy/views/dialogs/task_details_sheet.dart';
import 'package:smartstudy/views/dialogs/task_form_sheet.dart';
import 'package:smartstudy/views/screens/dashboard_screen.dart';
import 'package:smartstudy/views/screens/main_navigation_screen.dart';
import 'package:smartstudy/views/screens/settings_screen.dart';
import 'package:smartstudy/views/screens/smart_planner_screen.dart';
import 'package:smartstudy/views/widgets/dashboard_summary_card.dart';
import 'package:smartstudy/views/widgets/quick_action_card.dart';
import 'package:smartstudy/views/widgets/smart_task_card.dart';
import 'package:smartstudy/views/widgets/upcoming_deadline_card.dart';

import 'helpers/fake_auth_service.dart';

final testNow = DateTime(2026, 12, 9, 8);

class DashboardTestData {
  final FakeAuthService authService = FakeAuthService(
    initialUser: FakeAuthUser(
      uid: 'dashboard_test_user',
      email: 'dashboard@example.com',
      displayName: 'Test Student',
    ),
  );

  late final AuthController authController = AuthController(
    authService: authService,
  );

  final SubjectController subjectController = SubjectController(
    loadSampleData: false,
  );

  final AcademicTaskController taskController = AcademicTaskController();

  final StudyPreferencesController preferencesController =
      StudyPreferencesController();

  late final StudySessionController sessionController = StudySessionController(
    taskController,
  );

  late final SmartPlannerController plannerController = SmartPlannerController(
    taskController,
    sessionController,
    preferencesController,
  );

  void addSubject({String name = 'Mobile Application Development'}) {
    expect(
      subjectController.addSubject(
        name: name,
        difficulty: SubjectDifficulty.medium,
        colorValue: 0xFF6C63FF,
      ),
      isTrue,
    );
  }

  AcademicTask addTask({
    String title = 'Mobile App Assignment',
    DateTime? deadline,
    int duration = 120,
    TaskImportance importance = TaskImportance.high,
    TaskDifficulty difficulty = TaskDifficulty.hard,
    bool completed = false,
  }) {
    if (subjectController.subjects.isEmpty) {
      addSubject();
    }

    expect(
      taskController.addTask(
        title: title,
        subjectId: subjectController.subjects.first.id,
        type: TaskType.assignment,
        description: 'Dashboard test task',
        deadline: deadline ?? testNow.add(const Duration(hours: 12)),
        estimatedDuration: duration,
        importance: importance,
        difficulty: difficulty,
      ),
      isTrue,
    );

    final task = taskController.tasks.last;

    if (completed) {
      expect(taskController.toggleTaskCompletion(task.id), isTrue);
    }

    return taskController.getTaskById(task.id)!;
  }

  void addSession(
    AcademicTask task, {
    int startHour = 9,
    bool completed = false,
  }) {
    expect(
      sessionController.addSession(
        taskId: task.id,
        studyDate: DateTime(2026, 12, 9),
        startTime: DateTime(2026, 12, 9, startHour),
        endTime: DateTime(2026, 12, 9, startHour + 1),
        notes: 'Dashboard test session',
      ),
      isTrue,
    );

    if (completed) {
      expect(
        sessionController.toggleSessionCompletion(
          sessionController.sessions.last.id,
        ),
        isTrue,
      );
    }
  }

  Widget buildApp(Widget child) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: authController),
        ChangeNotifierProvider.value(value: subjectController),
        ChangeNotifierProvider.value(value: taskController),
        ChangeNotifierProvider.value(value: sessionController),
        ChangeNotifierProvider.value(value: preferencesController),
        ChangeNotifierProvider.value(value: plannerController),
      ],
      child: MaterialApp(theme: AppTheme.lightTheme, home: child),
    );
  }

  Future<void> dispose() async {
    plannerController.dispose();
    preferencesController.dispose();
    sessionController.dispose();
    taskController.dispose();
    subjectController.dispose();
    authController.dispose();

    await authService.dispose();
  }
}

Widget buildTaskCard({
  int priorityScore = 92,
  bool isCompleted = false,
  VoidCallback? onToggleComplete,
  VoidCallback? onEdit,
  VoidCallback? onDelete,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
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
  void dashboardTest(
    String name,
    Future<void> Function(WidgetTester tester, DashboardTestData data) body,
  ) {
    testWidgets(name, (tester) async {
      await withClock(Clock.fixed(testNow), () async {
        final data = DashboardTestData();

        addTearDown(data.dispose);

        try {
          await body(tester, data);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        }
      });
    });
  }

  List<String> summaryValues(WidgetTester tester) {
    return tester
        .widgetList<DashboardSummaryCard>(find.byType(DashboardSummaryCard))
        .map((card) => card.value)
        .toList();
  }

  List<SmartTaskCard> highPriorityCards(WidgetTester tester) {
    return tester
        .widgetList<SmartTaskCard>(find.byType(SmartTaskCard))
        .toList();
  }

  List<UpcomingDeadlineCard> deadlineCards(WidgetTester tester) {
    return tester
        .widgetList<UpcomingDeadlineCard>(find.byType(UpcomingDeadlineCard))
        .toList();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder quickAction(String title) {
    return find.descendant(
      of: find.byType(QuickActionCard),
      matching: find.text(title),
    );
  }

  group('Dashboard Widget Tests', () {
    dashboardTest('TC28 - Dashboard renders correctly', (tester, data) async {
      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      expect(find.text('SmartStudy'), findsOneWidget);
      expect(find.text('Hello, Test Student!'), findsOneWidget);
      expect(find.byTooltip('Settings'), findsOneWidget);
    });

    dashboardTest('TC29 - Empty dashboard progress displays correctly', (
      tester,
      data,
    ) async {
      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      expect(find.text('Your Study Progress'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('0 of 0 tasks completed'), findsOneWidget);

      final indicator = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );

      expect(indicator.value, 0.0);
    });

    dashboardTest('TC30 - Summary cards display actual values', (
      tester,
      data,
    ) async {
      data.addSubject();
      data.addSubject(name: 'Database Management');

      data.addTask(title: 'Task One');
      data.addTask(title: 'Task Two', completed: true);
      data.addTask(title: 'Task Three');

      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      expect(find.byType(DashboardSummaryCard), findsNWidgets(4));
      expect(summaryValues(tester), ['2', '3', '1', '2']);
    });

    dashboardTest('TC31 - Add Task quick action opens task form', (
      tester,
      data,
    ) async {
      data.addSubject();

      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      expect(find.byType(QuickActionCard), findsNWidgets(3));

      await tapVisible(tester, quickAction('Add Task'));

      expect(find.byType(TaskFormSheet), findsOneWidget);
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
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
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

    dashboardTest('TC36 - Bottom Navigation screen switching', (
      tester,
      data,
    ) async {
      await tester.pumpWidget(data.buildApp(const MainNavigationScreen()));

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

      expect(find.text('Hello, Test Student!'), findsOneWidget);
    });

    dashboardTest('TC758 - Displays appropriate empty states', (
      tester,
      data,
    ) async {
      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      expect(summaryValues(tester), ['0', '0', '0', '0']);
      expect(find.text('No high priority tasks'), findsOneWidget);
      expect(find.text('No upcoming deadlines'), findsOneWidget);
      expect(find.byType(SmartTaskCard), findsNothing);
      expect(find.byType(UpcomingDeadlineCard), findsNothing);
    });

    dashboardTest('TC759 - Calculates actual completion percentage', (
      tester,
      data,
    ) async {
      data.addTask(title: 'Task One', completed: true);
      data.addTask(title: 'Task Two', completed: true);
      data.addTask(title: 'Task Three');
      data.addTask(title: 'Task Four');

      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      expect(find.text('50%'), findsOneWidget);
      expect(find.text('2 of 4 tasks completed'), findsOneWidget);

      final indicator = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator).first,
      );

      expect(indicator.value, 0.5);
    });

    dashboardTest('TC760 - Updates subject count reactively', (
      tester,
      data,
    ) async {
      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      expect(summaryValues(tester).first, '0');

      data.addSubject();

      await tester.pumpAndSettle();

      expect(summaryValues(tester).first, '1');

      data.addSubject(name: 'Database Management');

      await tester.pumpAndSettle();

      expect(summaryValues(tester).first, '2');

      expect(
        data.subjectController.deleteSubject(
          data.subjectController.subjects.last.id,
        ),
        isTrue,
      );

      await tester.pumpAndSettle();

      expect(summaryValues(tester).first, '1');
    });

    dashboardTest('TC761 - Updates task counts reactively', (
      tester,
      data,
    ) async {
      data.addSubject();

      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      final task = data.addTask();

      await tester.pumpAndSettle();

      expect(summaryValues(tester), ['1', '1', '0', '1']);

      expect(data.taskController.toggleTaskCompletion(task.id), isTrue);

      await tester.pumpAndSettle();

      expect(summaryValues(tester), ['1', '1', '1', '0']);
      expect(find.text('100%'), findsOneWidget);

      expect(data.taskController.deleteTask(task.id), isTrue);

      await tester.pumpAndSettle();

      expect(summaryValues(tester), ['1', '0', '0', '0']);
      expect(find.text('0%'), findsOneWidget);
    });

    dashboardTest('TC762 - Filters and sorts high priority tasks', (
      tester,
      data,
    ) async {
      data.addTask(
        title: 'Lower Priority',
        importance: TaskImportance.low,
        difficulty: TaskDifficulty.easy,
        deadline: testNow.add(const Duration(days: 10)),
      );

      data.addTask(title: 'Second Priority', difficulty: TaskDifficulty.medium);

      data.addTask(title: 'First Priority');
      data.addTask(title: 'Completed Priority', completed: true);

      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      final cards = highPriorityCards(tester);

      expect(cards.map((card) => card.title).toList(), [
        'First Priority',
        'Second Priority',
      ]);

      expect(cards.every((card) => card.priorityScore >= 75), isTrue);
    });

    dashboardTest('TC763 - Limits high priority tasks to three', (
      tester,
      data,
    ) async {
      for (var i = 1; i <= 5; i++) {
        data.addTask(title: 'Priority Task $i');
      }

      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      expect(highPriorityCards(tester).length, 3);
      expect(find.text('View all tasks'), findsOneWidget);
    });

    dashboardTest('TC764 - Sorts upcoming deadlines chronologically', (
      tester,
      data,
    ) async {
      data.addTask(
        title: 'Later Deadline',
        deadline: testNow.add(const Duration(days: 3)),
      );

      data.addTask(
        title: 'Earliest Deadline',
        deadline: testNow.add(const Duration(hours: 4)),
      );

      data.addTask(
        title: 'Middle Deadline',
        deadline: testNow.add(const Duration(days: 1)),
      );

      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      expect(deadlineCards(tester).map((card) => card.title).toList(), [
        'Earliest Deadline',
        'Middle Deadline',
        'Later Deadline',
      ]);
    });

    dashboardTest('TC765 - Excludes completed and overdue deadlines', (
      tester,
      data,
    ) async {
      data.addTask(title: 'Completed Task', completed: true);

      withClock(Clock.fixed(testNow.subtract(const Duration(days: 2))), () {
        data.addTask(
          title: 'Overdue Task',
          deadline: testNow.subtract(const Duration(days: 1)),
        );
      });

      data.addTask(title: 'Upcoming Task');

      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      expect(deadlineCards(tester).map((card) => card.title).toList(), [
        'Upcoming Task',
      ]);

      expect(
        highPriorityCards(tester)
            .any((card) => card.title == 'Overdue Task' && card.isOverdue),
        isTrue,
      );
    });

    dashboardTest('TC766 - Limits upcoming deadlines to three', (
      tester,
      data,
    ) async {
      for (var i = 1; i <= 5; i++) {
        data.addTask(
          title: 'Deadline Task $i',
          deadline: testNow.add(Duration(days: i)),
        );
      }

      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      expect(deadlineCards(tester).map((card) => card.title).toList(), [
        'Deadline Task 1',
        'Deadline Task 2',
        'Deadline Task 3',
      ]);

      expect(find.text('View all deadlines'), findsOneWidget);
    });

    dashboardTest('TC767 - Displays actual study session summary', (
      tester,
      data,
    ) async {
      final task = data.addTask();

      data.addSession(task, startHour: 9);
      data.addSession(task, startHour: 10, completed: true);

      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      expect(find.text('Study Sessions'), findsOneWidget);

      final summary = find
          .ancestor(of: find.text('Total'), matching: find.byType(Row))
          .first;

      expect(
        find.descendant(of: summary, matching: find.text('2')),
        findsOneWidget,
      );

      expect(
        find.descendant(of: summary, matching: find.text('1')),
        findsNWidgets(2),
      );

      expect(
        data.sessionController.toggleSessionCompletion(
          data.sessionController.sessions.first.id,
        ),
        isTrue,
      );

      await tester.pumpAndSettle();

      expect(
        find.descendant(of: summary, matching: find.text('2')),
        findsNWidgets(2),
      );

      expect(
        find.descendant(of: summary, matching: find.text('0')),
        findsOneWidget,
      );
    });

    dashboardTest('TC768 - Schedule quick action opens Schedule tab', (
      tester,
      data,
    ) async {
      await tester.pumpWidget(data.buildApp(const MainNavigationScreen()));

      await tapVisible(tester, quickAction('Schedule'));

      expect(find.text('Study Schedule'), findsWidgets);

      final navigation = tester.widget<NavigationBar>(
        find.byType(NavigationBar),
      );

      expect(navigation.selectedIndex, 3);
    });

    dashboardTest('TC769 - Smart Plan quick action opens Planner tab', (
      tester,
      data,
    ) async {
      await tester.pumpWidget(data.buildApp(const MainNavigationScreen()));

      await tapVisible(tester, quickAction('Smart Plan'));

      expect(find.byType(SmartPlannerScreen), findsOneWidget);

      final navigation = tester.widget<NavigationBar>(
        find.byType(NavigationBar),
      );

      expect(navigation.selectedIndex, 4);
    });

    dashboardTest('TC770 - Opens Settings screen', (tester, data) async {
      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      await tester.tap(find.byTooltip('Settings'));

      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text('Test Student'), findsOneWidget);
      expect(find.text('dashboard@example.com'), findsOneWidget);
    });

    dashboardTest('TC771 - Dashboard task actions use actual data', (
      tester,
      data,
    ) async {
      final task = data.addTask();

      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      final card = find.byType(SmartTaskCard);

      await tapVisible(
        tester,
        find.descendant(of: card, matching: find.text(task.title)),
      );

      expect(find.byType(TaskDetailsSheet), findsOneWidget);

      Navigator.of(tester.element(find.byType(TaskDetailsSheet))).pop();

      await tester.pumpAndSettle();

      await tapVisible(
        tester,
        find.descendant(of: card, matching: find.byTooltip('Edit task')),
      );

      expect(find.byType(TaskFormSheet), findsOneWidget);

      Navigator.of(tester.element(find.byType(TaskFormSheet))).pop();

      await tester.pumpAndSettle();

      await tapVisible(
        tester,
        find.descendant(of: card, matching: find.text('Mark Complete')),
      );

      expect(data.taskController.getTaskById(task.id)!.isCompleted, isTrue);
      expect(find.text('100%'), findsOneWidget);
      expect(find.byType(SmartTaskCard), findsNothing);
    });

    dashboardTest('TC772 - Deletes tasks safely from Dashboard', (
      tester,
      data,
    ) async {
      final linkedTask = data.addTask(title: 'Linked Task');
      final removableTask = data.addTask(title: 'Removable Task');

      data.addSession(linkedTask);

      await tester.pumpWidget(data.buildApp(const DashboardScreen()));

      final linkedCard = find.byKey(ValueKey('dashboard_${linkedTask.id}'));

      await tapVisible(
        tester,
        find.descendant(
          of: linkedCard,
          matching: find.byTooltip('Delete task'),
        ),
      );

      expect(data.taskController.getTaskById(linkedTask.id), isNotNull);

      expect(
        find.text(
          'Delete the linked study sessions before deleting this task.',
        ),
        findsOneWidget,
      );

      expect(find.byType(AlertDialog), findsNothing);

      final removableCard = find.byKey(
        ValueKey('dashboard_${removableTask.id}'),
      );

      await tapVisible(
        tester,
        find.descendant(
          of: removableCard,
          matching: find.byTooltip('Delete task'),
        ),
      );

      expect(find.text('Delete Task?'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Delete'),
        ),
      );

      await tester.pumpAndSettle();

      expect(data.taskController.getTaskById(removableTask.id), isNull);
      expect(data.taskController.getTaskById(linkedTask.id), isNotNull);
      expect(data.taskController.totalTasks, 1);
      expect(data.sessionController.totalSessions, 1);
    });
  });
}
