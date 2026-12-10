import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/models/subject.dart';
import 'package:smartstudy/services/subject_service.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late SubjectService service;
  late Subject subject;
  late DateTime createdAt;

  setUp(() {
    firestore = FakeFirebaseFirestore();

    service = SubjectService(userId: 'test_user_1', firestore: firestore);

    createdAt = DateTime(2026, 12, 7, 10);

    subject = Subject(
      id: 'subject_1',
      name: 'Data Structures',
      difficulty: SubjectDifficulty.hard,
      colorValue: 0xFF2563EB,
      createdAt: createdAt,
      updatedAt: createdAt,
    );
  });

  group('Subject Service ID Tests', () {
    test('TC910 - Generate a non-empty subject ID', () {
      final id = service.generateSubjectId();

      expect(id, isNotEmpty);
    });

    test('TC911 - Generate different subject IDs', () {
      final firstId = service.generateSubjectId();
      final secondId = service.generateSubjectId();

      expect(firstId, isNot(secondId));
    });

    test('TC912 - Generate multiple unique subject IDs', () {
      final ids = List.generate(100, (_) => service.generateSubjectId());

      expect(ids.toSet().length, 100);
    });
  });

  group('Subject Service Create Tests', () {
    test('TC913 - Create a subject successfully', () async {
      await service.addSubject(subject);

      final result = await service.getSubjectById(subject.id);

      expect(result, isNotNull);
      expect(result!.name, subject.name);
    });

    test('TC914 - Store subject in the correct user collection', () async {
      await service.addSubject(subject);

      final document = await firestore
          .collection('users')
          .doc('test_user_1')
          .collection('subjects')
          .doc(subject.id)
          .get();

      expect(document.exists, isTrue);
      expect(document.data()?['name'], subject.name);
    });

    test('TC915 - Store correct subject field values', () async {
      await service.addSubject(subject);

      final document = await firestore
          .collection('users')
          .doc('test_user_1')
          .collection('subjects')
          .doc(subject.id)
          .get();

      final data = document.data()!;

      expect(data, subject.toFirestore());
    });

    test('TC916 - Create multiple subjects', () async {
      final secondSubject = subject.copyWith(
        id: 'subject_2',
        name: 'Database Management',
      );

      await service.addSubject(subject);
      await service.addSubject(secondSubject);

      final results = await service.watchSubjects().first;

      expect(results.length, 2);
    });
  });

  group('Subject Service Read Tests', () {
    test('TC917 - Retrieve a subject by ID', () async {
      await service.addSubject(subject);

      final result = await service.getSubjectById(subject.id);

      expect(result, isNotNull);
      expect(result!.id, subject.id);
      expect(result.name, subject.name);
      expect(result.difficulty, subject.difficulty);
      expect(result.colorValue, subject.colorValue);
      expect(result.createdAt, subject.createdAt);
      expect(result.updatedAt, subject.updatedAt);
    });

    test('TC918 - Return null for a nonexistent subject', () async {
      final result = await service.getSubjectById('missing_subject');

      expect(result, isNull);
    });

    test('TC919 - Return an empty subject collection', () async {
      final results = await service.watchSubjects().first;

      expect(results, isEmpty);
    });

    test('TC920 - Retrieve all subjects', () async {
      await service.addSubject(subject);

      await service.addSubject(
        subject.copyWith(id: 'subject_2', name: 'Software Engineering'),
      );

      final results = await service.watchSubjects().first;

      expect(results.length, 2);

      expect(
        results.map((item) => item.name),
        containsAll(['Data Structures', 'Software Engineering']),
      );
    });
  });

  group('Subject Service Update Tests', () {
    test('TC921 - Update subject name', () async {
      await service.addSubject(subject);

      final updatedSubject = subject.copyWith(name: 'Advanced Data Structures');

      await service.updateSubject(updatedSubject);

      final result = await service.getSubjectById(subject.id);

      expect(result!.name, 'Advanced Data Structures');
    });

    test('TC922 - Update subject difficulty', () async {
      await service.addSubject(subject);

      await service.updateSubject(
        subject.copyWith(difficulty: SubjectDifficulty.medium),
      );

      final result = await service.getSubjectById(subject.id);

      expect(result!.difficulty, SubjectDifficulty.medium);
    });

    test('TC923 - Update subject colour', () async {
      await service.addSubject(subject);

      await service.updateSubject(subject.copyWith(colorValue: 0xFF15803D));

      final result = await service.getSubjectById(subject.id);

      expect(result!.colorValue, 0xFF15803D);
    });

    test('TC924 - Update subject timestamp', () async {
      await service.addSubject(subject);

      final updatedAt = DateTime(2026, 12, 8, 14, 30);

      await service.updateSubject(subject.copyWith(updatedAt: updatedAt));

      final result = await service.getSubjectById(subject.id);

      expect(result!.updatedAt, updatedAt);
      expect(result.createdAt, createdAt);
    });

    test('TC925 - Preserve subject ID after update', () async {
      await service.addSubject(subject);

      await service.updateSubject(subject.copyWith(name: 'Updated Subject'));

      final result = await service.getSubjectById(subject.id);

      expect(result!.id, subject.id);
    });

    test('TC926 - Reject updating a nonexistent subject', () async {
      await expectLater(
        service.updateSubject(subject),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('Subject Service Delete Tests', () {
    test('TC927 - Delete an existing subject', () async {
      await service.addSubject(subject);
      await service.deleteSubject(subject.id);

      final result = await service.getSubjectById(subject.id);

      expect(result, isNull);
    });

    test('TC928 - Delete only the selected subject', () async {
      final secondSubject = subject.copyWith(
        id: 'subject_2',
        name: 'Database Management',
      );

      await service.addSubject(subject);
      await service.addSubject(secondSubject);

      await service.deleteSubject(subject.id);

      final results = await service.watchSubjects().first;

      expect(results.length, 1);
      expect(results.first.id, secondSubject.id);
    });

    test('TC929 - Delete a nonexistent subject safely', () async {
      await service.deleteSubject('missing_subject');

      final results = await service.watchSubjects().first;

      expect(results, isEmpty);
    });
  });

  group('Subject Service Stream Tests', () {
    test('TC930 - Receive subject creation through stream', () async {
      final resultFuture = service.watchSubjects().firstWhere(
        (subjects) => subjects.isNotEmpty,
      );

      await service.addSubject(subject);

      final results = await resultFuture;

      expect(results.first.id, subject.id);
    });

    test('TC931 - Receive subject update through stream', () async {
      await service.addSubject(subject);

      final resultFuture = service.watchSubjects().firstWhere(
        (subjects) => subjects.any((item) => item.name == 'Updated Subject'),
      );

      await service.updateSubject(subject.copyWith(name: 'Updated Subject'));

      final results = await resultFuture;

      expect(results.first.name, 'Updated Subject');
    });

    test('TC932 - Receive subject deletion through stream', () async {
      await service.addSubject(subject);

      final resultFuture = service.watchSubjects().firstWhere(
        (subjects) => subjects.isEmpty,
      );

      await service.deleteSubject(subject.id);

      final results = await resultFuture;

      expect(results, isEmpty);
    });

    test('TC933 - Return an unmodifiable subject list', () async {
      await service.addSubject(subject);

      final results = await service.watchSubjects().first;

      expect(() => results.clear(), throwsUnsupportedError);
    });
  });

  group('Subject Service Ordering Tests', () {
    test('TC934 - Sort subjects by creation date', () async {
      final olderSubject = subject.copyWith(
        id: 'subject_older',
        createdAt: DateTime(2026, 12, 1),
      );

      final newerSubject = subject.copyWith(
        id: 'subject_newer',
        createdAt: DateTime(2026, 12, 9),
      );

      await service.addSubject(newerSubject);
      await service.addSubject(olderSubject);

      final results = await service.watchSubjects().first;

      expect(results.first.id, olderSubject.id);
      expect(results.last.id, newerSubject.id);
    });

    test('TC935 - Sort equal creation dates by subject ID', () async {
      final firstSubject = subject.copyWith(id: 'subject_a');
      final secondSubject = subject.copyWith(id: 'subject_b');

      await service.addSubject(secondSubject);
      await service.addSubject(firstSubject);

      final results = await service.watchSubjects().first;

      expect(results.first.id, 'subject_a');
      expect(results.last.id, 'subject_b');
    });
  });

  group('Subject Service User Isolation Tests', () {
    test('TC936 - Separate subjects belonging to different users', () async {
      final secondService = SubjectService(
        userId: 'test_user_2',
        firestore: firestore,
      );

      await service.addSubject(subject);

      final results = await secondService.watchSubjects().first;

      expect(results, isEmpty);
    });

    test(
      'TC937 - Allow the same document ID in separate user collections',
      () async {
        final secondService = SubjectService(
          userId: 'test_user_2',
          firestore: firestore,
        );

        await service.addSubject(subject);

        await secondService.addSubject(
          subject.copyWith(name: 'Second User Subject'),
        );

        final firstResult = await service.getSubjectById(subject.id);

        final secondResult = await secondService.getSubjectById(subject.id);

        expect(firstResult!.name, 'Data Structures');
        expect(secondResult!.name, 'Second User Subject');
      },
    );

    test('TC938 - Delete subject without affecting another user', () async {
      final secondService = SubjectService(
        userId: 'test_user_2',
        firestore: firestore,
      );

      await service.addSubject(subject);
      await secondService.addSubject(subject);

      await service.deleteSubject(subject.id);

      final firstResult = await service.getSubjectById(subject.id);

      final secondResult = await secondService.getSubjectById(subject.id);

      expect(firstResult, isNull);
      expect(secondResult, isNotNull);
    });
  });

  group('Subject Service Validation Tests', () {
    test('TC939 - Reject an empty user ID', () {
      expect(
        () => SubjectService(userId: '', firestore: firestore),
        throwsArgumentError,
      );
    });

    test('TC940 - Reject a whitespace-only user ID', () {
      expect(
        () => SubjectService(userId: '   ', firestore: firestore),
        throwsArgumentError,
      );
    });

    test('TC941 - Reject a user ID containing a slash', () {
      expect(
        () => SubjectService(userId: 'invalid/user', firestore: firestore),
        throwsArgumentError,
      );
    });
  });
}
