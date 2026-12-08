import 'package:clock/clock.dart';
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

void main() {
  late AcademicTaskController taskController;
  late SubjectController subjectController;
  late StudySessionController sessionController;
  late String taskId;
  late String secondTaskId;

  final now = DateTime(2026, 12, 8, 8);
  final studyDate = DateTime(2026, 12, 9);
  final startTime = DateTime(2026, 12, 9, 9);
  final endTime = DateTime(2026, 12, 9, 10);

  setUp(() {
    withClock(Clock.fixed(now), () {
      taskController = AcademicTaskController();
      subjectController = SubjectController();
      sessionController = StudySessionController(taskController);

      expect(
        taskController.addTask(
          title: 'Flutter Assignment',
          subjectId: subjectController.subjects[0].id,
          type: TaskType.assignment,
          description: 'Complete Flutter assignment',
          deadline: DateTime(2026, 12, 14, 23, 59),
          estimatedDuration: 180,
          importance: TaskImportance.high,
          difficulty: TaskDifficulty.hard,
        ),
        isTrue,
      );

      expect(
        taskController.addTask(
          title: 'Database Revision',
          subjectId: subjectController.subjects[1].id,
          type: TaskType.revision,
          description: 'Revise database concepts',
          deadline: DateTime(2026, 12, 15, 23, 59),
          estimatedDuration: 120,
          importance: TaskImportance.medium,
          difficulty: TaskDifficulty.medium,
        ),
        isTrue,
      );

      taskId = taskController.tasks.first.id;
      secondTaskId = taskController.tasks.last.id;
    });
  });

  tearDown(() {
    sessionController.dispose();
    taskController.dispose();
    subjectController.dispose();
  });

  void fixedTest(String name, void Function() body) {
    test(name, () {
      withClock(Clock.fixed(now), body);
    });
  }

  void fixedWidgetTest(
    String name,
    Future<void> Function(WidgetTester tester) body,
  ) {
    testWidgets(name, (tester) async {
      await withClock(Clock.fixed(now), () => body(tester));
    });
  }

  String addLinkedSession({
    DateTime? start,
    DateTime? end,
    bool isCompleted = false,
  }) {
    expect(
      sessionController.addSession(
        taskId: taskId,
        studyDate: studyDate,
        startTime: start ?? startTime,
        endTime: end ?? endTime,
        notes: 'Study Flutter widgets.',
      ),
      isTrue,
    );

    final id = sessionController.sessions.last.id;

    if (isCompleted) {
      expect(sessionController.toggleSessionCompletion(id), isTrue);
    }

    return id;
  }

  bool deleteTask(String id) {
    return taskController.deleteTask(
      id,
      hasLinkedSessions: sessionController.hasSessionsForTask,
    );
  }

  Future<void> loadScreen(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 1200));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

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

  Future<void> tapDeleteTask(WidgetTester tester, String title) async {
    await tester.scrollUntilVisible(
      taskCard(title),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    await tester.pumpAndSettle();

    final deleteButton = find.descendant(
      of: taskCard(title),
      matching: find.byTooltip('Delete task'),
    );

    await tester.ensureVisible(deleteButton);
    await tester.pumpAndSettle();
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
  }

  group('Linked Task Deletion Controller Tests', () {
    fixedTest('TC403 - Prevent deletion of task with pending session', () {
      final sessionId = addLinkedSession();

      expect(sessionController.getSessionById(sessionId)!.isCompleted, isFalse);

      expect(deleteTask(taskId), isFalse);

      expect(taskController.getTaskById(taskId), isNotNull);
      expect(sessionController.getSessionById(sessionId), isNotNull);
      expect(taskController.totalTasks, 2);
      expect(sessionController.totalSessions, 1);
    });

    fixedTest('TC404 - Prevent deletion of task with completed session', () {
      final sessionId = addLinkedSession(isCompleted: true);

      expect(sessionController.getSessionById(sessionId)!.isCompleted, isTrue);

      expect(deleteTask(taskId), isFalse);

      expect(taskController.getTaskById(taskId), isNotNull);
      expect(sessionController.getSessionById(sessionId), isNotNull);
      expect(sessionController.completedSessions, 1);
      expect(taskController.totalTasks, 2);
    });

    fixedTest(
      'TC405 - Prevent deletion until all linked sessions are removed',
      () {
        final firstSessionId = addLinkedSession();

        final secondSessionId = addLinkedSession(
          start: DateTime(2026, 12, 9, 10),
          end: DateTime(2026, 12, 9, 11),
          isCompleted: true,
        );

        expect(sessionController.countSessionsByTask(taskId), 2);

        expect(deleteTask(taskId), isFalse);

        expect(sessionController.deleteSession(firstSessionId), isTrue);

        expect(sessionController.countSessionsByTask(taskId), 1);

        expect(deleteTask(taskId), isFalse);

        expect(sessionController.deleteSession(secondSessionId), isTrue);

        expect(sessionController.countSessionsByTask(taskId), 0);

        expect(deleteTask(taskId), isTrue);

        expect(taskController.getTaskById(taskId), isNull);
        expect(taskController.getTaskById(secondTaskId), isNotNull);
        expect(taskController.totalTasks, 1);
        expect(sessionController.totalSessions, 0);
      },
    );

    fixedTest(
      'TC406 - Allow task deletion after reassigning linked session',
      () {
        final sessionId = addLinkedSession();

        expect(deleteTask(taskId), isFalse);

        expect(
          sessionController.updateSession(
            id: sessionId,
            taskId: secondTaskId,
            studyDate: studyDate,
            startTime: startTime,
            endTime: endTime,
            notes: 'Review database concepts.',
          ),
          isTrue,
        );

        expect(sessionController.countSessionsByTask(taskId), 0);

        expect(sessionController.countSessionsByTask(secondTaskId), 1);

        expect(deleteTask(taskId), isTrue);

        expect(taskController.getTaskById(taskId), isNull);

        final reassignedSession = sessionController.getSessionById(sessionId)!;

        expect(reassignedSession.taskId, secondTaskId);
        expect(reassignedSession.notes, 'Review database concepts.');

        expect(deleteTask(secondTaskId), isFalse);
        expect(taskController.totalTasks, 1);
        expect(sessionController.totalSessions, 1);
      },
    );

    fixedTest('TC407 - Allow deletion of task without linked sessions', () {
      final sessionId = addLinkedSession();

      expect(sessionController.hasSessionsForTask(secondTaskId), isFalse);

      expect(deleteTask(secondTaskId), isTrue);

      expect(taskController.getTaskById(secondTaskId), isNull);
      expect(taskController.getTaskById(taskId), isNotNull);
      expect(sessionController.getSessionById(sessionId), isNotNull);
      expect(taskController.totalTasks, 1);
      expect(sessionController.totalSessions, 1);
    });
  });

  group('Linked Task Deletion Widget Tests', () {
    fixedWidgetTest(
      'TC408 - Display warning for task with one linked session',
      (tester) async {
        final sessionId = addLinkedSession();

        await loadScreen(tester);

        await tapDeleteTask(tester, 'Flutter Assignment');

        expect(find.byType(AlertDialog), findsOneWidget);

        expect(find.text('Cannot Delete Task'), findsOneWidget);

        expect(
          find.text(
            '"Flutter Assignment" is linked to 1 study session.\n\n'
            'Please delete or reassign the linked study sessions '
            'before deleting this academic task.',
          ),
          findsOneWidget,
        );

        expect(find.text('Delete Task?'), findsNothing);
        expect(find.text('Delete'), findsNothing);

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        expect(find.text('Cannot Delete Task'), findsNothing);

        expect(taskController.getTaskById(taskId), isNotNull);
        expect(sessionController.getSessionById(sessionId), isNotNull);

        expect(taskCard('Flutter Assignment'), findsOneWidget);
      },
    );

    fixedWidgetTest('TC409 - Display warning for multiple linked sessions', (
      tester,
    ) async {
      addLinkedSession();

      addLinkedSession(
        start: DateTime(2026, 12, 9, 10),
        end: DateTime(2026, 12, 9, 11),
        isCompleted: true,
      );

      await loadScreen(tester);

      await tapDeleteTask(tester, 'Flutter Assignment');

      expect(find.text('Cannot Delete Task'), findsOneWidget);

      expect(
        find.text(
          '"Flutter Assignment" is linked to 2 study sessions.\n\n'
          'Please delete or reassign the linked study sessions '
          'before deleting this academic task.',
        ),
        findsOneWidget,
      );

      expect(find.text('Delete Task?'), findsNothing);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(taskController.totalTasks, 2);
      expect(sessionController.totalSessions, 2);

      expect(sessionController.countSessionsByTask(taskId), 2);

      expect(taskCard('Flutter Assignment'), findsOneWidget);
    });

    fixedWidgetTest(
      'TC410 - Allow UI task deletion after removing linked sessions',
      (tester) async {
        final sessionId = addLinkedSession();

        await loadScreen(tester);

        await tapDeleteTask(tester, 'Flutter Assignment');

        expect(find.text('Cannot Delete Task'), findsOneWidget);

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        expect(sessionController.deleteSession(sessionId), isTrue);

        await tester.pumpAndSettle();

        expect(sessionController.hasSessionsForTask(taskId), isFalse);

        await tapDeleteTask(tester, 'Flutter Assignment');

        expect(find.text('Cannot Delete Task'), findsNothing);

        expect(find.text('Delete Task?'), findsOneWidget);

        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        expect(taskController.getTaskById(taskId), isNull);
        expect(taskController.getTaskById(secondTaskId), isNotNull);

        expect(taskController.totalTasks, 1);
        expect(sessionController.totalSessions, 0);

        expect(taskCard('Flutter Assignment'), findsNothing);

        expect(taskCard('Database Revision'), findsOneWidget);

        expect(find.text('Task deleted successfully.'), findsOneWidget);
      },
    );
  });
}
