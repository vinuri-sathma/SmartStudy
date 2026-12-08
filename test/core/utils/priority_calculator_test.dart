import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/core/utils/priority_calculator.dart';
import 'package:smartstudy/models/academic_task.dart';

void main() {
  final now = DateTime(2026, 12, 8, 10);

  AcademicTask createTask({
    required DateTime deadline,
    TaskImportance importance = TaskImportance.medium,
    TaskDifficulty difficulty = TaskDifficulty.medium,
  }) {
    return AcademicTask(
      id: 'task_1',
      title: 'Flutter Assignment',
      subjectId: 'subject_1',
      type: TaskType.assignment,
      description: 'Complete the Flutter assignment',
      deadline: deadline,
      estimatedDuration: 120,
      importance: importance,
      difficulty: difficulty,
      createdAt: now,
      updatedAt: now,
    );
  }

  group('Priority Calculator Tests', () {
    test('TC173 - Calculate deadline score within 24 hours', () {
      final deadline = now.add(const Duration(hours: 12));

      expect(
        PriorityCalculator.calculateDeadlineScore(deadline, now: now),
        100,
      );
    });

    test('TC174 - Calculate deadline score within 3 days', () {
      final deadline = now.add(const Duration(days: 2));

      expect(PriorityCalculator.calculateDeadlineScore(deadline, now: now), 80);
    });

    test('TC175 - Calculate deadline score within 7 days', () {
      final deadline = now.add(const Duration(days: 5));

      expect(PriorityCalculator.calculateDeadlineScore(deadline, now: now), 60);
    });

    test('TC176 - Calculate deadline score within 14 days', () {
      final deadline = now.add(const Duration(days: 10));

      expect(PriorityCalculator.calculateDeadlineScore(deadline, now: now), 30);
    });

    test('TC177 - Calculate deadline score beyond 14 days', () {
      final deadline = now.add(const Duration(days: 20));

      expect(PriorityCalculator.calculateDeadlineScore(deadline, now: now), 10);
    });

    test('TC178 - Assign maximum deadline score to overdue task', () {
      final deadline = now.subtract(const Duration(days: 1));

      expect(
        PriorityCalculator.calculateDeadlineScore(deadline, now: now),
        100,
      );
    });

    test('TC179 - Verify deadline score boundary values', () {
      final cases = {
        Duration.zero: 100,
        const Duration(days: 1): 100,
        const Duration(days: 1, seconds: 1): 80,
        const Duration(days: 3): 80,
        const Duration(days: 3, seconds: 1): 60,
        const Duration(days: 7): 60,
        const Duration(days: 7, seconds: 1): 30,
        const Duration(days: 14): 30,
        const Duration(days: 14, seconds: 1): 10,
      };

      for (final entry in cases.entries) {
        expect(
          PriorityCalculator.calculateDeadlineScore(
            now.add(entry.key),
            now: now,
          ),
          entry.value,
          reason: 'Incorrect score for ${entry.key}',
        );
      }
    });

    test('TC180 - Calculate all importance scores', () {
      expect(
        PriorityCalculator.calculateImportanceScore(TaskImportance.low),
        20,
      );

      expect(
        PriorityCalculator.calculateImportanceScore(TaskImportance.medium),
        60,
      );

      expect(
        PriorityCalculator.calculateImportanceScore(TaskImportance.high),
        100,
      );
    });

    test('TC181 - Calculate all difficulty scores', () {
      expect(
        PriorityCalculator.calculateDifficultyScore(TaskDifficulty.easy),
        20,
      );

      expect(
        PriorityCalculator.calculateDifficultyScore(TaskDifficulty.medium),
        60,
      );

      expect(
        PriorityCalculator.calculateDifficultyScore(TaskDifficulty.hard),
        100,
      );
    });

    test('TC182 - Calculate weighted priority score', () {
      final task = createTask(
        deadline: now.add(const Duration(hours: 12)),
        importance: TaskImportance.high,
        difficulty: TaskDifficulty.medium,
      );

      final score = PriorityCalculator.calculatePriorityScore(task, now: now);

      expect(score, 92);
    });

    test('TC183 - Calculate maximum priority score', () {
      final task = createTask(
        deadline: now.add(const Duration(hours: 12)),
        importance: TaskImportance.high,
        difficulty: TaskDifficulty.hard,
      );

      expect(PriorityCalculator.calculatePriorityScore(task, now: now), 100);
    });

    test('TC184 - Calculate minimum priority score', () {
      final task = createTask(
        deadline: now.add(const Duration(days: 20)),
        importance: TaskImportance.low,
        difficulty: TaskDifficulty.easy,
      );

      expect(PriorityCalculator.calculatePriorityScore(task, now: now), 15);
    });

    test('TC185 - Classify high priority score', () {
      expect(PriorityCalculator.getPriorityLevel(90), TaskPriority.high);
    });

    test('TC186 - Classify medium priority score', () {
      expect(PriorityCalculator.getPriorityLevel(60), TaskPriority.medium);
    });

    test('TC187 - Classify low priority score', () {
      expect(PriorityCalculator.getPriorityLevel(30), TaskPriority.low);
    });

    test('TC188 - Verify priority classification boundaries', () {
      final cases = {
        0: TaskPriority.low,
        44: TaskPriority.low,
        45: TaskPriority.medium,
        74: TaskPriority.medium,
        75: TaskPriority.high,
        100: TaskPriority.high,
      };

      for (final entry in cases.entries) {
        expect(
          PriorityCalculator.getPriorityLevel(entry.key),
          entry.value,
          reason: 'Incorrect priority level for ${entry.key}',
        );
      }
    });

    test('TC189 - Return correct priority labels', () {
      expect(PriorityCalculator.getPriorityLabel(TaskPriority.high), 'High');

      expect(
        PriorityCalculator.getPriorityLabel(TaskPriority.medium),
        'Medium',
      );

      expect(PriorityCalculator.getPriorityLabel(TaskPriority.low), 'Low');
    });

    test('TC190 - Increase priority as deadline approaches', () {
      final task = createTask(
        deadline: now.add(const Duration(days: 20)),
        importance: TaskImportance.medium,
        difficulty: TaskDifficulty.medium,
      );

      final initialScore = PriorityCalculator.calculatePriorityScore(
        task,
        now: now,
      );

      final laterScore = PriorityCalculator.calculatePriorityScore(
        task,
        now: now.add(const Duration(days: 15)),
      );

      final finalScore = PriorityCalculator.calculatePriorityScore(
        task,
        now: now.add(const Duration(days: 19)),
      );

      expect(initialScore, 35);
      expect(laterScore, 60);
      expect(finalScore, 80);

      expect(laterScore, greaterThan(initialScore));
      expect(finalScore, greaterThan(laterScore));

      expect(
        PriorityCalculator.getPriorityLevel(initialScore),
        TaskPriority.low,
      );

      expect(
        PriorityCalculator.getPriorityLevel(laterScore),
        TaskPriority.medium,
      );

      expect(
        PriorityCalculator.getPriorityLevel(finalScore),
        TaskPriority.high,
      );
    });
  });
}
