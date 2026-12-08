import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/controllers/study_session_controller.dart';
import 'package:smartstudy/controllers/subject_controller.dart';
import 'package:smartstudy/core/theme/app_theme.dart';
import 'package:smartstudy/models/academic_task.dart';
import 'package:smartstudy/views/screens/academic_tasks_screen.dart';
import 'package:smartstudy/views/widgets/smart_task_card.dart';
import 'package:smartstudy/views/dialogs/task_form_sheet.dart';
import 'package:smartstudy/views/dialogs/task_details_sheet.dart';

void main() {
  late AcademicTaskController taskController;
  late SubjectController subjectController;
  late StudySessionController sessionController;

  setUp(() {
    taskController = AcademicTaskController();
    subjectController = SubjectController();
    sessionController = StudySessionController(taskController);
  });

  tearDown(() {
    sessionController.dispose();
    taskController.dispose();
    subjectController.dispose();
  });

  void addSampleTasks() {
    final now = DateTime.now();
    final subjects = subjectController.subjects;

    taskController.addTask(
      title: 'Flutter Assignment',
      subjectId: subjects[0].id,
      type: TaskType.assignment,
      description: 'Complete the Flutter assignment',
      deadline: now.add(const Duration(hours: 12)),
      estimatedDuration: 120,
      importance: TaskImportance.high,
      difficulty: TaskDifficulty.medium,
    );

    taskController.addTask(
      title: 'Database Revision',
      subjectId: subjects[1].id,
      type: TaskType.revision,
      description: 'Revise database normalization',
      deadline: now.add(const Duration(days: 5)),
      estimatedDuration: 90,
      importance: TaskImportance.medium,
      difficulty: TaskDifficulty.medium,
    );

    taskController.addTask(
      title: 'Website Design',
      subjectId: subjects[3].id,
      type: TaskType.project,
      description: 'Prepare website wireframes',
      deadline: now.add(const Duration(days: 20)),
      estimatedDuration: 60,
      importance: TaskImportance.low,
      difficulty: TaskDifficulty.easy,
    );
  }

  Future<void> loadScreen(
    WidgetTester tester, {
    bool loadSampleData = true,
    bool completeLastTask = false,
  }) async {
    await tester.binding.setSurfaceSize(const Size(430, 1200));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    if (loadSampleData) {
      addSampleTasks();
    }

    if (completeLastTask && taskController.tasks.isNotEmpty) {
      taskController.toggleTaskCompletion(taskController.tasks.last.id);
    }

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: taskController),
          ChangeNotifierProvider.value(value: subjectController),
          ChangeNotifierProvider.value(value: sessionController),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AcademicTasksScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  Finder taskCard(String title) {
    return find.ancestor(
      of: find.text(title),
      matching: find.byType(SmartTaskCard),
    );
  }

  Future<void> scrollToTask(WidgetTester tester, String title) async {
    await tester.scrollUntilVisible(
      taskCard(title),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    await tester.pumpAndSettle();
  }

  Future<void> tapTaskAction(
    WidgetTester tester,
    String title,
    String tooltip,
  ) async {
    await scrollToTask(tester, title);

    final action = find.descendant(
      of: taskCard(title),
      matching: find.byTooltip(tooltip),
    );

    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
  }

  Future<void> searchTasks(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField).first, query);

    FocusManager.instance.primaryFocus?.unfocus();

    await tester.pumpAndSettle();
  }

  Future<void> selectFilter(
    WidgetTester tester,
    Finder dropdown,
    String option,
  ) async {
    await tester.ensureVisible(dropdown);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();

    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  Finder summaryCount(String label, int count) {
    final summaryLabel = find.text(label);

    final summaryColumn = find.ancestor(
      of: summaryLabel,
      matching: find.byType(Column),
    );

    return find.descendant(
      of: summaryColumn.first,
      matching: find.text('$count'),
    );
  }

  group('Academic Tasks Screen Widget Tests', () {
    testWidgets('TC228 - Display Academic Tasks screen', (tester) async {
      await loadScreen(tester);

      expect(find.text('Academic Tasks'), findsOneWidget);

      expect(
        find.text('Manage and prioritize your academic tasks'),
        findsOneWidget,
      );

      expect(find.text('Total Tasks'), findsOneWidget);
      expect(find.text('Filters'), findsOneWidget);
      expect(find.text('All Tasks'), findsOneWidget);
      expect(find.text('3 tasks'), findsOneWidget);
      expect(find.byTooltip('Add Task'), findsOneWidget);
    });

    testWidgets('TC229 - Display empty academic task state', (tester) async {
      await loadScreen(tester, loadSampleData: false);

      expect(find.text('No academic tasks yet'), findsOneWidget);

      expect(
        find.text(
          'Add your first academic task to start planning your studies.',
        ),
        findsOneWidget,
      );

      expect(find.byType(SmartTaskCard), findsNothing);
      expect(find.text('0 tasks'), findsOneWidget);
      expect(summaryCount('Total Tasks', 0), findsOneWidget);
    });

    testWidgets('TC230 - Display academic task cards', (tester) async {
      await loadScreen(tester);

      expect(taskCard('Flutter Assignment'), findsOneWidget);

      await scrollToTask(tester, 'Database Revision');

      expect(taskCard('Database Revision'), findsOneWidget);

      await scrollToTask(tester, 'Website Design');

      expect(taskCard('Website Design'), findsOneWidget);
    });

    testWidgets('TC231 - Display correct task summary counts', (tester) async {
      await loadScreen(tester, completeLastTask: true);

      expect(summaryCount('Total Tasks', 3), findsOneWidget);
      expect(summaryCount('Pending', 2), findsOneWidget);
      expect(summaryCount('Completed', 1), findsOneWidget);

      expect(taskController.totalTasks, 3);
      expect(taskController.pendingTasks, 2);
      expect(taskController.completedTasks, 1);
    });

    testWidgets('TC232 - Open Add Task popup', (tester) async {
      await loadScreen(tester);

      await tester.tap(find.byTooltip('Add Task'));
      await tester.pumpAndSettle();

      expect(find.byType(TaskFormSheet), findsOneWidget);

      final form = tester.widget<TaskFormSheet>(find.byType(TaskFormSheet));

      expect(form.task, isNull);
    });

    testWidgets('TC233 - Open task details by tapping card', (tester) async {
      await loadScreen(tester);

      await scrollToTask(tester, 'Flutter Assignment');

      await tester.tap(find.text('Flutter Assignment'));
      await tester.pumpAndSettle();

      expect(find.byType(TaskDetailsSheet), findsOneWidget);
      expect(find.text('Task Details'), findsOneWidget);

      final details = tester.widget<TaskDetailsSheet>(
        find.byType(TaskDetailsSheet),
      );

      expect(details.task.title, 'Flutter Assignment');

      expect(details.subjectName, 'Mobile Application Development');
    });

    testWidgets('TC234 - Open Edit Task popup', (tester) async {
      await loadScreen(tester);

      await tapTaskAction(tester, 'Flutter Assignment', 'Edit task');

      expect(find.byType(TaskFormSheet), findsOneWidget);
      expect(find.text('Edit Task'), findsOneWidget);

      final form = tester.widget<TaskFormSheet>(find.byType(TaskFormSheet));

      expect(form.task, isNotNull);
      expect(form.task?.title, 'Flutter Assignment');
    });

    testWidgets('TC235 - Mark task as completed', (tester) async {
      await loadScreen(tester);

      final id = taskController.tasks.first.id;

      await scrollToTask(tester, 'Flutter Assignment');

      final completeButton = find.descendant(
        of: taskCard('Flutter Assignment'),
        matching: find.text('Mark Complete'),
      );

      await tester.ensureVisible(completeButton);
      await tester.tap(completeButton);
      await tester.pumpAndSettle();

      expect(taskController.getTaskById(id)!.isCompleted, isTrue);
      expect(taskController.completedTasks, 1);
      expect(taskController.pendingTasks, 2);

      expect(find.text('Task marked as completed.'), findsOneWidget);
    });

    testWidgets('TC236 - Mark completed task as pending', (tester) async {
      await loadScreen(tester, completeLastTask: true);

      final id = taskController.tasks.last.id;

      await scrollToTask(tester, 'Website Design');

      final pendingButton = find.descendant(
        of: taskCard('Website Design'),
        matching: find.text('Mark Pending'),
      );

      await tester.ensureVisible(pendingButton);
      await tester.tap(pendingButton);
      await tester.pumpAndSettle();

      expect(taskController.getTaskById(id)!.isCompleted, isFalse);
      expect(taskController.completedTasks, 0);
      expect(taskController.pendingTasks, 3);

      expect(find.text('Task marked as incomplete.'), findsOneWidget);
    });

    testWidgets('TC237 - Search tasks by title', (tester) async {
      await loadScreen(tester);

      await searchTasks(tester, 'database');

      expect(find.text('Search Results'), findsOneWidget);
      expect(find.text('1 task'), findsOneWidget);
      expect(taskCard('Database Revision'), findsOneWidget);
      expect(taskCard('Flutter Assignment'), findsNothing);
      expect(taskCard('Website Design'), findsNothing);
      expect(taskController.filteredTasks.length, 1);
    });

    testWidgets('TC238 - Display empty search results', (tester) async {
      await loadScreen(tester);

      await searchTasks(tester, 'Unknown Academic Task');

      expect(find.text('No matching tasks'), findsOneWidget);

      expect(find.text('Try changing your search or filters.'), findsOneWidget);

      expect(find.byType(SmartTaskCard), findsNothing);
      expect(find.text('0 tasks'), findsOneWidget);
      expect(taskController.totalTasks, 3);
    });

    testWidgets('TC239 - Filter tasks by subject', (tester) async {
      await loadScreen(tester);

      await selectFilter(
        tester,
        find.byKey(const ValueKey('subject-filter-null')),
        'Database Management',
      );

      expect(
        taskController.selectedSubjectId,
        subjectController.subjects[1].id,
      );

      expect(find.text('Filtered Tasks'), findsOneWidget);
      expect(find.text('1 task'), findsOneWidget);
      expect(taskCard('Database Revision'), findsOneWidget);
      expect(taskCard('Flutter Assignment'), findsNothing);
      expect(taskController.filteredTasks.length, 1);
    });

    testWidgets('TC240 - Filter tasks by priority', (tester) async {
      await loadScreen(tester);

      await selectFilter(
        tester,
        find.byKey(const ValueKey('priority-filter-null')),
        'High',
      );

      expect(taskController.selectedPriority, TaskPriority.high);

      expect(find.text('1 task'), findsOneWidget);
      expect(taskCard('Flutter Assignment'), findsOneWidget);
      expect(taskCard('Database Revision'), findsNothing);
      expect(taskCard('Website Design'), findsNothing);
    });

    testWidgets('TC241 - Filter tasks by status', (tester) async {
      await loadScreen(tester, completeLastTask: true);

      await selectFilter(
        tester,
        find.byKey(const ValueKey('status-filter-all')),
        'Completed',
      );

      expect(taskController.selectedStatus, TaskStatusFilter.completed);

      expect(find.text('1 task'), findsOneWidget);
      expect(taskCard('Website Design'), findsOneWidget);
      expect(taskCard('Flutter Assignment'), findsNothing);
      expect(taskCard('Database Revision'), findsNothing);
    });

    testWidgets('TC242 - Clear all task filters', (tester) async {
      await loadScreen(tester);

      await searchTasks(tester, 'Flutter');

      await selectFilter(
        tester,
        find.byKey(const ValueKey('priority-filter-null')),
        'High',
      );

      expect(taskController.filteredTasks.length, 1);

      final clearButton = find.widgetWithText(TextButton, 'Clear Filters');

      await tester.ensureVisible(clearButton);
      await tester.tap(clearButton);
      await tester.pumpAndSettle();

      expect(taskController.searchQuery, isEmpty);
      expect(taskController.selectedSubjectId, isNull);
      expect(taskController.selectedPriority, isNull);

      expect(taskController.selectedStatus, TaskStatusFilter.all);

      expect(taskController.filteredTasks.length, 3);
      expect(find.text('All Tasks'), findsOneWidget);
      expect(find.text('3 tasks'), findsOneWidget);

      final searchField = tester.widget<TextField>(
        find.byType(TextField).first,
      );

      expect(searchField.controller?.text, isEmpty);
    });

    testWidgets('TC243 - Open Delete Task confirmation', (tester) async {
      await loadScreen(tester);

      await tapTaskAction(tester, 'Flutter Assignment', 'Delete task');

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Delete Task?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      expect(
        find.text(
          'Are you sure you want to delete "Flutter Assignment"? '
          'This action cannot be undone.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('TC244 - Cancel task deletion', (tester) async {
      await loadScreen(tester);

      final id = taskController.tasks.first.id;

      await tapTaskAction(tester, 'Flutter Assignment', 'Delete task');

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Task?'), findsNothing);
      expect(taskController.getTaskById(id), isNotNull);
      expect(taskController.totalTasks, 3);
      expect(taskCard('Flutter Assignment'), findsOneWidget);
    });

    testWidgets('TC245 - Confirm task deletion', (tester) async {
      await loadScreen(tester);

      final id = taskController.tasks.first.id;

      await tapTaskAction(tester, 'Flutter Assignment', 'Delete task');

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Task?'), findsNothing);
      expect(taskController.getTaskById(id), isNull);
      expect(taskController.totalTasks, 2);
      expect(taskController.pendingTasks, 2);
      expect(taskCard('Flutter Assignment'), findsNothing);

      expect(find.text('Task deleted successfully.'), findsOneWidget);
    });
  });
}
