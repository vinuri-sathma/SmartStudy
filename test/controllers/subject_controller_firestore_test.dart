import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/controllers/subject_controller.dart';
import 'package:smartstudy/models/subject.dart';
import 'package:smartstudy/services/subject_service.dart';

class FailingSubjectService extends SubjectService {
  FailingSubjectService({required super.userId, required super.firestore});

  @override
  Future<void> addSubject(Subject subject) async {
    throw FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
    );
  }
}

void main() {
  late FakeFirebaseFirestore firestore;
  late SubjectService service;
  late SubjectController controller;

  Future<void> waitUntil(bool Function() condition) async {
    final stopwatch = Stopwatch()..start();

    while (!condition()) {
      if (stopwatch.elapsed > const Duration(seconds: 5)) {
        throw TimeoutException('Expected controller state was not reached.');
      }

      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  bool addTestSubject([String name = 'Data Structures']) {
    return controller.addSubject(
      name: name,
      difficulty: SubjectDifficulty.hard,
      colorValue: 0xFF2563EB,
    );
  }

  Future<Subject> createSubject([String name = 'Data Structures']) async {
    expect(addTestSubject(name), isTrue);

    await waitUntil(
      () =>
          controller.subjects.any((subject) => subject.name == name.trim()) &&
          !controller.hasPendingWrites,
    );

    return controller.subjects.firstWhere(
      (subject) => subject.name == name.trim(),
    );
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();

    service = SubjectService(userId: 'test_user_1', firestore: firestore);

    controller = SubjectController(loadSampleData: false, service: service);

    await waitUntil(
      () => controller.hasReceivedSnapshot && !controller.isLoading,
    );
  });

  tearDown(() {
    controller.dispose();
  });

  group('Firestore Controller Initialization Tests', () {
    test('TC942 - Configure Firestore service', () {
      expect(controller.isBackendConnected, isTrue);
      expect(controller.service, same(service));
    });

    test('TC943 - Complete initial data loading', () {
      expect(controller.isLoading, isFalse);
      expect(controller.hasReceivedSnapshot, isTrue);
    });

    test('TC944 - Start with an empty collection', () {
      expect(controller.subjects, isEmpty);
      expect(controller.totalSubjects, 0);
    });

    test('TC945 - Start without database errors', () {
      expect(controller.hasError, isFalse);
      expect(controller.errorMessage, isNull);
    });

    test('TC946 - Start without pending writes', () {
      expect(controller.hasPendingWrites, isFalse);
    });

    test('TC947 - Retain in-memory controller mode', () {
      final localController = SubjectController(loadSampleData: false);

      addTearDown(localController.dispose);

      expect(localController.isBackendConnected, isFalse);
      expect(localController.subjects, isEmpty);
    });
  });

  group('Firestore Controller Create Tests', () {
    test('TC948 - Submit a valid subject', () async {
      final subject = await createSubject();

      expect(subject.name, 'Data Structures');
      expect(subject.difficulty, SubjectDifficulty.hard);
      expect(subject.colorValue, 0xFF2563EB);
    });

    test('TC949 - Persist subject through service', () async {
      final subject = await createSubject();

      final stored = await service.getSubjectById(subject.id);

      expect(stored, isNotNull);
      expect(stored!.name, subject.name);
    });

    test('TC950 - Generate unique Firestore IDs', () async {
      final first = await createSubject();

      final second = await createSubject('Database Management');

      expect(first.id, isNot(second.id));
      expect(first.id, isNotEmpty);
      expect(second.id, isNotEmpty);
    });

    test('TC951 - Trim subject name', () async {
      final subject = await createSubject('  Data Structures  ');

      expect(subject.name, 'Data Structures');
    });

    test('TC952 - Reject empty subject name', () {
      expect(addTestSubject(''), isFalse);
      expect(controller.subjects, isEmpty);
    });

    test('TC953 - Reject whitespace-only name', () {
      expect(addTestSubject('   '), isFalse);
      expect(controller.subjects, isEmpty);
    });

    test('TC954 - Reject duplicate subject name', () async {
      await createSubject();

      expect(addTestSubject(), isFalse);
      expect(controller.totalSubjects, 1);
    });

    test('TC955 - Reject case-insensitive duplicate', () async {
      await createSubject();

      expect(addTestSubject('data structures'), isFalse);

      expect(controller.totalSubjects, 1);
    });
  });

  group('Firestore Controller Read Tests', () {
    test('TC956 - Retrieve subject by ID', () async {
      final subject = await createSubject();

      final result = controller.getSubjectById(subject.id);

      expect(result, isNotNull);
      expect(result!.name, subject.name);
    });

    test('TC957 - Return null for unknown ID', () {
      expect(controller.getSubjectById('missing_subject'), isNull);
    });

    test('TC958 - Receive externally created subject', () async {
      final now = DateTime.now();

      final subject = Subject(
        id: service.generateSubjectId(),
        name: 'Software Engineering',
        difficulty: SubjectDifficulty.medium,
        colorValue: 0xFF15803D,
        createdAt: now,
        updatedAt: now,
      );

      await service.addSubject(subject);

      await waitUntil(() => controller.getSubjectById(subject.id) != null);

      expect(controller.totalSubjects, 1);
      expect(controller.subjects.first.name, 'Software Engineering');
    });

    test('TC959 - Prevent external list modification', () async {
      await createSubject();

      expect(() => controller.subjects.clear(), throwsUnsupportedError);
    });
  });

  group('Firestore Controller Update Tests', () {
    test('TC960 - Update existing subject', () async {
      final original = await createSubject();

      final result = controller.updateSubject(
        id: original.id,
        name: 'Advanced Data Structures',
        difficulty: SubjectDifficulty.medium,
        colorValue: 0xFF15803D,
      );

      expect(result, isTrue);

      await waitUntil(
        () =>
            controller.getSubjectById(original.id)?.name ==
                'Advanced Data Structures' &&
            !controller.hasPendingWrites,
      );

      final updated = controller.getSubjectById(original.id)!;

      expect(updated.name, 'Advanced Data Structures');
      expect(updated.difficulty, SubjectDifficulty.medium);
      expect(updated.colorValue, 0xFF15803D);
      expect(updated.id, original.id);
      expect(updated.createdAt, original.createdAt);
    });

    test('TC961 - Persist updated subject values', () async {
      final subject = await createSubject();

      expect(
        controller.updateSubject(
          id: subject.id,
          name: 'Updated Subject',
          difficulty: SubjectDifficulty.easy,
          colorValue: 0xFF15803D,
        ),
        isTrue,
      );

      await waitUntil(() => !controller.hasPendingWrites);

      final stored = await service.getSubjectById(subject.id);

      expect(stored!.name, 'Updated Subject');
      expect(stored.difficulty, SubjectDifficulty.easy);
    });

    test('TC962 - Reject duplicate name during update', () async {
      final first = await createSubject();

      await createSubject('Database Management');

      expect(
        controller.updateSubject(
          id: first.id,
          name: 'Database Management',
          difficulty: SubjectDifficulty.medium,
          colorValue: 0xFF2563EB,
        ),
        isFalse,
      );
    });

    test('TC963 - Reject empty name during update', () async {
      final subject = await createSubject();

      expect(
        controller.updateSubject(
          id: subject.id,
          name: '',
          difficulty: SubjectDifficulty.medium,
          colorValue: 0xFF2563EB,
        ),
        isFalse,
      );
    });

    test('TC964 - Reject update for unknown ID', () {
      expect(
        controller.updateSubject(
          id: 'missing_subject',
          name: 'Updated Subject',
          difficulty: SubjectDifficulty.medium,
          colorValue: 0xFF2563EB,
        ),
        isFalse,
      );
    });

    test('TC965 - Receive externally updated subject', () async {
      final subject = await createSubject();

      await service.updateSubject(subject.copyWith(name: 'External Update'));

      await waitUntil(
        () => controller.getSubjectById(subject.id)?.name == 'External Update',
      );

      expect(controller.subjects.first.name, 'External Update');
    });
  });

  group('Firestore Controller Delete Tests', () {
    test('TC966 - Delete existing subject', () async {
      final subject = await createSubject();

      expect(controller.deleteSubject(subject.id), isTrue);

      await waitUntil(
        () =>
            controller.getSubjectById(subject.id) == null &&
            !controller.hasPendingWrites,
      );

      expect(controller.subjects, isEmpty);
    });

    test('TC967 - Remove subject from Firestore', () async {
      final subject = await createSubject();

      controller.deleteSubject(subject.id);

      await waitUntil(() => !controller.hasPendingWrites);

      expect(await service.getSubjectById(subject.id), isNull);
    });

    test('TC968 - Reject deletion for unknown ID', () {
      expect(controller.deleteSubject('missing_subject'), isFalse);
    });

    test('TC969 - Block deletion with linked tasks', () async {
      final subject = await createSubject();

      expect(
        controller.deleteSubject(subject.id, hasLinkedTasks: (_) => true),
        isFalse,
      );

      expect(await service.getSubjectById(subject.id), isNotNull);
    });

    test('TC970 - Allow deletion without linked tasks', () async {
      final subject = await createSubject();

      expect(
        controller.deleteSubject(subject.id, hasLinkedTasks: (_) => false),
        isTrue,
      );

      await waitUntil(
        () => controller.subjects.isEmpty && !controller.hasPendingWrites,
      );

      expect(controller.totalSubjects, 0);
    });

    test('TC971 - Receive external subject deletion', () async {
      final subject = await createSubject();

      await service.deleteSubject(subject.id);

      await waitUntil(() => controller.subjects.isEmpty);

      expect(controller.totalSubjects, 0);
    });
  });

  group('Firestore Controller Search Tests', () {
    test('TC972 - Search Firestore subjects by name', () async {
      await createSubject();
      await createSubject('Database Management');

      controller.setSearchQuery('Structures');

      expect(controller.filteredSubjects.length, 1);
      expect(controller.filteredSubjects.first.name, 'Data Structures');
    });

    test('TC973 - Perform case-insensitive search', () async {
      await createSubject();

      controller.setSearchQuery('DATA STRUCTURES');

      expect(controller.filteredSubjects.length, 1);
    });

    test('TC974 - Return empty unmatched results', () async {
      await createSubject();

      controller.setSearchQuery('Unknown Subject');

      expect(controller.filteredSubjects, isEmpty);
    });

    test('TC975 - Clear search results filter', () async {
      await createSubject();
      await createSubject('Database Management');

      controller.setSearchQuery('Structures');
      controller.setSearchQuery('');

      expect(controller.filteredSubjects.length, 2);
    });
  });

  group('Firestore Controller State Tests', () {
    test('TC976 - Notify listeners after database changes', () async {
      int notificationCount = 0;

      controller.addListener(() {
        notificationCount++;
      });

      await createSubject();

      expect(notificationCount, greaterThan(0));
    });

    test('TC977 - Track pending database operation', () async {
      expect(addTestSubject(), isTrue);
      expect(controller.hasPendingWrites, isTrue);

      await waitUntil(
        () => !controller.hasPendingWrites && controller.totalSubjects == 1,
      );

      expect(controller.hasPendingWrites, isFalse);
    });

    test('TC978 - Reload subjects using retry', () async {
      await createSubject();

      await controller.retryLoading();

      await waitUntil(() => !controller.isLoading);

      expect(controller.totalSubjects, 1);
      expect(controller.hasError, isFalse);
    });

    test('TC979 - Handle database permission error', () async {
      final failingController = SubjectController(
        loadSampleData: false,
        service: FailingSubjectService(
          userId: 'failing_user',
          firestore: firestore,
        ),
      );

      addTearDown(failingController.dispose);

      await waitUntil(() => failingController.hasReceivedSnapshot);

      expect(
        failingController.addSubject(
          name: 'Restricted Subject',
          difficulty: SubjectDifficulty.easy,
          colorValue: 0xFF2563EB,
        ),
        isTrue,
      );

      await waitUntil(
        () => failingController.hasError && !failingController.hasPendingWrites,
      );

      expect(
        failingController.errorMessage,
        'You do not have permission to access subject data.',
      );

      expect(failingController.subjects, isEmpty);
    });

    test('TC980 - Clear database error message', () async {
      final failingController = SubjectController(
        loadSampleData: false,
        service: FailingSubjectService(
          userId: 'failing_user',
          firestore: firestore,
        ),
      );

      addTearDown(failingController.dispose);

      await waitUntil(() => failingController.hasReceivedSnapshot);

      failingController.addSubject(
        name: 'Restricted Subject',
        difficulty: SubjectDifficulty.easy,
        colorValue: 0xFF2563EB,
      );

      await waitUntil(() => failingController.hasError);

      failingController.clearError();

      expect(failingController.hasError, isFalse);
      expect(failingController.errorMessage, isNull);
    });

    test('TC981 - Safely dispose Firestore controller', () async {
      final temporaryController = SubjectController(
        loadSampleData: false,
        service: service,
      );

      await waitUntil(() => temporaryController.hasReceivedSnapshot);

      int notificationCount = 0;

      temporaryController.addListener(() {
        notificationCount++;
      });

      temporaryController.dispose();

      await createSubject();

      expect(notificationCount, 0);
    });
  });

  group('Firestore Controller User Isolation Tests', () {
    test('TC982 - Keep separate user subject collections', () async {
      await createSubject();

      final secondController = SubjectController(
        loadSampleData: false,
        service: SubjectService(userId: 'test_user_2', firestore: firestore),
      );

      addTearDown(secondController.dispose);

      await waitUntil(() => secondController.hasReceivedSnapshot);

      expect(controller.totalSubjects, 1);
      expect(secondController.totalSubjects, 0);
    });

    test('TC983 - Reload existing subjects in new controller', () async {
      final subject = await createSubject();

      final reloadedController = SubjectController(
        loadSampleData: false,
        service: service,
      );

      addTearDown(reloadedController.dispose);

      await waitUntil(() => reloadedController.hasReceivedSnapshot);

      expect(reloadedController.totalSubjects, 1);
      expect(reloadedController.getSubjectById(subject.id)?.name, subject.name);
    });
  });
}
