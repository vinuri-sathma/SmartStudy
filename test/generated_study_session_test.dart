import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/models/academic_task.dart';
import 'package:smartstudy/models/generated_study_session.dart';

void main() {
  final studyDate = DateTime(2026, 12, 10);
  final startTime = DateTime(2026, 12, 10, 9);
  final endTime = DateTime(2026, 12, 10, 10, 30);

  GeneratedStudySession createSession({int priorityScore = 92}) {
    return GeneratedStudySession(
      taskId: 'task_1',
      taskTitle: 'Flutter Assignment',
      subjectId: 'subject_1',
      studyDate: studyDate,
      startTime: startTime,
      endTime: endTime,
      priorityScore: priorityScore,
    );
  }

  group('GeneratedStudySession Model Tests', () {
    test('TC661 - Creates session with correct properties', () {
      final session = createSession();

      expect(session.taskId, 'task_1');
      expect(session.taskTitle, 'Flutter Assignment');
      expect(session.subjectId, 'subject_1');
      expect(session.studyDate, studyDate);
      expect(session.startTime, startTime);
      expect(session.endTime, endTime);
      expect(session.priorityScore, 92);
    });

    test('TC662 - Calculates session duration correctly', () {
      final session = createSession();

      expect(session.durationInMinutes, 90);
    });

    test('TC663 - Identifies high priority correctly', () {
      final session = createSession(priorityScore: 75);

      expect(session.priority, TaskPriority.high);
      expect(session.priorityLabel, 'High');
    });

    test('TC664 - Identifies medium priority correctly', () {
      final lowerBoundary = createSession(priorityScore: 45);
      final upperBoundary = createSession(priorityScore: 74);

      expect(lowerBoundary.priority, TaskPriority.medium);
      expect(lowerBoundary.priorityLabel, 'Medium');
      expect(upperBoundary.priority, TaskPriority.medium);
      expect(upperBoundary.priorityLabel, 'Medium');
    });

    test('TC665 - Identifies low priority correctly', () {
      final session = createSession(priorityScore: 44);

      expect(session.priority, TaskPriority.low);
      expect(session.priorityLabel, 'Low');
    });
  });
}
