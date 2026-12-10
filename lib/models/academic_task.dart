import 'package:clock/clock.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum TaskType {
  assignment,
  examination,
  coursework,
  project,
  presentation,
  revision,
  other,
}

enum TaskImportance { low, medium, high }

enum TaskDifficulty { easy, medium, hard }

enum TaskPriority { low, medium, high }

class AcademicTask {
  final String id;
  final String title;
  final String subjectId;
  final TaskType type;
  final String description;
  final DateTime deadline;
  final int estimatedDuration;
  final TaskImportance importance;
  final TaskDifficulty difficulty;
  final bool isCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AcademicTask({
    required this.id,
    required this.title,
    required this.subjectId,
    required this.type,
    required this.description,
    required this.deadline,
    required this.estimatedDuration,
    required this.importance,
    required this.difficulty,
    this.isCompleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AcademicTask.fromFirestore(String id, Map<String, dynamic> data) {
    return AcademicTask(
      id: id,
      title: data['title'] as String,
      subjectId: data['subjectId'] as String,
      type: TaskType.values.byName(data['type'] as String),
      description: data['description'] as String,
      deadline: (data['deadline'] as Timestamp).toDate(),
      estimatedDuration: data['estimatedDuration'] as int,
      importance: TaskImportance.values.byName(data['importance'] as String),
      difficulty: TaskDifficulty.values.byName(data['difficulty'] as String),
      isCompleted: data['isCompleted'] as bool,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'subjectId': subjectId,
      'type': type.name,
      'description': description,
      'deadline': Timestamp.fromDate(deadline),
      'estimatedDuration': estimatedDuration,
      'importance': importance.name,
      'difficulty': difficulty.name,
      'isCompleted': isCompleted,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  String get typeLabel {
    return switch (type) {
      TaskType.assignment => 'Assignment',
      TaskType.examination => 'Examination',
      TaskType.coursework => 'Coursework',
      TaskType.project => 'Project',
      TaskType.presentation => 'Presentation',
      TaskType.revision => 'Revision',
      TaskType.other => 'Other',
    };
  }

  String get importanceLabel {
    return switch (importance) {
      TaskImportance.low => 'Low',
      TaskImportance.medium => 'Medium',
      TaskImportance.high => 'High',
    };
  }

  String get difficultyLabel {
    return switch (difficulty) {
      TaskDifficulty.easy => 'Easy',
      TaskDifficulty.medium => 'Medium',
      TaskDifficulty.hard => 'Hard',
    };
  }

  String get statusLabel {
    if (isCompleted) {
      return 'Completed';
    }

    if (isOverdue) {
      return 'Overdue';
    }

    return 'Pending';
  }

  bool get isOverdue {
    return !isCompleted && deadline.isBefore(clock.now());
  }

  AcademicTask copyWith({
    String? id,
    String? title,
    String? subjectId,
    TaskType? type,
    String? description,
    DateTime? deadline,
    int? estimatedDuration,
    TaskImportance? importance,
    TaskDifficulty? difficulty,
    bool? isCompleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AcademicTask(
      id: id ?? this.id,
      title: title ?? this.title,
      subjectId: subjectId ?? this.subjectId,
      type: type ?? this.type,
      description: description ?? this.description,
      deadline: deadline ?? this.deadline,
      estimatedDuration: estimatedDuration ?? this.estimatedDuration,
      importance: importance ?? this.importance,
      difficulty: difficulty ?? this.difficulty,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
