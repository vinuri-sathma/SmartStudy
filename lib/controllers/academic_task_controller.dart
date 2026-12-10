import 'dart:async';

import 'package:clock/clock.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/utils/priority_calculator.dart';
import '../models/academic_task.dart';
import '../services/academic_task_service.dart';

enum TaskStatusFilter { all, pending, completed, overdue }

class AcademicTaskController extends ChangeNotifier {
  final AcademicTaskService? service;
  final List<AcademicTask> _tasks = [];

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;

  String _searchQuery = '';
  String? _selectedSubjectId;
  TaskPriority? _selectedPriority;
  TaskStatusFilter _selectedStatus = TaskStatusFilter.all;
  String? _errorMessage;

  int _nextId = 1;
  int _pendingOperations = 0;

  bool _isLoading = false;
  bool _isFromCache = false;
  bool _hasPendingWrites = false;
  bool _hasReceivedSnapshot = false;
  bool _disposed = false;
  bool _isRetrying = false;

  AcademicTaskController({this.service}) {
    if (service != null) {
      _subscribeToTasks();
    }
  }

  List<AcademicTask> get tasks => List.unmodifiable(_tasks);

  String get searchQuery => _searchQuery;

  String? get selectedSubjectId => _selectedSubjectId;

  TaskPriority? get selectedPriority => _selectedPriority;

  TaskStatusFilter get selectedStatus => _selectedStatus;

  int get totalTasks => _tasks.length;

  int get completedTasks => _tasks.where((task) => task.isCompleted).length;

  int get pendingTasks => _tasks.where((task) => !task.isCompleted).length;

  int get overdueTasks => _tasks.where((task) => task.isOverdue).length;

  bool get isLoading => _isLoading;

  bool get isFromCache => _isFromCache;

  bool get hasPendingWrites => _hasPendingWrites || _pendingOperations > 0;

  bool get isBackendConnected => service != null;

  bool get hasReceivedSnapshot => _hasReceivedSnapshot;

  String? get errorMessage => _errorMessage;

  bool get hasError => _errorMessage != null;

  bool get _canModify {
    return !_disposed &&
        !_isLoading &&
        (service == null || (_hasReceivedSnapshot && !hasError));
  }

  void _notifySafely() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _subscribeToTasks() {
    final taskService = service;

    if (taskService == null || _disposed) {
      return;
    }

    _isLoading = true;

    _subscription = taskService.watchTaskSnapshots().listen(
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
      final updatedTasks = snapshot.docs.map((document) {
        return AcademicTask.fromFirestore(document.id, document.data());
      }).toList();

      updatedTasks.sort((a, b) {
        final comparison = a.createdAt.compareTo(b.createdAt);

        if (comparison != 0) {
          return comparison;
        }

        return a.id.compareTo(b.id);
      });

      _tasks
        ..clear()
        ..addAll(updatedTasks);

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
    if (service == null || _disposed || _isRetrying) {
      return;
    }

    _isRetrying = true;
    _isLoading = true;
    _notifySafely();

    try {
      await _subscription?.cancel();

      if (_disposed) {
        return;
      }

      _errorMessage = null;
      _subscribeToTasks();
    } catch (error) {
      if (!_disposed) {
        _isLoading = false;
        _errorMessage = _getErrorMessage(error);
      }
    } finally {
      _isRetrying = false;
      _notifySafely();
    }
  }

  void clearError() {
    if (_errorMessage == null) {
      return;
    }

    _errorMessage = null;
    _notifySafely();
  }

  int countTasksBySubject(String subjectId) {
    return _tasks.where((task) => task.subjectId == subjectId).length;
  }

  bool hasTasksForSubject(String subjectId) {
    return countTasksBySubject(subjectId) > 0;
  }

  int getPriorityScore(AcademicTask task) {
    return PriorityCalculator.calculatePriorityScore(task);
  }

  TaskPriority getTaskPriority(AcademicTask task) {
    return PriorityCalculator.getPriorityLevel(getPriorityScore(task));
  }

  bool addTask({
    required String title,
    required String subjectId,
    required TaskType type,
    required String description,
    required DateTime deadline,
    required int estimatedDuration,
    required TaskImportance importance,
    required TaskDifficulty difficulty,
  }) {
    if (!_canModify) {
      return false;
    }

    final now = clock.now();

    if (title.trim().isEmpty ||
        subjectId.trim().isEmpty ||
        estimatedDuration <= 0 ||
        !deadline.isAfter(now)) {
      return false;
    }

    final task = AcademicTask(
      id: service?.generateTaskId() ?? 'task_${_nextId++}',
      title: title.trim(),
      subjectId: subjectId,
      type: type,
      description: description.trim(),
      deadline: deadline,
      estimatedDuration: estimatedDuration,
      importance: importance,
      difficulty: difficulty,
      createdAt: now,
      updatedAt: now,
    );

    _errorMessage = null;

    final taskService = service;

    if (taskService == null) {
      _tasks.add(task);
      _notifySafely();
    } else {
      _executeWrite(() => taskService.addTask(task));
    }

    return true;
  }

  AcademicTask? getTaskById(String id) {
    for (final task in _tasks) {
      if (task.id == id) {
        return task;
      }
    }

    return null;
  }

  bool updateTask({
    required String id,
    required String title,
    required String subjectId,
    required TaskType type,
    required String description,
    required DateTime deadline,
    required int estimatedDuration,
    required TaskImportance importance,
    required TaskDifficulty difficulty,
  }) {
    if (!_canModify) {
      return false;
    }

    final index = _tasks.indexWhere((task) => task.id == id);

    if (index == -1 ||
        title.trim().isEmpty ||
        subjectId.trim().isEmpty ||
        estimatedDuration <= 0) {
      return false;
    }

    final existingTask = _tasks[index];
    final now = clock.now();

    if (deadline != existingTask.deadline && !deadline.isAfter(now)) {
      return false;
    }

    final updatedTask = existingTask.copyWith(
      title: title.trim(),
      subjectId: subjectId,
      type: type,
      description: description.trim(),
      deadline: deadline,
      estimatedDuration: estimatedDuration,
      importance: importance,
      difficulty: difficulty,
      updatedAt: now,
    );

    _errorMessage = null;

    final taskService = service;

    if (taskService == null) {
      _tasks[index] = updatedTask;
      _notifySafely();
    } else {
      _executeWrite(() => taskService.updateTask(updatedTask));
    }

    return true;
  }

  bool deleteTask(
    String id, {
    bool Function(String taskId)? hasLinkedSessions,
  }) {
    if (!_canModify) {
      return false;
    }

    final index = _tasks.indexWhere((task) => task.id == id);

    if (index == -1) {
      return false;
    }

    if (hasLinkedSessions?.call(id) == true) {
      return false;
    }

    _errorMessage = null;

    final taskService = service;

    if (taskService == null) {
      _tasks.removeAt(index);
      _notifySafely();
    } else {
      _executeWrite(() => taskService.deleteTask(id));
    }

    return true;
  }

  bool toggleTaskCompletion(String id) {
    if (!_canModify) {
      return false;
    }

    final index = _tasks.indexWhere((task) => task.id == id);

    if (index == -1) {
      return false;
    }

    final task = _tasks[index];

    final updatedTask = task.copyWith(
      isCompleted: !task.isCompleted,
      updatedAt: clock.now(),
    );

    _errorMessage = null;

    final taskService = service;

    if (taskService == null) {
      _tasks[index] = updatedTask;
      _notifySafely();
    } else {
      _executeWrite(
        () => taskService.updateTaskCompletion(
          id: id,
          isCompleted: updatedTask.isCompleted,
          updatedAt: updatedTask.updatedAt,
        ),
      );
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
      _notifySafely();
    }
  }

  String _getErrorMessage(Object error) {
    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' =>
          'You do not have permission to access task data.',
        'unauthenticated' => 'Please sign in again to access task data.',
        'unavailable' => 'The database is temporarily unavailable.',
        'not-found' => 'The selected academic task no longer exists.',
        'deadline-exceeded' => 'The database operation timed out.',
        'resource-exhausted' => 'The database usage limit has been reached.',
        _ => 'Unable to complete the academic task database operation.',
      };
    }

