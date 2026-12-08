import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/models/academic_task.dart';

void main() {
  late AcademicTaskController controller;
  late DateTime currentTime;

  setUp(() {
    controller = AcademicTaskController();
    currentTime = DateTime(2026, 12, 8, 10);
  });

  tearDown(() {
    controller.dispose();
  });

  String addTask({required String title, required DateTime deadline}) {
    final result = controller.addTask(
      title: title,
      subjectId: 'subject_1',
      type: TaskType.assignment,
      description: 'Complete the academic task',
      deadline: deadline,
      estimatedDuration: 120,
      importance: TaskImportance.high,
      difficulty: TaskDifficulty.medium,
    );

    expect(result, isTrue);

    return controller.tasks.last.id;
  }

  group('Overdue Task Tests', () {
    test('TC246 - Identify an actual overdue task', () {
      withClock(Clock(() => currentTime), () {
        final taskId = addTask(
          title: 'Flutter Assignment',
          deadline: DateTime(2026, 12, 9, 10),
        );

        final task = controller.getTaskById(taskId)!;

        expect(task.isOverdue, isFalse);
        expect(task.statusLabel, 'Pending');
        expect(controller.overdueTasks, 0);

        currentTime = DateTime(2026, 12, 9, 11);

        expect(task.isOverdue, isTrue);
        expect(task.statusLabel, 'Overdue');
        expect(controller.overdueTasks, 1);
        expect(controller.pendingTasks, 1);
        expect(controller.completedTasks, 0);
      });
    });

    test('TC247 - Filter overdue academic tasks', () {
      withClock(Clock(() => currentTime), () {
        final overdueTaskId = addTask(
          title: 'Flutter Assignment',
          deadline: DateTime(2026, 12, 9, 10),
        );

        addTask(
          title: 'Database Revision',
          deadline: DateTime(2026, 12, 15, 10),
        );

        expect(controller.totalTasks, 2);
        expect(controller.overdueTasks, 0);

        controller.setStatusFilter(TaskStatusFilter.overdue);

        expect(controller.filteredTasks, isEmpty);

        currentTime = DateTime(2026, 12, 9, 11);

        expect(controller.overdueTasks, 1);
        expect(controller.filteredTasks.length, 1);

        expect(controller.filteredTasks.single.id, overdueTaskId);

        expect(controller.filteredTasks.single.title, 'Flutter Assignment');

        expect(controller.filteredTasks.single.isOverdue, isTrue);

        expect(controller.totalTasks, 2);
      });
    });

    test('TC248 - Exclude completed tasks from overdue results', () {
      withClock(Clock(() => currentTime), () {
        final taskId = addTask(
          title: 'Flutter Assignment',
          deadline: DateTime(2026, 12, 9, 10),
        );

        currentTime = DateTime(2026, 12, 9, 11);

        controller.setStatusFilter(TaskStatusFilter.overdue);

        expect(controller.overdueTasks, 1);
        expect(controller.filteredTasks.length, 1);

        final result = controller.toggleTaskCompletion(taskId);

        expect(result, isTrue);

        final completedTask = controller.getTaskById(taskId)!;

        expect(completedTask.isCompleted, isTrue);
        expect(completedTask.isOverdue, isFalse);
        expect(completedTask.statusLabel, 'Completed');
        expect(completedTask.updatedAt, currentTime);

        expect(controller.overdueTasks, 0);
        expect(controller.filteredTasks, isEmpty);
        expect(controller.completedTasks, 1);
        expect(controller.pendingTasks, 0);
        expect(controller.totalTasks, 1);

        controller.setStatusFilter(TaskStatusFilter.completed);

        expect(controller.filteredTasks.length, 1);
        expect(controller.filteredTasks.single.id, taskId);
      });
    });
  });
}
