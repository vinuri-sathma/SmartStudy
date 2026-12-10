import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/models/academic_task.dart';
import 'package:smartstudy/services/academic_task_service.dart';

AcademicTask createTask({
  String id = 'task_1',
  String title = 'Mobile Application Coursework',
  String subjectId = 'subject_1',
  bool isCompleted = false,
  DateTime? createdAt,
}) {
  final now = DateTime.now();

  return AcademicTask(
    id: id,
    title: title,
    subjectId: subjectId,
    type: TaskType.coursework,
    description: 'Complete the mobile application',
    deadline: now.add(const Duration(days: 2)),
    estimatedDuration: 120,
    importance: TaskImportance.high,
    difficulty: TaskDifficulty.medium,
    isCompleted: isCompleted,
    createdAt: createdAt ?? now,
    updatedAt: now,
  );
}

Future<void> waitUntil(bool Function() condition) async {
  for (var attempt = 0; attempt < 200; attempt++) {
    if (condition()) {
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 10));
  }

  fail('The expected database state was not reached.');
}

bool addControllerTask(
  AcademicTaskController controller, {
  String title = 'Test Academic Task',
  String subjectId = 'subject_1',
  int duration = 120,
  DateTime? deadline,
}) {
  return controller.addTask(
    title: title,
    subjectId: subjectId,
    type: TaskType.assignment,
    description: 'Test description',
    deadline: deadline ?? DateTime.now().add(const Duration(days: 2)),
    estimatedDuration: duration,
    importance: TaskImportance.high,
    difficulty: TaskDifficulty.medium,
  );
}

class FailingAcademicTaskService extends AcademicTaskService {
  bool failWrites = false;
  bool failReads = false;

  FailingAcademicTaskService({required FirebaseFirestore firestore})
    : super(userId: 'test_user', firestore: firestore);

  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> watchTaskSnapshots() {
    if (failReads) {
      return Stream.error(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );
    }

    return super.watchTaskSnapshots();
  }

  @override
  Future<void> addTask(AcademicTask task) async {
    if (failWrites) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
    }

    await super.addTask(task);
  }
}

