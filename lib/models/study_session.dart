class StudySession {
  final String id;
  final String taskId;
  final DateTime studyDate;
  final DateTime startTime;
  final DateTime endTime;
  final String notes;
  final bool isCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  const StudySession({
    required this.id,
    required this.taskId,
    required this.studyDate,
    required this.startTime,
    required this.endTime,
    required this.notes,
    this.isCompleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  int get durationInMinutes {
    return endTime.difference(startTime).inMinutes;
  }

  String get statusLabel {
    return isCompleted ? 'Completed' : 'Pending';
  }

  StudySession copyWith({
    String? id,
    String? taskId,
    DateTime? studyDate,
    DateTime? startTime,
    DateTime? endTime,
    String? notes,
    bool? isCompleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StudySession(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      studyDate: studyDate ?? this.studyDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      notes: notes ?? this.notes,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
