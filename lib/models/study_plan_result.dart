import 'generated_study_session.dart';
import 'unscheduled_task.dart';

class StudyPlanResult {
  final DateTime startDate;
  final DateTime endDate;
  final DateTime generatedAt;
  final List<GeneratedStudySession> generatedSessions;
  final List<UnscheduledTask> unscheduledTasks;

  StudyPlanResult({
    required this.startDate,
    required this.endDate,
    required this.generatedAt,
    required List<GeneratedStudySession> generatedSessions,
    required List<UnscheduledTask> unscheduledTasks,
  }) : generatedSessions = List<GeneratedStudySession>.unmodifiable(
         generatedSessions,
       ),
       unscheduledTasks = List<UnscheduledTask>.unmodifiable(unscheduledTasks);

  int get totalGeneratedSessions {
    return generatedSessions.length;
  }

  int get totalScheduledTasks {
    return generatedSessions.map((session) => session.taskId).toSet().length;
  }

  int get totalUnscheduledTasks {
    return unscheduledTasks.length;
  }

  int get totalPartiallyScheduledTasks {
    return unscheduledTasks.where((task) => task.isPartiallyScheduled).length;
  }

  int get totalFullyScheduledTasks {
    final unscheduledIds = unscheduledTasks.map((task) => task.taskId).toSet();

    return generatedSessions
        .map((session) => session.taskId)
        .toSet()
        .difference(unscheduledIds)
        .length;
  }

  int get totalScheduledMinutes {
    return generatedSessions.fold<int>(
      0,
      (total, session) => total + session.durationInMinutes,
    );
  }

  int get totalRemainingMinutes {
    return unscheduledTasks.fold<int>(
      0,
      (total, task) => total + task.remainingMinutes,
    );
  }

  bool get hasGeneratedSessions {
    return generatedSessions.isNotEmpty;
  }

  bool get hasUnscheduledTasks {
    return unscheduledTasks.isNotEmpty;
  }

  bool get isFullyScheduled {
    return hasGeneratedSessions && !hasUnscheduledTasks;
  }

  bool get isEmpty {
    return generatedSessions.isEmpty && unscheduledTasks.isEmpty;
  }
}
