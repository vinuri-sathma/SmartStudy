import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/models/generated_study_session.dart';
import 'package:smartstudy/models/study_plan_result.dart';
import 'package:smartstudy/models/unscheduled_task.dart';

void main() {
  final startDate = DateTime(2026, 12, 10);
  final endDate = DateTime(2026, 12, 16);
  final generatedAt = DateTime(2026, 12, 9, 8);

  GeneratedStudySession createSession({
    required String taskId,
    required int startHour,
    required int duration,
  }) {
    final startTime = DateTime(2026, 12, 10, startHour);

    return GeneratedStudySession(
      taskId: taskId,
      taskTitle: 'Academic Task $taskId',
      subjectId: 'subject_1',
      studyDate: startDate,
      startTime: startTime,
      endTime: startTime.add(Duration(minutes: duration)),
      priorityScore: 85,
    );
  }

  UnscheduledTask createUnscheduledTask({
    required String taskId,
    required int requiredMinutes,
    required int scheduledMinutes,
  }) {
    return UnscheduledTask(
      taskId: taskId,
      taskTitle: 'Academic Task $taskId',
      subjectId: 'subject_1',
      requiredMinutes: requiredMinutes,
      scheduledMinutes: scheduledMinutes,
      reason: scheduledMinutes == 0
          ? UnscheduledReason.noAvailableTime
          : UnscheduledReason.insufficientAvailableTime,
    );
  }

  StudyPlanResult createResult({
    List<GeneratedStudySession>? generatedSessions,
    List<UnscheduledTask>? unscheduledTasks,
  }) {
    return StudyPlanResult(
      startDate: startDate,
      endDate: endDate,
      generatedAt: generatedAt,
      generatedSessions:
          generatedSessions ??
          [
            createSession(taskId: 'task_1', startHour: 9, duration: 60),
            createSession(taskId: 'task_1', startHour: 10, duration: 30),
            createSession(taskId: 'task_2', startHour: 11, duration: 45),
          ],
      unscheduledTasks:
          unscheduledTasks ??
          [
            createUnscheduledTask(
              taskId: 'task_2',
              requiredMinutes: 90,
              scheduledMinutes: 45,
            ),
            createUnscheduledTask(
              taskId: 'task_3',
              requiredMinutes: 120,
              scheduledMinutes: 0,
            ),
          ],
    );
  }

  group('StudyPlanResult Model Tests', () {
    test('TC672 - Creates result with correct properties', () {
      final result = createResult();

      expect(result.startDate, startDate);
      expect(result.endDate, endDate);
      expect(result.generatedAt, generatedAt);
      expect(result.generatedSessions.length, 3);
      expect(result.unscheduledTasks.length, 2);
    });

    test('TC673 - Counts generated sessions correctly', () {
      final result = createResult();

      expect(result.totalGeneratedSessions, 3);
    });

    test('TC674 - Counts unique scheduled tasks correctly', () {
      final result = createResult();

      expect(result.totalScheduledTasks, 2);
    });

    test('TC675 - Counts unscheduled tasks correctly', () {
      final result = createResult();

      expect(result.totalUnscheduledTasks, 2);
    });

    test('TC676 - Counts partially scheduled tasks correctly', () {
      final result = createResult();

      expect(result.totalPartiallyScheduledTasks, 1);
    });

    test('TC677 - Counts fully scheduled tasks correctly', () {
      final result = createResult();

      expect(result.totalFullyScheduledTasks, 1);
    });

    test('TC678 - Calculates total scheduled minutes correctly', () {
      final result = createResult();

      expect(result.totalScheduledMinutes, 135);
    });

    test('TC679 - Calculates total remaining minutes correctly', () {
      final result = createResult();

      expect(result.totalRemainingMinutes, 165);
    });

    test('TC680 - Identifies different plan statuses correctly', () {
      final partialResult = createResult();

      expect(partialResult.hasGeneratedSessions, isTrue);
      expect(partialResult.hasUnscheduledTasks, isTrue);
      expect(partialResult.isFullyScheduled, isFalse);
      expect(partialResult.isEmpty, isFalse);

      final fullyScheduledResult = createResult(unscheduledTasks: []);

      expect(fullyScheduledResult.hasGeneratedSessions, isTrue);
      expect(fullyScheduledResult.hasUnscheduledTasks, isFalse);
      expect(fullyScheduledResult.isFullyScheduled, isTrue);
      expect(fullyScheduledResult.isEmpty, isFalse);

      final unscheduledResult = createResult(
        generatedSessions: [],
        unscheduledTasks: [
          createUnscheduledTask(
            taskId: 'task_3',
            requiredMinutes: 120,
            scheduledMinutes: 0,
          ),
        ],
      );

      expect(unscheduledResult.hasGeneratedSessions, isFalse);
      expect(unscheduledResult.hasUnscheduledTasks, isTrue);
      expect(unscheduledResult.isFullyScheduled, isFalse);
      expect(unscheduledResult.isEmpty, isFalse);

      final emptyResult = createResult(
        generatedSessions: [],
        unscheduledTasks: [],
      );

      expect(emptyResult.hasGeneratedSessions, isFalse);
      expect(emptyResult.hasUnscheduledTasks, isFalse);
      expect(emptyResult.isFullyScheduled, isFalse);
      expect(emptyResult.isEmpty, isTrue);
      expect(emptyResult.totalGeneratedSessions, 0);
      expect(emptyResult.totalScheduledTasks, 0);
      expect(emptyResult.totalUnscheduledTasks, 0);
      expect(emptyResult.totalPartiallyScheduledTasks, 0);
      expect(emptyResult.totalFullyScheduledTasks, 0);
      expect(emptyResult.totalScheduledMinutes, 0);
      expect(emptyResult.totalRemainingMinutes, 0);
    });

    test('TC681 - Protects result lists from modification', () {
      final sessions = [
        createSession(taskId: 'task_1', startHour: 9, duration: 60),
      ];

      final unscheduledTasks = [
        createUnscheduledTask(
          taskId: 'task_2',
          requiredMinutes: 120,
          scheduledMinutes: 0,
        ),
      ];

      final result = createResult(
        generatedSessions: sessions,
        unscheduledTasks: unscheduledTasks,
      );

      expect(() => result.generatedSessions.clear(), throwsUnsupportedError);

      expect(() => result.unscheduledTasks.clear(), throwsUnsupportedError);

      sessions.clear();
      unscheduledTasks.clear();

      expect(result.generatedSessions.length, 1);
      expect(result.unscheduledTasks.length, 1);
    });
  });
}
