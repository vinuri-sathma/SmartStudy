import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/core/utils/sync_conflict_detector.dart';
import 'package:smartstudy/models/academic_task.dart';
import 'package:smartstudy/models/study_session.dart';
import 'package:smartstudy/models/subject.dart';
import 'package:smartstudy/models/sync_conflict.dart';

void main() {
  final now = DateTime(2026, 12, 10, 8);

  Subject createSubject(String id, {String name = 'Programming'}) {
    return Subject(
      id: id,
      name: name,
      difficulty: SubjectDifficulty.medium,
      colorValue: 0xFF6C63FF,
      createdAt: now,
      updatedAt: now,
    );
  }

  AcademicTask createTask(
    String id, {
    String subjectId = 'subject_1',
    DateTime? deadline,
  }) {
    return AcademicTask(
      id: id,
      title: 'Task $id',
      subjectId: subjectId,
      type: TaskType.assignment,
      description: '',
      deadline: deadline ?? now.add(const Duration(days: 5)),
      estimatedDuration: 120,
      importance: TaskImportance.high,
      difficulty: TaskDifficulty.medium,
      createdAt: now,
      updatedAt: now,
    );
  }

  StudySession createSession(
    String id, {
    String taskId = 'task_1',
    int startHour = 9,
    int endHour = 10,
    bool isCompleted = false,
  }) {
    return StudySession(
      id: id,
      taskId: taskId,
      studyDate: DateTime(2026, 12, 11),
      startTime: DateTime(2026, 12, 11, startHour),
      endTime: DateTime(2026, 12, 11, endHour),
      notes: '',
      isCompleted: isCompleted,
      createdAt: now,
      updatedAt: now,
    );
  }

  group('SyncConflictDetector', () {
    test('returns no conflicts for empty data', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [],
        tasks: [],
        sessions: [],
      );

      expect(conflicts, isEmpty);
    });

    test('returns no conflicts for valid academic data', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [createSubject('subject_1')],
        tasks: [createTask('task_1')],
        sessions: [createSession('session_1')],
      );

      expect(conflicts, isEmpty);
    });

    test('detects duplicate subject names', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [createSubject('subject_1'), createSubject('subject_2')],
        tasks: [],
        sessions: [],
      );

      expect(conflicts, hasLength(1));
      expect(conflicts.first.type, SyncConflictType.duplicateSubjectName);
    });

    test('detects duplicate names ignoring case and spaces', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [
          createSubject('subject_1', name: 'Programming'),
          createSubject('subject_2', name: ' programming '),
        ],
        tasks: [],
        sessions: [],
      );

      expect(conflicts, hasLength(1));
      expect(conflicts.first.type, SyncConflictType.duplicateSubjectName);
    });

    test('allows different subject names', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [
          createSubject('subject_1', name: 'Programming'),
          createSubject('subject_2', name: 'Database'),
        ],
        tasks: [],
        sessions: [],
      );

      expect(conflicts, isEmpty);
    });

    test('detects a task with a missing subject', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [],
        tasks: [createTask('task_1')],
        sessions: [],
      );

      expect(conflicts, hasLength(1));
      expect(conflicts.first.type, SyncConflictType.missingSubject);
      expect(conflicts.first.recordId, 'task_1');
      expect(conflicts.first.relatedRecordId, 'subject_1');
    });

    test('detects a session with a missing task', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [],
        tasks: [],
        sessions: [createSession('session_1')],
      );

      expect(conflicts, hasLength(1));
      expect(conflicts.first.type, SyncConflictType.missingTask);
      expect(conflicts.first.recordId, 'session_1');
      expect(conflicts.first.relatedRecordId, 'task_1');
    });

    test('detects overlapping study sessions', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [createSubject('subject_1')],
        tasks: [createTask('task_1')],
        sessions: [
          createSession('session_1', startHour: 9, endHour: 11),
          createSession('session_2', startHour: 10, endHour: 12),
        ],
      );

      expect(conflicts, hasLength(1));
      expect(conflicts.first.type, SyncConflictType.overlappingStudySessions);
    });

    test('allows adjacent study sessions', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [createSubject('subject_1')],
        tasks: [createTask('task_1')],
        sessions: [
          createSession('session_1', startHour: 9, endHour: 10),
          createSession('session_2', startHour: 10, endHour: 11),
        ],
      );

      expect(conflicts, isEmpty);
    });

    test('allows non-overlapping study sessions', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [createSubject('subject_1')],
        tasks: [createTask('task_1')],
        sessions: [
          createSession('session_1', startHour: 9, endHour: 10),
          createSession('session_2', startHour: 12, endHour: 13),
        ],
      );

      expect(conflicts, isEmpty);
    });

    test('detects a session exceeding its task deadline', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [createSubject('subject_1')],
        tasks: [createTask('task_1', deadline: DateTime(2026, 12, 11, 10))],
        sessions: [createSession('session_1', startHour: 9, endHour: 11)],
      );

      expect(conflicts, hasLength(1));
      expect(conflicts.first.type, SyncConflictType.sessionExceedsDeadline);
    });

    test('allows a session ending exactly at the deadline', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [createSubject('subject_1')],
        tasks: [createTask('task_1', deadline: DateTime(2026, 12, 11, 10))],
        sessions: [createSession('session_1')],
      );

      expect(conflicts, isEmpty);
    });

    test('does not report deadline warning for completed sessions', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [createSubject('subject_1')],
        tasks: [createTask('task_1', deadline: DateTime(2026, 12, 11, 9))],
        sessions: [createSession('session_1', isCompleted: true)],
      );

      expect(conflicts, isEmpty);
    });

    test('detects multiple conflict types', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [createSubject('subject_1'), createSubject('subject_2')],
        tasks: [createTask('task_1', subjectId: 'missing_subject')],
        sessions: [createSession('session_1', taskId: 'missing_task')],
      );

      expect(conflicts, hasLength(3));

      expect(
        conflicts.map((conflict) => conflict.type),
        containsAll([
          SyncConflictType.duplicateSubjectName,
          SyncConflictType.missingSubject,
          SyncConflictType.missingTask,
        ]),
      );
    });

    test('removes conflict after subject name is corrected', () {
      final initialConflicts = SyncConflictDetector.detect(
        subjects: [createSubject('subject_1'), createSubject('subject_2')],
        tasks: [],
        sessions: [],
      );

      expect(initialConflicts, hasLength(1));

      final resolvedConflicts = SyncConflictDetector.detect(
        subjects: [
          createSubject('subject_1'),
          createSubject('subject_2', name: 'Database'),
        ],
        tasks: [],
        sessions: [],
      );

      expect(resolvedConflicts, isEmpty);
    });

    test('returns an unmodifiable conflict list', () {
      final conflicts = SyncConflictDetector.detect(
        subjects: [createSubject('subject_1'), createSubject('subject_2')],
        tasks: [],
        sessions: [],
      );

      expect(() => conflicts.clear(), throwsUnsupportedError);
    });
  });
}
