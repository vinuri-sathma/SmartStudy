import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/models/unscheduled_task.dart';

void main() {
  UnscheduledTask createTask({
    int requiredMinutes = 120,
    int scheduledMinutes = 60,
    UnscheduledReason reason = UnscheduledReason.insufficientAvailableTime,
  }) {
    return UnscheduledTask(
      taskId: 'task_1',
      taskTitle: 'Flutter Assignment',
      subjectId: 'subject_1',
      requiredMinutes: requiredMinutes,
      scheduledMinutes: scheduledMinutes,
      reason: reason,
    );
  }

  group('UnscheduledTask Model Tests', () {
    test('TC666 - Creates task with correct properties', () {
      final task = createTask();

      expect(task.taskId, 'task_1');
      expect(task.taskTitle, 'Flutter Assignment');
      expect(task.subjectId, 'subject_1');
      expect(task.requiredMinutes, 120);
      expect(task.scheduledMinutes, 60);
      expect(task.reason, UnscheduledReason.insufficientAvailableTime);
    });

    test('TC667 - Calculates remaining duration correctly', () {
      final task = createTask(requiredMinutes: 150, scheduledMinutes: 90);

      expect(task.remainingMinutes, 60);
    });

    test('TC668 - Prevents negative remaining duration', () {
      final task = createTask(requiredMinutes: 60, scheduledMinutes: 90);

      expect(task.remainingMinutes, 0);
    });

    test('TC669 - Identifies partially scheduled task', () {
      final task = createTask(requiredMinutes: 120, scheduledMinutes: 45);

      expect(task.remainingMinutes, 75);
      expect(task.isPartiallyScheduled, isTrue);
    });

    test('TC670 - Identifies non-partially scheduled tasks', () {
      final fullyScheduledTask = createTask(
        requiredMinutes: 120,
        scheduledMinutes: 120,
      );

      final completelyUnscheduledTask = createTask(
        requiredMinutes: 120,
        scheduledMinutes: 0,
        reason: UnscheduledReason.noAvailableTime,
      );

      expect(fullyScheduledTask.remainingMinutes, 0);
      expect(fullyScheduledTask.isPartiallyScheduled, isFalse);

      expect(completelyUnscheduledTask.remainingMinutes, 120);
      expect(completelyUnscheduledTask.isPartiallyScheduled, isFalse);
    });

    test('TC671 - Returns correct unscheduled reason labels', () {
      final overdueTask = createTask(
        scheduledMinutes: 0,
        reason: UnscheduledReason.overdue,
      );

      final unavailableTimeTask = createTask(
        scheduledMinutes: 0,
        reason: UnscheduledReason.noAvailableTime,
      );

      final insufficientTimeTask = createTask(
        reason: UnscheduledReason.insufficientAvailableTime,
      );

      expect(overdueTask.reasonLabel, 'Task deadline has passed');

      expect(
        unavailableTimeTask.reasonLabel,
        'No suitable study time available',
      );

      expect(
        insufficientTimeTask.reasonLabel,
        'Insufficient available study time',
      );
    });
  });
}
