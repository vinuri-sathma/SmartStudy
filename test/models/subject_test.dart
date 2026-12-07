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
}
