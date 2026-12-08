import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/models/academic_task.dart';

void main() {
  late AcademicTask task;
  late DateTime now;

  setUp(() {
    now = DateTime.now();

    task = AcademicTask(
      id: 'task_1',
      title: 'Flutter Assignment',
      subjectId: 'subject_1',
      type: TaskType.assignment,
      description: 'Complete the Flutter assignment',
      deadline: now.add(const Duration(days: 3)),
      estimatedDuration: 120,
      importance: TaskImportance.high,
      difficulty: TaskDifficulty.medium,
      createdAt: now,
      updatedAt: now,
    );
  });

  group('Academic Task Model Tests', () {
    test('TC160 - Create academic task with correct properties', () {
      expect(task.id, 'task_1');
      expect(task.title, 'Flutter Assignment');
      expect(task.subjectId, 'subject_1');
      expect(task.type, TaskType.assignment);
      expect(task.description, 'Complete the Flutter assignment');
      expect(task.deadline, now.add(const Duration(days: 3)));
      expect(task.estimatedDuration, 120);
      expect(task.importance, TaskImportance.high);
      expect(task.difficulty, TaskDifficulty.medium);
      expect(task.createdAt, now);
      expect(task.updatedAt, now);
    });

    test('TC161 - Default completion status is false', () {
      expect(task.isCompleted, isFalse);
    });

    test('TC162 - Return correct task type labels', () {
      final labels = {
        TaskType.assignment: 'Assignment',
        TaskType.examination: 'Examination',
        TaskType.coursework: 'Coursework',
        TaskType.project: 'Project',
        TaskType.presentation: 'Presentation',
        TaskType.revision: 'Revision',
        TaskType.other: 'Other',
      };

      for (final entry in labels.entries) {
        expect(task.copyWith(type: entry.key).typeLabel, entry.value);
      }
    });

    test('TC163 - Return correct importance labels', () {
      final labels = {
        TaskImportance.low: 'Low',
        TaskImportance.medium: 'Medium',
        TaskImportance.high: 'High',
      };

      for (final entry in labels.entries) {
        expect(
          task.copyWith(importance: entry.key).importanceLabel,
          entry.value,
        );
      }
    });

    test('TC164 - Return correct difficulty labels', () {
      final labels = {
        TaskDifficulty.easy: 'Easy',
        TaskDifficulty.medium: 'Medium',
        TaskDifficulty.hard: 'Hard',
      };

      for (final entry in labels.entries) {
        expect(
          task.copyWith(difficulty: entry.key).difficultyLabel,
          entry.value,
        );
      }
    });

    test('TC165 - Return pending status for incomplete future task', () {
      expect(task.statusLabel, 'Pending');
    });

    test('TC166 - Return completed status for completed task', () {
      final completedTask = task.copyWith(isCompleted: true);

      expect(completedTask.statusLabel, 'Completed');
      expect(completedTask.isCompleted, isTrue);
    });

    test('TC167 - Detect overdue incomplete task', () {
      final overdueTask = task.copyWith(
        deadline: now.subtract(const Duration(days: 1)),
      );

      expect(overdueTask.isOverdue, isTrue);
      expect(overdueTask.statusLabel, 'Overdue');
    });

    test('TC168 - Future task is not overdue', () {
      expect(task.isOverdue, isFalse);
    });

    test('TC169 - Completed task is not overdue after deadline', () {
      final completedTask = task.copyWith(
        deadline: now.subtract(const Duration(days: 1)),
        isCompleted: true,
      );

      expect(completedTask.isOverdue, isFalse);
      expect(completedTask.statusLabel, 'Completed');
    });

    test('TC170 - Update task properties using copyWith', () {
      final newDeadline = now.add(const Duration(days: 5));
      final newCreatedAt = now.subtract(const Duration(days: 1));
      final newUpdatedAt = now.add(const Duration(minutes: 10));

      final updatedTask = task.copyWith(
        id: 'task_2',
        title: 'Flutter Coursework',
        subjectId: 'subject_2',
        type: TaskType.coursework,
        description: 'Updated coursework description',
        deadline: newDeadline,
        estimatedDuration: 180,
        importance: TaskImportance.medium,
        difficulty: TaskDifficulty.hard,
        isCompleted: true,
        createdAt: newCreatedAt,
        updatedAt: newUpdatedAt,
      );

      expect(updatedTask.id, 'task_2');
      expect(updatedTask.title, 'Flutter Coursework');
      expect(updatedTask.subjectId, 'subject_2');
      expect(updatedTask.type, TaskType.coursework);
      expect(updatedTask.description, 'Updated coursework description');
      expect(updatedTask.deadline, newDeadline);
      expect(updatedTask.estimatedDuration, 180);
      expect(updatedTask.importance, TaskImportance.medium);
      expect(updatedTask.difficulty, TaskDifficulty.hard);
      expect(updatedTask.isCompleted, isTrue);
      expect(updatedTask.createdAt, newCreatedAt);
      expect(updatedTask.updatedAt, newUpdatedAt);

      final reopenedTask = updatedTask.copyWith(isCompleted: false);

      expect(reopenedTask.isCompleted, isFalse);
    });

    test('TC171 - Preserve unchanged properties using copyWith', () {
      final updatedTask = task.copyWith(title: 'Updated Assignment');

      expect(updatedTask.title, 'Updated Assignment');
      expect(updatedTask.id, task.id);
      expect(updatedTask.subjectId, task.subjectId);
      expect(updatedTask.type, task.type);
      expect(updatedTask.description, task.description);
      expect(updatedTask.deadline, task.deadline);
      expect(updatedTask.estimatedDuration, task.estimatedDuration);
      expect(updatedTask.importance, task.importance);
      expect(updatedTask.difficulty, task.difficulty);
      expect(updatedTask.isCompleted, task.isCompleted);
      expect(updatedTask.createdAt, task.createdAt);
      expect(updatedTask.updatedAt, task.updatedAt);
    });

    test('TC172 - Preserve original task after copying', () {
      final updatedTask = task.copyWith(
        title: 'Updated Task',
        estimatedDuration: 180,
        isCompleted: true,
      );

      expect(task.title, 'Flutter Assignment');
      expect(task.estimatedDuration, 120);
      expect(task.isCompleted, isFalse);

      expect(updatedTask.title, 'Updated Task');
      expect(updatedTask.estimatedDuration, 180);
      expect(updatedTask.isCompleted, isTrue);

      expect(identical(task, updatedTask), isFalse);
    });
  });
}