void main() {
  group('Academic Task Firestore Model', () {
    test('Serializes task title and subject ID', () {
      final task = createTask();
      final data = task.toFirestore();

      expect(data['title'], task.title);
      expect(data['subjectId'], task.subjectId);
    });

    test('Serializes enum values as strings', () {
      final data = createTask().toFirestore();

      expect(data['type'], 'coursework');
      expect(data['importance'], 'high');
      expect(data['difficulty'], 'medium');
    });

    test('Serializes dates as Firestore timestamps', () {
      final data = createTask().toFirestore();

      expect(data['deadline'], isA<Timestamp>());
      expect(data['createdAt'], isA<Timestamp>());
      expect(data['updatedAt'], isA<Timestamp>());
    });

    test('Serializes task duration and completion status', () {
      final data = createTask(isCompleted: true).toFirestore();

      expect(data['estimatedDuration'], 120);
      expect(data['isCompleted'], isTrue);
    });

    test('Does not duplicate document ID in stored fields', () {
      final data = createTask().toFirestore();

      expect(data.containsKey('id'), isFalse);
    });

    test('Restores all task fields from Firestore', () {
      final original = createTask(isCompleted: true);

      final restored = AcademicTask.fromFirestore(
        original.id,
        original.toFirestore(),
      );

      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.subjectId, original.subjectId);
      expect(restored.type, original.type);
      expect(restored.description, original.description);
      expect(restored.deadline.isAtSameMomentAs(original.deadline), isTrue);
      expect(restored.estimatedDuration, original.estimatedDuration);
      expect(restored.importance, original.importance);
      expect(restored.difficulty, original.difficulty);
      expect(restored.isCompleted, original.isCompleted);
      expect(restored.createdAt.isAtSameMomentAs(original.createdAt), isTrue);
      expect(restored.updatedAt.isAtSameMomentAs(original.updatedAt), isTrue);
    });

    test('Supports every task type during serialization', () {
      for (final type in TaskType.values) {
        final task = createTask().copyWith(type: type);

        final restored = AcademicTask.fromFirestore(
          task.id,
          task.toFirestore(),
        );

        expect(restored.type, type);
      }
    });

    test('Supports every importance value', () {
      for (final importance in TaskImportance.values) {
        final task = createTask().copyWith(importance: importance);

        final restored = AcademicTask.fromFirestore(
          task.id,
          task.toFirestore(),
        );

        expect(restored.importance, importance);
      }
    });

    test('Supports every difficulty value', () {
      for (final difficulty in TaskDifficulty.values) {
        final task = createTask().copyWith(difficulty: difficulty);

        final restored = AcademicTask.fromFirestore(
          task.id,
          task.toFirestore(),
        );

        expect(restored.difficulty, difficulty);
      }
    });

    test('Rejects invalid stored enum values', () {
      final data = createTask().toFirestore();

      data['type'] = 'invalid_type';

      expect(
        () => AcademicTask.fromFirestore('task_1', data),
        throwsArgumentError,
      );
    });
  });

  group('Academic Task Firestore Service', () {
    late FakeFirebaseFirestore firestore;
    late AcademicTaskService service;

    setUp(() {
      firestore = FakeFirebaseFirestore();

      service = AcademicTaskService(userId: 'user_a', firestore: firestore);
    });

    test('Rejects empty user ID', () {
      expect(
        () => AcademicTaskService(userId: '', firestore: firestore),
        throwsArgumentError,
      );
    });

    test('Rejects invalid user ID containing slash', () {
      expect(
        () => AcademicTaskService(userId: 'user/a', firestore: firestore),
        throwsArgumentError,
      );
    });

    test('Trims user ID', () {
      final trimmedService = AcademicTaskService(
        userId: ' user_a ',
        firestore: firestore,
      );

      expect(trimmedService.userId, 'user_a');
    });

    test('Generates unique document IDs', () {
      final ids = List.generate(50, (_) => service.generateTaskId());

      expect(ids.toSet().length, 50);
      expect(ids.every((id) => id.isNotEmpty), isTrue);
    });

    test('Creates task in the correct user collection', () async {
      final task = createTask();

      await service.addTask(task);

      final document = await firestore
          .collection('users')
          .doc('user_a')
          .collection('tasks')
          .doc(task.id)
          .get();

      expect(document.exists, isTrue);
      expect(document.data()?['title'], task.title);
    });

    test('Retrieves task by ID', () async {
      final task = createTask();

      await service.addTask(task);

      final result = await service.getTaskById(task.id);

      expect(result, isNotNull);
      expect(result?.id, task.id);
      expect(result?.title, task.title);
      expect(result?.subjectId, task.subjectId);
    });

    test('Returns null for a missing task', () async {
      final result = await service.getTaskById('missing_task');

      expect(result, isNull);
    });

    test('Updates existing task details', () async {
      final task = createTask();

      await service.addTask(task);

      await service.updateTask(
        task.copyWith(
          title: 'Updated Coursework',
          estimatedDuration: 180,
          updatedAt: DateTime.now(),
        ),
      );

      final result = await service.getTaskById(task.id);

      expect(result?.title, 'Updated Coursework');
      expect(result?.estimatedDuration, 180);
    });

    test('Preserves creation timestamp during update', () async {
      final task = createTask();

      await service.addTask(task);

      await service.updateTask(
        task.copyWith(title: 'Updated Task', updatedAt: DateTime.now()),
      );

      final result = await service.getTaskById(task.id);

      expect(result?.createdAt.isAtSameMomentAs(task.createdAt), isTrue);
    });

    test('Marks task as completed', () async {
      final task = createTask();

      await service.addTask(task);

      await service.updateTaskCompletion(
        id: task.id,
        isCompleted: true,
        updatedAt: DateTime.now(),
      );

      final result = await service.getTaskById(task.id);

      expect(result?.isCompleted, isTrue);
    });

    test('Marks completed task as incomplete', () async {
      final task = createTask(isCompleted: true);

      await service.addTask(task);

      await service.updateTaskCompletion(
        id: task.id,
        isCompleted: false,
        updatedAt: DateTime.now(),
      );

      final result = await service.getTaskById(task.id);

      expect(result?.isCompleted, isFalse);
    });

    test('Completion update preserves other task fields', () async {
      final task = createTask();

      await service.addTask(task);

      await service.updateTaskCompletion(
        id: task.id,
        isCompleted: true,
        updatedAt: DateTime.now(),
      );

      final result = await service.getTaskById(task.id);

      expect(result?.title, task.title);
      expect(result?.description, task.description);
      expect(result?.subjectId, task.subjectId);
      expect(result?.estimatedDuration, task.estimatedDuration);
    });

    test('Deletes existing task', () async {
      final task = createTask();

      await service.addTask(task);
      await service.deleteTask(task.id);

      expect(await service.getTaskById(task.id), isNull);
    });

    test('Returns empty task collection', () async {
      final tasks = await service.watchTasks().first;

      expect(tasks, isEmpty);
    });

    test('Returns tasks ordered by creation date', () async {
      final now = DateTime.now();

      await service.addTask(createTask(id: 'task_2', createdAt: now));

      await service.addTask(
        createTask(
          id: 'task_1',
          createdAt: now.subtract(const Duration(days: 1)),
        ),
      );

      final tasks = await service.watchTasks().first;

      expect(tasks.map((task) => task.id).toList(), ['task_1', 'task_2']);
    });

    test('Uses task ID to resolve equal creation dates', () async {
      final now = DateTime.now();

      await service.addTask(createTask(id: 'task_b', createdAt: now));

      await service.addTask(createTask(id: 'task_a', createdAt: now));

      final tasks = await service.watchTasks().first;

      expect(tasks.map((task) => task.id).toList(), ['task_a', 'task_b']);
    });

    test('Returns an unmodifiable task list', () async {
      await service.addTask(createTask());

      final tasks = await service.watchTasks().first;

      expect(() => tasks.clear(), throwsUnsupportedError);
    });

    test('Receives real-time task creation', () async {
      final result = service.watchTasks().firstWhere(
        (tasks) => tasks.isNotEmpty,
      );

      await service.addTask(createTask());

      final tasks = await result;

      expect(tasks.length, 1);
      expect(tasks.first.id, 'task_1');
    });

    test('Receives real-time task updates', () async {
      final task = createTask();

      await service.addTask(task);

      final result = service.watchTasks().firstWhere(
        (tasks) => tasks.any((task) => task.title == 'Changed Title'),
      );

      await service.updateTask(task.copyWith(title: 'Changed Title'));

      final tasks = await result;

      expect(tasks.first.title, 'Changed Title');
    });

    test('Keeps different users task collections separate', () async {
      final otherService = AcademicTaskService(
        userId: 'user_b',
        firestore: firestore,
      );

      await service.addTask(createTask(title: 'User A Task'));

      await otherService.addTask(createTask(title: 'User B Task'));

      final userATasks = await service.watchTasks().first;
      final userBTasks = await otherService.watchTasks().first;

      expect(userATasks.length, 1);
      expect(userBTasks.length, 1);
      expect(userATasks.first.title, 'User A Task');
      expect(userBTasks.first.title, 'User B Task');
    });

    test('Deleting one users task preserves other users task', () async {
      final otherService = AcademicTaskService(
        userId: 'user_b',
        firestore: firestore,
      );

      await service.addTask(createTask());
      await otherService.addTask(createTask());

      await service.deleteTask('task_1');

      expect(await service.getTaskById('task_1'), isNull);

      expect(await otherService.getTaskById('task_1'), isNotNull);
    });
  });

  group('Academic Task Firestore Controller', () {
    late FakeFirebaseFirestore firestore;
    late AcademicTaskService service;
    late AcademicTaskController controller;

    setUp(() async {
      firestore = FakeFirebaseFirestore();

      service = AcademicTaskService(userId: 'user_a', firestore: firestore);

      controller = AcademicTaskController(service: service);

      await waitUntil(() => controller.hasReceivedSnapshot);
    });

    tearDown(() {
      controller.dispose();
    });

    test('Identifies backend-connected controller', () {
      expect(controller.isBackendConnected, isTrue);
    });

    test('Completes initial loading', () {
      expect(controller.hasReceivedSnapshot, isTrue);
      expect(controller.isLoading, isFalse);
      expect(controller.hasError, isFalse);
    });

    test('Loads an empty task collection', () {
      expect(controller.tasks, isEmpty);
      expect(controller.totalTasks, 0);
    });

    test('Loads externally created tasks', () async {
      await service.addTask(createTask());

      await waitUntil(() => controller.totalTasks == 1);

      expect(controller.tasks.first.id, 'task_1');
    });

    test('Creates and persists academic task', () async {
      expect(addControllerTask(controller), isTrue);

      await waitUntil(
        () => controller.totalTasks == 1 && !controller.hasPendingWrites,
      );

      final task = controller.tasks.first;
      final storedTask = await service.getTaskById(task.id);

      expect(storedTask, isNotNull);
      expect(storedTask?.title, 'Test Academic Task');
    });

    test('Trims task title before persistence', () async {
      expect(addControllerTask(controller, title: '  Test Task  '), isTrue);

      await waitUntil(() => controller.totalTasks == 1);

      expect(controller.tasks.first.title, 'Test Task');
    });

    test('Rejects empty task title', () {
      expect(addControllerTask(controller, title: ' '), isFalse);

      expect(controller.totalTasks, 0);
    });

    test('Rejects empty subject ID', () {
      expect(addControllerTask(controller, subjectId: ''), isFalse);
    });

    test('Rejects invalid estimated duration', () {
      expect(addControllerTask(controller, duration: 0), isFalse);
    });

    test('Rejects a past deadline', () {
      expect(
        addControllerTask(
          controller,
          deadline: DateTime.now().subtract(const Duration(days: 1)),
        ),
        isFalse,
      );
    });

    test('Updates task details through controller', () async {
      await service.addTask(createTask());

      await waitUntil(() => controller.totalTasks == 1);

      final task = controller.tasks.first;

      final result = controller.updateTask(
        id: task.id,
        title: 'Updated Academic Task',
        subjectId: task.subjectId,
        type: task.type,
        description: task.description,
        deadline: task.deadline,
        estimatedDuration: 180,
        importance: task.importance,
        difficulty: task.difficulty,
      );

      expect(result, isTrue);

      await waitUntil(
        () =>
            controller.tasks.first.title == 'Updated Academic Task' &&
            !controller.hasPendingWrites,
      );

      final storedTask = await service.getTaskById(task.id);

      expect(storedTask?.estimatedDuration, 180);
    });

    test('Persists task completion through controller', () async {
      await service.addTask(createTask());

      await waitUntil(() => controller.totalTasks == 1);

      expect(controller.toggleTaskCompletion('task_1'), isTrue);

      await waitUntil(
        () => controller.completedTasks == 1 && !controller.hasPendingWrites,
      );

      final task = await service.getTaskById('task_1');

      expect(task?.isCompleted, isTrue);
      expect(controller.pendingTasks, 0);
    });

    test('Restores completed task to pending status', () async {
      await service.addTask(createTask(isCompleted: true));

      await waitUntil(() => controller.completedTasks == 1);

      expect(controller.toggleTaskCompletion('task_1'), isTrue);

      await waitUntil(
        () => controller.pendingTasks == 1 && !controller.hasPendingWrites,
      );

      expect(controller.completedTasks, 0);
    });

    test('Deletes task through controller', () async {
      await service.addTask(createTask());

      await waitUntil(() => controller.totalTasks == 1);

      expect(controller.deleteTask('task_1'), isTrue);

      await waitUntil(
        () => controller.totalTasks == 0 && !controller.hasPendingWrites,
      );

      expect(await service.getTaskById('task_1'), isNull);
    });

    test('Prevents deletion of task with linked sessions', () async {
      await service.addTask(createTask());

      await waitUntil(() => controller.totalTasks == 1);

      final result = controller.deleteTask(
        'task_1',
        hasLinkedSessions: (_) => true,
      );

      expect(result, isFalse);

      expect(await service.getTaskById('task_1'), isNotNull);
    });

    test('Rejects deletion of a missing task', () {
      expect(controller.deleteTask('missing_task'), isFalse);
    });

    test('Rejects completion update of a missing task', () {
      expect(controller.toggleTaskCompletion('missing_task'), isFalse);
    });

    test('Searches Firestore-loaded academic tasks', () async {
      await service.addTask(
        createTask(id: 'task_1', title: 'Database Assignment'),
      );

      await service.addTask(
        createTask(id: 'task_2', title: 'Mobile Coursework'),
      );

      await waitUntil(() => controller.totalTasks == 2);

      controller.setSearchQuery('database');

      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.id, 'task_1');
    });

    test('Filters Firestore tasks by subject', () async {
      await service.addTask(createTask(id: 'task_1', subjectId: 'subject_1'));

      await service.addTask(createTask(id: 'task_2', subjectId: 'subject_2'));

      await waitUntil(() => controller.totalTasks == 2);

      controller.setSubjectFilter('subject_2');

      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.id, 'task_2');
    });

    test('Filters completed Firestore tasks', () async {
      await service.addTask(createTask(id: 'task_1'));

      await service.addTask(createTask(id: 'task_2', isCompleted: true));

      await waitUntil(() => controller.totalTasks == 2);

      controller.setStatusFilter(TaskStatusFilter.completed);

      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.id, 'task_2');
    });

    test('Counts linked tasks for each subject', () async {
      await service.addTask(createTask(id: 'task_1', subjectId: 'subject_1'));

      await service.addTask(createTask(id: 'task_2', subjectId: 'subject_1'));

      await waitUntil(() => controller.totalTasks == 2);

      expect(controller.countTasksBySubject('subject_1'), 2);

      expect(controller.hasTasksForSubject('subject_1'), isTrue);

      expect(controller.hasTasksForSubject('subject_2'), isFalse);
    });

    test('Reports pending writes until operation completes', () async {
      expect(addControllerTask(controller), isTrue);

      expect(controller.hasPendingWrites, isTrue);

      await waitUntil(
        () => controller.totalTasks == 1 && !controller.hasPendingWrites,
      );

      expect(controller.hasPendingWrites, isFalse);
    });

    test('Reloads persisted tasks in a new controller', () async {
      await service.addTask(createTask());

      final newController = AcademicTaskController(service: service);

      addTearDown(newController.dispose);

      await waitUntil(
        () =>
            newController.hasReceivedSnapshot && newController.totalTasks == 1,
      );

      expect(newController.tasks.first.id, 'task_1');
    });

    test('Does not load another users tasks', () async {
      final otherService = AcademicTaskService(
        userId: 'user_b',
        firestore: firestore,
      );

      await otherService.addTask(createTask(id: 'other_task'));

      await service.addTask(createTask());

      await waitUntil(() => controller.totalTasks == 1);

      expect(controller.tasks.first.id, 'task_1');
      expect(controller.getTaskById('other_task'), isNull);
    });
  });

  group('Academic Task Backend Error Handling', () {
    late FakeFirebaseFirestore firestore;
    late FailingAcademicTaskService service;

    setUp(() {
      firestore = FakeFirebaseFirestore();

      service = FailingAcademicTaskService(firestore: firestore);
    });

    test('Prevents task creation before initial snapshot', () {
      final controller = AcademicTaskController(service: service);

      addTearDown(controller.dispose);

      expect(controller.isLoading, isTrue);
      expect(addControllerTask(controller), isFalse);
    });

    test('Handles database read permission errors', () async {
      service.failReads = true;

      final controller = AcademicTaskController(service: service);

      addTearDown(controller.dispose);

      await waitUntil(() => controller.hasError);

      expect(controller.isLoading, isFalse);

      expect(
        controller.errorMessage,
        'You do not have permission to access task data.',
      );
    });

    test('Handles database write permission errors', () async {
      final controller = AcademicTaskController(service: service);

      addTearDown(controller.dispose);

      await waitUntil(() => controller.hasReceivedSnapshot);

      service.failWrites = true;

      expect(addControllerTask(controller), isTrue);

      await waitUntil(
        () => controller.hasError && !controller.hasPendingWrites,
      );

      expect(
        controller.errorMessage,
        'You do not have permission to access task data.',
      );

      expect(controller.totalTasks, 0);
    });

    test('Prevents further modifications while error exists', () async {
      final controller = AcademicTaskController(service: service);

      addTearDown(controller.dispose);

      await waitUntil(() => controller.hasReceivedSnapshot);

      service.failWrites = true;

      addControllerTask(controller);

      await waitUntil(() => controller.hasError);

      expect(addControllerTask(controller), isFalse);
    });

    test('Clears existing database error', () async {
      service.failReads = true;

      final controller = AcademicTaskController(service: service);

      addTearDown(controller.dispose);

      await waitUntil(() => controller.hasError);

      controller.clearError();

      expect(controller.hasError, isFalse);
      expect(controller.errorMessage, isNull);
    });

    test('Recovers from read error using retry', () async {
      service.failReads = true;

      final controller = AcademicTaskController(service: service);

      addTearDown(controller.dispose);

      await waitUntil(() => controller.hasError);

      service.failReads = false;

      await controller.retryLoading();

      await waitUntil(
        () =>
            controller.hasReceivedSnapshot &&
            !controller.isLoading &&
            !controller.hasError,
      );

      expect(controller.hasError, isFalse);
    });

    test('Allows new write after error recovery', () async {
      final controller = AcademicTaskController(service: service);

      addTearDown(controller.dispose);

      await waitUntil(() => controller.hasReceivedSnapshot);

      service.failWrites = true;

      addControllerTask(controller);

      await waitUntil(() => controller.hasError);

      service.failWrites = false;

      await controller.retryLoading();

      await waitUntil(() => !controller.isLoading && !controller.hasError);

      expect(addControllerTask(controller), isTrue);

      await waitUntil(
        () => controller.totalTasks == 1 && !controller.hasPendingWrites,
      );

      expect(controller.hasError, isFalse);
    });
  });
}
