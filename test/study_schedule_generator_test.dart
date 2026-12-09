import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/core/utils/study_schedule_generator.dart';
import 'package:smartstudy/models/academic_task.dart';
import 'package:smartstudy/models/study_plan_result.dart';
import 'package:smartstudy/models/study_preferences.dart';
import 'package:smartstudy/models/study_session.dart';
import 'package:smartstudy/models/study_time_slot.dart';
import 'package:smartstudy/models/unscheduled_task.dart';

void main() {
  final now = DateTime(2026, 12, 9, 8);
  final today = DateTime(2026, 12, 9);
  final tomorrow = DateTime(2026, 12, 10);

  AcademicTask createTask({
    String id = 'task_1',
    int duration = 120,
    DateTime? deadline,
    TaskImportance importance = TaskImportance.high,
    TaskDifficulty difficulty = TaskDifficulty.medium,
    bool isCompleted = false,
  }) {
    return AcademicTask(
      id: id,
      title: 'Academic Task $id',
      subjectId: 'subject_1',
      type: TaskType.assignment,
      description: 'Test academic task',
      deadline: deadline ?? DateTime(2026, 12, 15, 18),
      estimatedDuration: duration,
      importance: importance,
      difficulty: difficulty,
      isCompleted: isCompleted,
      createdAt: now,
      updatedAt: now,
    );
  }

  StudySession createSession({
    String id = 'session_1',
    String taskId = 'task_1',
    DateTime? start,
    DateTime? end,
    bool isCompleted = false,
  }) {
    final startTime = start ?? DateTime(2026, 12, 9, 9);
    final endTime = end ?? startTime.add(const Duration(minutes: 60));

    return StudySession(
      id: id,
      taskId: taskId,
      studyDate: DateTime(startTime.year, startTime.month, startTime.day),
      startTime: startTime,
      endTime: endTime,
      notes: 'Test study session',
      isCompleted: isCompleted,
      createdAt: now,
      updatedAt: now,
    );
  }

  StudyTimeSlot createSlot({
    String id = 'slot_1',
    int weekday = DateTime.wednesday,
    int start = 540,
    int end = 720,
  }) {
    return StudyTimeSlot(
      id: id,
      weekday: weekday,
      startMinutes: start,
      endMinutes: end,
    );
  }

  StudyPreferences createPreferences({
    List<int>? days,
    List<StudyTimeSlot>? slots,
  }) {
    return StudyPreferences(
      availableDays: days ?? [DateTime.wednesday],
      timeSlots: slots ?? [createSlot()],
      updatedAt: now,
    );
  }

  StudyPlanResult generate({
    List<AcademicTask>? tasks,
    List<StudySession>? sessions,
    StudyPreferences? preferences,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? currentTime,
  }) {
    return StudyScheduleGenerator.generate(
      tasks: tasks ?? [createTask()],
      existingSessions: sessions ?? [],
      preferences: preferences ?? createPreferences(),
      startDate: startDate ?? today,
      endDate: endDate ?? today,
      now: currentTime ?? now,
    );
  }

  int remaining(AcademicTask task, List<StudySession> sessions) {
    return StudyScheduleGenerator.calculateRemainingMinutes(
      task: task,
      existingSessions: sessions,
      now: now,
    );
  }

  group('Remaining Duration Calculation', () {
    test('TC682 - Returns full duration without sessions', () {
      expect(remaining(createTask(), []), 120);
    });

    test('TC683 - Deducts valid completed session', () {
      final session = createSession(
        start: DateTime(2026, 12, 8, 9),
        isCompleted: true,
      );

      expect(remaining(createTask(), [session]), 60);
    });

    test('TC684 - Deducts valid future session', () {
      expect(remaining(createTask(), [createSession()]), 60);
    });

    test('TC685 - Ignores sessions belonging to other tasks', () {
      final session = createSession(taskId: 'task_2');

      expect(remaining(createTask(), [session]), 120);
    });

    test('TC686 - Ignores past incomplete sessions', () {
      final session = createSession(start: DateTime(2026, 12, 8, 9));

      expect(remaining(createTask(), [session]), 120);
    });

    test('TC687 - Ignores sessions beyond task deadline', () {
      final task = createTask(deadline: DateTime(2026, 12, 9, 9, 30));

      expect(remaining(task, [createSession()]), 120);
    });

    test('TC688 - Prevents negative remaining duration', () {
      final task = createTask(duration: 30);

      expect(remaining(task, [createSession()]), 0);
    });

    test('TC689 - Ignores invalid and future completed sessions', () {
      final invalidSession = createSession(
        start: DateTime(2026, 12, 9, 10),
        end: DateTime(2026, 12, 9, 9),
      );

      final futureCompleted = createSession(id: 'session_2', isCompleted: true);

      expect(remaining(createTask(), [invalidSession, futureCompleted]), 120);
    });
  });

  group('Planning Period Validation', () {
    test('TC690 - Rejects past planning start date', () {
      expect(
        () => generate(startDate: DateTime(2026, 12, 8)),
        throwsArgumentError,
      );
    });

    test('TC691 - Rejects end date before start date', () {
      expect(
        () => generate(startDate: tomorrow, endDate: today),
        throwsArgumentError,
      );
    });

    test('TC692 - Rejects planning period over 30 days', () {
      expect(
        () => generate(endDate: today.add(const Duration(days: 30))),
        throwsArgumentError,
      );
    });

    test('TC693 - Accepts exactly 30 planning days', () {
      final endDate = today.add(const Duration(days: 29));

      final result = generate(endDate: endDate);

      expect(result.endDate, endDate);
    });

    test('TC694 - Accepts single-day planning period', () {
      final result = generate();

      expect(result.startDate, today);
      expect(result.endDate, today);
    });

    test('TC695 - Normalizes planning dates', () {
      final result = generate(
        startDate: DateTime(2026, 12, 9, 10),
        endDate: DateTime(2026, 12, 9, 20),
      );

      expect(result.startDate, today);
      expect(result.endDate, today);
    });
  });

  group('Task Eligibility and Priority', () {
    test('TC696 - Returns empty plan without tasks', () {
      final result = generate(tasks: []);

      expect(result.isEmpty, isTrue);
    });

    test('TC697 - Excludes completed tasks', () {
      final result = generate(tasks: [createTask(isCompleted: true)]);

      expect(result.isEmpty, isTrue);
    });

    test('TC698 - Reports overdue tasks', () {
      final result = generate(
        tasks: [createTask(deadline: DateTime(2026, 12, 8))],
      );

      expect(result.generatedSessions, isEmpty);
      expect(result.unscheduledTasks.single.reason, UnscheduledReason.overdue);
    });

    test('TC699 - Handles deadline equal to current time', () {
      final result = generate(tasks: [createTask(deadline: now)]);

      expect(result.generatedSessions, isEmpty);
      expect(result.unscheduledTasks.single.reason, UnscheduledReason.overdue);
    });

    test('TC700 - Allocates higher priority task first', () {
      final result = generate(
        tasks: [
          createTask(
            id: 'low',
            duration: 60,
            importance: TaskImportance.low,
            difficulty: TaskDifficulty.easy,
          ),
          createTask(
            id: 'high',
            duration: 60,
            importance: TaskImportance.high,
            difficulty: TaskDifficulty.hard,
          ),
        ],
      );

      expect(result.generatedSessions.first.taskId, 'high');
    });

    test('TC701 - Uses earliest deadline for equal priorities', () {
      final result = generate(
        tasks: [
          createTask(
            id: 'later',
            duration: 60,
            deadline: DateTime(2026, 12, 14, 18),
          ),
          createTask(
            id: 'earlier',
            duration: 60,
            deadline: DateTime(2026, 12, 13, 18),
          ),
        ],
      );

      expect(result.generatedSessions.first.taskId, 'earlier');
    });

    test('TC702 - Uses task ID for final tie-breaking', () {
      final result = generate(
        tasks: [
          createTask(id: 'task_b', duration: 60),
          createTask(id: 'task_a', duration: 60),
        ],
      );

      expect(result.generatedSessions.first.taskId, 'task_a');
    });

    test('TC703 - Skips fully allocated tasks', () {
      final result = generate(
        tasks: [createTask(duration: 60)],
        sessions: [createSession()],
      );

      expect(result.isEmpty, isTrue);
    });
  });

  group('Available Time and Overlap Handling', () {
    test('TC704 - Handles empty study preferences', () {
      final result = generate(
        preferences: createPreferences(days: [], slots: []),
      );

      expect(result.generatedSessions, isEmpty);
      expect(
        result.unscheduledTasks.single.reason,
        UnscheduledReason.noAvailableTime,
      );
    });

    test('TC705 - Excludes disabled study days', () {
      final result = generate(preferences: createPreferences(days: []));

      expect(result.generatedSessions, isEmpty);
    });

    test('TC706 - Uses enabled study day', () {
      final result = generate();

      expect(result.hasGeneratedSessions, isTrue);
      expect(
        result.generatedSessions.first.studyDate.weekday,
        DateTime.wednesday,
      );
    });

    test('TC707 - Excludes past time slots', () {
      final result = generate(
        preferences: createPreferences(
          slots: [createSlot(start: 360, end: 420)],
        ),
      );

      expect(result.generatedSessions, isEmpty);
    });

    test('TC708 - Trims elapsed part of current time slot', () {
      final result = generate(
        tasks: [createTask(duration: 30)],
        currentTime: DateTime(2026, 12, 9, 9, 30),
      );

      expect(
        result.generatedSessions.single.startTime,
        DateTime(2026, 12, 9, 9, 31),
      );
    });

    test('TC709 - Avoids occupied beginning of time slot', () {
      final result = generate(sessions: [createSession(taskId: 'other_task')]);

      expect(
        result.generatedSessions.first.startTime,
        DateTime(2026, 12, 9, 10),
      );
    });

    test('TC710 - Splits availability around occupied time', () {
      final result = generate(
        sessions: [
          createSession(
            taskId: 'other_task',
            start: DateTime(2026, 12, 9, 10),
            end: DateTime(2026, 12, 9, 11),
          ),
        ],
      );

      expect(result.totalGeneratedSessions, 2);
      expect(result.generatedSessions.first.endTime, DateTime(2026, 12, 9, 10));
      expect(
        result.generatedSessions.last.startTime,
        DateTime(2026, 12, 9, 11),
      );
    });

    test('TC711 - Handles fully occupied time slot', () {
      final result = generate(
        sessions: [
          createSession(taskId: 'other_task', end: DateTime(2026, 12, 9, 12)),
        ],
      );

      expect(result.generatedSessions, isEmpty);
    });

    test('TC712 - Allows adjacent non-overlapping sessions', () {
      final result = generate(
        tasks: [createTask(duration: 60)],
        sessions: [
          createSession(taskId: 'other_task', start: DateTime(2026, 12, 9, 10)),
        ],
      );

      expect(
        result.generatedSessions.single.endTime,
        DateTime(2026, 12, 9, 10),
      );
    });

    test('TC713 - Skips invalid time slots', () {
      final result = generate(
        preferences: createPreferences(
          slots: [
            createSlot(start: -60, end: 120),
            createSlot(id: 'slot_2', start: 600, end: 500),
            createSlot(id: 'slot_3', start: 600, end: 1500),
          ],
        ),
      );

      expect(result.generatedSessions, isEmpty);
    });
  });

  group('Task Allocation and Deadline Handling', () {
    test('TC714 - Fully allocates task with sufficient time', () {
      final result = generate();

      expect(result.totalScheduledMinutes, 120);
      expect(result.unscheduledTasks, isEmpty);
      expect(result.isFullyScheduled, isTrue);
    });

    test('TC715 - Partially allocates task with insufficient time', () {
      final result = generate(tasks: [createTask(duration: 240)]);

      expect(result.totalScheduledMinutes, 180);
      expect(result.totalRemainingMinutes, 60);
      expect(
        result.unscheduledTasks.single.reason,
        UnscheduledReason.insufficientAvailableTime,
      );
    });

    test('TC716 - Splits task across multiple daily slots', () {
      final result = generate(
        preferences: createPreferences(
          slots: [
            createSlot(start: 540, end: 600),
            createSlot(id: 'slot_2', start: 660, end: 720),
          ],
        ),
      );

      expect(result.totalGeneratedSessions, 2);
      expect(result.totalScheduledMinutes, 120);
    });

    test('TC717 - Splits task across multiple study days', () {
      final result = generate(
        preferences: createPreferences(
          days: [DateTime.wednesday, DateTime.thursday],
          slots: [
            createSlot(start: 540, end: 600),
            createSlot(
              id: 'slot_2',
              weekday: DateTime.thursday,
              start: 540,
              end: 600,
            ),
          ],
        ),
        endDate: tomorrow,
      );

      expect(result.totalGeneratedSessions, 2);
      expect(result.generatedSessions.first.studyDate, today);
      expect(result.generatedSessions.last.studyDate, tomorrow);
      expect(result.totalScheduledMinutes, 120);
    });

    test('TC718 - Limits allocation to task deadline', () {
      final deadline = DateTime(2026, 12, 9, 10);

      final result = generate(tasks: [createTask(deadline: deadline)]);

      expect(result.totalScheduledMinutes, 60);
      expect(result.generatedSessions.single.endTime, deadline);
      expect(result.totalRemainingMinutes, 60);
    });

    test('TC719 - Rejects slots after task deadline', () {
      final result = generate(
        tasks: [createTask(deadline: DateTime(2026, 12, 9, 8, 30))],
      );

      expect(result.generatedSessions, isEmpty);
      expect(result.totalRemainingMinutes, 120);
    });

    test('TC720 - Prevents overlap between generated sessions', () {
      final result = generate(
        tasks: [
          createTask(id: 'task_1', duration: 60),
          createTask(id: 'task_2', duration: 60),
          createTask(id: 'task_3', duration: 60),
        ],
      );

      expect(result.totalGeneratedSessions, 3);

      for (var i = 1; i < result.generatedSessions.length; i++) {
        expect(
          result.generatedSessions[i].startTime.isBefore(
            result.generatedSessions[i - 1].endTime,
          ),
          isFalse,
        );
      }
    });

    test('TC721 - Reuses remaining interval for next task', () {
      final result = generate(
        tasks: [
          createTask(id: 'task_1', duration: 120),
          createTask(id: 'task_2', duration: 60),
        ],
      );

      expect(result.totalScheduledMinutes, 180);
      expect(
        result.generatedSessions.last.startTime,
        DateTime(2026, 12, 9, 11),
      );
    });

    test('TC722 - Supports one-minute study allocation', () {
      final result = generate(tasks: [createTask(duration: 1)]);

      expect(result.totalScheduledMinutes, 1);
      expect(result.totalGeneratedSessions, 1);
    });

    test('TC723 - Preserves unused time after earlier deadline', () {
      final result = generate(
        tasks: [
          createTask(
            id: 'task_1',
            duration: 120,
            deadline: DateTime(2026, 12, 9, 10),
          ),
          createTask(id: 'task_2', duration: 120),
        ],
      );

      expect(result.totalScheduledMinutes, 180);
      expect(result.totalRemainingMinutes, 60);
      expect(result.generatedSessions.last.taskId, 'task_2');
      expect(
        result.generatedSessions.last.startTime,
        DateTime(2026, 12, 9, 10),
      );
    });
  });

  group('Result Accuracy and Data Integrity', () {
    test('TC724 - Returns accurate summary values', () {
      final result = generate(
        tasks: [
          createTask(id: 'task_1', duration: 120),
          createTask(id: 'task_2', duration: 120),
        ],
      );

      expect(result.totalScheduledTasks, 2);
      expect(result.totalFullyScheduledTasks, 1);
      expect(result.totalPartiallyScheduledTasks, 1);
      expect(result.totalUnscheduledTasks, 1);
      expect(result.totalScheduledMinutes, 180);
      expect(result.totalRemainingMinutes, 60);
    });

    test('TC725 - Preserves generated task information', () {
      final task = createTask();
      final result = generate(tasks: [task]);
      final session = result.generatedSessions.single;

      expect(session.taskId, task.id);
      expect(session.taskTitle, task.title);
      expect(session.subjectId, task.subjectId);
      expect(session.priorityScore, inInclusiveRange(0, 100));
    });

    test('TC726 - Returns correct generation timestamp', () {
      final result = generate();

      expect(result.generatedAt, now);
    });

    test('TC727 - Does not modify original task list', () {
      final tasks = [createTask(id: 'task_2'), createTask(id: 'task_1')];

      final original = List<AcademicTask>.of(tasks);

      generate(tasks: tasks);

      expect(tasks, orderedEquals(original));
      expect(tasks.every((task) => !task.isCompleted), isTrue);
    });

    test('TC728 - Does not modify existing sessions or preferences', () {
      final sessions = [createSession()];
      final preferences = createPreferences();

      final originalSessions = List<StudySession>.of(sessions);
      final originalDays = List<int>.of(preferences.availableDays);
      final originalSlots = List<StudyTimeSlot>.of(preferences.timeSlots);

      generate(sessions: sessions, preferences: preferences);

      expect(sessions, orderedEquals(originalSessions));
      expect(preferences.availableDays, orderedEquals(originalDays));
      expect(preferences.timeSlots, orderedEquals(originalSlots));
    });

    test('TC729 - Avoids duplicate allocation after plan is saved', () {
      final task = createTask();

      final firstResult = generate(tasks: [task]);

      final savedSessions = firstResult.generatedSessions
          .asMap()
          .entries
          .map(
            (entry) => createSession(
              id: 'saved_${entry.key}',
              taskId: entry.value.taskId,
              start: entry.value.startTime,
              end: entry.value.endTime,
            ),
          )
          .toList();

      final secondResult = generate(tasks: [task], sessions: savedSessions);

      expect(secondResult.generatedSessions, isEmpty);
      expect(secondResult.unscheduledTasks, isEmpty);
    });

    test('TC730 - Produces deterministic results for identical inputs', () {
      final tasks = [
        createTask(id: 'task_2', duration: 60),
        createTask(id: 'task_1', duration: 60),
      ];

      final first = generate(tasks: tasks);
      final second = generate(tasks: tasks);

      expect(first.totalGeneratedSessions, second.totalGeneratedSessions);

      expect(first.totalScheduledMinutes, second.totalScheduledMinutes);

      for (var i = 0; i < first.generatedSessions.length; i++) {
        expect(
          first.generatedSessions[i].taskId,
          second.generatedSessions[i].taskId,
        );

        expect(
          first.generatedSessions[i].startTime,
          second.generatedSessions[i].startTime,
        );

        expect(
          first.generatedSessions[i].endTime,
          second.generatedSessions[i].endTime,
        );

        expect(
          first.generatedSessions[i].priorityScore,
          second.generatedSessions[i].priorityScore,
        );
      }
    });
  });
}
