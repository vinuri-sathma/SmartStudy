import '../../models/academic_task.dart';
import '../../models/study_session.dart';
import '../../models/subject.dart';
import '../../models/sync_conflict.dart';

class SyncConflictDetector {
  static List<SyncConflict> detect({
    required List<Subject> subjects,
    required List<AcademicTask> tasks,
    required List<StudySession> sessions,
  }) {
    final conflicts = <SyncConflict>[];

    final subjectsById = {for (final subject in subjects) subject.id: subject};

    final tasksById = {for (final task in tasks) task.id: task};

    final sortedSubjects = List<Subject>.of(subjects)
      ..sort((a, b) => a.id.compareTo(b.id));

    final subjectsByName = <String, Subject>{};

    for (final subject in sortedSubjects) {
      final normalizedName = subject.name.trim().toLowerCase();

      final existingSubject = subjectsByName[normalizedName];

      if (existingSubject != null) {
        conflicts.add(
          SyncConflict(
            id: 'duplicate_subject_${existingSubject.id}_${subject.id}',
            type: SyncConflictType.duplicateSubjectName,
            recordId: subject.id,
            relatedRecordId: existingSubject.id,
            message: 'More than one subject uses the name "${subject.name}".',
          ),
        );
      } else {
        subjectsByName[normalizedName] = subject;
      }
    }

    for (final task in tasks) {
      if (!subjectsById.containsKey(task.subjectId)) {
        conflicts.add(
          SyncConflict(
            id: 'missing_subject_${task.id}',
            type: SyncConflictType.missingSubject,
            recordId: task.id,
            relatedRecordId: task.subjectId,
            message:
                'The subject linked to "${task.title}" is no longer available.',
          ),
        );
      }
    }

    for (final session in sessions) {
      final task = tasksById[session.taskId];

      if (task == null) {
        conflicts.add(
          SyncConflict(
            id: 'missing_task_${session.id}',
            type: SyncConflictType.missingTask,
            recordId: session.id,
            relatedRecordId: session.taskId,
            message: 'A study session is linked to an academic task that is no longer available.',
          ),
        );

        continue;
      }

      if (!session.isCompleted && session.endTime.isAfter(task.deadline)) {
        conflicts.add(
          SyncConflict(
            id: 'deadline_conflict_${session.id}',
            type: SyncConflictType.sessionExceedsDeadline,
            recordId: session.id,
            relatedRecordId: task.id,
            message:
                'A study session for "${task.title}" exceeds its task deadline.',
          ),
        );
      }
    }

    final sortedSessions = List<StudySession>.of(sessions)
      ..sort((a, b) {
        final comparison = a.startTime.compareTo(b.startTime);

        if (comparison != 0) {
          return comparison;
        }

        return a.id.compareTo(b.id);
      });

    for (var i = 0; i < sortedSessions.length; i++) {
      final first = sortedSessions[i];

      for (var j = i + 1; j < sortedSessions.length; j++) {
        final second = sortedSessions[j];

        if (!second.startTime.isBefore(first.endTime)) {
          break;
        }

        final overlaps =
            first.startTime.isBefore(second.endTime) &&
            first.endTime.isAfter(second.startTime);

        if (!overlaps) {
          continue;
        }

        final firstTask = tasksById[first.taskId];
        final secondTask = tasksById[second.taskId];

        final firstTitle = firstTask?.title ?? 'Unknown Task';
        final secondTitle = secondTask?.title ?? 'Unknown Task';

        final ids = [first.id, second.id]..sort();

        conflicts.add(
          SyncConflict(
            id: 'overlap_${ids[0]}_${ids[1]}',
            type: SyncConflictType.overlappingStudySessions,
            recordId: first.id,
            relatedRecordId: second.id,
            message:
                'Study sessions for "$firstTitle" and "$secondTitle" overlap.',
          ),
        );
      }
    }

    conflicts.sort((a, b) => a.id.compareTo(b.id));

    return List<SyncConflict>.unmodifiable(conflicts);
  }
}
