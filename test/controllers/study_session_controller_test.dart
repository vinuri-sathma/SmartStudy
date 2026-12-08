import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/controllers/study_session_controller.dart';
import 'package:smartstudy/models/academic_task.dart';

void main() {
  late AcademicTaskController taskController;
  late StudySessionController controller;
  late DateTime currentTime;
  late String taskId;
  late String secondTaskId;

  final now = DateTime(2026, 12, 8, 8);
  final studyDate = DateTime(2026, 12, 9);
  final nextDate = DateTime(2026, 12, 10);
  final startTime = DateTime(2026, 12, 9, 9);
  final endTime = DateTime(2026, 12, 9, 10, 30);

  setUp(() {
    currentTime = now;

    withClock(Clock(() => currentTime), () {
      taskController = AcademicTaskController();
      controller = StudySessionController(taskController);

      expect(
        taskController.addTask(
          title: 'Flutter Assignment',
          subjectId: 'subject_1',
          type: TaskType.assignment,
          description: 'Complete Flutter assignment',
          deadline: DateTime(2026, 12, 14, 23, 59),
          estimatedDuration: 180,
          importance: TaskImportance.high,
          difficulty: TaskDifficulty.hard,
        ),
        isTrue,
      );

      expect(
        taskController.addTask(
          title: 'Database Revision',
          subjectId: 'subject_2',
          type: TaskType.revision,
          description: 'Revise database concepts',
          deadline: DateTime(2026, 12, 13, 23, 59),
          estimatedDuration: 120,
          importance: TaskImportance.medium,
          difficulty: TaskDifficulty.medium,
        ),
        isTrue,
      );

      taskId = taskController.tasks.first.id;
      secondTaskId = taskController.tasks.last.id;
    });
  });

  tearDown(() {
    controller.dispose();
    taskController.dispose();
  });

  void fixedTest(String name, void Function() body) {
    test(name, () {
      withClock(Clock(() => currentTime), body);
    });
  }

  bool addTestSession({
    String? selectedTaskId,
    DateTime? date,
    DateTime? start,
    DateTime? end,
    String notes = 'Complete Flutter UI implementation.',
  }) {
    return controller.addSession(
      taskId: selectedTaskId ?? taskId,
      studyDate: date ?? studyDate,
      startTime: start ?? startTime,
      endTime: end ?? endTime,
      notes: notes,
    );
  }

  bool updateTestSession({
    required String id,
    String? selectedTaskId,
    DateTime? date,
    DateTime? start,
    DateTime? end,
    String notes = 'Updated study notes.',
  }) {
    return controller.updateSession(
      id: id,
      taskId: selectedTaskId ?? taskId,
      studyDate: date ?? studyDate,
      startTime: start ?? startTime,
      endTime: end ?? endTime,
      notes: notes,
    );
  }

  String? validateTestSession({
    String? selectedTaskId,
    DateTime? date,
    DateTime? start,
    DateTime? end,
    String? excludedSessionId,
  }) {
    return controller.validateSession(
      taskId: selectedTaskId ?? taskId,
      studyDate: date ?? studyDate,
      startTime: start ?? startTime,
      endTime: end ?? endTime,
      excludedSessionId: excludedSessionId,
    );
  }

  void addAdjacentSession() {
    expect(
      addTestSession(
        selectedTaskId: secondTaskId,
        start: DateTime(2026, 12, 9, 10, 30),
        end: DateTime(2026, 12, 9, 11, 30),
      ),
      isTrue,
    );
  }

  group('Study Session Controller Tests', () {
    fixedTest('TC343 - Initialize empty controller', () {
      expect(controller.sessions, isEmpty);
      expect(controller.selectedDateSessions, isEmpty);
      expect(controller.totalSessions, 0);
      expect(controller.pendingSessions, 0);
      expect(controller.completedSessions, 0);
      expect(controller.selectedDateTotalSessions, 0);
      expect(controller.selectedDatePendingSessions, 0);
      expect(controller.selectedDateCompletedSessions, 0);
      expect(controller.selectedDateTotalDuration, 0);
      expect(controller.selectedDate, now);
    });

    fixedTest('TC344 - Add valid study session', () {
      expect(addTestSession(), isTrue);
      expect(controller.totalSessions, 1);

      final session = controller.sessions.first;

      expect(session.taskId, taskId);
      expect(session.studyDate, studyDate);
      expect(session.startTime, startTime);
      expect(session.endTime, endTime);
      expect(session.notes, 'Complete Flutter UI implementation.');
      expect(session.durationInMinutes, 90);
      expect(session.isCompleted, isFalse);
      expect(session.createdAt, now);
      expect(session.updatedAt, now);
    });

    fixedTest('TC345 - Trim session notes before saving', () {
      expect(addTestSession(notes: '  Review Flutter widgets.  '), isTrue);

      expect(controller.sessions.first.notes, 'Review Flutter widgets.');
    });

    fixedTest('TC346 - Allow empty session notes', () {
      expect(addTestSession(notes: ''), isTrue);
      expect(controller.sessions.first.notes, isEmpty);
    });

    fixedTest('TC347 - Normalize study date before saving', () {
      expect(addTestSession(date: DateTime(2026, 12, 9, 15, 30)), isTrue);

      expect(controller.sessions.first.studyDate, studyDate);
    });

    fixedTest('TC348 - Generate unique session IDs', () {
      expect(addTestSession(), isTrue);
      addAdjacentSession();

      expect(controller.totalSessions, 2);

      expect(controller.sessions.first.id, isNot(controller.sessions.last.id));
    });

    fixedTest('TC349 - Retrieve session by ID', () {
      expect(addTestSession(), isTrue);

      final session = controller.sessions.first;

      expect(controller.getSessionById(session.id), session);
    });

    fixedTest('TC350 - Return null for unknown session ID', () {
      expect(controller.getSessionById('invalid_id'), isNull);
    });

    fixedTest('TC351 - Reject invalid academic task', () {
      expect(
        validateTestSession(selectedTaskId: 'invalid_task'),
        'Please select a valid academic task.',
      );

      expect(addTestSession(selectedTaskId: 'invalid_task'), isFalse);

      expect(controller.totalSessions, 0);
    });

    fixedTest('TC352 - Reject new session for completed task', () {
      expect(taskController.toggleTaskCompletion(taskId), isTrue);

      expect(
        validateTestSession(),
        'Cannot schedule a session for a completed task.',
      );

      expect(addTestSession(), isFalse);
      expect(controller.totalSessions, 0);
    });

    fixedTest('TC353 - Reject mismatched start date', () {
      final invalidStart = DateTime(2026, 12, 10, 9);

      expect(
        validateTestSession(start: invalidStart),
        'Start and end times must match the study date.',
      );

      expect(addTestSession(start: invalidStart), isFalse);
      expect(controller.totalSessions, 0);
    });

    fixedTest('TC354 - Reject mismatched end date', () {
      final invalidEnd = DateTime(2026, 12, 10, 10);

      expect(
        validateTestSession(end: invalidEnd),
        'Start and end times must match the study date.',
      );

      expect(addTestSession(end: invalidEnd), isFalse);
      expect(controller.totalSessions, 0);
    });

    fixedTest('TC355 - Reject end time before start time', () {
      final invalidEnd = DateTime(2026, 12, 9, 8);

      expect(
        validateTestSession(end: invalidEnd),
        'End time must be after start time.',
      );

      expect(addTestSession(end: invalidEnd), isFalse);
      expect(controller.totalSessions, 0);
    });

    fixedTest('TC356 - Reject equal start and end times', () {
      expect(
        validateTestSession(end: startTime),
        'End time must be after start time.',
      );

      expect(addTestSession(end: startTime), isFalse);
      expect(controller.totalSessions, 0);
    });

    fixedTest('TC357 - Reject study session starting in the past', () {
      final pastDate = DateTime(2026, 12, 7);
      final pastStart = DateTime(2026, 12, 7, 9);
      final pastEnd = DateTime(2026, 12, 7, 10);

      expect(
        validateTestSession(date: pastDate, start: pastStart, end: pastEnd),
        'Study session must start in the future.',
      );

      expect(
        addTestSession(date: pastDate, start: pastStart, end: pastEnd),
        isFalse,
      );

      expect(controller.totalSessions, 0);
    });

    fixedTest('TC358 - Reject session starting at current time', () {
      expect(
        validateTestSession(
          date: now,
          start: now,
          end: now.add(const Duration(hours: 1)),
        ),
        'Study session must start in the future.',
      );

      expect(
        addTestSession(
          date: now,
          start: now,
          end: now.add(const Duration(hours: 1)),
        ),
        isFalse,
      );

      expect(controller.totalSessions, 0);
    });

    fixedTest('TC359 - Reject identical overlapping session', () {
      expect(addTestSession(), isTrue);

      expect(
        validateTestSession(selectedTaskId: secondTaskId),
        'This study session overlaps with another session.',
      );

      expect(addTestSession(selectedTaskId: secondTaskId), isFalse);

      expect(controller.totalSessions, 1);
    });

    fixedTest('TC360 - Reject partial overlap at session start', () {
      expect(addTestSession(), isTrue);

      final overlapStart = DateTime(2026, 12, 9, 8, 30);
      final overlapEnd = DateTime(2026, 12, 9, 9, 30);

      expect(
        validateTestSession(start: overlapStart, end: overlapEnd),
        'This study session overlaps with another session.',
      );

      expect(addTestSession(start: overlapStart, end: overlapEnd), isFalse);

      expect(controller.totalSessions, 1);
    });

    fixedTest('TC361 - Reject partial overlap at session end', () {
      expect(addTestSession(), isTrue);

      final overlapStart = DateTime(2026, 12, 9, 10);
      final overlapEnd = DateTime(2026, 12, 9, 11);

      expect(
        validateTestSession(start: overlapStart, end: overlapEnd),
        'This study session overlaps with another session.',
      );

      expect(addTestSession(start: overlapStart, end: overlapEnd), isFalse);

      expect(controller.totalSessions, 1);
    });

    fixedTest('TC362 - Reject fully contained overlapping session', () {
      expect(addTestSession(), isTrue);

      final overlapStart = DateTime(2026, 12, 9, 9, 15);
      final overlapEnd = DateTime(2026, 12, 9, 10);

      expect(
        validateTestSession(start: overlapStart, end: overlapEnd),
        'This study session overlaps with another session.',
      );

      expect(addTestSession(start: overlapStart, end: overlapEnd), isFalse);

      expect(controller.totalSessions, 1);
    });

    fixedTest('TC363 - Reject fully covering overlapping session', () {
      expect(addTestSession(), isTrue);

      final overlapStart = DateTime(2026, 12, 9, 8);
      final overlapEnd = DateTime(2026, 12, 9, 11);

      expect(
        validateTestSession(start: overlapStart, end: overlapEnd),
        'This study session overlaps with another session.',
      );

      expect(addTestSession(start: overlapStart, end: overlapEnd), isFalse);

      expect(controller.totalSessions, 1);
    });

    fixedTest('TC364 - Allow adjacent study sessions', () {
      expect(addTestSession(), isTrue);

      addAdjacentSession();

      expect(
        addTestSession(
          start: DateTime(2026, 12, 9, 8),
          end: DateTime(2026, 12, 9, 9),
        ),
        isTrue,
      );

      expect(controller.totalSessions, 3);
    });

    fixedTest('TC365 - Allow identical time ranges on different dates', () {
      expect(addTestSession(), isTrue);

      expect(
        addTestSession(
          date: nextDate,
          start: DateTime(2026, 12, 10, 9),
          end: DateTime(2026, 12, 10, 10, 30),
        ),
        isTrue,
      );

      expect(controller.totalSessions, 2);
    });

    fixedTest('TC366 - Update existing study session', () {
      expect(addTestSession(), isTrue);

      final original = controller.sessions.first;

      currentTime = now.add(const Duration(minutes: 10));

      expect(
        updateTestSession(
          id: original.id,
          selectedTaskId: secondTaskId,
          date: nextDate,
          start: DateTime(2026, 12, 10, 14),
          end: DateTime(2026, 12, 10, 15),
          notes: '  Review SQL queries.  ',
        ),
        isTrue,
      );

      final updated = controller.getSessionById(original.id)!;

      expect(updated.id, original.id);
      expect(updated.taskId, secondTaskId);
      expect(updated.studyDate, nextDate);
      expect(updated.startTime, DateTime(2026, 12, 10, 14));
      expect(updated.endTime, DateTime(2026, 12, 10, 15));
      expect(updated.notes, 'Review SQL queries.');
      expect(updated.durationInMinutes, 60);
      expect(updated.createdAt, original.createdAt);
      expect(updated.updatedAt, currentTime);
      expect(controller.totalSessions, 1);
    });

    fixedTest('TC367 - Preserve completion status during update', () {
      expect(addTestSession(), isTrue);

      final id = controller.sessions.first.id;

      expect(controller.toggleSessionCompletion(id), isTrue);
      expect(updateTestSession(id: id), isTrue);

      expect(controller.getSessionById(id)!.isCompleted, isTrue);
      expect(controller.completedSessions, 1);
      expect(controller.pendingSessions, 0);
    });

    fixedTest('TC368 - Reject update for unknown session ID', () {
      expect(updateTestSession(id: 'invalid_id'), isFalse);
      expect(controller.totalSessions, 0);
    });

    fixedTest('TC369 - Exclude current session from overlap validation', () {
      expect(addTestSession(), isTrue);

      final id = controller.sessions.first.id;

      expect(
        controller.hasOverlappingSession(
          startTime: startTime,
          endTime: endTime,
        ),
        isTrue,
      );

      expect(
        controller.hasOverlappingSession(
          startTime: startTime,
          endTime: endTime,
          excludedSessionId: id,
        ),
        isFalse,
      );

      expect(updateTestSession(id: id), isTrue);
      expect(controller.totalSessions, 1);
    });

    fixedTest('TC370 - Reject overlapping update and preserve original', () {
      expect(addTestSession(), isTrue);
      addAdjacentSession();

      final original = controller.sessions.first;

      expect(
        updateTestSession(id: original.id, end: DateTime(2026, 12, 9, 11)),
        isFalse,
      );

      expect(controller.getSessionById(original.id), original);
      expect(controller.totalSessions, 2);
    });

    fixedTest('TC371 - Allow notes update for historical session', () {
      expect(addTestSession(), isTrue);

      final id = controller.sessions.first.id;

      currentTime = DateTime(2026, 12, 10, 8);

      expect(
        updateTestSession(id: id, notes: 'Historical session notes.'),
        isTrue,
      );

      expect(controller.getSessionById(id)!.notes, 'Historical session notes.');

      expect(
        updateTestSession(id: id, end: DateTime(2026, 12, 9, 11)),
        isFalse,
      );
    });

    fixedTest('TC372 - Reject reassignment to completed task', () {
      expect(addTestSession(), isTrue);

      final original = controller.sessions.first;

      expect(taskController.toggleTaskCompletion(secondTaskId), isTrue);

      expect(
        updateTestSession(id: original.id, selectedTaskId: secondTaskId),
        isFalse,
      );

      expect(controller.getSessionById(original.id), original);
    });

    fixedTest('TC373 - Delete existing study session', () {
      expect(addTestSession(), isTrue);
      addAdjacentSession();

      final id = controller.sessions.first.id;

      expect(controller.deleteSession(id), isTrue);
      expect(controller.getSessionById(id), isNull);
      expect(controller.totalSessions, 1);
      expect(controller.sessions.first.taskId, secondTaskId);
      expect(taskController.totalTasks, 2);
    });

    fixedTest('TC374 - Reject deletion of unknown session', () {
      expect(addTestSession(), isTrue);

      expect(controller.deleteSession('invalid_id'), isFalse);
      expect(controller.totalSessions, 1);
    });

    fixedTest('TC375 - Mark session completed and restore pending', () {
      expect(addTestSession(), isTrue);

      final id = controller.sessions.first.id;

      currentTime = now.add(const Duration(minutes: 5));

      expect(controller.toggleSessionCompletion(id), isTrue);
      expect(controller.getSessionById(id)!.isCompleted, isTrue);
      expect(controller.getSessionById(id)!.updatedAt, currentTime);
      expect(controller.completedSessions, 1);
      expect(controller.pendingSessions, 0);

      expect(taskController.getTaskById(taskId)!.isCompleted, isFalse);

      currentTime = now.add(const Duration(minutes: 10));

      expect(controller.toggleSessionCompletion(id), isTrue);
      expect(controller.getSessionById(id)!.isCompleted, isFalse);
      expect(controller.getSessionById(id)!.updatedAt, currentTime);
      expect(controller.completedSessions, 0);
      expect(controller.pendingSessions, 1);
    });

    fixedTest('TC376 - Reject completion toggle for unknown session', () {
      expect(controller.toggleSessionCompletion('invalid_id'), isFalse);

      expect(controller.totalSessions, 0);
    });

    fixedTest('TC377 - Navigate previous next and current dates', () {
      controller.setSelectedDate(studyDate);

      expect(controller.selectedDate, studyDate);

      controller.selectPreviousDate();

      expect(controller.selectedDate, DateTime(2026, 12, 8));

      controller.selectNextDate();

      expect(controller.selectedDate, studyDate);

      controller.selectNextDate();

      expect(controller.selectedDate, nextDate);

      controller.selectToday();

      expect(controller.selectedDate, DateTime(2026, 12, 8));
    });

    fixedTest('TC378 - Filter and sort sessions by selected date', () {
      addAdjacentSession();
      expect(addTestSession(), isTrue);

      expect(
        addTestSession(
          date: nextDate,
          start: DateTime(2026, 12, 10, 9),
          end: DateTime(2026, 12, 10, 10),
        ),
        isTrue,
      );

      controller.setSelectedDate(studyDate);

      expect(controller.selectedDateSessions.length, 2);

      expect(
        controller.selectedDateSessions
            .map((session) => session.startTime)
            .toList(),
        [startTime, DateTime(2026, 12, 9, 10, 30)],
      );

      controller.setSelectedDate(nextDate);

      expect(controller.selectedDateSessions.length, 1);
      expect(controller.totalSessions, 3);

      controller.setSelectedDate(DateTime(2026, 12, 11));

      expect(controller.selectedDateSessions, isEmpty);
    });

    fixedTest('TC379 - Calculate overall and selected date summaries', () {
      expect(addTestSession(), isTrue);
      addAdjacentSession();

      expect(
        addTestSession(
          date: nextDate,
          start: DateTime(2026, 12, 10, 9),
          end: DateTime(2026, 12, 10, 10),
        ),
        isTrue,
      );

      expect(
        controller.toggleSessionCompletion(controller.sessions.first.id),
        isTrue,
      );

      controller.setSelectedDate(studyDate);

      expect(controller.totalSessions, 3);
      expect(controller.pendingSessions, 2);
      expect(controller.completedSessions, 1);

      expect(controller.selectedDateTotalSessions, 2);
      expect(controller.selectedDatePendingSessions, 1);
      expect(controller.selectedDateCompletedSessions, 1);
      expect(controller.selectedDateTotalDuration, 150);

      controller.setSelectedDate(nextDate);

      expect(controller.selectedDateTotalSessions, 1);
      expect(controller.selectedDatePendingSessions, 1);
      expect(controller.selectedDateCompletedSessions, 0);
      expect(controller.selectedDateTotalDuration, 60);

      controller.setSelectedDate(DateTime(2026, 12, 11));

      expect(controller.selectedDateTotalDuration, 0);
      expect(controller.totalSessions, 3);
    });

    fixedTest('TC380 - Count and identify sessions linked to tasks', () {
      expect(addTestSession(), isTrue);
      addAdjacentSession();

      expect(
        addTestSession(
          start: DateTime(2026, 12, 9, 14),
          end: DateTime(2026, 12, 9, 15),
        ),
        isTrue,
      );

      expect(controller.countSessionsByTask(taskId), 2);
      expect(controller.countSessionsByTask(secondTaskId), 1);
      expect(controller.countSessionsByTask('invalid_task'), 0);

      expect(controller.hasSessionsForTask(taskId), isTrue);
      expect(controller.hasSessionsForTask('invalid_task'), isFalse);

      final linkedIds = controller.sessions
          .where((session) => session.taskId == taskId)
          .map((session) => session.id)
          .toList();

      expect(controller.toggleSessionCompletion(linkedIds.first), isTrue);
      expect(controller.countSessionsByTask(taskId), 2);

      expect(controller.deleteSession(linkedIds.first), isTrue);
      expect(controller.hasSessionsForTask(taskId), isTrue);

      expect(controller.deleteSession(linkedIds.last), isTrue);
      expect(controller.hasSessionsForTask(taskId), isFalse);
      expect(controller.countSessionsByTask(taskId), 0);
    });

    fixedTest('TC381 - Notify listeners only after successful changes', () {
      int notificationCount = 0;

      controller.addListener(() {
        notificationCount++;
      });

      expect(addTestSession(), isTrue);
      expect(notificationCount, 1);

      final id = controller.sessions.first.id;

      expect(updateTestSession(id: id), isTrue);
      expect(notificationCount, 2);

      expect(controller.toggleSessionCompletion(id), isTrue);
      expect(notificationCount, 3);

      controller.setSelectedDate(studyDate);
      expect(notificationCount, 4);

      controller.setSelectedDate(studyDate);
      expect(notificationCount, 4);

      expect(controller.deleteSession(id), isTrue);
      expect(notificationCount, 5);

      expect(addTestSession(selectedTaskId: 'invalid_task'), isFalse);
      expect(updateTestSession(id: 'invalid_id'), isFalse);
      expect(controller.deleteSession('invalid_id'), isFalse);
      expect(controller.toggleSessionCompletion('invalid_id'), isFalse);

      expect(notificationCount, 5);
    });

    fixedTest('TC382 - Prevent external modification of session lists', () {
      expect(addTestSession(), isTrue);

      controller.setSelectedDate(studyDate);

      expect(() => controller.sessions.clear(), throwsUnsupportedError);

      expect(
        () => controller.selectedDateSessions.clear(),
        throwsUnsupportedError,
      );

      expect(controller.totalSessions, 1);
      expect(controller.selectedDateTotalSessions, 1);
    });
  });
}
