import 'package:clock/clock.dart';

import '../../models/academic_task.dart';
import '../../models/generated_study_session.dart';
import '../../models/study_plan_result.dart';
import '../../models/study_preferences.dart';
import '../../models/study_session.dart';
import '../../models/unscheduled_task.dart';
import 'priority_calculator.dart';

class StudyScheduleGenerator {
  StudyScheduleGenerator._();

  static const int defaultPlanningDays = 7;
  static const int maximumPlanningDays = 30;

  static int calculateRemainingMinutes({
    required AcademicTask task,
    required List<StudySession> existingSessions,
    required DateTime now,
  }) {
    int allocatedMinutes = 0;

    for (final session in existingSessions) {
      if (session.taskId != task.id) {
        continue;
      }

      if (session.durationInMinutes <= 0) {
        continue;
      }

      final isValidCompletedSession =
          session.isCompleted && !session.endTime.isAfter(now);

      final isValidFutureSession =
          !session.isCompleted &&
          session.startTime.isAfter(now) &&
          !session.endTime.isAfter(task.deadline);

      if (isValidCompletedSession || isValidFutureSession) {
        allocatedMinutes += session.durationInMinutes;
      }
    }

    final remainingMinutes = task.estimatedDuration - allocatedMinutes;

    return remainingMinutes > 0 ? remainingMinutes : 0;
  }

  static DateTime _normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  static DateTime _nextAvailableMinute(DateTime now) {
    return DateTime(now.year, now.month, now.day, now.hour, now.minute + 1);
  }

  static List<_StudyInterval> _removeOccupiedTime({
    required List<_StudyInterval> intervals,
    required DateTime occupiedStart,
    required DateTime occupiedEnd,
  }) {
    if (!occupiedEnd.isAfter(occupiedStart)) {
      return List<_StudyInterval>.of(intervals);
    }

    final result = <_StudyInterval>[];

    for (final interval in intervals) {
      final hasOverlap =
          interval.startTime.isBefore(occupiedEnd) &&
          interval.endTime.isAfter(occupiedStart);

      if (!hasOverlap) {
        result.add(interval);
        continue;
      }

      if (interval.startTime.isBefore(occupiedStart)) {
        final leftInterval = _StudyInterval(
          startTime: interval.startTime,
          endTime: occupiedStart,
        );

        if (leftInterval.durationInMinutes > 0) {
          result.add(leftInterval);
        }
      }

      if (interval.endTime.isAfter(occupiedEnd)) {
        final rightInterval = _StudyInterval(
          startTime: occupiedEnd,
          endTime: interval.endTime,
        );

        if (rightInterval.durationInMinutes > 0) {
          result.add(rightInterval);
        }
      }
    }

    return result;
  }

  static List<_StudyInterval> _buildAvailableIntervals({
    required StudyPreferences preferences,
    required List<StudySession> existingSessions,
    required DateTime startDate,
    required DateTime endDate,
    required DateTime now,
  }) {
    final normalizedStartDate = _normalizeDate(startDate);
    final normalizedEndDate = _normalizeDate(endDate);
    final nextAvailableMinute = _nextAvailableMinute(now);

    var intervals = <_StudyInterval>[];

    var date = normalizedStartDate;

    while (!date.isAfter(normalizedEndDate)) {
      if (preferences.isDayAvailable(date.weekday)) {
        final timeSlots = preferences.getTimeSlotsForDay(date.weekday);

        for (final slot in timeSlots) {
          if (slot.startMinutes < 0 ||
              slot.startMinutes >= 1440 ||
              slot.endMinutes >= 1440 ||
              slot.endMinutes <= slot.startMinutes) {
            continue;
          }

          final slotStart = DateTime(
            date.year,
            date.month,
            date.day,
            slot.startMinutes ~/ 60,
            slot.startMinutes % 60,
          );

          final slotEnd = DateTime(
            date.year,
            date.month,
            date.day,
            slot.endMinutes ~/ 60,
            slot.endMinutes % 60,
          );

          final availableStart = slotStart.isBefore(nextAvailableMinute)
              ? nextAvailableMinute
              : slotStart;

          final interval = _StudyInterval(
            startTime: availableStart,
            endTime: slotEnd,
          );

          if (interval.durationInMinutes > 0) {
            intervals.add(interval);
          }
        }
      }

      date = DateTime(date.year, date.month, date.day + 1);
    }

    for (final session in existingSessions) {
      intervals = _removeOccupiedTime(
        intervals: intervals,
        occupiedStart: session.startTime,
        occupiedEnd: session.endTime,
      );

      if (intervals.isEmpty) {
        break;
      }
    }

    intervals.sort(
      (first, second) => first.startTime.compareTo(second.startTime),
    );

    return intervals;
  }

