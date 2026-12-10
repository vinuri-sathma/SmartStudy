import 'package:clock/clock.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/controllers/study_session_controller.dart';
import 'package:smartstudy/models/academic_task.dart';
import 'package:smartstudy/models/generated_study_session.dart';
import 'package:smartstudy/models/study_session.dart';
import 'package:smartstudy/services/study_session_service.dart';

final fixedNow = DateTime(2026, 12, 10, 8);

StudySession createSession({
  String id = 'session_1',
  String taskId = 'task_1',
  int hour = 10,
  String notes = 'Revision',
  bool isCompleted = false,
}) {
  return StudySession(
    id: id,
    taskId: taskId,
    studyDate: DateTime(2026, 12, 11),
    startTime: DateTime(2026, 12, 11, hour),
    endTime: DateTime(2026, 12, 11, hour + 1),
    notes: notes,
    isCompleted: isCompleted,
    createdAt: fixedNow,
    updatedAt: fixedNow,
  );
}

Future<void> waitUntil(bool Function() condition) async {
  for (var attempt = 0; attempt < 200; attempt++) {
    if (condition()) {
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 10));
  }

  fail('Expected database state was not reached.');
}

class FailingStudySessionService extends StudySessionService {
  FailingStudySessionService({required super.userId, required super.firestore});

  @override
  Future<void> addSession(StudySession session) async {
    throw FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
    );
  }
}