    return 'Unable to process academic task data.';
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) {
      return;
    }

    _searchQuery = query;
    _notifySafely();
  }

  void setSubjectFilter(String? subjectId) {
    if (_selectedSubjectId == subjectId) {
      return;
    }

    _selectedSubjectId = subjectId;
    _notifySafely();
  }

  void setPriorityFilter(TaskPriority? priority) {
    if (_selectedPriority == priority) {
      return;
    }

    _selectedPriority = priority;
    _notifySafely();
  }

  void setStatusFilter(TaskStatusFilter status) {
    if (_selectedStatus == status) {
      return;
    }

    _selectedStatus = status;
    _notifySafely();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedSubjectId = null;
    _selectedPriority = null;
    _selectedStatus = TaskStatusFilter.all;

    _notifySafely();
  }

  List<AcademicTask> get filteredTasks {
    final query = _searchQuery.trim().toLowerCase();
    final now = clock.now();

    final result = _tasks.where((task) {
      final matchesSearch =
          query.isEmpty || task.title.toLowerCase().contains(query);

      final matchesSubject =
          _selectedSubjectId == null || task.subjectId == _selectedSubjectId;

      final score = PriorityCalculator.calculatePriorityScore(task, now: now);

      final priority = PriorityCalculator.getPriorityLevel(score);

      final matchesPriority =
          _selectedPriority == null || priority == _selectedPriority;

      final matchesStatus = switch (_selectedStatus) {
        TaskStatusFilter.all => true,
        TaskStatusFilter.pending => !task.isCompleted,
        TaskStatusFilter.completed => task.isCompleted,
        TaskStatusFilter.overdue =>
          !task.isCompleted && task.deadline.isBefore(now),
      };

      return matchesSearch &&
          matchesSubject &&
          matchesPriority &&
          matchesStatus;
    }).toList();

    result.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }

      final scoreA = PriorityCalculator.calculatePriorityScore(a, now: now);

      final scoreB = PriorityCalculator.calculatePriorityScore(b, now: now);

      final priorityComparison = scoreB.compareTo(scoreA);

      if (priorityComparison != 0) {
        return priorityComparison;
      }

      return a.deadline.compareTo(b.deadline);
    });

    return List.unmodifiable(result);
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
