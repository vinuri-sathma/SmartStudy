import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/controllers/subject_controller.dart';
import 'package:smartstudy/core/theme/app_theme.dart';
import 'package:smartstudy/models/academic_task.dart';
import 'package:smartstudy/views/screens/subjects_screen.dart';

void main() {
  late SubjectController subjectController;
  late AcademicTaskController taskController;

  setUp(() {
    subjectController = SubjectController();
    taskController = AcademicTaskController();
  });

  tearDown(() {
    subjectController.dispose();
    taskController.dispose();
  });

  void addLinkedTask({
    String title = 'Flutter Assignment',
    bool completed = false,
  }) {
    final result = taskController.addTask(
      title: title,
      subjectId: subjectController.subjects.first.id,
      type: TaskType.assignment,
      description: 'Complete the academic task',
      deadline: DateTime.now().add(const Duration(days: 3)),
      estimatedDuration: 120,
      importance: TaskImportance.high,
      difficulty: TaskDifficulty.medium,
    );

    expect(result, isTrue);

    if (completed) {
      taskController.toggleTaskCompletion(taskController.tasks.last.id);
    }
  }

  Future<void> loadScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: subjectController),
          ChangeNotifierProvider.value(value: taskController),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SubjectsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  group('Linked Subject Deletion Widget Tests', () {
    testWidgets('TC249 - Display linked subject deletion warning', (
      tester,
    ) async {
      addLinkedTask();

      await loadScreen(tester);

      await tester.tap(find.byTooltip('Delete subject').first);

      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);

      expect(find.text('Cannot Delete Subject'), findsOneWidget);

      expect(
        find.text(
          '"Mobile Application Development" is linked to '
          '1 academic task.\n\n'
          'Please delete or reassign the associated tasks '
          'before deleting this subject.',
        ),
        findsOneWidget,
      );

      expect(find.text('OK'), findsOneWidget);
      expect(find.text('Delete Subject?'), findsNothing);
      expect(find.text('Delete'), findsNothing);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(subjectController.totalSubjects, 4);
      expect(taskController.totalTasks, 1);
    });

    testWidgets('TC250 - Preserve subject and tasks after blocked deletion', (
      tester,
    ) async {
      addLinkedTask();

      addLinkedTask(title: 'Flutter Revision', completed: true);

      final subjectId = subjectController.subjects.first.id;

      final taskIds = taskController.tasks.map((task) => task.id).toList();

      await loadScreen(tester);

      await tester.tap(find.byTooltip('Delete subject').first);

      await tester.pumpAndSettle();

      expect(find.text('Cannot Delete Subject'), findsOneWidget);

      expect(
        find.text(
          '"Mobile Application Development" is linked to '
          '2 academic tasks.\n\n'
          'Please delete or reassign the associated tasks '
          'before deleting this subject.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);

      expect(find.text('Mobile Application Development'), findsOneWidget);

      expect(subjectController.getSubjectById(subjectId), isNotNull);

      expect(subjectController.totalSubjects, 4);
      expect(taskController.totalTasks, 2);
      expect(taskController.pendingTasks, 1);
      expect(taskController.completedTasks, 1);

      expect(taskController.countTasksBySubject(subjectId), 2);

      for (final id in taskIds) {
        expect(taskController.getTaskById(id), isNotNull);
      }
    });
  });
}
