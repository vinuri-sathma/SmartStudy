enum SyncConflictType {
  duplicateSubjectName,
  missingSubject,
  missingTask,
  overlappingStudySessions,
  sessionExceedsDeadline,
}

class SyncConflict {
  final String id;
  final SyncConflictType type;
  final String recordId;
  final String? relatedRecordId;
  final String message;

  const SyncConflict({
    required this.id,
    required this.type,
    required this.recordId,
    this.relatedRecordId,
    required this.message,
  });

  String get typeLabel {
    return switch (type) {
      SyncConflictType.duplicateSubjectName => 'Duplicate Subject',
      SyncConflictType.missingSubject => 'Missing Subject',
      SyncConflictType.missingTask => 'Missing Academic Task',
      SyncConflictType.overlappingStudySessions => 'Overlapping Study Sessions',
      SyncConflictType.sessionExceedsDeadline =>
        'Study Session Deadline Conflict',
    };
  }
}
