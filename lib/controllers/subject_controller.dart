import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/subject.dart';
import '../services/subject_service.dart';

class SubjectController extends ChangeNotifier {
  final SubjectService? service;
  final List<Subject> _subjects = [];

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;

  String _searchQuery = '';
  String? _errorMessage;

  int _nextId = 1;
  int _pendingOperations = 0;

  bool _isLoading = false;
  bool _isFromCache = false;
  bool _hasPendingWrites = false;
  bool _disposed = false;
  bool _hasReceivedSnapshot = false;

  SubjectController({bool loadSampleData = true, this.service}) {
    if (service != null) {
      _subscribeToSubjects();
    } else if (loadSampleData) {
      _loadSampleSubjects();
    }
  }

  List<Subject> get subjects => List.unmodifiable(_subjects);

  int get totalSubjects => _subjects.length;

  String get searchQuery => _searchQuery;

  bool get isLoading => _isLoading;

  bool get isFromCache => _isFromCache;

  bool get hasPendingWrites => _hasPendingWrites || _pendingOperations > 0;

  bool get isBackendConnected => service != null;

  bool get hasReceivedSnapshot => _hasReceivedSnapshot;

  String? get errorMessage => _errorMessage;

  bool get hasError => _errorMessage != null;

  List<Subject> get filteredSubjects {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) {
      return subjects;
    }

    return List.unmodifiable(
      _subjects.where((subject) => subject.name.toLowerCase().contains(query)),
    );
  }

  void _notifySafely() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _subscribeToSubjects() {
    final subjectService = service;

    if (subjectService == null || _disposed) {
      return;
    }

    _isLoading = true;

    _subscription = subjectService.watchSubjectSnapshots().listen(
      _handleSnapshot,
      onError: (Object error) {
        if (_disposed) {
          return;
        }

        _isLoading = false;
        _errorMessage = _getErrorMessage(error);
        _notifySafely();
      },
    );
  }

  void _handleSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    if (_disposed) {
      return;
    }

    try {
      final updatedSubjects = snapshot.docs.map((document) {
        return Subject.fromFirestore(document.id, document.data());
      }).toList();

      updatedSubjects.sort((a, b) {
        final comparison = a.createdAt.compareTo(b.createdAt);

        if (comparison != 0) {
          return comparison;
        }

        return a.id.compareTo(b.id);
      });

      _subjects
        ..clear()
        ..addAll(updatedSubjects);

      _isFromCache = snapshot.metadata.isFromCache;
      _hasPendingWrites = snapshot.metadata.hasPendingWrites;
      _hasReceivedSnapshot = true;
      _isLoading = false;

      _notifySafely();
    } catch (error) {
      _isLoading = false;
      _errorMessage = _getErrorMessage(error);
      _notifySafely();
    }
  }

  Future<void> retryLoading() async {
    if (service == null || _disposed) {
      return;
    }

    await _subscription?.cancel();

    if (_disposed) {
      return;
    }

    _errorMessage = null;
    _subscribeToSubjects();
    _notifySafely();
  }

  void clearError() {
    if (_errorMessage == null) {
      return;
    }

    _errorMessage = null;
    _notifySafely();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) {
      return;
    }

    _searchQuery = query;
    _notifySafely();
  }

  bool addSubject({
    required String name,
    required SubjectDifficulty difficulty,
    required int colorValue,
  }) {
    if (_disposed || _isLoading) {
      return false;
    }

    final trimmedName = name.trim();

    if (trimmedName.isEmpty || _isDuplicateName(trimmedName)) {
      return false;
    }

    if (service != null && !_hasReceivedSnapshot) {
      _errorMessage = 'Subject data is not available yet.';
      _notifySafely();
      return false;
    }

    final now = DateTime.now();

    final subject = Subject(
      id: service?.generateSubjectId() ?? 'subject_${_nextId++}',
      name: trimmedName,
      difficulty: difficulty,
      colorValue: colorValue,
      createdAt: now,
      updatedAt: now,
    );

    _errorMessage = null;

    final subjectService = service;

    if (subjectService == null) {
      _subjects.add(subject);
      _notifySafely();
    } else {
      _executeWrite(() => subjectService.addSubject(subject));
    }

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
    if (_disposed || _isLoading) {
      return false;
    }

    final index = _subjects.indexWhere((subject) => subject.id == id);

    final trimmedName = name.trim();

    if (index == -1 ||
        trimmedName.isEmpty ||
        _isDuplicateName(trimmedName, excludeId: id)) {
      return false;
    }

    final updatedSubject = _subjects[index].copyWith(
      name: trimmedName,
      difficulty: difficulty,
      colorValue: colorValue,
      updatedAt: DateTime.now(),
    );

    _errorMessage = null;

    final subjectService = service;

    if (subjectService == null) {
      _subjects[index] = updatedSubject;
      _notifySafely();
    } else {
      _executeWrite(() => subjectService.updateSubject(updatedSubject));
    }

    return true;
  }

  bool deleteSubject(
    String id, {
    bool Function(String subjectId)? hasLinkedTasks,
  }) {
    if (_disposed || _isLoading) {
      return false;
    }

    final index = _subjects.indexWhere((subject) => subject.id == id);

    if (index == -1) {
      return false;
    }

    if (hasLinkedTasks?.call(id) == true) {
      return false;
    }

    _errorMessage = null;

    final subjectService = service;

    if (subjectService == null) {
      _subjects.removeAt(index);
      _notifySafely();
    } else {
      _executeWrite(() => subjectService.deleteSubject(id));
    }

    return true;
  }

  void _executeWrite(Future<void> Function() operation) {
    _pendingOperations++;
    _notifySafely();

    unawaited(_performWrite(operation));
  }

  Future<void> _performWrite(Future<void> Function() operation) async {
    try {
      await operation();
    } catch (error) {
      if (!_disposed) {
        _errorMessage = _getErrorMessage(error);
      }
    } finally {
      _pendingOperations--;

      if (!_disposed) {
        _notifySafely();
      }
    }
  }

  String _getErrorMessage(Object error) {
    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' =>
          'You do not have permission to access subject data.',
        'unauthenticated' => 'Please sign in again to access subject data.',
        'unavailable' => 'The database is temporarily unavailable.',
        'not-found' => 'The selected subject no longer exists.',
        'deadline-exceeded' => 'The database operation timed out.',
        'resource-exhausted' => 'The database usage limit has been reached.',
        _ => 'Unable to complete the subject database operation.',
      };
    }

    return 'Unable to process subject data.';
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

  @override
  void dispose() {
    _disposed = true;

    final subscription = _subscription;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    super.dispose();
  }
}
