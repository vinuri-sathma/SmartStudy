import '../core/utils/priority_calculator.dart';
import 'academic_task.dart';

class GeneratedStudySession {
  final String taskId;
  final String taskTitle;
  final String subjectId;
  final DateTime studyDate;
  final DateTime startTime;
  final DateTime endTime;
  final int priorityScore;

  const GeneratedStudySession({
    required this.taskId,
    required this.taskTitle,
    required this.subjectId,
    required this.studyDate,
    required this.startTime,
    required this.endTime,
    required this.priorityScore,
  });

  int get durationInMinutes {
    return endTime.difference(startTime).inMinutes;
  }

  TaskPriority get priority {
    return PriorityCalculator.getPriorityLevel(priorityScore);
  }

  String get priorityLabel {
    return PriorityCalculator.getPriorityLabel(priority);
  }
}