  static int _allocateTask({
    required AcademicTask task,
    required int priorityScore,
    required int requiredMinutes,
    required List<_StudyInterval> availableIntervals,
    required List<GeneratedStudySession> generatedSessions,
  }) {
    var remainingMinutes = requiredMinutes;
    var index = 0;

    while (index < availableIntervals.length && remainingMinutes > 0) {
      final interval = availableIntervals[index];

      final usableEnd = interval.endTime.isBefore(task.deadline)
          ? interval.endTime
          : task.deadline;

      final usableMinutes = usableEnd.difference(interval.startTime).inMinutes;

      if (usableMinutes <= 0) {
        index++;
        continue;
      }

      final allocatedMinutes = remainingMinutes < usableMinutes
          ? remainingMinutes
          : usableMinutes;

      final sessionEnd = interval.startTime.add(
        Duration(minutes: allocatedMinutes),
      );

      generatedSessions.add(
        GeneratedStudySession(
          taskId: task.id,
          taskTitle: task.title,
          subjectId: task.subjectId,
          studyDate: _normalizeDate(interval.startTime),
          startTime: interval.startTime,
          endTime: sessionEnd,
          priorityScore: priorityScore,
        ),
      );

      remainingMinutes -= allocatedMinutes;

      if (interval.endTime.difference(sessionEnd).inMinutes <= 0) {
        availableIntervals.removeAt(index);
      } else {
        availableIntervals[index] = _StudyInterval(
          startTime: sessionEnd,
          endTime: interval.endTime,
        );

        index++;
      }
    }

    return remainingMinutes;
  }

  static StudyPlanResult generate({
    required List<AcademicTask> tasks,
    required List<StudySession> existingSessions,
    required StudyPreferences preferences,
    required DateTime startDate,
    required DateTime endDate,
    DateTime? now,
  }) {
    final currentTime = now ?? clock.now();

    final normalizedStartDate = _normalizeDate(startDate);
    final normalizedEndDate = _normalizeDate(endDate);
    final today = _normalizeDate(currentTime);

    if (normalizedStartDate.isBefore(today)) {
      throw ArgumentError('Planning start date cannot be in the past.');
    }

    if (normalizedEndDate.isBefore(normalizedStartDate)) {
      throw ArgumentError('End date cannot be before start date.');
    }

    final maximumEndDate = DateTime(
      normalizedStartDate.year,
      normalizedStartDate.month,
      normalizedStartDate.day + maximumPlanningDays - 1,
    );

    if (normalizedEndDate.isAfter(maximumEndDate)) {
      throw ArgumentError('Planning period cannot exceed 30 days.');
    }

    final generatedSessions = <GeneratedStudySession>[];
    final unscheduledTasks = <UnscheduledTask>[];

    final pendingTasks = tasks.where((task) => !task.isCompleted).toList();

    final priorityScores = <String, int>{
      for (final task in pendingTasks)
        task.id: PriorityCalculator.calculatePriorityScore(
          task,
          now: currentTime,
        ),
    };

    pendingTasks.sort((first, second) {
      final firstScore = priorityScores[first.id]!;
      final secondScore = priorityScores[second.id]!;

      final priorityComparison = secondScore.compareTo(firstScore);

      if (priorityComparison != 0) {
        return priorityComparison;
      }

      final deadlineComparison = first.deadline.compareTo(second.deadline);

      if (deadlineComparison != 0) {
        return deadlineComparison;
      }

      return first.id.compareTo(second.id);
    });

    final availableIntervals = _buildAvailableIntervals(
      preferences: preferences,
      existingSessions: existingSessions,
      startDate: normalizedStartDate,
      endDate: normalizedEndDate,
      now: currentTime,
    );

    for (final task in pendingTasks) {
      final requiredMinutes = calculateRemainingMinutes(
        task: task,
        existingSessions: existingSessions,
        now: currentTime,
      );

      if (requiredMinutes <= 0) {
        continue;
      }

      if (!task.deadline.isAfter(currentTime)) {
        unscheduledTasks.add(
          UnscheduledTask(
            taskId: task.id,
            taskTitle: task.title,
            subjectId: task.subjectId,
            requiredMinutes: requiredMinutes,
            scheduledMinutes: 0,
            reason: UnscheduledReason.overdue,
          ),
        );

        continue;
      }

      final remainingMinutes = _allocateTask(
        task: task,
        priorityScore: priorityScores[task.id]!,
        requiredMinutes: requiredMinutes,
        availableIntervals: availableIntervals,
        generatedSessions: generatedSessions,
      );

      if (remainingMinutes > 0) {
        final scheduledMinutes = requiredMinutes - remainingMinutes;

        final reason = scheduledMinutes == 0
            ? UnscheduledReason.noAvailableTime
            : UnscheduledReason.insufficientAvailableTime;

        unscheduledTasks.add(
          UnscheduledTask(
            taskId: task.id,
            taskTitle: task.title,
            subjectId: task.subjectId,
            requiredMinutes: requiredMinutes,
            scheduledMinutes: scheduledMinutes,
            reason: reason,
          ),
        );
      }
    }

    generatedSessions.sort(
      (first, second) => first.startTime.compareTo(second.startTime),
    );

    return StudyPlanResult(
      startDate: normalizedStartDate,
      endDate: normalizedEndDate,
      generatedAt: currentTime,
      generatedSessions: generatedSessions,
      unscheduledTasks: unscheduledTasks,
    );
  }
}

class _StudyInterval {
  final DateTime startTime;
  final DateTime endTime;

  const _StudyInterval({required this.startTime, required this.endTime});

  int get durationInMinutes {
    return endTime.difference(startTime).inMinutes;
  }
}