void main() {
  late FakeFirebaseFirestore firestore;
  late StudySessionService service;

  setUp(() {
    firestore = FakeFirebaseFirestore();

    service = StudySessionService(userId: 'test_user_1', firestore: firestore);
  });

  group('StudySession model', () {
    test('Serializes all Firestore fields correctly', () {
      final session = createSession();
      final data = session.toFirestore();

      expect(data.length, 8);
      expect(data['taskId'], 'task_1');
      expect(data['notes'], 'Revision');
      expect(data['isCompleted'], false);
      expect(data['studyDate'], isA<Timestamp>());
      expect(data['startTime'], isA<Timestamp>());
      expect(data['endTime'], isA<Timestamp>());
      expect(data['createdAt'], isA<Timestamp>());
      expect(data['updatedAt'], isA<Timestamp>());
      expect(data.containsKey('id'), false);
    });

    test('Restores a study session from Firestore', () {
      final original = createSession();

      final restored = StudySession.fromFirestore(
        original.id,
        original.toFirestore(),
      );

      expect(restored.id, original.id);
      expect(restored.taskId, original.taskId);
      expect(restored.notes, original.notes);
      expect(restored.isCompleted, original.isCompleted);

      expect(restored.startTime.isAtSameMomentAs(original.startTime), true);

      expect(restored.endTime.isAtSameMomentAs(original.endTime), true);

      expect(restored.durationInMinutes, 60);
    });

    test('Restores completed session status', () {
      final original = createSession(isCompleted: true);

      final restored = StudySession.fromFirestore(
        original.id,
        original.toFirestore(),
      );

      expect(restored.isCompleted, true);
      expect(restored.statusLabel, 'Completed');
    });
  });

  group('StudySession service', () {
    test('Rejects an empty user ID', () {
      expect(
        () => StudySessionService(userId: '', firestore: firestore),
        throwsArgumentError,
      );
    });

    test('Rejects an invalid user ID', () {
      expect(
        () => StudySessionService(userId: 'user/invalid', firestore: firestore),
        throwsArgumentError,
      );
    });

    test('Generates unique session IDs', () {
      final ids = List.generate(20, (_) => service.generateSessionId());

      expect(ids.toSet().length, 20);
      expect(ids.every((id) => id.isNotEmpty), true);
    });

    test('Creates and retrieves a study session', () async {
      await service.addSession(createSession());

      final result = await service.getSessionById('session_1');

      expect(result, isNotNull);
      expect(result!.notes, 'Revision');
      expect(result.durationInMinutes, 60);
    });

    test('Stores sessions in the correct user collection', () async {
      await service.addSession(createSession());

      final document = await firestore
          .collection('users')
          .doc('test_user_1')
          .collection('studySessions')
          .doc('session_1')
          .get();

      expect(document.exists, true);
      expect(document.data()!['taskId'], 'task_1');
    });

    test('Returns null for a missing session', () async {
      expect(await service.getSessionById('missing_session'), isNull);
    });

    test('Updates session details', () async {
      final original = createSession();

      await service.addSession(original);

      await service.updateSession(original.copyWith(notes: 'Updated revision'));

      final result = await service.getSessionById(original.id);

      expect(result!.notes, 'Updated revision');
    });

    test('Updates completion status independently', () async {
      await service.addSession(createSession());

      await service.updateSessionCompletion(
        id: 'session_1',
        isCompleted: true,
        updatedAt: fixedNow.add(const Duration(minutes: 5)),
      );

      final result = await service.getSessionById('session_1');

      expect(result!.isCompleted, true);
      expect(result.notes, 'Revision');
    });

    test('Detail updates preserve completion status', () async {
      final original = createSession();

      await service.addSession(original);

      await service.updateSessionCompletion(
        id: original.id,
        isCompleted: true,
        updatedAt: fixedNow,
      );

      await service.updateSession(original.copyWith(notes: 'New notes'));

      final result = await service.getSessionById(original.id);

      expect(result!.isCompleted, true);
      expect(result.notes, 'New notes');
    });

    test('Deletes a study session', () async {
      await service.addSession(createSession());

      await service.deleteSession('session_1');

      expect(await service.getSessionById('session_1'), isNull);
    });

    test('Streams sessions in start time order', () async {
      await service.addSession(createSession(id: 'later', hour: 14));

      await service.addSession(createSession(id: 'earlier', hour: 9));

      final sessions = await service.watchSessions().first;

      expect(sessions.length, 2);
      expect(sessions.first.id, 'earlier');
      expect(sessions.last.id, 'later');
    });

    test('Separates records by user collection', () async {
      final secondService = StudySessionService(
        userId: 'test_user_2',
        firestore: firestore,
      );

      await service.addSession(createSession());

      expect(await secondService.getSessionById('session_1'), isNull);

      await secondService.addSession(
        createSession(notes: 'Second user session'),
      );

      final first = await service.getSessionById('session_1');

      final second = await secondService.getSessionById('session_1');

      expect(first!.notes, 'Revision');
      expect(second!.notes, 'Second user session');
    });

    test('Saves generated sessions using a batch', () async {
      await service.addGeneratedSessions([
        createSession(id: 'generated_1', hour: 9),
        createSession(id: 'generated_2', hour: 11),
        createSession(id: 'generated_3', hour: 14),
      ]);

      final sessions = await service.watchSessions().first;

      expect(sessions.length, 3);
    });

    test('Rejects an empty batch', () async {
      await expectLater(service.addGeneratedSessions([]), throwsArgumentError);
    });

    test('Rejects duplicate session IDs in a batch', () async {
      await expectLater(
        service.addGeneratedSessions([createSession(), createSession()]),
        throwsArgumentError,
      );

      expect(await service.watchSessions().first, isEmpty);
    });

    test('Rejects a batch exceeding the configured limit', () async {
      final sessions = List.generate(
        StudySessionService.maxBatchSize + 1,
        (index) => createSession(id: 'session_$index'),
      );

      await expectLater(
        service.addGeneratedSessions(sessions),
        throwsArgumentError,
      );

      expect(await service.watchSessions().first, isEmpty);
    });
  });

  group('StudySession controller backend integration', () {
    late AcademicTaskController taskController;
    late StudySessionController controller;
    late AcademicTask task;

    setUp(() async {
      taskController = AcademicTaskController();

      final added = withClock(
        Clock.fixed(fixedNow),
        () => taskController.addTask(
          title: 'Mobile Application Coursework',
          subjectId: 'subject_1',
          type: TaskType.coursework,
          description: 'Complete coursework',
          deadline: DateTime(2026, 12, 15, 18),
          estimatedDuration: 240,
          importance: TaskImportance.high,
          difficulty: TaskDifficulty.medium,
        ),
      );

      expect(added, true);

      task = taskController.tasks.first;

      controller = StudySessionController(taskController, service: service);

      await waitUntil(
        () => controller.hasReceivedSnapshot && !controller.isLoading,
      );
    });

    tearDown(() {
      controller.dispose();
      taskController.dispose();
    });

    bool addSession({int startHour = 10, int endHour = 11, String? taskId}) {
      return withClock(
        Clock.fixed(fixedNow),
        () => controller.addSession(
          taskId: taskId ?? task.id,
          studyDate: DateTime(2026, 12, 11),
          startTime: DateTime(2026, 12, 11, startHour),
          endTime: DateTime(2026, 12, 11, endHour),
          notes: '  Study notes  ',
        ),
      );
    }

    test('Initializes backend connection', () {
      expect(controller.isBackendConnected, true);
      expect(controller.hasReceivedSnapshot, true);
      expect(controller.isLoading, false);
      expect(controller.hasError, false);
      expect(controller.canModifySessions, true);
    });

    test('Receives externally created session data', () async {
      await service.addSession(createSession(taskId: task.id));

      await waitUntil(() => controller.totalSessions == 1);

      expect(controller.sessions.first.taskId, task.id);
    });

    test('Creates a session and receives the database snapshot', () async {
      expect(addSession(), true);

      await waitUntil(
        () => controller.totalSessions == 1 && !controller.hasPendingWrites,
      );

      final session = controller.sessions.first;

      expect(session.notes, 'Study notes');
      expect(session.taskId, task.id);

      final stored = await service.getSessionById(session.id);

      expect(stored, isNotNull);
    });

    test('Rejects an invalid academic task', () {
      expect(addSession(taskId: 'invalid_task'), false);
      expect(controller.totalSessions, 0);
    });

    test('Rejects invalid start and end times', () {
      expect(addSession(startHour: 12, endHour: 11), false);

      expect(controller.totalSessions, 0);
    });

    test('Rejects overlapping study sessions', () async {
      expect(addSession(), true);

      await waitUntil(
        () => controller.totalSessions == 1 && !controller.hasPendingWrites,
      );

      expect(addSession(), false);
      expect(controller.totalSessions, 1);
    });

    test('Allows adjacent study sessions', () async {
      expect(addSession(), true);

      await waitUntil(
        () => controller.totalSessions == 1 && !controller.hasPendingWrites,
      );

      expect(addSession(startHour: 11, endHour: 12), true);

      await waitUntil(
        () => controller.totalSessions == 2 && !controller.hasPendingWrites,
      );
    });

    test('Updates an existing session', () async {
      expect(addSession(), true);

      await waitUntil(
        () => controller.totalSessions == 1 && !controller.hasPendingWrites,
      );

      final session = controller.sessions.first;

      final success = withClock(
        Clock.fixed(fixedNow),
        () => controller.updateSession(
          id: session.id,
          taskId: task.id,
          studyDate: session.studyDate,
          startTime: session.startTime,
          endTime: session.endTime,
          notes: 'Updated study notes',
        ),
      );

      expect(success, true);

      await waitUntil(
        () =>
            controller.getSessionById(session.id)?.notes ==
                'Updated study notes' &&
            !controller.hasPendingWrites,
      );
    });

    test('Toggles completion status', () async {
      expect(addSession(), true);

      await waitUntil(
        () => controller.totalSessions == 1 && !controller.hasPendingWrites,
      );

      final id = controller.sessions.first.id;

      expect(controller.toggleSessionCompletion(id), true);

      await waitUntil(
        () => controller.completedSessions == 1 && !controller.hasPendingWrites,
      );

      expect(controller.pendingSessions, 0);

      expect(controller.toggleSessionCompletion(id), true);

      await waitUntil(
        () => controller.pendingSessions == 1 && !controller.hasPendingWrites,
      );

      expect(controller.completedSessions, 0);
    });

    test('Deletes a session from the database', () async {
      expect(addSession(), true);

      await waitUntil(
        () => controller.totalSessions == 1 && !controller.hasPendingWrites,
      );

      final id = controller.sessions.first.id;

      expect(controller.deleteSession(id), true);

      await waitUntil(
        () => controller.totalSessions == 0 && !controller.hasPendingWrites,
      );

      expect(await service.getSessionById(id), isNull);
    });

    test('Identifies sessions linked to an academic task', () async {
      expect(addSession(), true);

      await waitUntil(() => controller.totalSessions == 1);

      expect(controller.hasSessionsForTask(task.id), true);
      expect(controller.countSessionsByTask(task.id), 1);
      expect(controller.hasSessionsForTask('unknown'), false);
    });

    test('Saves generated study sessions', () async {
      final generatedSessions = [
        GeneratedStudySession(
          taskId: task.id,
          taskTitle: task.title,
          subjectId: task.subjectId,
          studyDate: DateTime(2026, 12, 11),
          startTime: DateTime(2026, 12, 11, 9),
          endTime: DateTime(2026, 12, 11, 10),
          priorityScore: 90,
        ),
        GeneratedStudySession(
          taskId: task.id,
          taskTitle: task.title,
          subjectId: task.subjectId,
          studyDate: DateTime(2026, 12, 11),
          startTime: DateTime(2026, 12, 11, 11),
          endTime: DateTime(2026, 12, 11, 12),
          priorityScore: 90,
        ),
      ];

      final success = withClock(
        Clock.fixed(fixedNow),
        () => controller.addGeneratedSessions(generatedSessions),
      );

      expect(success, true);

      await waitUntil(
        () => controller.totalSessions == 2 && !controller.hasPendingWrites,
      );

      expect(
        controller.sessions.every(
          (session) => session.notes == 'Generated by Smart Study Planner',
        ),
        true,
      );

      final stored = await service.watchSessions().first;

      expect(stored.length, 2);

      final duplicate = withClock(
        Clock.fixed(fixedNow),
        () => controller.addGeneratedSessions(generatedSessions),
      );

      expect(duplicate, false);
      expect(controller.totalSessions, 2);
    });

    test('Rejects an empty generated plan', () {
      expect(controller.addGeneratedSessions([]), false);
    });

    test('Reloads persisted sessions in a new controller', () async {
      expect(addSession(), true);

      await waitUntil(
        () => controller.totalSessions == 1 && !controller.hasPendingWrites,
      );

      final newController = StudySessionController(
        taskController,
        service: service,
      );

      addTearDown(newController.dispose);

      await waitUntil(
        () => newController.hasReceivedSnapshot && !newController.isLoading,
      );

      expect(newController.totalSessions, 1);
    });

    test('Handles database write failures', () async {
      final failingService = FailingStudySessionService(
        userId: 'test_user_1',
        firestore: firestore,
      );

      final failingController = StudySessionController(
        taskController,
        service: failingService,
      );

      addTearDown(failingController.dispose);

      await waitUntil(
        () =>
            failingController.hasReceivedSnapshot &&
            !failingController.isLoading,
      );

      final accepted = withClock(
        Clock.fixed(fixedNow),
        () => failingController.addSession(
          taskId: task.id,
          studyDate: DateTime(2026, 12, 11),
          startTime: DateTime(2026, 12, 11, 10),
          endTime: DateTime(2026, 12, 11, 11),
          notes: 'Failed session',
        ),
      );

      expect(accepted, true);

      await waitUntil(
        () => failingController.hasError && !failingController.hasPendingWrites,
      );

      expect(
        failingController.errorMessage,
        'You do not have permission to access study session data.',
      );

      expect(failingController.totalSessions, 0);

      await failingController.retryLoading();

      await waitUntil(
        () => !failingController.isLoading && !failingController.hasError,
      );

      expect(failingController.canModifySessions, true);
    });
  });
}
