import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/models/study_session.dart';

void main() {
  group('StudySession Model Tests', () {
    late StudySession session;

    final studyDate = DateTime(2026, 12, 9);
    final startTime = DateTime(2026, 12, 9, 9);
    final endTime = DateTime(2026, 12, 9, 10);
    final createdAt = DateTime(2026, 12, 8, 18);
    final updatedAt = DateTime(2026, 12, 8, 18);

    setUp(() {
      session = StudySession(
        id: 'session_1',
        taskId: 'task_1',
        studyDate: studyDate,
        startTime: startTime,
        endTime: endTime,
        notes: 'Complete Flutter UI implementation.',
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
    });

    test('TC331 - Create StudySession object successfully', () {
      expect(session, isA<StudySession>());
    });

    test('TC332 - Initialize all session fields correctly', () {
      expect(session.id, 'session_1');
      expect(session.taskId, 'task_1');
      expect(session.studyDate, studyDate);
      expect(session.startTime, startTime);
      expect(session.endTime, endTime);
      expect(session.notes, 'Complete Flutter UI implementation.');
      expect(session.isCompleted, isFalse);
      expect(session.createdAt, createdAt);
      expect(session.updatedAt, updatedAt);
    });

    test('TC333 - Default completion status is false', () {
      expect(session.isCompleted, isFalse);
    });

    test('TC334 - Return Pending status label', () {
      expect(session.statusLabel, 'Pending');
    });

    test('TC335 - Return Completed status label', () {
      final completedSession = session.copyWith(isCompleted: true);

      expect(completedSession.statusLabel, 'Completed');
    });

    test('TC336 - Calculate 60-minute study duration', () {
      expect(session.durationInMinutes, 60);
    });

    test('TC337 - Calculate 90-minute study duration', () {
      final updatedSession = session.copyWith(
        endTime: DateTime(2026, 12, 9, 10, 30),
      );

      expect(updatedSession.durationInMinutes, 90);
    });

    test('TC338 - Calculate 30-minute study duration', () {
      final updatedSession = session.copyWith(
        endTime: DateTime(2026, 12, 9, 9, 30),
      );

      expect(updatedSession.durationInMinutes, 30);
    });

    test('TC339 - Preserve all fields when copyWith has no changes', () {
      final copiedSession = session.copyWith();

      expect(copiedSession.id, session.id);
      expect(copiedSession.taskId, session.taskId);
      expect(copiedSession.studyDate, session.studyDate);
      expect(copiedSession.startTime, session.startTime);
      expect(copiedSession.endTime, session.endTime);
      expect(copiedSession.notes, session.notes);
      expect(copiedSession.isCompleted, session.isCompleted);
      expect(copiedSession.createdAt, session.createdAt);
      expect(copiedSession.updatedAt, session.updatedAt);
    });

    test('TC340 - Update session fields using copyWith', () {
      final newStudyDate = DateTime(2026, 12, 10);
      final newStartTime = DateTime(2026, 12, 10, 14);
      final newEndTime = DateTime(2026, 12, 10, 15, 30);
      final newCreatedAt = DateTime(2026, 12, 8, 19);
      final newUpdatedAt = DateTime(2026, 12, 8, 20);

      final updatedSession = session.copyWith(
        id: 'session_2',
        taskId: 'task_2',
        studyDate: newStudyDate,
        startTime: newStartTime,
        endTime: newEndTime,
        notes: 'Review database concepts.',
        isCompleted: true,
        createdAt: newCreatedAt,
        updatedAt: newUpdatedAt,
      );

      expect(updatedSession.id, 'session_2');
      expect(updatedSession.taskId, 'task_2');
      expect(updatedSession.studyDate, newStudyDate);
      expect(updatedSession.startTime, newStartTime);
      expect(updatedSession.endTime, newEndTime);
      expect(updatedSession.notes, 'Review database concepts.');
      expect(updatedSession.isCompleted, isTrue);
      expect(updatedSession.createdAt, newCreatedAt);
      expect(updatedSession.updatedAt, newUpdatedAt);
      expect(updatedSession.durationInMinutes, 90);
    });

    test('TC341 - Update and restore session completion status', () {
      final completedSession = session.copyWith(isCompleted: true);

      final pendingSession = completedSession.copyWith(isCompleted: false);

      expect(completedSession.isCompleted, isTrue);
      expect(completedSession.statusLabel, 'Completed');
      expect(pendingSession.isCompleted, isFalse);
      expect(pendingSession.statusLabel, 'Pending');
    });

    test('TC342 - Preserve original session after copyWith', () {
      final updatedSession = session.copyWith(
        notes: 'Updated study notes.',
        endTime: DateTime(2026, 12, 9, 11),
        isCompleted: true,
      );

      expect(identical(session, updatedSession), isFalse);

      expect(session.notes, 'Complete Flutter UI implementation.');
      expect(session.endTime, endTime);
      expect(session.isCompleted, isFalse);
      expect(session.durationInMinutes, 60);

      expect(updatedSession.notes, 'Updated study notes.');
      expect(updatedSession.isCompleted, isTrue);
      expect(updatedSession.durationInMinutes, 120);
    });
  });
}
