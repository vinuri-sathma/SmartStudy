import 'package:flutter/foundation.dart';

import '../models/subject.dart';

class SubjectController extends ChangeNotifier {
  final List<Subject> _subjects = [];
  String _searchQuery = '';
  int _nextId = 1;

  SubjectController({bool loadSampleData = true}) {
    if (loadSampleData) {
      _loadSampleSubjects();
    }
  }

  List<Subject> get subjects => List.unmodifiable(_subjects);

  int get totalSubjects => _subjects.length;

  String get searchQuery => _searchQuery;

  List<Subject> get filteredSubjects {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) {
      return subjects;
    }

    return List.unmodifiable(
      _subjects.where((subject) => subject.name.toLowerCase().contains(query)),
    );
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) {
      return;
    }

    _searchQuery = query;
    notifyListeners();
  }

  bool addSubject({
    required String name,
    required SubjectDifficulty difficulty,
    required int colorValue,
  }) {
    final trimmedName = name.trim();

    if (trimmedName.isEmpty || _isDuplicateName(trimmedName)) {
      return false;
    }

    final now = DateTime.now();

    final subject = Subject(
      id: 'subject_${_nextId++}',
      name: trimmedName,
      difficulty: difficulty,
      colorValue: colorValue,
      createdAt: now,
      updatedAt: now,
    );

    _subjects.add(subject);
    notifyListeners();

    return true;
  }

  Subject? getSubjectById(String id) {
    for (final subject in _subjects) {
      if (subject.id == id) {
        return subject;
      }
    }

    return null;
  }

  bool updateSubject({
    required String id,
    required String name,
    required SubjectDifficulty difficulty,
    required int colorValue,
  }) {
    final index = _subjects.indexWhere((subject) => subject.id == id);

    final trimmedName = name.trim();

    if (index == -1 ||
        trimmedName.isEmpty ||
        _isDuplicateName(trimmedName, excludeId: id)) {
      return false;
    }

    _subjects[index] = _subjects[index].copyWith(
      name: trimmedName,
      difficulty: difficulty,
      colorValue: colorValue,
      updatedAt: DateTime.now(),
    );

    notifyListeners();

    return true;
  }

  bool deleteSubject(
    String id, {
    bool Function(String subjectId)? hasLinkedTasks,
  }) {
    final index = _subjects.indexWhere((subject) => subject.id == id);

    if (index == -1) {
      return false;
    }

    if (hasLinkedTasks?.call(id) == true) {
      return false;
    }

    _subjects.removeAt(index);
    notifyListeners();

    return true;
  }

  bool _isDuplicateName(String name, {String? excludeId}) {
    final normalizedName = name.trim().toLowerCase();

    return _subjects.any(
      (subject) =>
          subject.id != excludeId &&
          subject.name.trim().toLowerCase() == normalizedName,
    );
  }

  void _loadSampleSubjects() {
    final now = DateTime.now();

    _subjects.addAll([
      Subject(
        id: 'subject_1',
        name: 'Mobile Application Development',
        difficulty: SubjectDifficulty.hard,
        colorValue: 0xFF6C63FF,
        createdAt: now,
        updatedAt: now,
      ),
      Subject(
        id: 'subject_2',
        name: 'Database Management',
        difficulty: SubjectDifficulty.medium,
        colorValue: 0xFF2563EB,
        createdAt: now,
        updatedAt: now,
      ),
      Subject(
        id: 'subject_3',
        name: 'Software Engineering',
        difficulty: SubjectDifficulty.medium,
        colorValue: 0xFF15803D,
        createdAt: now,
        updatedAt: now,
      ),
      Subject(
        id: 'subject_4',
        name: 'Web Development',
        difficulty: SubjectDifficulty.easy,
        colorValue: 0xFFB45309,
        createdAt: now,
        updatedAt: now,
      ),
    ]);

    _nextId = 5;
  }
}
