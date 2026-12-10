import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/models/subject.dart';

void main() {
  late Subject subject;
  late DateTime createdAt;

  setUp(() {
    createdAt = DateTime(2026, 12, 7);

    subject = Subject(
      id: 'subject_1',
      name: 'Data Structures',
      difficulty: SubjectDifficulty.hard,
      colorValue: 0xFF2563EB,
      createdAt: createdAt,
      updatedAt: createdAt,
    );
  });

  group('Subject Model Tests', () {
    test('TC53 - Create subject with correct values', () {
      expect(subject.id, 'subject_1');
      expect(subject.name, 'Data Structures');
      expect(subject.difficulty, SubjectDifficulty.hard);
      expect(subject.colorValue, 0xFF2563EB);
      expect(subject.createdAt, createdAt);
      expect(subject.updatedAt, createdAt);
    });

    test('TC54 - Return correct easy difficulty label', () {
      final result = subject.copyWith(difficulty: SubjectDifficulty.easy);

      expect(result.difficultyLabel, 'Easy');
    });

    test('TC55 - Return correct medium difficulty label', () {
      final result = subject.copyWith(difficulty: SubjectDifficulty.medium);

      expect(result.difficultyLabel, 'Medium');
    });

    test('TC56 - Return correct hard difficulty label', () {
      expect(subject.difficultyLabel, 'Hard');
    });

    test('TC57 - Update subject using copyWith', () {
      final updatedAt = DateTime(2026, 12, 8);

      final updatedSubject = subject.copyWith(
        name: 'Advanced Data Structures',
        difficulty: SubjectDifficulty.medium,
        colorValue: 0xFF15803D,
        updatedAt: updatedAt,
      );

      expect(updatedSubject.name, 'Advanced Data Structures');
      expect(updatedSubject.difficulty, SubjectDifficulty.medium);
      expect(updatedSubject.colorValue, 0xFF15803D);
      expect(updatedSubject.updatedAt, updatedAt);
      expect(updatedSubject.id, subject.id);
      expect(updatedSubject.createdAt, createdAt);
    });

    test('TC58 - Preserve original subject after copyWith', () {
      final updatedSubject = subject.copyWith(name: 'Advanced Data Structures');

      expect(subject.name, 'Data Structures');
      expect(updatedSubject.name, 'Advanced Data Structures');
      expect(subject.difficulty, SubjectDifficulty.hard);
    });

    test('TC59 - Preserve all values when copyWith has no arguments', () {
      final copiedSubject = subject.copyWith();

      expect(copiedSubject.id, subject.id);
      expect(copiedSubject.name, subject.name);
      expect(copiedSubject.difficulty, subject.difficulty);
      expect(copiedSubject.colorValue, subject.colorValue);
      expect(copiedSubject.createdAt, subject.createdAt);
      expect(copiedSubject.updatedAt, subject.updatedAt);
    });
  });

  group('Subject Firestore Serialization Tests', () {
    test('TC890 - Serialize subject name correctly', () {
      final data = subject.toFirestore();

      expect(data['name'], 'Data Structures');
    });

    test('TC891 - Serialize easy difficulty correctly', () {
      final result = subject.copyWith(difficulty: SubjectDifficulty.easy);

      expect(result.toFirestore()['difficulty'], 'easy');
    });

    test('TC892 - Serialize medium difficulty correctly', () {
      final result = subject.copyWith(difficulty: SubjectDifficulty.medium);

      expect(result.toFirestore()['difficulty'], 'medium');
    });

    test('TC893 - Serialize hard difficulty correctly', () {
      final data = subject.toFirestore();

      expect(data['difficulty'], 'hard');
    });

    test('TC894 - Serialize colour value correctly', () {
      final data = subject.toFirestore();

      expect(data['colorValue'], isA<int>());
      expect(data['colorValue'], 0xFF2563EB);
    });

    test('TC895 - Convert createdAt into Timestamp', () {
      final data = subject.toFirestore();

      expect(data['createdAt'], isA<Timestamp>());
      expect(data['createdAt'], Timestamp.fromDate(createdAt));
    });

    test('TC896 - Convert updatedAt into Timestamp', () {
      final updatedAt = DateTime(2026, 12, 8, 10, 30);

      final result = subject.copyWith(updatedAt: updatedAt);
      final data = result.toFirestore();

      expect(data['updatedAt'], isA<Timestamp>());
      expect(data['updatedAt'], Timestamp.fromDate(updatedAt));
    });

    test('TC897 - Exclude ID from Firestore document data', () {
      final data = subject.toFirestore();

      expect(data.containsKey('id'), isFalse);
      expect(data.length, 5);
    });
  });

  group('Subject Firestore Deserialization Tests', () {
    test('TC898 - Deserialize document ID correctly', () {
      final result = Subject.fromFirestore(
        'firestore_subject_123',
        subject.toFirestore(),
      );

      expect(result.id, 'firestore_subject_123');
    });

    test('TC899 - Deserialize subject name correctly', () {
      final result = Subject.fromFirestore(subject.id, subject.toFirestore());

      expect(result.name, 'Data Structures');
    });

    test('TC900 - Deserialize easy difficulty correctly', () {
      final data = subject.toFirestore();
      data['difficulty'] = 'easy';

      final result = Subject.fromFirestore(subject.id, data);

      expect(result.difficulty, SubjectDifficulty.easy);
    });

    test('TC901 - Deserialize medium difficulty correctly', () {
      final data = subject.toFirestore();
      data['difficulty'] = 'medium';

      final result = Subject.fromFirestore(subject.id, data);

      expect(result.difficulty, SubjectDifficulty.medium);
    });

    test('TC902 - Deserialize hard difficulty correctly', () {
      final data = subject.toFirestore();
      data['difficulty'] = 'hard';

      final result = Subject.fromFirestore(subject.id, data);

      expect(result.difficulty, SubjectDifficulty.hard);
    });

    test('TC903 - Deserialize colour value correctly', () {
      final result = Subject.fromFirestore(subject.id, subject.toFirestore());

      expect(result.colorValue, 0xFF2563EB);
    });

    test('TC904 - Convert createdAt into DateTime', () {
      final result = Subject.fromFirestore(subject.id, subject.toFirestore());

      expect(result.createdAt, isA<DateTime>());
      expect(result.createdAt, createdAt);
    });

    test('TC905 - Convert updatedAt into DateTime', () {
      final updatedAt = DateTime(2026, 12, 8, 14, 30);

      final data = subject.toFirestore();
      data['updatedAt'] = Timestamp.fromDate(updatedAt);

      final result = Subject.fromFirestore(subject.id, data);

      expect(result.updatedAt, isA<DateTime>());
      expect(result.updatedAt, updatedAt);
    });

    test('TC906 - Verify serialization and deserialization round trip', () {
      final original = subject.copyWith(
        id: 'unique_subject_456',
        name: 'Mobile Application Development',
        difficulty: SubjectDifficulty.medium,
        colorValue: 0xFF6C63FF,
        updatedAt: DateTime(2026, 12, 9, 15, 45),
      );

      final result = Subject.fromFirestore(original.id, original.toFirestore());

      expect(result.id, original.id);
      expect(result.name, original.name);
      expect(result.difficulty, original.difficulty);
      expect(result.colorValue, original.colorValue);
      expect(result.createdAt, original.createdAt);
      expect(result.updatedAt, original.updatedAt);
    });

    test('TC907 - Reject invalid difficulty value', () {
      final data = subject.toFirestore();
      data['difficulty'] = 'invalid';

      expect(
        () => Subject.fromFirestore(subject.id, data),
        throwsArgumentError,
      );
    });

    test('TC908 - Reject missing required field', () {
      final data = subject.toFirestore();
      data.remove('name');

      expect(
        () => Subject.fromFirestore(subject.id, data),
        throwsA(isA<TypeError>()),
      );
    });

    test('TC909 - Reject invalid timestamp type', () {
      final data = subject.toFirestore();
      data['createdAt'] = '2026-12-07';

      expect(
        () => Subject.fromFirestore(subject.id, data),
        throwsA(isA<TypeError>()),
      );
    });
  });
}
