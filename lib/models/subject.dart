import 'package:cloud_firestore/cloud_firestore.dart';

enum SubjectDifficulty { easy, medium, hard }

class Subject {
  final String id;
  final String name;
  final SubjectDifficulty difficulty;
  final int colorValue;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Subject({
    required this.id,
    required this.name,
    required this.difficulty,
    required this.colorValue,
    required this.createdAt,
    required this.updatedAt,
  });

  String get difficultyLabel {
    return switch (difficulty) {
      SubjectDifficulty.easy => 'Easy',
      SubjectDifficulty.medium => 'Medium',
      SubjectDifficulty.hard => 'Hard',
    };
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'difficulty': difficulty.name,
      'colorValue': colorValue,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory Subject.fromFirestore(String id, Map<String, dynamic> data) {
    return Subject(
      id: id,
      name: data['name'] as String,
      difficulty: SubjectDifficulty.values.byName(data['difficulty'] as String),
      colorValue: data['colorValue'] as int,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Subject copyWith({
    String? id,
    String? name,
    SubjectDifficulty? difficulty,
    int? colorValue,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Subject(
      id: id ?? this.id,
      name: name ?? this.name,
      difficulty: difficulty ?? this.difficulty,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
