import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/controllers/subject_controller.dart';
import 'package:smartstudy/models/subject.dart';

void main() {
  late SubjectController controller;

  setUp(() {
    controller = SubjectController(loadSampleData: false);
  });

  tearDown(() {
    controller.dispose();
  });

  bool addTestSubject([String name = 'Data Structures']) {
    return controller.addSubject(
      name: name,
      difficulty: SubjectDifficulty.hard,
      colorValue: 0xFF2563EB,
    );
  }

  group('Subject Controller Tests', () {
    test('TC60 - Initialize controller without sample data', () {
      expect(controller.subjects, isEmpty);
      expect(controller.totalSubjects, 0);
    });

    test('TC61 - Load default sample subjects', () {
      final sampleController = SubjectController();
      addTearDown(sampleController.dispose);

      expect(sampleController.totalSubjects, 4);
    });

    test('TC62 - Add a valid subject', () {
      final result = addTestSubject();

      expect(result, isTrue);
      expect(controller.totalSubjects, 1);
      expect(controller.subjects.first.name, 'Data Structures');
      expect(controller.subjects.first.difficulty, SubjectDifficulty.hard);
      expect(controller.subjects.first.colorValue, 0xFF2563EB);
    });

    test('TC63 - Reject empty subject name', () {
      expect(addTestSubject(''), isFalse);
      expect(controller.totalSubjects, 0);
    });

    test('TC64 - Reject whitespace-only subject name', () {
      expect(addTestSubject('   '), isFalse);
      expect(controller.totalSubjects, 0);
    });

    test('TC65 - Trim subject name before saving', () {
      expect(addTestSubject('  Data Structures  '), isTrue);
      expect(controller.subjects.first.name, 'Data Structures');
    });

    test('TC66 - Reject duplicate subject name', () {
      expect(addTestSubject(), isTrue);
      expect(addTestSubject(), isFalse);
      expect(controller.totalSubjects, 1);
    });

    test('TC67 - Reject case-insensitive duplicate name', () {
      addTestSubject();

      expect(addTestSubject('data structures'), isFalse);
      expect(controller.totalSubjects, 1);
    });

    test('TC68 - Generate unique subject IDs', () {
      addTestSubject();
      addTestSubject('Database Management');

      expect(controller.subjects[0].id, isNot(controller.subjects[1].id));
    });

    test('TC69 - Retrieve subject by ID', () {
      addTestSubject();

      final id = controller.subjects.first.id;
      final subject = controller.getSubjectById(id);

      expect(subject, isNotNull);
      expect(subject?.name, 'Data Structures');
    });

    test('TC70 - Return null for unknown subject ID', () {
      expect(controller.getSubjectById('invalid_id'), isNull);
    });

    test('TC71 - Search subjects by name', () {
      addTestSubject();
      addTestSubject('Database Management');

      controller.setSearchQuery('Structures');

      expect(controller.filteredSubjects.length, 1);
      expect(controller.filteredSubjects.first.name, 'Data Structures');
    });

    test('TC72 - Perform case-insensitive search', () {
      addTestSubject();

      controller.setSearchQuery('DATA STRUCTURES');

      expect(controller.filteredSubjects.length, 1);
    });

    test('TC73 - Return empty results for unmatched search', () {
      addTestSubject();

      controller.setSearchQuery('Unknown Subject');

      expect(controller.filteredSubjects, isEmpty);
    });

    test('TC74 - Clear search and display all subjects', () {
      addTestSubject();
      addTestSubject('Database Management');

      controller.setSearchQuery('Structures');
      controller.setSearchQuery('');

      expect(controller.filteredSubjects.length, 2);
      expect(controller.searchQuery, isEmpty);
    });

    test('TC75 - Update existing subject', () {
      addTestSubject();

      final original = controller.subjects.first;

      final result = controller.updateSubject(
        id: original.id,
        name: 'Advanced Data Structures',
        difficulty: SubjectDifficulty.medium,
        colorValue: 0xFF15803D,
      );

      final updated = controller.getSubjectById(original.id)!;

      expect(result, isTrue);
      expect(updated.name, 'Advanced Data Structures');
      expect(updated.difficulty, SubjectDifficulty.medium);
      expect(updated.colorValue, 0xFF15803D);
      expect(updated.id, original.id);
      expect(updated.createdAt, original.createdAt);
      expect(updated.updatedAt.isBefore(original.updatedAt), isFalse);
    });

    test('TC76 - Reject update with duplicate subject name', () {
      addTestSubject();
      addTestSubject('Database Management');

      final result = controller.updateSubject(
        id: controller.subjects.first.id,
        name: 'Database Management',
        difficulty: SubjectDifficulty.medium,
        colorValue: 0xFF2563EB,
      );

      expect(result, isFalse);
      expect(controller.subjects.first.name, 'Data Structures');
    });

    test('TC77 - Allow update with unchanged subject name', () {
      addTestSubject();

      final result = controller.updateSubject(
        id: controller.subjects.first.id,
        name: 'Data Structures',
        difficulty: SubjectDifficulty.easy,
        colorValue: 0xFF15803D,
      );

      expect(result, isTrue);
      expect(controller.subjects.first.difficulty, SubjectDifficulty.easy);
    });

    test('TC78 - Reject update with empty subject name', () {
      addTestSubject();

      final result = controller.updateSubject(
        id: controller.subjects.first.id,
        name: '',
        difficulty: SubjectDifficulty.medium,
        colorValue: 0xFF15803D,
      );

      expect(result, isFalse);
      expect(controller.subjects.first.name, 'Data Structures');
    });

    test('TC79 - Reject update for unknown subject ID', () {
      final result = controller.updateSubject(
        id: 'invalid_id',
        name: 'Data Structures',
        difficulty: SubjectDifficulty.medium,
        colorValue: 0xFF2563EB,
      );

      expect(result, isFalse);
    });

    test('TC80 - Delete existing subject', () {
      addTestSubject();

      final id = controller.subjects.first.id;

      expect(controller.deleteSubject(id), isTrue);
      expect(controller.totalSubjects, 0);
      expect(controller.getSubjectById(id), isNull);
    });

    test('TC81 - Reject deletion of unknown subject ID', () {
      addTestSubject();

      expect(controller.deleteSubject('invalid_id'), isFalse);
      expect(controller.totalSubjects, 1);
    });

    test('TC82 - Notify listeners after adding a subject', () {
      int notificationCount = 0;

      controller.addListener(() {
        notificationCount++;
      });

      addTestSubject();

      expect(notificationCount, 1);
    });

    test('TC83 - Prevent external modification of subject list', () {
      addTestSubject();

      expect(() => controller.subjects.clear(), throwsUnsupportedError);

      expect(controller.totalSubjects, 1);
    });

    test('TC156 - Block deletion when subject has linked tasks', () {
      addTestSubject();

      final subject = controller.subjects.first;

      final result = controller.deleteSubject(
        subject.id,
        hasLinkedTasks: (id) => id == subject.id,
      );

      expect(result, isFalse);
      expect(controller.totalSubjects, 1);
      expect(controller.getSubjectById(subject.id), subject);
    });

    test('TC157 - Allow deletion when subject has no linked tasks', () {
      addTestSubject();

      final id = controller.subjects.first.id;

      final result = controller.deleteSubject(id, hasLinkedTasks: (_) => false);

      expect(result, isTrue);
      expect(controller.totalSubjects, 0);
      expect(controller.getSubjectById(id), isNull);
    });

    test('TC158 - Do not notify listeners when deletion is blocked', () {
      addTestSubject();

      int notificationCount = 0;

      controller.addListener(() {
        notificationCount++;
      });

      final result = controller.deleteSubject(
        controller.subjects.first.id,
        hasLinkedTasks: (_) => true,
      );

      expect(result, isFalse);
      expect(notificationCount, 0);
      expect(controller.totalSubjects, 1);
    });

    test('TC159 - Notify listeners after successful protected deletion', () {
      addTestSubject();

      int notificationCount = 0;

      controller.addListener(() {
        notificationCount++;
      });

      final result = controller.deleteSubject(
        controller.subjects.first.id,
        hasLinkedTasks: (_) => false,
      );

      expect(result, isTrue);
      expect(notificationCount, 1);
      expect(controller.totalSubjects, 0);
    });
  });
}
