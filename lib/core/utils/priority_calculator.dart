import 'package:clock/clock.dart';

import '../../models/academic_task.dart';

class PriorityCalculator {
  PriorityCalculator._();

  static int calculateDeadlineScore(DateTime deadline, {DateTime? now}) {
    final remaining = deadline.difference(now ?? clock.now());

    if (remaining <= const Duration(days: 1)) {
      return 100;
    }

    if (remaining <= const Duration(days: 3)) {
      return 80;
    }

    if (remaining <= const Duration(days: 7)) {
      return 60;
    }

    if (remaining <= const Duration(days: 14)) {
      return 30;
    }

    return 10;
  }

  static int calculateImportanceScore(TaskImportance importance) {
    return switch (importance) {
      TaskImportance.low => 20,
      TaskImportance.medium => 60,
      TaskImportance.high => 100,
    };
  }

  static int calculateDifficultyScore(TaskDifficulty difficulty) {
    return switch (difficulty) {
      TaskDifficulty.easy => 20,
      TaskDifficulty.medium => 60,
      TaskDifficulty.hard => 100,
    };
  }

  static int calculatePriorityScore(AcademicTask task, {DateTime? now}) {
    final deadlineScore = calculateDeadlineScore(task.deadline, now: now);

    final importanceScore = calculateImportanceScore(task.importance);

    final difficultyScore = calculateDifficultyScore(task.difficulty);

    return (deadlineScore * 0.5 + importanceScore * 0.3 + difficultyScore * 0.2)
        .round();
  }

  static TaskPriority getPriorityLevel(int score) {
    if (score >= 75) {
      return TaskPriority.high;
    }

    if (score >= 45) {
      return TaskPriority.medium;
    }

    return TaskPriority.low;
  }

  static String getPriorityLabel(TaskPriority priority) {
    return switch (priority) {
      TaskPriority.high => 'High',
      TaskPriority.medium => 'Medium',
      TaskPriority.low => 'Low',
    };
  }
}
